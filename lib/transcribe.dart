import 'dart:math';
import 'dart:typed_data';

const sampleRate = 22050;
const unit = 60 / 160; // seconds per beat in the output
const _names = ['دو', 'ر', 'می', 'فا', 'سل', 'لا', 'سی'];
const _semi = [0, 2, 4, 5, 7, 9, 11];

/// YIN pitch of the frame at [at], as a MIDI number; null if unclear.
double? _pitch(Float32List x, int at) {
  const w = 1024, minT = 15, maxT = 275;
  final d = Float64List(maxT + 1);
  var sum = 0.0;
  d[0] = 1;
  for (var t = 1; t <= maxT; t++) {
    var s = 0.0;
    for (var j = at; j < at + w; j++) {
      final e = x[j] - x[j + t];
      s += e * e;
    }
    sum += s;
    d[t] = sum == 0 ? 1 : s * t / sum;
  }
  for (var t = minT; t < maxT; t++) {
    if (d[t] < .2) {
      while (t + 1 < maxT && d[t + 1] < d[t]) {
        t++;
      }
      final a = d[t - 1], b = d[t], c = d[t + 1];
      final den = a - 2 * b + c;
      final p = t + (den == 0 ? 0 : (a - c) / (2 * den));
      return 69 + 12 * log(sampleRate / p / 440) / ln2;
    }
  }
  return null;
}

/// args: (samples, offsets of the 7 notes in the current tuning)
String transcribe((Float32List, List<double>) args) {
  final (x, off) = args;
  String word(double m) {
    var best = 0;
    var dist = 99.0;
    for (var n = 0; n < 7; n++) {
      var diff = (m - _semi[n] - off[n]) % 12;
      diff = min(diff, 12 - diff);
      if (diff < dist) {
        dist = diff;
        best = n;
      }
    }
    final midi = m.round();
    return _names[best] + (midi < 64 ? '_' : midi > 77 ? '+' : '');
  }

  const hop = 512;
  final out = <String>[];
  var current = '-';
  var frames = 0;
  var last = 0.0;
  void flush() {
    if (frames < 3) return;
    final beats = max(1, (frames * hop / sampleRate / unit).round());
    if (current != '-' || out.isNotEmpty) {
      out.add(current);
      out.addAll(List.filled(beats - 1, '-'));
    }
  }

  for (var at = 0; at + 1024 + 276 < x.length; at += hop) {
    var e = 0.0;
    for (var j = at; j < at + 1024; j++) {
      e += x[j] * x[j];
    }
    final rms = sqrt(e / 1024);
    final m = rms < .01 ? null : _pitch(x, at);
    final w = m == null ? '-' : word(m);
    final attack = w != '-' && frames > 4 && rms > last * 1.8;
    last = rms;
    if (w != current || attack) {
      flush();
      current = w;
      frames = 0;
    }
    frames++;
  }
  flush();
  return out.join(' ');
}
