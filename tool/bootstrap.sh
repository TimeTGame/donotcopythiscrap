#!/usr/bin/env bash
set -euo pipefail

PROFILE="${1:-profiles/demo_unified.yaml}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

command -v flutter >/dev/null 2>&1 || {
  echo "Flutter SDK не найден в PATH" >&2
  exit 1
}

if [[ ! -d android || ! -d ios ]]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  flutter create \
    --platforms=android,ios \
    --project-name sharix_mobile \
    --org org.sharix \
    "$tmp/platform"
  cp -a "$tmp/platform/android" "$ROOT/"
  cp -a "$tmp/platform/ios" "$ROOT/"
  [[ -f "$tmp/platform/.metadata" ]] && cp "$tmp/platform/.metadata" "$ROOT/"
fi

flutter pub get
dart run tool/apply_profile.dart "$PROFILE"
flutter gen-l10n

echo "Профиль применён: $PROFILE"
echo "Дальше: flutter run"
