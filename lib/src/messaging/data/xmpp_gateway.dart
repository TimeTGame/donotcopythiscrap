import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:uuid/uuid.dart';
import 'package:xmpp_plugin/ennums/xmpp_connection_state.dart';
import 'package:xmpp_plugin/error_response_event.dart';
import 'package:xmpp_plugin/models/chat_state_model.dart';
import 'package:xmpp_plugin/models/connection_event.dart';
import 'package:xmpp_plugin/models/message_model.dart';
import 'package:xmpp_plugin/models/present_mode.dart';
import 'package:xmpp_plugin/success_response_event.dart';
import 'package:xmpp_plugin/xmpp_plugin.dart';

abstract class XmppGateway {
  Stream<ChatMessageModel> get messages;
  Stream<String> get connectionStates;
  Future<void> connect({
    required String uid,
    required String password,
    required RuntimeXmppConfig config,
  });
  Future<void> disconnect();
  Future<void> join(String roomJid);
  Future<void> requestHistory(String conversationJid);
  Future<void> requestPersonalHistory();
  Future<void> sendGroupMessage(
    String roomJid,
    String body, {
    required String id,
    required DateTime sentAt,
  });
  Future<void> sendDirectMessage(
    String userJid,
    String body, {
    required String id,
    required DateTime sentAt,
  });
  Future<void> dispose();
}

class MockXmppGateway implements XmppGateway {
  final _messages = StreamController<ChatMessageModel>.broadcast();
  final _states = StreamController<String>.broadcast();

  @override
  Stream<ChatMessageModel> get messages => _messages.stream;
  @override
  Stream<String> get connectionStates => _states.stream;

  @override
  Future<void> connect({
    required String uid,
    required String password,
    required RuntimeXmppConfig config,
  }) async {
    _states.add('Authenticated');
  }

  @override
  Future<void> disconnect() async => _states.add('Disconnected');

  @override
  Future<void> join(String roomJid) async {}

  @override
  Future<void> requestHistory(String conversationJid) async {}

  @override
  Future<void> requestPersonalHistory() async {}

  @override
  Future<void> sendGroupMessage(
    String roomJid,
    String body, {
    required String id,
    required DateTime sentAt,
  }) async {}

  @override
  Future<void> sendDirectMessage(
    String userJid,
    String body, {
    required String id,
    required DateTime sentAt,
  }) async {}

  @override
  Future<void> dispose() async {
    await _messages.close();
    await _states.close();
  }
}

class NativeXmppGateway implements XmppGateway, DataChangeEvents {
  NativeXmppGateway({bool diagnostics = false}) : _diagnostics = diagnostics {
    XmppConnection.addListener(this);
  }

  static const _authenticationTimeout = Duration(seconds: 20);

  final bool _diagnostics;
  RuntimeXmppConfig? _config;
  final _messages = StreamController<ChatMessageModel>.broadcast();
  final _states = StreamController<String>.broadcast();
  XmppConnection? _connection;
  String _ownBareJid = '';
  String _nativeLogPath = '';
  Future<void> _joinTail = Future<void>.value();
  Completer<void>? _authenticationCompleter;

  @override
  Stream<ChatMessageModel> get messages => _messages.stream;
  @override
  Stream<String> get connectionStates => _states.stream;

  @override
  Future<void> connect({
    required String uid,
    required String password,
    required RuntimeXmppConfig config,
  }) async {
    if (!config.enabled) {
      throw StateError('XMPP configuration is unavailable');
    }
    _config = config;
    final directory = await getApplicationSupportDirectory();
    final resource =
        '${config.resourcePrefix}-${Platform.isAndroid ? 'android' : 'ios'}';
    _ownBareJid = '$uid@${config.domain}'.toLowerCase();
    _nativeLogPath = '${directory.path}/xmpp-native.log';
    final auth = <String, dynamic>{
      'user_jid': '$_ownBareJid/$resource',
      'password': password,
      'domain': config.domain,
      'host': config.host,
      'port': config.port.toString(),
      'connectionTlsMode': config.connectionTlsMode,
      'nativeLogFilePath': _nativeLogPath,
      'requireSSLConnection': config.requireSsl,
      'autoDeliveryReceipt': true,
      'useStreamManagement': config.useStreamManagement,
      'automaticReconnection': config.automaticReconnection,
    };
    final connection = XmppConnection(auth);
    _connection = connection;
    final authentication = Completer<void>();
    _authenticationCompleter = authentication;
    _diag(
      'connect -> jid=$_ownBareJid/$resource '
      'domain=${config.domain} '
      'endpoint=${config.host.isEmpty ? "SRV" : "${config.host}:${config.port}"} '
      'tlsMode=${config.connectionTlsMode} ssl=${config.requireSsl} '
      'streamManagement=${config.useStreamManagement} '
      'reconnect=${config.automaticReconnection} nativeLog=$_nativeLogPath',
    );
    try {
      await connection.start((error) {
        _diag('event-channel error: $error');
        _states.add('Error: $error');
      });
      _diag('event channels attached; invoking native login');
      await connection.login();
      _diag('native login method returned; waiting for authentication');
      await _waitForAuthentication(authentication);
      _diag('connect <- authenticated');
    } catch (error) {
      _diag('connect !! $error');
      rethrow;
    } finally {
      if (identical(_authenticationCompleter, authentication)) {
        _authenticationCompleter = null;
      }
    }
  }

  @override
  Future<void> disconnect() async {
    _diag('disconnect ->');
    await _connection?.logout();
    _joinTail = Future<void>.value();
    _diag('disconnect <- native logout completed');
  }

  @override
  Future<void> join(String roomJid) {
    final jid = _bareJid(roomJid);
    final operation = _joinTail.then((_) async {
      final nativeState = await _nativeConnectionState();
      _diag('join -> room=$jid nativeState=$nativeState');
      final joined = await _connection?.joinMucGroup(jid);
      _diag('join <- room=$jid result=$joined');
      if (joined != true) {
        throw StateError('Native XMPP MUC join failed for $jid: $joined');
      }
    });
    // The iOS upstream plugin uses one native callback slot for MUC joins.
    // Serialize joins here while allowing MAM requests to run independently.
    _joinTail = operation.then<void>((_) {}, onError: (_, __) {});
    return operation;
  }

  @override
  Future<void> requestHistory(String conversationJid) async {
    final now = DateTime.now().toUtc();
    final since = now.subtract(const Duration(days: 90));
    final jid = _bareJid(conversationJid);
    final mucDomain = (_config?.mucDomain ?? '').trim().toLowerCase();
    final isGroupChat =
        mucDomain.isNotEmpty && jid.toLowerCase().endsWith('@$mucDomain');
    final nativeState = await _nativeConnectionState();
    _diag(
      'mam -> jid=$jid group=$isGroupChat nativeState=$nativeState '
      'since=${since.toIso8601String()} before=${now.toIso8601String()} limit=50',
    );
    await _connection?.requestMamMessages(
      jid,
      since.millisecondsSinceEpoch.toString(),
      now.millisecondsSinceEpoch.toString(),
      '50',
      isGroupChat: isGroupChat,
    );
    _diag('mam <- completed jid=$jid group=$isGroupChat');
  }

  @override
  Future<void> requestPersonalHistory() async {
    final now = DateTime.now().toUtc();
    final since = now.subtract(const Duration(days: 90));
    final nativeState = await _nativeConnectionState();
    _diag(
      'mam -> personal archive nativeState=$nativeState '
      'since=${since.toIso8601String()} before=${now.toIso8601String()} limit=100',
    );
    await _connection?.requestMamMessages(
      '',
      since.millisecondsSinceEpoch.toString(),
      now.millisecondsSinceEpoch.toString(),
      '100',
      isGroupChat: false,
    );
    _diag('mam <- personal archive completed');
  }

  @override
  Future<void> sendGroupMessage(
    String roomJid,
    String body, {
    required String id,
    required DateTime sentAt,
  }) async {
    final jid = _bareJid(roomJid);
    _diag('send group -> room=$jid id=$id bodyLength=${body.length}');
    await _connection?.sendGroupMessageWithType(
      jid,
      body,
      id,
      sentAt.millisecondsSinceEpoch,
    );
    _diag('send group <- room=$jid id=$id');
  }

  @override
  Future<void> sendDirectMessage(
    String userJid,
    String body, {
    required String id,
    required DateTime sentAt,
  }) async {
    final jid = _bareJid(userJid);
    _diag('send direct -> jid=$jid id=$id bodyLength=${body.length}');
    await _connection?.sendMessageWithType(
      jid,
      body,
      id,
      sentAt.millisecondsSinceEpoch,
    );
    _diag('send direct <- jid=$jid id=$id');
  }

  @override
  Future<void> dispose() async {
    XmppConnection.removeListener(this);
    await disconnect();
    await _messages.close();
    await _states.close();
  }

  Future<void> _waitForAuthentication(Completer<void> authentication) async {
    final deadline = DateTime.now().add(_authenticationTimeout);
    String? lastNativeState;
    while (DateTime.now().isBefore(deadline)) {
      if (authentication.isCompleted) {
        await authentication.future;
        return;
      }
      final nativeState = await _nativeConnectionState();
      if (nativeState != lastNativeState) {
        _diag('authentication probe: nativeState=$nativeState');
        lastNativeState = nativeState;
      }
      if (nativeState.toLowerCase().contains('authenticated')) {
        _diag(
          'authentication verified by native status; '
          'Authenticated EventChannel event was not required',
        );
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    final nativeState = await _nativeConnectionState();
    _diag(
      'AUTHENTICATION TIMEOUT after ${_authenticationTimeout.inSeconds}s; '
      'nativeState=$nativeState nativeLog=$_nativeLogPath',
    );
    throw TimeoutException(
      'XMPP authentication was not confirmed; nativeState=$nativeState',
      _authenticationTimeout,
    );
  }

  Future<String> _nativeConnectionState() async {
    final connection = _connection;
    if (connection == null) return 'no-connection';
    try {
      return (await connection.getConnectionStatus()).toString();
    } catch (error) {
      return 'unavailable:$error';
    }
  }

  void _diag(String message) {
    if (!_diagnostics && !kDebugMode) return;
    debugPrint('[XMPP-DIAG] ${DateTime.now().toIso8601String()} $message');
  }

  void _accept(MessageChat message, {required bool group}) {
    final body = message.body ?? '';
    _diag(
      'message <- kind=${group ? 'group' : 'direct'} id=${message.id ?? '-'} '
      'from=${message.from ?? '-'} sender=${message.senderJid ?? '-'} '
      'delay=${message.delayTime ?? '-'} bodyLength=${body.length}',
    );
    if (body.isEmpty) {
      _diag('message dropped: empty body');
      return;
    }

    final rawFrom = message.from ?? '';
    final rawSender = message.senderJid ?? '';
    final from = _bareJid(rawFrom);
    final sender = _bareJid(rawSender);
    final outgoing = from == _ownBareJid || sender == _ownBareJid;
    final mucSuffix = '@${_config?.mucDomain ?? ''}'.toLowerCase();
    String conversationJid;
    if (group) {
      conversationJid = [from, sender].firstWhere(
        (item) => item.endsWith(mucSuffix),
        orElse: () => from.isNotEmpty ? from : sender,
      );
    } else if (outgoing) {
      conversationJid = [from, sender].firstWhere(
        (item) => item.isNotEmpty && item != _ownBareJid,
        orElse: () => from,
      );
    } else {
      conversationJid = from.isNotEmpty ? from : sender;
    }
    if (conversationJid.isEmpty) {
      _diag('message dropped: conversation JID is empty');
      return;
    }

    _diag(
      'message accepted: conversation=$conversationJid outgoing=$outgoing '
      'archived=${message.delayTime?.trim().isNotEmpty == true}',
    );
    _messages.add(
      ChatMessageModel(
        id: message.id ?? const Uuid().v4(),
        roomJid: conversationJid,
        from: rawFrom.isNotEmpty ? rawFrom : rawSender,
        senderJid: rawSender,
        body: body,
        sentAt: _messageTime(message),
        outgoing: outgoing,
        archived: message.delayTime?.trim().isNotEmpty == true,
        deliveryState:
            outgoing
                ? ChatMessageDeliveryState.confirmed
                : ChatMessageDeliveryState.received,
      ),
    );
  }

  @override
  void onChatMessage(MessageChat messageChat) =>
      _accept(messageChat, group: false);
  @override
  void onGroupMessage(MessageChat messageChat) =>
      _accept(messageChat, group: true);
  @override
  void onNormalMessage(MessageChat messageChat) =>
      _accept(messageChat, group: false);
  @override
  void onConnectionEvents(ConnectionEvent connectionEvent) {
    final value = connectionEvent.toJson().toString();
    _diag('connection event <- $value');
    _states.add(value);
    final state = connectionEvent.type;
    final nativeError = (connectionEvent.error ?? '').trim();
    final authentication = _authenticationCompleter;
    if (authentication != null && !authentication.isCompleted) {
      if (state == XmppConnectionState.authenticated) {
        authentication.complete();
      } else if (state == XmppConnectionState.failed ||
          (state == XmppConnectionState.disconnected &&
              nativeError.isNotEmpty)) {
        authentication.completeError(
          StateError(
            nativeError.isEmpty
                ? 'XMPP authentication failed: $value'
                : 'XMPP authentication failed: $nativeError',
          ),
        );
      } else if (state == XmppConnectionState.disconnected) {
        _diag(
          'authentication wait: ignoring transient disconnected event with '
          'empty native error',
        );
      }
    }
  }

  @override
  void onXmppError(ErrorResponseEvent errorResponseEvent) {
    final value = errorResponseEvent.toErrorResponseData();
    _diag('xmpp error <- $value');
    _states.add('Error: $value');
  }

  @override
  void onSuccessEvent(SuccessResponseEvent successResponseEvent) {
    _diag('success event <- ${successResponseEvent.toSuccessResponseData()}');
  }

  @override
  void onPresenceChange(PresentModel presentModel) {}
  @override
  void onChatStateChange(ChatState chatState) {}
}

String _bareJid(String value) => value.trim().split('/').first.toLowerCase();

DateTime _messageTime(MessageChat message) {
  for (final value in [message.delayTime, message.time]) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) continue;
    final parsed = DateTime.tryParse(text);
    if (parsed != null) return parsed.toLocal();
    final numeric = int.tryParse(text);
    if (numeric != null) {
      final milliseconds = numeric < 100000000000 ? numeric * 1000 : numeric;
      return DateTime.fromMillisecondsSinceEpoch(milliseconds);
    }
  }
  return DateTime.now();
}
