#!/usr/bin/env python3
"""Create the ShariX xmpp_plugin fork from the exact upstream 2.2.13 package.

The source directory must be a fresh copy of the pub.dev xmpp_plugin 2.2.13
archive.  Transformations intentionally use exact, checked source fragments so
an unexpected upstream/package layout fails before the vendored tree is
published into packages/xmpp_plugin.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

UPSTREAM_VERSION = "2.2.13"
FORK_VERSION = "2.2.13+sharix.2"
NOTICE = "Modified by ShariX Open project, 2026."


def fail(message: str) -> "None":
    raise RuntimeError(message)


def read(root: Path, relative: str) -> str:
    path = root / relative
    if not path.is_file():
        fail(f"Required upstream file is missing: {relative}")
    return path.read_text(encoding="utf-8")


def write(root: Path, relative: str, text: str) -> None:
    path = root / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def replace_once(text: str, old: str, new: str, label: str) -> str:
    count = text.count(old)
    if count != 1:
        fail(f"{label}: expected exactly one source fragment, found {count}")
    return text.replace(old, new, 1)


def replace_regex_once(text: str, pattern: str, replacement: str, label: str, flags: int = 0) -> str:
    result, count = re.subn(pattern, replacement, text, count=1, flags=flags)
    if count != 1:
        fail(f"{label}: expected exactly one regex match, found {count}")
    return result



def swift_function_span(text: str, function_name: str, label: str) -> tuple[int, int]:
    pattern = re.compile(
        rf"(?m)^[ \t]*(?:(?:public|private|internal|fileprivate|open)\s+)?func\s+{re.escape(function_name)}\s*\("
    )
    matches = list(pattern.finditer(text))
    if len(matches) != 1:
        fail(f"{label}: expected exactly one Swift function {function_name}, found {len(matches)}")

    start = matches[0].start()
    open_brace = text.find("{", matches[0].end())
    if open_brace < 0:
        fail(f"{label}: opening brace for {function_name} was not found")

    i = open_brace + 1
    depth = 1
    state = "normal"
    block_comment_depth = 0
    while i < len(text):
        if state == "normal":
            if text.startswith("//", i):
                state = "line_comment"
                i += 2
                continue
            if text.startswith("/*", i):
                state = "block_comment"
                block_comment_depth = 1
                i += 2
                continue
            if text.startswith('"""', i):
                state = "triple_string"
                i += 3
                continue
            ch = text[i]
            if ch == '"':
                state = "string"
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    return start, i + 1
            i += 1
            continue

        if state == "line_comment":
            if text[i] == "\n":
                state = "normal"
            i += 1
            continue

        if state == "block_comment":
            if text.startswith("/*", i):
                block_comment_depth += 1
                i += 2
                continue
            if text.startswith("*/", i):
                block_comment_depth -= 1
                i += 2
                if block_comment_depth == 0:
                    state = "normal"
                continue
            i += 1
            continue

        if state == "triple_string":
            if text.startswith('"""', i):
                state = "normal"
                i += 3
            else:
                i += 1
            continue

        if state == "string":
            if text[i] == "\\":
                i += 2
                continue
            if text[i] == '"':
                state = "normal"
            i += 1
            continue

    fail(f"{label}: closing brace for {function_name} was not found")


def replace_swift_function(text: str, function_name: str, replacement: str, label: str) -> str:
    start, end = swift_function_span(text, function_name, label)
    return text[:start] + replacement + text[end:]


def edit_swift_function(text: str, function_name: str, label: str, editor) -> str:
    start, end = swift_function_span(text, function_name, label)
    original = text[start:end]
    edited = editor(original)
    if edited == original:
        fail(f"{label}: function {function_name} was not changed")
    return text[:start] + edited + text[end:]

def add_notice(text: str, language: str, details: str) -> str:
    if NOTICE in text:
        return text
    if language == "java":
        prefix = f"// {NOTICE}\n// {details}\n"
    elif language == "swift":
        prefix = f"// {NOTICE}\n// {details}\n"
    elif language == "dart":
        prefix = f"// {NOTICE}\n// {details}\n"
    else:
        fail(f"Unsupported notice language: {language}")
    return prefix + text


def transform_pubspec(root: Path) -> None:
    text = read(root, "pubspec.yaml")
    text = replace_regex_once(
        text,
        r"(?m)^version:\s*2\.2\.13\s*$",
        f"version: {FORK_VERSION}",
        "pubspec version",
    )
    write(root, "pubspec.yaml", text)


def transform_dart(root: Path) -> None:
    rel = "lib/xmpp_plugin.dart"
    text = read(root, rel)
    old = '''  Future<void> requestMamMessages(String userJid, String requestSince, String requestBefore, String limit) async {\n    print(" Plugin : User Jid : $userJid , Request since : $requestSince , Request Before : $requestBefore, Limit : $limit ");\n    final params = {"userJid": userJid, "requestBefore": requestBefore, "requestSince": requestSince, "limit": limit};\n    await _channel.invokeMethod('request_mam', params);\n  }'''
    new = '''  Future<void> requestMamMessages(\n    String userJid,\n    String requestSince,\n    String requestBefore,\n    String limit, {\n    bool isGroupChat = false,\n  }) async {\n    final params = {\n      "userJid": userJid,\n      "requestBefore": requestBefore,\n      "requestSince": requestSince,\n      "limit": limit,\n      "isGroupChat": isGroupChat,\n    };\n    await _channel.invokeMethod('request_mam', params);\n  }'''
    text = replace_once(text, old, new, "Dart MAM API")
    text = add_notice(text, "dart", "Changes: room-owned MAM selection and request completion semantics.")
    write(root, rel, text)


def transform_android_utils(root: Path) -> None:
    rel = "android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/Utils/Utils.java"
    text = read(root, rel)
    old = '''    public static String getRoomIdWithDomainName(String groupName, String host) {\n        String roomId = groupName;\n        if (!groupName.contains(Constants.CONFERENCE)) {\n            roomId = groupName + Constants.SYMBOL_COMPARE_JID + Constants.CONFERENCE + Constants.DOT + host;\n        }\n        return roomId;\n    }'''
    new = '''    public static String getRoomIdWithDomainName(String groupName, String host) {\n        if (groupName != null && groupName.contains(Constants.SYMBOL_COMPARE_JID)) {\n            return groupName;\n        }\n        String roomId = groupName;\n        if (!groupName.contains(Constants.CONFERENCE)) {\n            roomId = groupName + Constants.SYMBOL_COMPARE_JID + Constants.CONFERENCE + Constants.DOT + host;\n        }\n        return roomId;\n    }'''
    text = replace_once(text, old, new, "Android full MUC JID")
    delay_anchor = "        String delayTime = Constants.ZERO;"
    next_block = "\n        if (!from.equals(FlutterXmppConnection.mUsername)) {"
    if text.count(delay_anchor) != 1:
        fail(f"Android XEP-0203 delay anchor: expected exactly one delayTime declaration, found {text.count(delay_anchor)}")
    delay_start = text.index(delay_anchor) + len(delay_anchor)
    delay_end = text.find(next_block, delay_start)
    if delay_end < 0:
        fail("Android XEP-0203 delay: message broadcast continuation was not found")
    legacy_delay = text[delay_start:delay_end]
    if "DelayInformation" not in legacy_delay or "URN_XMPP_DELAY" not in legacy_delay:
        fail("Android XEP-0203 delay: expected DelayInformation/URN_XMPP_DELAY logic after delayTime declaration")
    replacement_delay = '''\n        DelayInformation delayTimeElement = DelayInformation.from(message);\n        if (delayTimeElement != null && delayTimeElement.getStamp() != null) {\n            delayTime = delayTimeElement.getStamp().toString();\n        }'''
    text = text[:delay_start] + replacement_delay + text[delay_end:]
    text = add_notice(text, "java", "Changes: preserve complete MUC JIDs and parse delayed timestamps independently of receipts.")
    write(root, rel, text)


def transform_android_connection(root: Path) -> None:
    rel = "android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/Connection/FlutterXmppConnection.java"
    text = read(root, rel)

    old = '''    public static XMPPTCPConnection getConnection() {\n        return mConnection == null ? new XMPPTCPConnection(null) : mConnection;\n    }'''
    new = '''    public static XMPPTCPConnection getConnection() {\n        return mConnection == null ? new XMPPTCPConnection(null) : mConnection;\n    }\n\n    public static String getServiceName() {\n        return mServiceName;\n    }'''
    text = replace_once(text, old, new, "Android XMPP domain accessor")

    def replace_join_history(method_start: str, method_end: str, label: str) -> None:
        nonlocal text
        if text.count(method_start) != 1:
            fail(f"{label}: expected exactly one method start, found {text.count(method_start)}")
        start = text.index(method_start)
        end = text.find(method_end, start + len(method_start))
        if end < 0:
            fail(f"{label}: next method boundary was not found")
        method_text = text[start:end]

        resource_anchor = "Resourcepart resourcepart = Resourcepart.from(mUsername);"
        join_anchor = "if (!multiUserChat.isJoined()) {"
        if method_text.count(resource_anchor) != 1:
            fail(
                f"{label}: expected one Resourcepart anchor, "
                f"found {method_text.count(resource_anchor)}"
            )
        if method_text.count(join_anchor) != 1:
            fail(
                f"{label}: expected one join anchor, "
                f"found {method_text.count(join_anchor)}"
            )

        resource_pos = method_text.index(resource_anchor) + len(resource_anchor)
        join_pos = method_text.index(join_anchor, resource_pos)
        legacy_history = method_text[resource_pos:join_pos]
        required_markers = (
            "lastMsgTime",
            "MucEnterConfiguration",
            "getEnterConfigurationBuilder(resourcepart)",
            "requestHistorySince",
        )
        missing = [marker for marker in required_markers if marker not in legacy_history]
        if missing:
            fail(
                f"{label}: history block between Resourcepart and join is missing "
                f"markers {missing!r}"
            )
        if legacy_history.count("requestHistorySince") != 1:
            fail(
                f"{label}: expected exactly one requestHistorySince in history block, "
                f"found {legacy_history.count('requestHistorySince')}"
            )

        resource_line_start = method_text.rfind("\n", 0, resource_pos) + 1
        resource_indent = method_text[resource_line_start:resource_pos - len(resource_anchor)]
        indent = resource_indent
        child = indent + "    "
        replacement = (
            "\n\n"
            f"{indent}long lastMessageTime = Long.parseLong(lastMsgTime);\n"
            f"{indent}MucEnterConfiguration.Builder enterBuilder = "
            f"multiUserChat.getEnterConfigurationBuilder(resourcepart);\n"
            f"{indent}if (lastMessageTime > 0) {{\n"
            f"{child}long diffMillis = Math.max(0L, new Date().getTime() - lastMessageTime);\n"
            f"{child}long diffSeconds = Math.min(Integer.MAX_VALUE, diffMillis / 1000L);\n"
            f"{child}enterBuilder.requestHistorySince((int) diffSeconds);\n"
            f"{indent}}} else {{\n"
            f"{child}// ShariX loads room history explicitly through XEP-0313 MAM.\n"
            f"{child}enterBuilder.requestNoHistory();\n"
            f"{indent}}}\n"
            f"{indent}MucEnterConfiguration mucEnterConfiguration = enterBuilder.build();\n{indent}"
        )
        method_text = method_text[:resource_pos] + replacement + method_text[join_pos:]
        text = text[:start] + method_text + text[end:]

    replace_join_history(
        "    public static String joinAllGroups(ArrayList<String> allGroupsIds) {",
        "    public static boolean joinGroupWithResponse(String groupId) {",
        "Android join-all history",
    )
    replace_join_history(
        "    public static boolean joinGroupWithResponse(String groupId) {",
        "    public static void updateChatState(String jid, String status) {",
        "Android single join history",
    )

    text = replace_once(
        text,
        '        Utils.printLog(" connect 1 mServiceName: " + mServiceName + " mHost: " + mHost + " mPort: " + Constants.PORT + " mUsername: " + mUsername + " mPassword: " + mPassword + " mResource:" + mResource);',
        '        Utils.printLog(" connect 1 mServiceName: " + mServiceName + " mHost: " + mHost + " mPort: " + Constants.PORT + " mUsername: " + mUsername + " mResource:" + mResource + " credentials:<redacted>");',
        "Android password log",
    )
    text = replace_once(
        text,
        '                muc.sendMessage(body);',
        '                // Preserve stanza id/time/receipt extensions for MAM reconciliation.\n                muc.sendMessage(xmppMessage);',
        "Android group message stanza",
    )
    text = add_notice(text, "java", "Changes: safe logs, explicit MAM-only joins, complete MUC JIDs, stable group-message stanzas.")
    write(root, rel, text)


def transform_android_mam(root: Path) -> None:
    rel = "android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/managers/MAMManager.java"
    source = read(root, rel)
    for marker in (
        "public static void requestMAM(String userJid, String requestBefore, String requestSince, String limit)",
        "MamManager.getInstanceFor(connection)",
        "queryArgs.limitResultsToJid(jid)",
    ):
        if marker not in source:
            fail(f"Android MAM source mismatch: missing {marker!r}")
    target = '''// Modified by ShariX Open project, 2026.\n// Changes: room-owned MUC MAM, complete JIDs, and synchronous completion/error propagation.\npackage org.xrstudio.xmpp.flutter_xmpp.managers;\n\nimport org.jivesoftware.smack.packet.Message;\nimport org.jivesoftware.smack.tcp.XMPPTCPConnection;\nimport org.jivesoftware.smackx.mam.MamManager;\nimport org.jxmpp.jid.Jid;\nimport org.jxmpp.jid.impl.JidCreate;\nimport org.xrstudio.xmpp.flutter_xmpp.Connection.FlutterXmppConnection;\nimport org.xrstudio.xmpp.flutter_xmpp.Utils.Utils;\n\nimport java.util.Date;\nimport java.util.List;\n\npublic class MAMManager {\n\n    public static void requestMAM(\n            String userJid,\n            String requestBefore,\n            String requestSince,\n            String limit,\n            boolean isGroupChat\n    ) throws Exception {\n        XMPPTCPConnection connection = FlutterXmppConnection.getConnection();\n        if (!connection.isAuthenticated()) {\n            throw new IllegalStateException("XMPP connection is not authenticated");\n        }\n\n        Jid jid = null;\n        if (userJid != null && !userJid.isEmpty()) {\n            String effectiveJid = userJid;\n            if (!effectiveJid.contains("@")) {\n                effectiveJid = effectiveJid + "@" + FlutterXmppConnection.getServiceName();\n            }\n            jid = JidCreate.from(effectiveJid);\n        }\n\n        MamManager mamManager = isGroupChat && jid != null\n                ? MamManager.getInstanceFor(connection, jid)\n                : MamManager.getInstanceFor(connection);\n        MamManager.MamQueryArgs.Builder queryArgs = MamManager.MamQueryArgs.builder();\n\n        if (requestBefore != null && !requestBefore.isEmpty()) {\n            long requestBeforets = Long.parseLong(requestBefore);\n            if (requestBeforets > 0) {\n                queryArgs.limitResultsBefore(new Date(requestBeforets));\n            }\n        }\n        if (requestSince != null && !requestSince.isEmpty()) {\n            long requestAfterts = Long.parseLong(requestSince);\n            if (requestAfterts > 0) {\n                queryArgs.limitResultsSince(new Date(requestAfterts));\n            }\n        }\n        if (limit != null && !limit.isEmpty()) {\n            int limitMessage = Integer.parseInt(limit);\n            queryArgs.setResultPageSizeTo(limitMessage > 0 ? limitMessage : Integer.MAX_VALUE);\n        }\n        if (!isGroupChat && jid != null) {\n            queryArgs.limitResultsToJid(jid);\n        }\n\n        Utils.printLog("MAM request group=" + isGroupChat + " jid=" + userJid);\n        MamManager.MamQuery query = mamManager.queryArchive(queryArgs.build());\n        List<Message> messageList = query.getMessages();\n        for (Message message : messageList) {\n            Utils.broadcastMessageToFlutter(FlutterXmppConnection.getApplicationContext(), message);\n        }\n    }\n}\n'''
    write(root, rel, target)


def transform_android_plugin(root: Path) -> None:
    rel = "android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/FlutterXmppPlugin.java"
    text = read(root, rel)
    old = '        Utils.addLogInStorage("Action: methodReceiveFromFlutter, NativeMethod: " + call.method.toString() + " Content: " + call.arguments + "");'
    new = '''        if (Constants.LOGIN.equals(call.method)) {\n            Utils.addLogInStorage("Action: methodReceiveFromFlutter, NativeMethod: login Content: <credentials redacted>");\n        } else {\n            Utils.addLogInStorage("Action: methodReceiveFromFlutter, NativeMethod: " + call.method.toString());\n        }'''
    text = replace_once(text, old, new, "Android MethodChannel credential log")
    mam_case_token = "case Constants.GET_MAM:"
    mam_next_case_token = "case Constants.CHANGE_TYPING_STATUS:"
    if text.count(mam_case_token) != 1 or text.count(mam_next_case_token) != 1:
        fail(
            "Android MAM MethodChannel: expected unique GET_MAM and "
            "CHANGE_TYPING_STATUS case boundaries"
        )
    mam_case_pos = text.index(mam_case_token)
    mam_case_start = text.rfind("\n", 0, mam_case_pos) + 1
    mam_next_pos = text.index(mam_next_case_token, mam_case_pos)
    mam_case_end = text.rfind("\n", 0, mam_next_pos) + 1
    mam_source = text[mam_case_start:mam_case_end]
    for marker in (
        "call.argument(Constants.userJid)",
        "call.argument(Constants.requestBefore)",
        "call.argument(Constants.requestSince)",
        "call.argument(Constants.limit)",
        "MAMManager.requestMAM(",
        "result.success(",
        "break;",
    ):
        if marker not in mam_source:
            fail(f"Android MAM MethodChannel source mismatch: missing {marker!r}")
    new = '''            case Constants.GET_MAM:\n                String userJid = call.argument(Constants.userJid);\n                String requestBefore = call.argument(Constants.requestBefore);\n                String requestSince = call.argument(Constants.requestSince);\n                String limit = call.argument(Constants.limit);\n                Boolean isGroupChatValue = call.argument("isGroupChat");\n                boolean isGroupChat = isGroupChatValue != null && isGroupChatValue;\n                try {\n                    MAMManager.requestMAM(userJid, requestBefore, requestSince, limit, isGroupChat);\n                    result.success(Constants.SUCCESS);\n                } catch (Exception error) {\n                    result.error("MAM_FAILED", error.getLocalizedMessage(), null);\n                }\n                break;\n'''
    text = text[:mam_case_start] + new + text[mam_case_end:]
    text = add_notice(text, "java", "Changes: redact login arguments and return real MAM completion/errors.")
    write(root, rel, text)


def transform_ios_constants(root: Path) -> None:
    rel = "ios/Classes/AppConstants.swift"
    text = read(root, rel)
    host_global = 'public var xmpp_HostName: String = ""'
    domain_global = 'public var xmpp_DomainName: String = ""'
    if text.count(host_global) != 1:
        fail(
            "iOS domain global: expected exactly one "
            "xmpp_HostName declaration"
        )
    if domain_global in text:
        fail("iOS domain global: xmpp_DomainName already exists in source")
    replacement = '''public var xmpp_HostName: String = ""

/// XMPP service/domain used to build JIDs. This is intentionally separate
/// from xmpp_HostName, which is only the TCP connection endpoint.
public var xmpp_DomainName: String = ""'''
    text = text.replace(host_global, replacement, 1)
    text = add_notice(text, "swift", "Changes: separate XMPP identity domain from TCP connection host.")
    write(root, rel, text)


def transform_ios_controller(root: Path) -> None:
    rel = "ios/Classes/XMPPController/XMPPController.swift"
    text = read(root, rel)
    old = '''    internal var hostName: String = ""\n    internal var hostPort: Int16 = 0\n    internal var userId: String = ""'''
    new = '''    internal var hostName: String = ""\n    internal var domainName: String = ""\n    internal var hostPort: Int16 = 0\n    internal var userId: String = ""'''
    text = replace_once(text, old, new, "iOS controller domain property")
    old = '''    internal var arrGroups : [groupInfo] = []\n\n    //MARK:-'''
    new = '''    internal var arrGroups : [groupInfo] = []\n    internal var mamRequestManagers: [ObjectIdentifier: XMPPMessageArchiveManagement] = [:]\n    internal var mamRequestCompletions: [ObjectIdentifier: (String?) -> Void] = [:]\n\n    //MARK:-'''
    text = replace_once(text, old, new, "iOS MAM request state")
    old = '''    init(hostName: String, hostPort : Int16, userId: String, password: String, resource: String) throws {\n        super.init()\n\n        let stUserJid = "\\(userId)@\\(hostName)"'''
    new = '''    init(hostName: String, domainName: String, hostPort : Int16, userId: String, password: String, resource: String) throws {\n        super.init()\n\n        let stUserJid = "\\(userId)@\\(domainName)"'''
    text = replace_once(text, old, new, "iOS controller initializer")
    old = '''        self.hostName = hostName\n        self.hostPort = hostPort'''
    new = '''        self.hostName = hostName\n        self.domainName = domainName\n        self.hostPort = hostPort'''
    text = replace_once(text, old, new, "iOS controller domain assignment")
    old = '''        //Archive Messge\n        self.xmppMAM = XMPPMessageArchiveManagement.init()\n        self.xmppMAM?.activate(self.xmppStream)\n        self.xmppMAM?.addDelegate(self, delegateQueue: DispatchQueue.main)\n        self.xmppMAM?.retrieveFormFields()'''
    new = '''        // Archive queries are created per request by requestMAMMessage().\n        // A dedicated manager per query gives us deterministic completion and\n        // avoids cross-talk between multiple room-history requests.'''
    text = replace_once(text, old, new, "iOS global MAM manager")
    old = '''    func disconnect(withStrem: XMPPStream) {\n        self.changeStatus(.Offline, withXMPPStrem: withStrem)'''
    new = '''    func disconnect(withStrem: XMPPStream) {\n        self.cancelPendingMAMRequests(reason: "XMPP disconnected")\n        self.changeStatus(.Offline, withXMPPStrem: withStrem)'''
    text = replace_once(text, old, new, "iOS cancel MAM on disconnect")
    old = '''    func getJIDNameForUser(_ jid : String, withStrem: XMPPStream) -> String {\n        var vHost : String = ""\n        if let value = withStrem.hostName { vHost = value.trim() }\n        if jid.contains(vHost) { return jid }\n        return [jid, "@", vHost].joined(separator: "")\n    }'''
    new = '''    func getJIDNameForUser(_ jid : String, withStrem: XMPPStream) -> String {\n        if jid.contains("@") { return jid }\n        return [jid, "@", self.domainName].joined(separator: "")\n    }'''
    text = replace_once(text, old, new, "iOS JID domain construction")
    text = add_notice(text, "swift", "Changes: separate XMPP domain/transport host and track request-scoped MAM operations.")
    write(root, rel, text)


def transform_ios_room(root: Path) -> None:
    rel = "ios/Classes/XMPPController/XMPPController+Room.swift"
    text = read(root, rel)

    room_jid = '''    func getXMPPRoomJidName(withRoomName roomName : String, withStrem : XMPPStream) -> String {
        if roomName.contains("@") { return roomName }

        let valueConference : String = xmppConstants.Conference.trim()
        return [roomName, "@", valueConference, ".", self.domainName].joined(separator: "")
    }'''
    text = replace_swift_function(text, "getXMPPRoomJidName", room_jid, "iOS full MUC JID")

    history_pattern = re.compile(
        r'''(?ms)^(?P<indent>[ \t]*)let\s+history\s*=\s*XMLElement\.init\(name:\s*"history"\).*?^(?P=indent)return\s+history\s*$'''
    )
    history_matches = list(history_pattern.finditer(text))
    if len(history_matches) != 1:
        fail(
            "iOS no legacy MUC history: expected exactly one history construction block, "
            f"found {len(history_matches)}"
        )
    indent = history_matches[0].group("indent")
    history = (
        f'{indent}let history = XMLElement.init(name: "history")\n'
        f'{indent}if time <= 0 {{\n'
        f'{indent}    // ShariX loads history explicitly through XEP-0313 MAM.\n'
        f'{indent}    history.addAttribute(withName: "maxstanzas", stringValue: "0")\n'
        f'{indent}    return history\n'
        f'{indent}}}\n'
        f'{indent}/// Time send in Second | Source:\n'
        f'{indent}let currentTime : Int64 = Int64(NSDate().timeIntervalSince1970 * 1000)\n'
        f'{indent}let vTimeSecond : Int64 = max(0, (currentTime - time) / 1000)\n\n'
        f'{indent}/// Send timestamp value to get message after send timestamp\n'
        f'{indent}history.addAttribute(withName: "seconds", stringValue: vTimeSecond.description)\n\n'
        f'{indent}return history'
    )
    text = history_pattern.sub(lambda _: history, text, count=1)
    text = add_notice(text, "swift", "Changes: preserve complete MUC JIDs and use explicit MAM instead of implicit join history.")
    write(root, rel, text)


def transform_ios_mam(root: Path) -> None:
    rel = "ios/Classes/XMPPController/XMPPController+MAM.swift"
    source = read(root, rel)
    mam_source_checks = {
        "getMAMMessage": r"func\s+getMAMMessage\s*\(\s*withDMChatJid\s+jid\s*:\s*String\s*,",
        "didReceiveMAMMessage": r"didReceiveMAMMessage",
        "didFinishReceivingMessagesWith": r"didFinishReceivingMessagesWith\s+resultSet",
    }
    for label, pattern in mam_source_checks.items():
        if re.search(pattern, source) is None:
            fail(f"iOS MAM source mismatch: missing semantic marker {label!r}")
    target = '''//\n//  XMPPController+MAM.swift\n//  xmpp_plugin\n//\n//  Created by xRStudio on 20/01/22.\n//\n// Modified by ShariX Open project, 2026.\n// Changes: room-owned MUC MAM and request-scoped completion/error handling.\n\nimport Foundation\nimport XMPPFramework\n\n//MARK: - MAM\nextension XMPPController {\n    func requestMAMMessage(withJid jid: String,\n                           tsBefore: Int64,\n                           tsSince: Int64,\n                           limit: Int,\n                           isGroupChat: Bool,\n                           withStrem: XMPPStream,\n                           completion: @escaping (String?) -> Void) {\n        let vType: String? = nil\n        var fields: [XMLElement] = []\n        var defaultLimit = 50\n\n        if tsBefore > 0 {\n            let date = Date(timeIntervalSince1970: Double(tsBefore) / 1000.0)\n            fields.append(XMPPMessageArchiveManagement.field(\n                withVar: "end", type: vType, andValue: date.xmppDateTimeString\n            ))\n        }\n        if tsSince > 0 {\n            let date = Date(timeIntervalSince1970: Double(tsSince) / 1000.0)\n            fields.append(XMPPMessageArchiveManagement.field(\n                withVar: "start", type: vType, andValue: date.xmppDateTimeString\n            ))\n        }\n        if limit > 0 { defaultLimit = limit }\n\n        let trimmedJid = jid.trim()\n        var archiveJid: XMPPJID? = nil\n        if !trimmedJid.isEmpty {\n            if isGroupChat {\n                archiveJid = XMPPJID(string: trimmedJid)\n                if archiveJid == nil {\n                    completion("Invalid MUC JID: \\(trimmedJid)")\n                    return\n                }\n            } else {\n                let directJid = trimmedJid.contains("@")\n                    ? trimmedJid\n                    : getJIDNameForUser(trimmedJid, withStrem: withStrem)\n                fields.append(XMPPMessageArchiveManagement.field(\n                    withVar: "with", type: nil, andValue: directJid\n                ))\n            }\n        }\n\n        let manager = XMPPMessageArchiveManagement.init()\n        manager.activate(withStrem)\n        manager.addDelegate(self, delegateQueue: DispatchQueue.main)\n        let key = ObjectIdentifier(manager)\n        mamRequestManagers[key] = manager\n        mamRequestCompletions[key] = completion\n\n        let resultSet = XMPPResultSet(max: defaultLimit)\n        printLog("\\(#function) | request MAM group=\\(isGroupChat) jid=\\(trimmedJid) limit=\\(defaultLimit)")\n        manager.retrieveMessageArchive(at: archiveJid, withFields: fields, with: resultSet)\n    }\n\n    func cancelPendingMAMRequests(reason: String) {\n        let completions = mamRequestCompletions\n        let managers = mamRequestManagers\n        mamRequestCompletions.removeAll()\n        mamRequestManagers.removeAll()\n        for (_, manager) in managers { manager.deactivate() }\n        for (_, completion) in completions { completion(reason) }\n    }\n\n    private func finishMAMRequest(_ manager: XMPPMessageArchiveManagement, error: String?) {\n        let key = ObjectIdentifier(manager)\n        let completion = mamRequestCompletions.removeValue(forKey: key)\n        mamRequestManagers.removeValue(forKey: key)\n        manager.deactivate()\n        completion?(error)\n    }\n\n    func manageMAMMessage(message: XMPPMessage) {\n        let vMessType: String = (message.type ?? xmppChatType.NORMAL).trim()\n        switch vMessType {\n        case xmppChatType.CHAT, xmppChatType.GROUPCHAT:\n            self.handel_ChatMessage(message, withType: vMessType, withStrem: self.xmppStream)\n        default:\n            break\n        }\n    }\n\n    func xmppStream(_ sender: XMPPStream, didSend iq: XMPPIQ) {\n        printLog("\\(#function) | XMPPStream: \\(sender) | iq: \\(iq)")\n    }\n\n    func xmppMessageArchiveManagement(_ xmppMessageArchiveManagement: XMPPMessageArchiveManagement, didReceiveFormFields iq: XMPPIQ) {\n        printLog("\\(#function) | xmppMAM | iq: \\(String(describing: iq))")\n    }\n\n    func xmppMessageArchiveManagement(_ xmppMessageArchiveManagement: XMPPMessageArchiveManagement, didFailToReceiveFormFields iq: XMPPIQ) {\n        printLog("\\(#function) | xmppMAM form error: \\(String(describing: iq))")\n    }\n\n    func xmppMessageArchiveManagement(_ xmppMessageArchiveManagement: XMPPMessageArchiveManagement, didFailToReceiveMessages error: XMPPIQ?) {\n        let description = error?.description ?? "MAM request failed"\n        printLog("\\(#function) | xmppMAM | error: \\(description)")\n        finishMAMRequest(xmppMessageArchiveManagement, error: description)\n    }\n\n    func xmppMessageArchiveManagement(_ xmppMessageArchiveManagement: XMPPMessageArchiveManagement, didReceiveMAMMessage message: XMPPMessage) {\n        // The XMPPStream delegate receives the same MAM result stanza and is the\n        // single place that forwards messages to Flutter. Avoid emitting it twice.\n        printLog("\\(#function) | xmppMAM result received")\n    }\n\n    func xmppMessageArchiveManagement(_ xmppMessageArchiveManagement: XMPPMessageArchiveManagement, didFinishReceivingMessagesWith resultSet: XMPPResultSet) {\n        printLog("\\(#function) | xmppMAM complete | resultSet: \\(String(describing: resultSet))")\n        finishMAMRequest(xmppMessageArchiveManagement, error: nil)\n    }\n}\n'''
    write(root, rel, target)


def transform_ios_plugin(root: Path) -> None:
    rel = "ios/Classes/FlutterXmppPlugin.swift"
    text = read(root, rel)

    def edit_handle(function: str) -> str:
        open_brace = function.find("{")
        method_match = re.search(
            r'''(?m)^[ \t]*let\s+vMethod\s*:\s*String\s*=\s*call\.method\.trim\(\)\s*$''',
            function,
        )
        if open_brace < 0 or method_match is None:
            fail("iOS top-level credential logging: handle() prologue was not found")
        indent = re.match(r"[ \t]*", method_match.group(0)).group(0)
        prologue = (
            "\n"
            f"{indent}let vMethod : String = call.method.trim()\n"
            f"{indent}if vMethod == pluginMethod.login {{\n"
            f'{indent}    printLog("receiveFromFlutter | login | credentials:<redacted>")\n'
            f"{indent}}} else {{\n"
            f"{indent}    addLogger(.receiveFromFlutter, call)\n"
            f"{indent}}}"
        )
        return function[:open_brace + 1] + prologue + function[method_match.end():]

    text = edit_swift_function(text, "handle", "iOS top-level credential logging", edit_handle)

    helpers = '''    private func flutterBool(_ value: Any?, defaultValue: Bool) -> Bool {
        if let boolValue = value as? Bool { return boolValue }
        if let numberValue = value as? NSNumber { return numberValue.boolValue }
        if let intValue = value as? Int { return intValue != 0 }
        if let stringValue = value as? String {
            switch stringValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "1", "true", "yes": return true
            case "0", "false", "no": return false
            default: break
            }
        }
        return defaultValue
    }

    private func flutterInt64(_ value: Any?) -> Int64? {
        if let numberValue = value as? NSNumber { return numberValue.int64Value }
        if let intValue = value as? Int { return Int64(intValue) }
        if let int64Value = value as? Int64 { return int64Value }
        if let stringValue = value as? String { return Int64(stringValue) }
        return nil
    }

'''
    login_start, _ = swift_function_span(text, "performLoginActivity", "iOS Flutter value helpers")
    if "private func flutterBool" in text or "private func flutterInt64" in text:
        fail("iOS Flutter value helpers: helpers already exist in fresh source")
    text = text[:login_start] + helpers + text[login_start:]

    def edit_login(function: str) -> str:
        user_jid_match = re.search(
            r'''(?m)^(?P<indent>[ \t]*)let\s+vUserJid\s*=.*components\(separatedBy:\s*"@"\).*trim\(\)\s*$''',
            function,
        )
        if user_jid_match is None:
            fail("iOS parse identity domain: vUserJid declaration was not found")
        indent = user_jid_match.group("indent")
        domain_lines = (
            f'\n{indent}let jidDomainPart = vUserId.components(separatedBy: "@").dropFirst().first ?? ""'
            f'\n{indent}let jidDomain = (jidDomainPart.components(separatedBy: "/").first ?? "").trim()'
            f'\n{indent}let configuredDomain = (vData["domain"] as? String ?? "").trim()'
            f'\n{indent}let vDomain = configuredDomain.isEmpty ? jidDomain : configuredDomain'
        )
        function = function[:user_jid_match.end()] + domain_lines + function[user_jid_match.end():]

        function, count = re.subn(
            r'''\[\s*vHost\.count\s*,\s*vUserJid\.count\s*,\s*vPassword\.count\s*\]''',
            "[vHost.count, vDomain.count, vUserJid.count, vPassword.count]",
            function,
            count=1,
        )
        if count != 1:
            fail("iOS login required fields: expected host/user/password validation")

        logger_pattern = re.compile(
            r'''(?ms)(if\s+self\.setupXMPPLoggerSetting\(withLogFileUrl:\s*vLogPath\)\s*\{)(.*?)(^[ \t]*\})'''
        )
        logger_matches = list(logger_pattern.finditer(function))
        if len(logger_matches) != 1:
            fail(f"iOS native file credential logging: expected one logger block, found {len(logger_matches)}")
        block = logger_matches[0].group(2)
        if "addLogger(.receiveFromFlutter, call)" not in block:
            fail("iOS native file credential logging: receiveFromFlutter logger call missing")
        block = block.replace(
            "addLogger(.receiveFromFlutter, call)",
            'printLog("receiveFromFlutter | login | credentials:<redacted>")',
            1,
        )
        function = function[:logger_matches[0].start(2)] + block + function[logger_matches[0].end(2):]

        bool_start = re.search(r'''(?m)^[ \t]*var\s+vRequiSSLConn\s*:\s*Bool\s*=.*$''', function)
        host_store = re.search(r'''(?m)^(?P<indent>[ \t]*)xmpp_HostName\s*=\s*vHost\s*$''', function)
        if bool_start is None or host_store is None or bool_start.start() >= host_store.start():
            fail("iOS boolean parsing: boolean settings block boundaries were not found")
        bool_indent = re.match(r"[ \t]*", bool_start.group(0)).group(0)
        bool_replacement = (
            f'{bool_indent}let vRequiSSLConn = flutterBool(vData["requireSSLConnection"], defaultValue: false)\n'
            f'{bool_indent}let vAutoDelivReceipt = flutterBool(vData["autoDeliveryReceipt"], defaultValue: false)\n'
            f'{bool_indent}let vAutoReconnection = flutterBool(vData["automaticReconnection"], defaultValue: true)\n'
            f'{bool_indent}let vUseStream = flutterBool(vData["useStreamManagement"], defaultValue: true)\n\n'
        )
        function = function[:bool_start.start()] + bool_replacement + function[host_store.start():]

        host_store = re.search(r'''(?m)^(?P<indent>[ \t]*)xmpp_HostName\s*=\s*vHost\s*$''', function)
        if host_store is None:
            fail("iOS store identity domain: xmpp_HostName assignment missing")
        function = function[:host_store.end()] + f'\n{host_store.group("indent")}xmpp_DomainName = vDomain' + function[host_store.end():]
        return function

    text = edit_swift_function(text, "performLoginActivity", "iOS login transformation", edit_login)

    def edit_logout(function: str) -> str:
        disconnect = re.search(
            r'''(?m)^(?P<indent>[ \t]*)self\.objXMPP\.disconnect\(withStrem:\s*self\.objXMPP\.xmppStream\)\s*$''',
            function,
        )
        if disconnect is None:
            fail("iOS logout completion: disconnect call was not found")
        return function[:disconnect.end()] + f'\n{disconnect.group("indent")}result(xmppConstants.SUCCESS)' + function[disconnect.end():]

    text = edit_swift_function(text, "performLogoutActivity", "iOS logout completion", edit_logout)

    def edit_single_join(function: str) -> str:
        room_start = re.search(r'''(?m)^(?P<indent>[ \t]*)let\s+vRoom\s*=.*vData\["group_id"\].*$''', function)
        ts_end = re.search(r'''(?m)^[ \t]*let\s+vRoomTSLongFormat\s*:\s*Int64\s*=.*$''', function)
        if room_start is None or ts_end is None or room_start.start() >= ts_end.end():
            fail("iOS single MUC join arguments: room argument block boundaries were not found")
        indent = room_start.group("indent")
        replacement = (
            f'{indent}let vRoom = (vData["group_id"] as? String ?? "").trim()\n'
            f'{indent}let arrRoomCompo : [String] = vRoom.components(separatedBy: ",")\n'
            f'{indent}let vRoomName : String = (arrRoomCompo.first ?? "").trim()\n'
            f'{indent}let vRoomTS : String = arrRoomCompo.count > 1 ? (arrRoomCompo.last ?? "0") : "0"\n'
            f'{indent}let vRoomTSLongFormat : Int64 = Int64(vRoomTS) ?? 0'
        )
        return function[:room_start.start()] + replacement + function[ts_end.end():]

    text = edit_swift_function(text, "performJoinMUCGroupActivity", "iOS single MUC join arguments", edit_single_join)

    mam_function = '''    func manageMAMActivity(_ call: FlutterMethodCall, _ result: @escaping FlutterResult)  {
        guard let vData = call.arguments as? [String : Any] else {
            result(xmppConstants.DataNil)
            return
        }
        let vJid = (vData["userJid"] as? String ?? "").trim()
        let vTSBefore = flutterInt64(vData["requestBefore"]) ?? 0
        let vTSSince = flutterInt64(vData["requestSince"]) ?? 0
        let vLimit = Int(flutterInt64(vData["limit"]) ?? 0)
        let isGroupChat = flutterBool(vData["isGroupChat"], defaultValue: false)

        APP_DELEGATE.objXMPP.requestMAMMessage(
            withJid: vJid,
            tsBefore: vTSBefore,
            tsSince: vTSSince,
            limit: vLimit,
            isGroupChat: isGroupChat,
            withStrem: self.objXMPP.xmppStream
        ) { error in
            DispatchQueue.main.async {
                if let error = error {
                    result(FlutterError(code: "MAM_FAILED", message: error, details: nil))
                } else {
                    result(xmppConstants.SUCCESS)
                }
            }
        }
    }'''
    text = replace_swift_function(text, "manageMAMActivity", mam_function, "iOS request-scoped MAM")

    def edit_connection(function: str) -> str:
        host_line = re.search(
            r'''(?m)^(?P<indent>[ \t]*)try\s+self\.objXMPP\s*=\s*XMPPController\.init\(hostName:\s*xmpp_HostName,\s*$''',
            function,
        )
        if host_line is None:
            fail("iOS connection domain argument: XMPPController initializer was not found")
        indent = host_line.group("indent")
        return function[:host_line.end()] + f'\n{indent}                               domainName: xmpp_DomainName,' + function[host_line.end():]

    text = edit_swift_function(text, "performXMPPConnectionActivity", "iOS connection domain argument", edit_connection)
    text = add_notice(text, "swift", "Changes: redact login credentials, separate XMPP domain/host, robust Flutter values, real MAM completion.")
    write(root, rel, text)


def verify(root: Path) -> None:
    checks = {
        "pubspec.yaml": [FORK_VERSION],
        "lib/xmpp_plugin.dart": ["bool isGroupChat = false", '"isGroupChat": isGroupChat'],
        "android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/Connection/FlutterXmppConnection.java": [
            "credentials:<redacted>", "requestNoHistory()", "muc.sendMessage(xmppMessage)",
        ],
        "android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/managers/MAMManager.java": [
            "MamManager.getInstanceFor(connection, jid)", "throws Exception",
        ],
        "ios/Classes/FlutterXmppPlugin.swift": [
            "xmpp_DomainName = vDomain", "requestMAMMessage(", "MAM_FAILED",
        ],
        "ios/Classes/XMPPController/XMPPController.swift": [
            "domainName: String", "mamRequestManagers", "cancelPendingMAMRequests",
        ],
        "ios/Classes/XMPPController/XMPPController+MAM.swift": [
            "archiveJid", "finishMAMRequest", "didFinishReceivingMessagesWith",
        ],
    }
    for relative, markers in checks.items():
        text = read(root, relative)
        for marker in markers:
            if marker not in text:
                fail(f"Verification failed: {marker!r} missing from {relative}")

    connection = read(root, "android/src/main/java/org/xrstudio/xmpp/flutter_xmpp/Connection/FlutterXmppConnection.java")
    if "mPassword: \" + mPassword" in connection:
        fail("Verification failed: Android connection log still contains the password")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=Path, help="fresh xmpp_plugin 2.2.13 source directory")
    args = parser.parse_args()
    root = args.root.resolve()

    pubspec = read(root, "pubspec.yaml")
    if not re.search(r"(?m)^version:\s*2\.2\.13\s*$", pubspec):
        fail("Expected a fresh upstream xmpp_plugin 2.2.13 source tree")
    license_text = read(root, "LICENSE")
    if "Apache License" not in license_text or "Version 2.0" not in license_text:
        fail("Unexpected or missing Apache-2.0 upstream LICENSE")

    transform_pubspec(root)
    transform_dart(root)
    transform_android_utils(root)
    transform_android_connection(root)
    transform_android_mam(root)
    transform_android_plugin(root)
    transform_ios_constants(root)
    transform_ios_controller(root)
    transform_ios_room(root)
    transform_ios_mam(root)
    transform_ios_plugin(root)
    verify(root)
    print(f"Prepared ShariX xmpp_plugin fork {FORK_VERSION} in {root}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
