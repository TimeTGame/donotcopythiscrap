import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/notifications/data/attention_sound_bridge.dart';

final attentionControllerProvider =
    NotifierProvider<AttentionController, AttentionMode>(
      AttentionController.new,
    );

enum AttentionMode { sound, vibration, off }

enum OrderAttentionKind { none, reminder, offer }

OrderAttentionKind orderAttentionKind(OrderActionRequest request) {
  if (!request.isValid) return OrderAttentionKind.none;
  if (request.isFullscreenOffer) return OrderAttentionKind.offer;
  return OrderAttentionKind.reminder;
}

extension AttentionModeStorage on AttentionMode {
  String get storageValue => name;
}

class AttentionController extends Notifier<AttentionMode> {
  static const _storageKey = 'notifications:attention_mode';
  static const _sound = AttentionSoundBridge();
  Timer? _offerTimer;
  int _offerPulse = 0;
  String _offerIdentity = '';
  bool _modeChanged = false;
  List<OrderActionRequest> _currentRequests = const [];

  @override
  AttentionMode build() {
    ref.onDispose(_stopOffer);
    unawaited(_restore());
    // Remain silent until the persisted user preference has been restored.
    return AttentionMode.off;
  }

  Future<void> _restore() async {
    final raw = await ref
        .read(secureStorageProvider)
        .readLocalValue(_storageKey);
    AttentionMode? restored;
    for (final item in AttentionMode.values) {
      if (item.name == raw) {
        restored = item;
        break;
      }
    }
    if (!_modeChanged) {
      state = restored ?? AttentionMode.sound;
      _resumeActiveOfferIfNeeded();
    }
  }

  Future<void> setMode(AttentionMode mode) async {
    _modeChanged = true;
    state = mode;
    if (mode == AttentionMode.off) {
      _stopOffer();
    } else {
      _resumeActiveOfferIfNeeded();
    }
    await ref
        .read(secureStorageProvider)
        .writeLocalValue(_storageKey, mode.storageValue);
  }

  void syncOrderActionRequests(
    List<OrderActionRequest> previous,
    List<OrderActionRequest> current,
  ) {
    _currentRequests = List<OrderActionRequest>.unmodifiable(current);
    final previousIds = previous.map((item) => item.eventId).toSet();
    final activeOffer = current.where(
      (item) =>
          item.isFullscreenOffer &&
          !item.responseSent &&
          !item.submitting &&
          !item.dismissed &&
          !item.isExpired,
    );
    if (activeOffer.isEmpty) {
      _stopOffer();
    } else if (_offerIdentity.isNotEmpty &&
        !activeOffer.any((item) => item.identityKey == _offerIdentity)) {
      _stopOffer();
    }

    for (final request in current) {
      if (previousIds.contains(request.eventId) ||
          request.responseSent ||
          request.submitting ||
          request.dismissed ||
          request.isExpired) {
        continue;
      }
      switch (orderAttentionKind(request)) {
        case OrderAttentionKind.offer:
          _startOffer(request.identityKey);
          break;
        case OrderAttentionKind.reminder:
          unawaited(_shortSignal());
          break;
        case OrderAttentionKind.none:
          break;
      }
    }
  }

  void _resumeActiveOfferIfNeeded() {
    if (state == AttentionMode.off || _offerIdentity.isNotEmpty) return;
    for (final request in _currentRequests) {
      if (request.isFullscreenOffer &&
          !request.responseSent &&
          !request.submitting &&
          !request.dismissed &&
          !request.isExpired) {
        _startOffer(request.identityKey);
        return;
      }
    }
  }

  void _startOffer(String identity) {
    if (state == AttentionMode.off || _offerIdentity == identity) return;
    _stopOffer();
    _offerIdentity = identity;
    _offerPulse = 0;
    unawaited(_offerSignal());
    _offerTimer = Timer.periodic(const Duration(milliseconds: 1400), (timer) {
      if (_offerPulse >= 7 || state == AttentionMode.off) {
        _stopOffer();
        return;
      }
      unawaited(_offerSignal());
    });
  }

  Future<void> _offerSignal() async {
    _offerPulse += 1;
    switch (state) {
      case AttentionMode.sound:
        await _sound.playChime();
        return;
      case AttentionMode.vibration:
        await HapticFeedback.heavyImpact();
        return;
      case AttentionMode.off:
        return;
    }
  }

  Future<void> _shortSignal() async {
    switch (state) {
      case AttentionMode.sound:
        await _sound.playChime();
        return;
      case AttentionMode.vibration:
        await HapticFeedback.mediumImpact();
        return;
      case AttentionMode.off:
        return;
    }
  }

  void _stopOffer() {
    _offerTimer?.cancel();
    _offerTimer = null;
    _offerIdentity = '';
    _offerPulse = 0;
    unawaited(_sound.stop());
  }
}
