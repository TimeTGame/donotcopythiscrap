#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PUB_CACHE_ROOT="${PUB_CACHE:-$HOME/.pub-cache}"
SOURCE="$PUB_CACHE_ROOT/hosted/pub.dev/xmpp_plugin-2.2.13"
TARGET="$ROOT/packages/xmpp_plugin"
TRANSFORMER="$ROOT/tool/vendor_xmpp_plugin.py"
NOTICE_DIR="$ROOT/tool/vendor/xmpp_plugin"
STAGE="$ROOT/packages/.xmpp_plugin.vendor.$$"
FIRST_ERROR="$ROOT/packages/.xmpp_plugin.vendor.$$.first-error"

cleanup() {
  rm -rf "$STAGE" "$FIRST_ERROR"
}
trap cleanup EXIT

if [[ -e "$TARGET" ]]; then
  echo "Target already exists: $TARGET" >&2
  echo "Refusing to overwrite the Git-tracked vendored fork." >&2
  exit 1
fi

fetch_source() {
  dart pub cache add xmpp_plugin --version 2.2.13
}

validate_source() {
  if [[ ! -f "$SOURCE/pubspec.yaml" ]]; then
    echo "xmpp_plugin 2.2.13 was not found in: $SOURCE" >&2
    return 1
  fi

  if ! grep -Eq '^version:[[:space:]]+2\.2\.13[[:space:]]*$' "$SOURCE/pubspec.yaml"; then
    echo "Unexpected xmpp_plugin source version in $SOURCE/pubspec.yaml" >&2
    return 1
  fi

  if [[ ! -f "$SOURCE/LICENSE" ]] || ! grep -q 'Apache License' "$SOURCE/LICENSE"; then
    echo "Expected Apache-2.0 upstream LICENSE is missing; refusing to vendor." >&2
    return 1
  fi
}

prepare_stage() {
  rm -rf "$STAGE"
  mkdir -p "$ROOT/packages" "$STAGE"
  cp -R "$SOURCE"/. "$STAGE"/

  # Cache/build state is not third-party source and must not be committed.
  rm -rf \
    "$STAGE/.dart_tool" \
    "$STAGE/.git" \
    "$STAGE/build" \
    "$STAGE/android/.gradle" \
    "$STAGE/example/.dart_tool" \
    "$STAGE/example/build" \
    "$STAGE/example/android/.gradle" \
    "$STAGE/example/ios/Pods" \
    "$STAGE/example/ios/.symlinks"
}

if [[ ! -f "$SOURCE/pubspec.yaml" ]]; then
  echo "xmpp_plugin 2.2.13 is not present in the local pub cache; fetching the exact pub.dev release..." >&2
  fetch_source
fi
validate_source

prepare_stage
if ! python3 "$TRANSFORMER" "$STAGE" 2>"$FIRST_ERROR"; then
  cat "$FIRST_ERROR" >&2
  echo >&2
  echo "The cached xmpp_plugin 2.2.13 source does not match the expected upstream tree." >&2
  echo "Refreshing only this exact package in the Dart pub cache and retrying once..." >&2

  rm -rf "$STAGE" "$SOURCE"
  fetch_source
  validate_source
  prepare_stage

  # Do not hide the second error: a mismatch after a clean refetch means the
  # transformer itself must be reviewed. TARGET is still not published.
  python3 "$TRANSFORMER" "$STAGE"
fi
rm -f "$FIRST_ERROR"

cp "$NOTICE_DIR/SHARIX_CHANGES.md" "$STAGE/SHARIX_CHANGES.md"
cp "$NOTICE_DIR/THIRD_PARTY_NOTICES.md" "$STAGE/THIRD_PARTY_NOTICES.md"

# Publish only a fully transformed tree. A failed transformation leaves no
# partial packages/xmpp_plugin behind.
mv "$STAGE" "$TARGET"
trap - EXIT
rm -f "$FIRST_ERROR"

if command -v git >/dev/null 2>&1 && git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if git -C "$ROOT" check-ignore -q packages/xmpp_plugin/pubspec.yaml; then
    echo "ERROR: packages/xmpp_plugin is ignored by Git." >&2
    exit 1
  fi
fi

cat <<MSG
Vendored ShariX xmpp_plugin fork into:
  $TARGET

The original Apache-2.0 LICENSE is preserved. This directory is now normal,
Git-tracked project source; do not regenerate it during ordinary builds.

Next:
  flutter pub get
  git status --short packages/xmpp_plugin pubspec.yaml pubspec.lock
MSG
