// Generates the iOS alarm sound: a repeated pattern of three
// rising tones, 20 seconds long (iOS allows at most 30 s).
//
//   dart run tool/alarm_sound/generate_alarm_sound.dart
//   afconvert -f caff -d ima4 build/alarm.wav ios/Runner/alarm.caf
//
// Written in code, like the app icon, so it can be changed without an audio
// editor and has no third-party license.

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _sampleRate = 44100;
const _seconds = 20;

/// The tones of one pattern, in Hz (A5, C#6, E6: an A major chord).
const _tones = [880.0, 1108.73, 1318.51];
const _toneLength = 0.16; // seconds
const _toneGap = 0.06;
const _patternLength = 1.25; // tones, then silence

void main() {
  final samples = Float64List(_sampleRate * _seconds);
  for (
    var start = 0.0;
    start < _seconds - _patternLength;
    start += _patternLength
  ) {
    for (var i = 0; i < _tones.length; i++) {
      _addTone(samples, start + i * (_toneLength + _toneGap), _tones[i]);
    }
  }
  Directory('build').createSync();
  File('build/alarm.wav').writeAsBytesSync(_wav(samples));
  stdout.writeln('Wrote build/alarm.wav');
}

/// A sine tone with a soft attack and decay (no clicks), plus a quieter
/// octave for a brighter sound.
void _addTone(Float64List samples, double at, double frequency) {
  final first = (at * _sampleRate).round();
  final count = (_toneLength * _sampleRate).round();
  for (var n = 0; n < count && first + n < samples.length; n++) {
    final t = n / _sampleRate;
    final attack = min(1, t / 0.01);
    final decay = min(1, (_toneLength - t) / 0.04);
    final envelope = attack * decay;
    samples[first + n] +=
        envelope *
        (0.6 * sin(2 * pi * frequency * t) +
            0.15 * sin(2 * pi * 2 * frequency * t));
  }
}

/// 16-bit mono PCM WAV.
Uint8List _wav(Float64List samples) {
  final data = ByteData(44 + samples.length * 2);
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      data.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, _sampleRate, Endian.little)
    ..setUint32(28, _sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final value = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    data.setInt16(44 + i * 2, value, Endian.little);
  }
  return data.buffer.asUint8List();
}
