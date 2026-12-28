#!/usr/bin/env bash
set -euo pipefail
python3 tool/verify_source.py
if ! command -v flutter >/dev/null 2>&1; then
  echo 'Flutter SDK not found; source structure checked only.' >&2
  exit 0
fi
flutter pub get
(cd packages/xmpp_plugin/example && flutter pub get)
flutter gen-l10n
flutter analyze
flutter test
