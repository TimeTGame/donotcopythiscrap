#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG="$ROOT/packages/xmpp_plugin"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

[[ -f "$PKG/pubspec.yaml" ]] || fail "packages/xmpp_plugin/pubspec.yaml is missing"
[[ -f "$PKG/LICENSE" ]] || fail "vendored Apache-2.0 LICENSE is missing"
[[ -f "$PKG/SHARIX_CHANGES.md" ]] || fail "SHARIX_CHANGES.md is missing"
[[ -f "$PKG/THIRD_PARTY_NOTICES.md" ]] || fail "THIRD_PARTY_NOTICES.md is missing"

grep -Eq '^version:[[:space:]]+2\.2\.13\+sharix\.2[[:space:]]*$' "$PKG/pubspec.yaml" \
  || fail "unexpected xmpp_plugin fork version"
grep -q 'Apache License' "$PKG/LICENSE" || fail "unexpected upstream LICENSE"
grep -q 'bool isGroupChat = false' "$PKG/lib/xmpp_plugin.dart" \
  || fail "fork Dart MAM API is missing"
grep -q 'credentials:<redacted>' \
  "$PKG/android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/Connection/FlutterXmppConnection.java" \
  || fail "Android credential-log redaction is missing"
if grep -Fq 'mPassword: " + mPassword' \
  "$PKG/android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/Connection/FlutterXmppConnection.java"; then
  fail "Android password is still present in a connection log"
fi
grep -q 'xmpp_DomainName = vDomain' "$PKG/ios/Classes/FlutterXmppPlugin.swift" \
  || fail "iOS XMPP domain/transport-host split is missing"
grep -q 'didFinishReceivingMessagesWith' \
  "$PKG/ios/Classes/XMPPController/XMPPController+MAM.swift" \
  || fail "iOS real MAM completion callback is missing"
grep -q '_xmpps-client._tcp' \
  "$PKG/ios/Classes/XMPPController/XMPPSRVResolver.swift" \
  || fail "iOS XEP-0368 SRV discovery is missing"
grep -q 'using Smack _xmpp-client SRV discovery' \
  "$PKG/android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/Connection/FlutterXmppConnection.java" \
  || fail "Android XMPP SRV discovery path is missing"

if command -v git >/dev/null 2>&1 && git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if git -C "$ROOT" check-ignore -q packages/xmpp_plugin/pubspec.yaml; then
    fail "packages/xmpp_plugin is ignored by Git"
  fi
fi

echo "OK: xmpp_plugin 2.2.13+sharix.2 is vendored, licensed, patched, and Git-trackable."
