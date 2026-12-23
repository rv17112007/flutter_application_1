import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

class SoundFX {
  static bool enabled = true;
  static final AudioPlayer _player = AudioPlayer();

  static Uint8List _buildToneWav({
    required double freqStart,
    required double freqEnd,
    required int durationMs,
    double volume = 0.6,
    bool noiseBurst = false,
  }) {
    const int sampleRate = 22050;
    final int numSamples = (sampleRate * durationMs / 1000).round();
    final int dataSize = numSamples * 2;
    final bytes = ByteData(44 + dataSize);

    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    bytes.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    bytes.setUint32(40, dataSize, Endian.little);

    final rng = Random(42);
    double phase = 0;
    for (int i = 0; i < numSamples; i++) {
      double t = i / numSamples;
      double env = pow(1.0 - t, 1.8).toDouble();
      double freq = freqStart + (freqEnd - freqStart) * t;
      phase += 2 * pi * freq / sampleRate;
      double sample = sin(phase);
      if (noiseBurst) {
        sample = sample * 0.45 + (rng.nextDouble() * 2 - 1) * 0.55;
      }
      int val = (sample * env * volume * 32767).round().clamp(-32768, 32767);
      bytes.setInt16(44 + i * 2, val, Endian.little);
    }
    return bytes.buffer.asUint8List();
  }

  static final Uint8List _stepWav = _buildToneWav(
    freqStart: 520,
    freqEnd: 240,
    durationMs: 45,
    volume: 0.45,
  );

  static final Uint8List _diceHitWav = _buildToneWav(
    freqStart: 380,
    freqEnd: 130,
    durationMs: 55,
    volume: 0.75,
    noiseBurst: true,
  );

  static final Uint8List _actionWav = _buildToneWav(
    freqStart: 580,
    freqEnd: 980,
    durationMs: 160,
    volume: 0.55,
  );

  static final Uint8List _alertWav = _buildToneWav(
    freqStart: 280,
    freqEnd: 140,
    durationMs: 240,
    volume: 0.65,
  );

  static Future<void> _playBytes(Uint8List data) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(BytesSource(data));
    } catch (_) {}
  }

  static Future<void> step() async => _playBytes(_stepWav);

  static Future<void> diceRoll() async {
    if (!enabled) return;
    final delays = List.of([55, 65, 80, 105, 145, 190]);
    for (final ms in delays) {
      await _playBytes(_diceHitWav);
      await Future.delayed(Duration(milliseconds: ms));
    }
  }

  static Future<void> action() async => _playBytes(_actionWav);
  static Future<void> alert() async => _playBytes(_alertWav);

  static Future<void> sadTrombone() async {
    if (!enabled) return;
    final notes = [
      (294.0, 285.0, 230),
      (277.0, 268.0, 230),
      (262.0, 253.0, 230),
      (247.0, 210.0, 620),
    ];
    for (int i = 0; i < notes.length; i++) {
      final n = notes[i];
      final data = _buildToneWav(
        freqStart: n.$1,
        freqEnd: n.$2,
        durationMs: n.$3,
        volume: 0.75,
      );
      await _playBytes(data);
      await Future.delayed(Duration(milliseconds: n.$3 + (i < 3 ? 45 : 0)));
    }
  }

  static Future<void> fireworks() async {
    if (!enabled) return;
    final notes = [
      (start: 523.25, end: 530.0, dur: 110, vol: 0.65, noise: false),
      (start: 659.25, end: 668.0, dur: 110, vol: 0.70, noise: false),
      (start: 783.99, end: 795.0, dur: 120, vol: 0.75, noise: false),
      (start: 1046.50, end: 1065.0, dur: 320, vol: 0.85, noise: false),
      (start: 1318.51, end: 1567.98, dur: 260, vol: 0.45, noise: true),
    ];

    for (final n in notes) {
      final data = _buildToneWav(
        freqStart: n.start,
        freqEnd: n.end,
        durationMs: n.dur,
        volume: n.vol,
        noiseBurst: n.noise,
      );
      await _playBytes(data);
      await Future.delayed(Duration(milliseconds: n.dur + 20));
    }
  }

  static Future<void> coinBonus() async {
    if (!enabled) return;
    final notes = [
      (start: 987.77, end: 995.0, dur: 110, vol: 0.85),
      (start: 1318.51, end: 1330.0, dur: 260, vol: 0.90),
    ];

    for (final n in notes) {
      final data = _buildToneWav(
        freqStart: n.start,
        freqEnd: n.end,
        durationMs: n.dur,
        volume: n.vol,
      );
      await _playBytes(data);
      await Future.delayed(Duration(milliseconds: n.dur + 25));
    }
  }
}
