# ShariX changes to xmpp_plugin

This directory documents the vendored, modified copy of `xmpp_plugin` 2.2.13
stored in `packages/xmpp_plugin/` after running `tool/vendor_xmpp_plugin.sh` once.

Upstream project: https://github.com/vavadiyahiren/xmpp_plugin  
Upstream package: https://pub.dev/packages/xmpp_plugin/versions/2.2.13  
Upstream license: Apache License 2.0 (`LICENSE` in the vendored directory).

The upstream package does not ship a root `NOTICE` file. The original
`LICENSE` and source notices are retained. Upstream source files changed by
ShariX carry an explicit modification notice.

## ShariX fork version 2.2.13+sharix.2

Changes relative to upstream 2.2.13:

- distinguish account/direct-chat MAM from room-owned MUC MAM;
- address MUC MAM queries to the complete bare room JID;
- pass MAM time bounds as Unix milliseconds;
- preserve custom complete MUC JIDs such as `room@chat.ej.example.org`;
- avoid implicit legacy room history for normal joins; ShariX uses XEP-0313;
- fix Android legacy-history milliseconds/seconds conversion;
- expose XEP-0203 delayed timestamps independently of delivery receipts;
- preserve stanza ID/time/receipt extensions for Android group messages;
- propagate Android MAM completion and errors to Flutter;
- redact XMPP login credentials/passwords from plugin-native logging;
- separate the iOS XMPP identity domain from the TCP connection host;
- decode Flutter booleans robustly on iOS;
- accept a complete room JID in the iOS single-room join API;
- complete iOS logout MethodChannel calls;
- use a dedicated iOS MAM manager per request and complete the Flutter Future
  only when XMPPFramework reports MAM finished or failed;
- keep MAM messages on the normal XMPP stream path so history/live messages
  share one Flutter merge/deduplication pipeline.

TLS policy is intentionally unchanged in this fork revision.
