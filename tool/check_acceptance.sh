#!/usr/bin/env bash
set -euo pipefail

SOURCE_ONLY=0
CLEAN_ARTIFACTS=0

usage() {
  cat <<'USAGE'
Usage: tool/check_acceptance.sh [--source-only] [--cleanup-artifacts]

Default Stage-16 Flutter acceptance performs no pub get and no intentional live
external calls. It validates source contracts, regenerates localization locally,
runs format/analyze/tests against already resolved dependencies, and restores
derivative generated localization before returning.

--source-only         run only SDK-independent source checks
--cleanup-artifacts   remove only recognized historical .orig/.rej/.bak and
                      .stage* backup/repair artifacts before checking
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --source-only) SOURCE_ONLY=1 ;;
    --cleanup-artifacts) CLEAN_ARTIFACTS=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
step() { printf '\n== Flutter acceptance: %s ==\n' "$1"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

step "source structure"
python3 tool/verify_source.py

step "Stage-16 Order contracts and source artifacts"
if [[ "$CLEAN_ARTIFACTS" -eq 1 ]]; then
  python3 tool/check_order_contracts.py --cleanup-artifacts
else
  python3 tool/check_order_contracts.py
fi

step "ARB syntax and ru/en parity"
python3 - <<'PY'
import json
from pathlib import Path
root = Path("lib/l10n")
en = json.loads((root / "app_en.arb").read_text(encoding="utf-8"))
ru = json.loads((root / "app_ru.arb").read_text(encoding="utf-8"))
keys = lambda data: {key for key in data if not key.startswith("@")}
missing_en = sorted(keys(ru) - keys(en))
missing_ru = sorted(keys(en) - keys(ru))
if missing_en or missing_ru:
    raise SystemExit(f"ARB parity failed: missing_en={missing_en} missing_ru={missing_ru}")
print(f"ARB parity: OK; keys={len(keys(en))}")
PY

step "acceptance script syntax"
bash -n tool/check_acceptance.sh

if [[ "$SOURCE_ONLY" -eq 1 ]]; then
  git diff --check
  printf '\nFlutter source-only acceptance: OK\n'
  exit 0
fi

command -v flutter >/dev/null 2>&1 || fail "Flutter SDK is unavailable; use --source-only only for source reconstruction checks"
command -v dart >/dev/null 2>&1 || fail "Dart SDK is unavailable"
[[ -f .dart_tool/package_config.json ]] || fail "resolved Flutter packages are missing; resolve them separately before zero-network acceptance"

GENERATED_FILES="
lib/generated/l10n/app_localizations.dart
lib/generated/l10n/app_localizations_en.dart
lib/generated/l10n/app_localizations_ru.dart
"

for path in $GENERATED_FILES; do
  git ls-files --error-unmatch -- "$path" >/dev/null 2>&1 || fail "generated localization path is not tracked: $path"
  git diff --quiet -- "$path" || fail "generated localization already has local changes before acceptance: $path"
  git diff --cached --quiet -- "$path" || fail "generated localization is staged before acceptance: $path"
done

restore_generated() {
  git restore -- $GENERATED_FILES >/dev/null 2>&1 || true
}
trap restore_generated EXIT

step "deterministic localization generation"
flutter gen-l10n
hash1="$(for path in $GENERATED_FILES; do printf '%s  %s\n' "$(git hash-object "$path")" "$path"; done)"
flutter gen-l10n
hash2="$(for path in $GENERATED_FILES; do printf '%s  %s\n' "$(git hash-object "$path")" "$path"; done)"
[[ "$hash1" == "$hash2" ]] || fail "flutter gen-l10n is not deterministic"

step "Stage-16 Dart formatting"
dart format --output=none --set-exit-if-changed \
  lib/src/orders/models/order_models.dart \
  lib/src/orders/presentation/create_order_screen.dart \
  lib/src/orders/presentation/order_detail_screen.dart \
  lib/src/orders/presentation/order_schedule_field.dart \
  test/order_models_test.dart \
  test/order_schedule_field_test.dart

step "Flutter analyze without pub/network resolution"
flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings

step "targeted Stage-16 Flutter tests"
flutter test --no-pub test/order_models_test.dart test/order_schedule_field_test.dart

step "full Flutter tests"
flutter test --no-pub

restore_generated
trap - EXIT

step "final source diff check"
python3 tool/check_order_contracts.py
git diff --check
printf '\nFlutter acceptance: OK\n'
