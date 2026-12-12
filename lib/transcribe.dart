import 'dart:math';
import 'dart:typed_data';

const sampleRate = 22050;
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
  const sec = hop / sampleRate;
  final count = max(0, (x.length - 1300) ~/ hop);
  final rms = List<double>.generate(count, (k) {
    var e = 0.0;
    for (var j = k * hop; j < k * hop + 1024; j++) {
      e += x[j] * x[j];
    }
    return sqrt(e / 1024);
  });
  if (count == 0) return '';
  final gate = max(.004, rms.reduce(max) * .06);
  final raw = [for (var k = 0; k < count; k++) rms[k] < gate ? null : _pitch(x, k * hop)];
  // median of 5 frames removes single-frame pitch errors
  final labels = List<String>.generate(count, (k) {
    final near = raw.sublist(max(0, k - 2), min(count, k + 3)).whereType<double>().toList()..sort();
    return near.length < 3 ? '-' : word(near[near.length ~/ 2]);
  });

  final notes = <(String, int)>[]; // (note, first frame)
  for (var k = 0; k < count; k++) {
    final attack = k > 2 && labels[k] != '-' && rms[k] > rms[k - 2] * 1.6 &&
        notes.isNotEmpty && k - notes.last.$2 > 5;
    if (notes.isEmpty || labels[k] != notes.last.$1 || attack) notes.add((labels[k], k));
  }
  // drop blips shorter than 3 frames and leading silence
  final ends = [for (var i = 1; i < notes.length; i++) notes[i].$2, count];
  final kept = <(String, int)>[
    for (var i = 0; i < notes.length; i++)
      if (ends[i] - notes[i].$2 >= 3) notes[i]
  ];
  while (kept.isNotEmpty && kept.first.$1 == '-') {
    kept.removeAt(0);
  }
  if (kept.isEmpty) return '';
  final lengths = [
    for (var i = 0; i < kept.length; i++)
      ((i + 1 < kept.length ? kept[i + 1].$2 : count) - kept[i].$2) * sec
  ];

  // tempo: the beat whose quarter-beat grid best fits the note lengths
  var bpm = 100;
  var best = double.infinity;
  for (var t = 60; t <= 160; t++) {
    var err = 0.0;
    for (final d in lengths) {
      final q = d * t / 60 * 4;
      final diff = q - max(1, q.round());
      err += diff * diff;
    }
    err = err / lengths.length + (t - 100).abs() * .0008;
    if (err < best) {
      best = err;
      bpm = t;
    }
  }
  final out = <String>['=$bpm'];
  for (var i = 0; i < kept.length; i++) {
    final b = max(1, (lengths[i] * bpm / 60 * 4).round()) / 4;
    out.add(b == 1 ? kept[i].$1 : '${kept[i].$1}:$b');
  }
  return out.join(' ');
}
