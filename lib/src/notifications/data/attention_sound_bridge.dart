import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

class AttentionSoundBridge {
  const AttentionSoundBridge();

  static const _channel = MethodChannel('org.sharix.mobile/attention');
  static final Uint8List _chimeWav = _buildChimeWav();

  Future<void> playChime() async {
    try {
      await _channel.invokeMethod<void>('playChime', {'wav': _chimeWav});
    } catch (_) {
      // Attention sound is best-effort and must not affect order actions.
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      // There may be no active player or native bridge in a test environment.
    }
  }
}

Uint8List _buildChimeWav() {
  const sampleRate = 22050;
  const durationSeconds = 0.46;
  const channels = 1;
  const bitsPerSample = 16;
  final sampleCount = (sampleRate * durationSeconds).round();
  final dataLength = sampleCount * channels * (bitsPerSample ~/ 8);
  final bytes = ByteData(44 + dataLength);

  void ascii(int offset, String value) {
    for (var index = 0; index < value.length; index++) {
      bytes.setUint8(offset + index, value.codeUnitAt(index));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataLength, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, channels, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(
    28,
    sampleRate * channels * (bitsPerSample ~/ 8),
    Endian.little,
  );
  bytes.setUint16(32, channels * (bitsPerSample ~/ 8), Endian.little);
  bytes.setUint16(34, bitsPerSample, Endian.little);
  ascii(36, 'data');
  bytes.setUint32(40, dataLength, Endian.little);

  for (var index = 0; index < sampleCount; index++) {
    final time = index / sampleRate;
    final progress = index / sampleCount;
    final attack = math.min(1.0, time / 0.018);
    final decay = math.pow(1 - progress, 2.2).toDouble();
    final secondTone = time >= 0.19 ? 1.0 : 0.0;
    final primaryFrequency = secondTone == 0 ? 659.25 : 783.99;
    final primary = math.sin(2 * math.pi * primaryFrequency * time);
    final overtone = math.sin(2 * math.pi * primaryFrequency * 2 * time);
    final amplitude = attack * decay * (0.20 * primary + 0.025 * overtone);
    final sample = (amplitude * 32767).round().clamp(-32768, 32767).toInt();
    bytes.setInt16(44 + index * 2, sample, Endian.little);
  }
  return bytes.buffer.asUint8List();
}
