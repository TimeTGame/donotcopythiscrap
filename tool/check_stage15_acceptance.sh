#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"
SOURCE_ONLY=0
CLEAN_ARTIFACTS=0

usage() {
  cat <<'EOF'
Usage: tool/check_acceptance.sh [--source-only] [--cleanup-artifacts]

Final Flutter acceptance requires a Flutter SDK and runs flutter analyze plus
the full flutter test suite. --source-only performs only static/source checks.
--cleanup-artifacts explicitly removes stale .orig/.rej/.DS_Store apply artifacts
before checking; the default mode is read-only and fails if such files remain.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --source-only) SOURCE_ONLY=1 ;;
    --cleanup-artifacts) CLEAN_ARTIFACTS=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

step() { printf '\n== Flutter acceptance: %s ==\n' "$1"; }

find_artifacts() {
  find . \
    \( -path './.git' -o -path './.dart_tool' -o -path './build' -o -path './ios/Pods' \) -prune -o \
    -type f \( -name '*.orig' -o -name '*.rej' -o -name '.DS_Store' \) -print \
    | LC_ALL=C sort
}

if [[ "$CLEAN_ARTIFACTS" -eq 1 ]]; then
  step "explicit apply-artifact cleanup"
  stale_count=0
  while IFS= read -r path; do
    [[ -n "$path" ]] || continue
    rm -f -- "$path"
    stale_count=$((stale_count + 1))
  done < <(find_artifacts)
  if (( stale_count > 0 )); then
    printf 'Removed %d stale apply/source artifact(s).\n' "$stale_count"
  else
    printf 'No stale apply/source artifacts found.\n'
  fi
fi

step "forbidden source artifacts"
artifacts_found=0
while IFS= read -r path; do
  [[ -n "$path" ]] || continue
  if (( artifacts_found == 0 )); then
    printf 'Forbidden apply/source artifacts remain:\n' >&2
  fi
  printf ' - %s\n' "$path" >&2
  artifacts_found=1
done < <(find_artifacts)
if (( artifacts_found != 0 )); then
  exit 1
fi
printf 'Forbidden apply/source artifacts: none\n'

step "source/profile structure"
python3 tool/verify_source.py

step "language/content source contract"
python3 - <<'PY'
from __future__ import annotations
import json
from pathlib import Path

root = Path('.')
en = json.loads((root / 'lib/l10n/app_en.arb').read_text(encoding='utf-8'))
ru = json.loads((root / 'lib/l10n/app_ru.arb').read_text(encoding='utf-8'))
keys = lambda values: {key for key in values if not key.startswith('@')}
if keys(en) != keys(ru):
    missing_en = sorted(keys(ru) - keys(en))
    missing_ru = sorted(keys(en) - keys(ru))
    raise SystemExit(f'ARB parity failed: missing_en={missing_en} missing_ru={missing_ru}')

model = (root / 'lib/src/core/models/mobile_models.dart').read_text(encoding='utf-8')
for marker in ('uiLanguages', 'contentLanguages', 'contentPrimaryLanguage', 'contentTranslationAvailable', 'hasLanguageCapabilities'):
    if marker not in model:
        raise SystemExit(f'mobile manifest language contract missing {marker}')
locale = (root / 'lib/src/app/locale_preference_controller.dart').read_text(encoding='utf-8')
for marker in ('AppLocalePreference.service', 'serverAllowedLanguageCodes', 'compiledLocales'):
    if marker not in locale:
        raise SystemExit(f'locale preference contract missing {marker}')
print(f'Flutter language/content source contract: OK; arb_messages={len(keys(en))}')
PY

if [[ "$SOURCE_ONLY" -eq 1 ]]; then
  printf '\nFlutter source-only acceptance: OK\n'
  exit 0
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo 'Flutter SDK is required for full acceptance.' >&2
  exit 1
fi

step "dependency/localization generation"
flutter pub get
flutter gen-l10n

step "targeted language/content regressions"
flutter test \
  test/app_locale_preference_test.dart \
  test/mobile_manifest_language_test.dart \
  test/l10n_arb_syntax_test.dart

step "full analyzer"
flutter analyze

step "full Flutter test suite"
flutter test

step "repository whitespace"
if [[ -d .git ]]; then
  git diff --check
fi

printf '\nFlutter acceptance: OK\n'
