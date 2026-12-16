import 'dart:math';
import 'dart:typed_data';

// آهنگ به نت: کاملاً آفلاین و بدون مدل (۰ مگابایت اضافه).
// صدا -> طیف (FFT) -> ملودی/باس (ویتربی روی برجستگی هارمونیک) -> onset (شار طیفی)
// -> شبکهٔ ریتم (۶/۸ یا ...) -> ملودی + همراهی آرپژ + باس -> متن نت برنامه + MusicXML.
// خروجی «پیش‌نویس قابل ویرایش» است.

const sampleRate = 22050;
const _names = ['دو', 'ر', 'می', 'فا', 'سل', 'لا', 'سی'];
const _semi = [0, 2, 4, 5, 7, 9, 11];

const _np = 4096, _hp = 512; // پنجرهٔ زیر و بم
const _no = 1024, _ho = 256; // پنجرهٔ onset
const _nc = 213; // نامزدها: MIDI 40 تا 93 با گام ربع‌پرده (۰٫۲۵)
const _maxSeconds = 480;

double _candPitch(int i) => 40 + i * .25;

class _Fft {
  _Fft(this.n)
      : cosT = Float64List(n ~/ 2),
        sinT = Float64List(n ~/ 2),
        rev = Int32List(n) {
    for (var i = 0; i < n ~/ 2; i++) {
      cosT[i] = cos(2 * pi * i / n);
      sinT[i] = -sin(2 * pi * i / n);
    }
    var bits = 0;
    while ((1 << bits) < n) {
      bits++;
    }
    for (var i = 0; i < n; i++) {
      var r = 0;
      for (var b = 0; b < bits; b++) {
        if (((i >> b) & 1) == 1) r |= 1 << (bits - 1 - b);
      }
      rev[i] = r;
    }
  }
  final int n;
  final Float64List cosT, sinT;
  final Int32List rev;

  void run(Float64List re, Float64List im) {
    for (var i = 0; i < n; i++) {
      final j = rev[i];
      if (j > i) {
        final a = re[i];
        re[i] = re[j];
        re[j] = a;
        final b = im[i];
        im[i] = im[j];
        im[j] = b;
      }
    }
    for (var size = 2; size <= n; size <<= 1) {
      final half = size >> 1, step = n ~/ size;
      for (var i = 0; i < n; i += size) {
        var k = 0;
        for (var j = 0; j < half; j++) {
          final a = i + j, b = a + half;
          final tr = re[b] * cosT[k] - im[b] * sinT[k];
          final ti = re[b] * sinT[k] + im[b] * cosT[k];
          re[b] = re[a] - tr;
          im[b] = im[a] - ti;
          re[a] += tr;
          im[a] += ti;
          k += step;
        }
      }
    }
  }
}

/// سیمی که برنامه با متن (r: ۰ زرد «_»، ۱ سفید، ۲ پشت خرک «+») می‌نوازد.
class _Str {
  _Str(this.r, this.n, this.oct, this.pitch);
  final int r, n, oct;
  final double pitch; // MIDI (با کرن/سری کوک انتخابی)
}

List<_Str> _reachable(List<double> off) {
  final out = <_Str>[];
  for (var r = 0; r < 3; r++) {
    for (var n = 0; n < 7; n++) {
      var i = 0;
      while ((i + 2) % 7 != n) {
        i++;
      }
      final oct = 3 + r + (i + 2) ~/ 7;
      out.add(_Str(r, n, oct, 12.0 * (oct + 1) + _semi[n] + off[n]));
    }
  }
  return out;
}

int _snap(double p, List<_Str> strs) {
  while (p < 51.5) {
    p += 12;
  }
  while (p > 86.5) {
    p -= 12;
  }
  var best = 0;
  var dist = 99.0;
  for (var k = 0; k < strs.length; k++) {
    final d = (strs[k].pitch - p).abs();
    if (d < dist) {
      dist = d;
      best = k;
    }
  }
  return best;
}

/// طیف بزرگی با پنجرهٔ هان؛ خروجی: [frames * bins] (bins = n/2+1)
Float32List _stft(Float32List x, int n, int hop, int frames, int bins) {
  final fft = _Fft(n);
  final win = Float64List(n);
  for (var i = 0; i < n; i++) {
    win[i] = .5 - .5 * cos(2 * pi * i / n);
  }
  final re = Float64List(n), im = Float64List(n);
  final out = Float32List(frames * bins);
  for (var t = 0; t < frames; t++) {
    final at = t * hop;
    for (var i = 0; i < n; i++) {
      re[i] = x[at + i] * win[i];
      im[i] = 0;
    }
    fft.run(re, im);
    for (var k = 0; k < bins; k++) {
      out[t * bins + k] = sqrt(re[k] * re[k] + im[k] * im[k]);
    }
  }
  return out;
}

/// برجستگی هارمونیک هر نامزد زیر و بم در هر فریم: [frames * _nc]
Float32List _salience(Float32List x, int frames) {
  const bins = _np ~/ 2 + 1;
  final mag = _stft(x, _np, _hp, frames, bins);
  // شمارهٔ binِ هارمونیک‌ها
  const hs = 7;
  final hb = Int32List(_nc * hs);
  final hw = Float64List(hs);
  for (var h = 0; h < hs; h++) {
    hw[h] = pow(.85, h).toDouble();
  }
  for (var c = 0; c < _nc; c++) {
    final f0 = 440 * pow(2, (_candPitch(c) - 69) / 12);
    for (var h = 0; h < hs; h++) {
      final f = f0 * (h + 1);
      final b = (f * _np / sampleRate).round();
      hb[c * hs + h] = (f > 9500 || b < 1 || b + 1 >= bins) ? -1 : b;
    }
  }
  final out = Float32List(frames * _nc);
  final m = Float64List(bins), cs = Float64List(bins + 1), v = Float64List(bins);
  const w = 40;
  for (var t = 0; t < frames; t++) {
    for (var k = 0; k < bins; k++) {
      m[k] = sqrt(mag[t * bins + k]);
      cs[k + 1] = cs[k] + m[k];
    }
    for (var k = 0; k < bins; k++) {
      final lo = max(0, k - w), hi = min(bins, k + w + 1);
      final avg = (cs[hi] - cs[lo]) / (hi - lo);
      v[k] = max(0.0, m[k] - avg);
    }
    for (var c = 0; c < _nc; c++) {
      var s = 0.0;
      for (var h = 0; h < hs; h++) {
        final b = hb[c * hs + h];
        if (b < 0) continue;
        s += hw[h] * max(v[b - 1], max(v[b], v[b + 1]));
      }
      out[t * _nc + c] = s;
    }
  }
  return out;
}

/// شار طیفی: (همهٔ باندها، فقط باند بم تا حدود ۴۰۰ هرتز)
(Float64List, Float64List) _flux(Float32List x, int frames) {
  const bins = _no ~/ 2 + 1;
  final mag = _stft(x, _no, _ho, frames, bins);
  final all = Float64List(frames), low = Float64List(frames);
  for (var t = 1; t < frames; t++) {
    var a = 0.0, l = 0.0;
    for (var k = 0; k < 240; k++) {
      final d = log(1 + 100 * mag[t * bins + k]) - log(1 + 100 * mag[(t - 1) * bins + k]);
      if (d > 0) {
        a += d;
        if (k < 19) l += d;
      }
    }
    all[t] = a;
    low[t] = l;
  }
  return (all, low);
}

List<int> _peaks(Float64List f) {
  final n = f.length;
  final cs = Float64List(n + 1);
  var mx = 1e-9;
  for (var i = 0; i < n; i++) {
    cs[i + 1] = cs[i] + f[i];
    if (f[i] > mx) mx = f[i];
  }
  final out = <int>[];
  for (var j = 0; j < n; j++) {
    final lo = max(0, j - 20), hi = min(n, j + 21);
    final avg = (cs[hi] - cs[lo]) / (hi - lo);
    if (f[j] < 1.4 * avg + .08 * mx) continue;
    var top = true;
    for (var k = max(0, j - 3); k < min(n, j + 4); k++) {
      if (f[k] > f[j]) {
        top = false;
        break;
      }
    }
    if (!top) continue;
    if (out.isNotEmpty && j - out.last < 8) {
      if (f[j] > f[out.last]) out[out.length - 1] = j;
      continue;
    }
    out.add(j);
  }
  return out;
}

double _tOnset(int j) => (j * _ho + _no / 2) / sampleRate;
double _tPitch(int t) => (t * _hp + _np / 2) / sampleRate;

/// ویتربی روی نامزدهای زیر و بم؛ NaN یعنی بی‌صدا. (مسیر، مقیاس)
(Float64List, double) _viterbi(Float32List s, int nf, double lo, double hi, double bonus) {
  final i0 = max(0, ((lo - 40) / .25).ceil()), i1 = min(_nc - 1, ((hi - 40) / .25).floor());
  final fm = List<double>.generate(nf, (t) {
    var m = 0.0;
    for (var i = i0; i <= i1; i++) {
      if (s[t * _nc + i] > m) m = s[t * _nc + i];
    }
    return m;
  });
  final sorted = List<double>.from(fm)..sort();
  final g = (nf == 0 ? 1.0 : sorted[min(nf - 1, (nf * .95).floor())]) + 1e-9;
  final back = <List<int>>[];
  final pit = <List<double>>[];
  var prevS = <double>[0.0], prevP = <double>[double.nan], prevL = <double>[double.nan];
  final row = Float64List(i1 - i0 + 1);
  for (var t = 0; t < nf; t++) {
    for (var i = i0; i <= i1; i++) {
      final p = _candPitch(i);
      row[i - i0] = s[t * _nc + i] / g * (1 + bonus * (p - lo) / (hi - lo));
    }
    final cand = <int>[];
    for (var i = 0; i < row.length; i++) {
      if (row[i] < .15) continue;
      var top = true;
      for (var j = max(0, i - 2); j < min(row.length, i + 3); j++) {
        if (row[j] > row[i]) {
          top = false;
          break;
        }
      }
      if (top) cand.add(i);
    }
    cand.sort((a, b) => row[b].compareTo(row[a]));
    if (cand.length > 4) cand.removeRange(4, cand.length);

    final cs = <double>[], cp = <double>[], cl = <double>[];
    final cb = <int>[];
    var best = -1e9;
    var bi = 0;
    for (var j = 0; j < prevS.length; j++) {
      final v = prevS[j] - (prevP[j].isNaN ? 0 : .1);
      if (v > best) {
        best = v;
        bi = j;
      }
    }
    cs.add(best);
    cp.add(double.nan);
    cl.add(prevL[bi]);
    cb.add(bi);
    for (final i in cand) {
      final p = _candPitch(i + i0);
      best = -1e9;
      bi = 0;
      for (var j = 0; j < prevS.length; j++) {
        double v;
        if (!prevP[j].isNaN) {
          final d = (p - prevP[j]).abs();
          v = prevS[j] - (d <= .6 ? 0 : .8 * min(d, 12) / 12 + .05);
        } else {
          v = prevS[j] - .1;
          if (!prevL[j].isNaN) v -= .4 * min((p - prevL[j]).abs(), 12) / 12;
        }
        if (v > best) {
          best = v;
          bi = j;
        }
      }
      cs.add(best + row[i] - .3);
      cp.add(p);
      cl.add(p);
      cb.add(bi);
    }
    back.add(cb);
    pit.add(cp);
    prevS = cs;
    prevP = cp;
    prevL = cl;
  }
  final path = Float64List(nf);
  if (nf == 0) return (path, g);
  var j = 0;
  for (var k = 1; k < prevS.length; k++) {
    if (prevS[k] > prevS[j]) j = k;
  }
  for (var t = nf - 1; t >= 0; t--) {
    path[t] = pit[t][j];
    j = back[t][j];
  }
  return (path, g);
}

class _Note {
  _Note(this.a, this.b, this.s, this.p);
  double a, b; // ثانیه
  int s; // اندیس سیم
  double p; // زیر و بم تشخیص‌داده‌شده
}

/// آیا روی این زیر و بم، در لحظهٔ tj ضربهٔ تازه‌ای خورده است؟
bool _reattack(Float32List sal, int nf, double pitch, double tj) {
  final ci = ((pitch - 40) / .25).round();
  final lo = max(0, ci - 2), hi = min(_nc, ci + 3);
  final tt = ((tj * sampleRate - _np / 2) / _hp).round();
  final a = max(0, tt - 3), b = min(nf - 1, tt + 2);
  if (a >= b) return false;
  var before = 0.0, after = 0.0;
  for (var c = lo; c < hi; c++) {
    before = max(before, sal[a * _nc + c]);
    after = max(after, sal[b * _nc + c]);
  }
  return after > 1.5 * before + 1e-9;
}

List<_Note> _notes(Float64List path, List<_Str> strs, List<int> peaks, Float32List sal) {
  final nf = path.length;
  var q = List<int>.generate(nf, (t) => path[t].isNaN ? -1 : _snap(path[t], strs));
  // فیلتر مد روی ۵ فریم
  final qs = List<int>.from(q);
  for (var t = 0; t < nf; t++) {
    final cnt = <int, int>{};
    for (var k = max(0, t - 2); k < min(nf, t + 3); k++) {
      cnt[q[k]] = (cnt[q[k]] ?? 0) + 1;
    }
    var best = q[t], bc = cnt[q[t]] ?? 0;
    cnt.forEach((v, c) {
      if (c > bc) {
        bc = c;
        best = v;
      }
    });
    qs[t] = best;
  }
  q = qs;
  List<List<int>> runs() {
    final out = <List<int>>[];
    var s = 0;
    for (var t = 1; t <= q.length; t++) {
      if (t == q.length || q[t] != q[s]) {
        out.add([s, t, q[s]]);
        s = t;
      }
    }
    return out;
  }

  for (final r in runs()) {
    if (r[2] >= 0 && r[1] - r[0] < 3) {
      for (var t = r[0]; t < r[1]; t++) {
        q[t] = -1;
      }
    }
  }
  final rr = runs();
  for (var k = 1; k < rr.length - 1; k++) {
    if (rr[k][2] == -1 && rr[k][1] - rr[k][0] < 4 && rr[k - 1][2] == rr[k + 1][2] && rr[k - 1][2] >= 0) {
      for (var t = rr[k][0]; t < rr[k][1]; t++) {
        q[t] = rr[k - 1][2];
      }
    }
  }
  final ptimes = [for (final j in peaks) _tOnset(j)];
  final notes = <_Note>[];
  for (final r in runs()) {
    if (r[2] < 0) continue;
    final ts = _tPitch(r[0]), te = _tPitch(r[1] - 1) + _hp / sampleRate;
    final mid = path[(r[0] + r[1]) ~/ 2];
    final p = mid.isNaN ? strs[r[2]].pitch : mid;
    final cuts = <double>[ts];
    for (final tj in ptimes) {
      if (tj > ts + .14 && tj < te - .10 && _reattack(sal, nf, p, tj)) cuts.add(tj);
    }
    cuts.add(te);
    for (var k = 0; k + 1 < cuts.length; k++) {
      notes.add(_Note(cuts[k], cuts[k + 1], r[2], p));
    }
  }
  // شروع نت را به onset نزدیک بچسبان
  final snapped = <bool>[];
  for (final n in notes) {
    var bd = 1e9;
    var bt = n.a;
    for (final t in ptimes) {
      final d = (t - n.a).abs();
      if (d < bd) {
        bd = d;
        bt = t;
      }
    }
    if (bd <= .07) n.a = bt;
    snapped.add(bd <= .09);
  }
  // نتی که روی onset شروع نشده، پژواکِ نت قبلی است
  final kept = <_Note>[];
  for (var i = 0; i < notes.length; i++) {
    if (kept.isNotEmpty && ptimes.isNotEmpty && !snapped[i]) {
      kept.last.b = max(kept.last.b, notes[i].b);
    } else {
      kept.add(notes[i]);
    }
  }
  for (var i = 0; i + 1 < kept.length; i++) {
    kept[i].b = min(kept[i].b, kept[i + 1].a);
  }
  return [
    for (final n in kept)
      if (n.b - n.a > .04) n
  ];
}

/// شبکهٔ ریتم: E طول هشتم (ثانیه)، phi فاز، و جابه‌جایی آهستهٔ تمپو
class _Grid {
  _Grid(this.e, this.phi, this.dt, this.dd);
  double e, phi;
  final List<double> dt, dd;

  double drift(double t) {
    if (dt.isEmpty) return 0;
    if (t <= dt.first) return dd.first;
    if (t >= dt.last) return dd.last;
    var lo = 0, hi = dt.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) ~/ 2;
      if (dt[mid] <= t) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final u = (t - dt[lo]) / max(1e-9, dt[hi] - dt[lo]);
    return dd[lo] + (dd[hi] - dd[lo]) * u;
  }

  /// زمان -> شمارهٔ هشتم (اعشاری)
  double tau(double t) => (t - phi) / e - drift(t);

  /// شمارهٔ هشتم -> زمان
  double time(double tau) {
    final t0 = phi + tau * e;
    return phi + (tau + drift(t0)) * e;
  }
}

_Grid _fitGrid(List<double> t, List<double> s, int group) {
  if (t.length < 6) {
    return _Grid(.3, t.isEmpty ? 0 : t.first, [], []);
  }
  var total = 1e-9;
  for (final v in s) {
    total += v;
  }
  double mag(double period, bool phase) {
    var re = 0.0, im = 0.0;
    for (var i = 0; i < t.length; i++) {
      final a = 2 * pi * t[i] / period;
      re += s[i] * cos(a);
      im += s[i] * sin(a);
    }
    return phase ? atan2(im, re) : sqrt(re * re + im * im);
  }

  var bestScore = -1.0, e = .3;
  for (var bpm = 60.0; bpm <= 160.01; bpm += .25) {
    final p = 30 / bpm;
    final x = log(bpm / 105) / ln2 / .5;
    final sc = mag(p, false) / total + .5 * mag(group * p, false) / total + .12 * exp(-.5 * x * x);
    if (sc > bestScore) {
      bestScore = sc;
      e = p;
    }
  }
  var phi = e * mag(e, true) / (2 * pi);
  // رگرسیون وزنی برای دقیق‌تر شدن تمپو و فاز
  for (var it = 0; it < 4; it++) {
    var sw = 0.0, sk = 0.0, st = 0.0, skk = 0.0, skt = 0.0;
    var cnt = 0;
    for (var i = 0; i < t.length; i++) {
      final k = ((t[i] - phi) / e).roundToDouble();
      if (((t[i] - phi) / e - k).abs() >= .25) continue;
      final w = s[i];
      sw += w;
      sk += w * k;
      st += w * t[i];
      skk += w * k * k;
      skt += w * k * t[i];
      cnt++;
    }
    if (cnt < 4) break;
    final den = sw * skk - sk * sk;
    if (den.abs() < 1e-9) break;
    final ne = (sw * skt - sk * st) / den;
    final nphi = (st - ne * sk) / sw;
    if (ne < 30 / 165 || ne > 30 / 55) break;
    e = ne;
    phi = nphi;
  }
  // انحراف آهستهٔ تمپو (میانگین دایره‌ای باقیمانده در ±۳ ثانیه)
  final r = [
    for (var i = 0; i < t.length; i++) (t[i] - phi) / e - ((t[i] - phi) / e).roundToDouble()
  ];
  final dd = <double>[];
  var lo = 0, hi = 0;
  for (var i = 0; i < t.length; i++) {
    while (t[i] - t[lo] > 3) {
      lo++;
    }
    while (hi < t.length && t[hi] - t[i] <= 3) {
      hi++;
    }
    var re = 0.0, im = 0.0;
    for (var j = lo; j < hi; j++) {
      re += s[j] * cos(2 * pi * r[j]);
      im += s[j] * sin(2 * pi * r[j]);
    }
    dd.add(atan2(im, re) / (2 * pi));
  }
  return _Grid(e, phi, List<double>.from(t), dd);
}

/// رویداد روی شبکه: شروع و طول بر حسب شانزدهم؛ s = -1 یعنی سکوت
class _Ev {
  _Ev(this.start, this.dur, this.s);
  int start, dur, s;
}

/// نت‌ها را روی شبکه می‌نشاند؛ فاصله‌های خالی سکوت می‌شوند.
List<_Ev> _quantize(List<_Note> notes, _Grid g) {
  final starts = <int>[], ends = <int>[], idx = <int>[];
  for (final n in notes) {
    final gs = (g.tau(n.a) * 2).round();
    final ge = (g.tau(n.b) * 2).round();
    if (starts.isNotEmpty && gs <= starts.last) continue;
    starts.add(gs);
    ends.add(max(ge, gs + 1));
    idx.add(n.s);
  }
  final out = <_Ev>[];
  for (var i = 0; i < starts.length; i++) {
    final gap = i + 1 < starts.length ? starts[i + 1] - starts[i] : ends[i] - starts[i];
    final ring = max(1, ends[i] - starts[i]);
    if (i + 1 < starts.length && gap - ring >= 2) {
      out.add(_Ev(starts[i], ring, idx[i]));
      out.add(_Ev(starts[i] + ring, gap - ring, -1));
    } else {
      out.add(_Ev(starts[i], max(1, gap), idx[i]));
    }
  }
  return out;
}

List<_Ev> _shift(List<_Ev> evs, int by) => [for (final e in evs) _Ev(e.start + by, e.dur, e.s)];

/// پرکردن شکاف‌ها با سکوت از 0 تا total
List<_Ev> _fill(List<_Ev> evs, int total) {
  final out = <_Ev>[];
  var at = 0;
  for (final e in evs) {
    if (e.start >= total) break;
    if (e.start > at) out.add(_Ev(at, e.start - at, -1));
    final d = min(e.dur, total - e.start);
    out.add(_Ev(e.start, d, e.s));
    at = e.start + d;
  }
  if (at < total) out.add(_Ev(at, total - at, -1));
  return out;
}

class _Meter {
  _Meter(this.beats, this.beatType)
      : compound = beatType == 8 && beats % 3 == 0,
        barUnits = beatType == 8 ? beats * 2 : beats * 4;
  final int beats, beatType, barUnits;
  final bool compound;
  int get beatUnits => compound ? 6 : 4;
  int get group => compound ? 3 : 2;
}

_Meter _parseMeter(String m) {
  final p = m.split('/');
  final b = int.tryParse(p.first) ?? 6, t = int.tryParse(p.last) ?? 8;
  if (t != 4 && t != 8) return _Meter(6, 8);
  return _Meter(max(1, b), t);
}

const _allowed = [16, 12, 8, 6, 4, 3, 2, 1];
const _types = {16: 'whole', 12: 'half', 8: 'half', 6: 'quarter', 4: 'quarter', 3: 'eighth', 2: 'eighth', 1: '16th'};

String _alterText(double a) => a == a.roundToDouble() ? '${a.toInt()}' : '$a';

String _noteXml(_Str? s, int dur, bool tieStop, bool tieStart) {
  final b = StringBuffer('<note>');
  if (s == null) {
    b.write('<rest/>');
  } else {
    final off = s.pitch - (12 * (s.oct + 1) + _semi[s.n]);
    b.write('<pitch><step>${'CDEFGAB'[s.n]}</step>');
    if (off != 0) b.write('<alter>${_alterText(off)}</alter>');
    b.write('<octave>${s.oct}</octave></pitch>');
  }
  b.write('<duration>$dur</duration>');
  if (tieStop) b.write('<tie type="stop"/>');
  if (tieStart) b.write('<tie type="start"/>');
  b.write('<voice>1</voice><type>${_types[dur]}</type>');
  if (dur == 12 || dur == 6 || dur == 3) b.write('<dot/>');
  if (s != null) {
    final off = s.pitch - (12 * (s.oct + 1) + _semi[s.n]);
    final acc = off == -1 ? 'flat' : off == -.5 ? 'quarter-flat' : off == .5 ? 'quarter-sharp' : off == 1 ? 'sharp' : null;
    if (acc != null) b.write('<accidental>$acc</accidental>');
  }
  if (tieStop || tieStart) {
    b.write('<notations>');
    if (tieStop) b.write('<tied type="stop"/>');
    if (tieStart) b.write('<tied type="start"/>');
    b.write('</notations>');
  }
  b.write('</note>');
  return '$b';
}

String _partXml(String id, String name, bool bass, List<_Ev> evs, List<_Str> strs, _Meter m, int bars, int bpm) {
  final out = StringBuffer('<part id="$id">');
  final full = _fill(evs, bars * m.barUnits);
  var k = 0;
  var carry = 0; // بخش باقی‌ماندهٔ رویداد از میزان قبل
  var carryS = -1;
  for (var bar = 0; bar < bars; bar++) {
    out.write('<measure number="${bar + 1}">');
    if (bar == 0) {
      out.write('<attributes><divisions>4</divisions><key><fifths>0</fifths></key>'
          '<time><beats>${m.beats}</beats><beat-type>${m.beatType}</beat-type></time>'
          '<clef><sign>${bass ? 'F' : 'G'}</sign><line>${bass ? 4 : 2}</line></clef></attributes>');
      if (id == 'P1') {
        out.write('<direction placement="above"><direction-type><metronome><beat-unit>quarter</beat-unit>'
            '<per-minute>$bpm</per-minute></metronome></direction-type><sound tempo="$bpm"/></direction>');
      }
    }
    var left = m.barUnits;
    while (left > 0) {
      int s, d;
      var cont = false;
      if (carry > 0) {
        s = carryS;
        d = carry;
        carry = 0;
        cont = true;
      } else {
        s = full[k].s;
        d = full[k].dur;
        k++;
      }
      final here = min(d, left);
      if (d > here) {
        carry = d - here;
        carryS = s;
      }
      final tieIn = cont && s >= 0, tieOut = carry > 0 && s >= 0;
      var rest = here;
      var first = true;
      while (rest > 0) {
        final piece = _allowed.firstWhere((a) => a <= rest);
        rest -= piece;
        final stop = s >= 0 && (tieIn || !first);
        final start = s >= 0 && (tieOut || rest > 0);
        out.write(_noteXml(s >= 0 ? strs[s] : null, piece, stop, start));
        first = false;
      }
      left -= here;
    }
    out.write('</measure>');
  }
  out.write('</part>');
  return '<score-part id="$id"><part-name>$name</part-name></score-part>|$out';
}

/// ریشهٔ همراهی: سه نت قوی بین ملودی و باس در هر ضرب، به‌صورت آرپژ
List<_Ev> _accompany(Float32List sal, int nf, double g, _Grid grid, _Meter m, int bars, int shift, int arp, List<_Str> strs) {
  final out = <_Ev>[];
  if (arp == 0 || nf == 0) return out;
  final beats = bars * m.barUnits ~/ m.beatUnits;
  for (var b = 0; b < beats; b++) {
    final u0 = b * m.beatUnits, u1 = u0 + m.beatUnits;
    final t0 = grid.time((u0 + shift) / 2), t1 = grid.time((u1 + shift) / 2);
    final f0 = max(0, ((t0 * sampleRate - _np / 2) / _hp).round());
    final f1 = min(nf - 1, ((t1 * sampleRate - _np / 2) / _hp).round());
    if (f1 < f0) continue;
    // ۲۴ رده (نیم‌پرده) در بازهٔ ۵۲ تا ۷۷
    final cls = Float64List(24);
    for (var f = f0; f <= f1; f++) {
      final fm = Float64List(24);
      for (var c = 48; c <= 148; c++) {
        final p = _candPitch(c);
        final k = (p * 2).round() % 24;
        if (sal[f * _nc + c] > fm[k]) fm[k] = sal[f * _nc + c].toDouble();
      }
      for (var k = 0; k < 24; k++) {
        cls[k] += fm[k] / (f1 - f0 + 1);
      }
    }
    final order = List<int>.generate(24, (i) => i)..sort((a, c) => cls[c].compareTo(cls[a]));
    final pick = <int>[];
    for (final k in order) {
      if (pick.length == 3) break;
      if (cls[k] < .3 * g) break;
      if (pick.isNotEmpty && cls[k] < .35 * cls[pick.first]) break;
      if (pick.every((q) => min((q - k).abs(), 24 - (q - k).abs()) >= 2)) pick.add(k);
    }
    if (pick.isEmpty) continue;
    final tones = <int>[];
    for (final k in pick) {
      var p = k / 2;
      while (p < 55) {
        p += 12;
      }
      while (p >= 67) {
        p -= 12;
      }
      final s = _snap(p, strs);
      if (!tones.contains(s)) tones.add(s);
    }
    tones.sort((a, c) => strs[a].pitch.compareTo(strs[c].pitch));
    final pat = m.compound ? (arp == 1 ? const [0, 1, 2] : const [0, 2, 1]) : (arp == 1 ? const [0, 1, 2, 1] : const [0, 2, 1, 2]);
    for (var u = u0; u < u1; u += 2) {
      final e = m.compound ? (u - u0) ~/ 2 : (u % m.barUnits) ~/ 2;
      out.add(_Ev(u, 2, tones[pat[e % pat.length] % tones.length]));
    }
  }
  return out;
}

/// ملودی / باس را از بالاترین / پایین‌ترین صدا می‌گیرد و با شبکه می‌سنجد.
/// args: (نمونه‌ها، انحراف نت‌ها در کوک فعلی، وزن مثل «6/8»، آرپژ: ۰ ندارد، ۱ بالا، ۲ شکسته)
/// خروجی: (متن نت برنامه برای نواختن، MusicXML سه‌خطی)
(String, String) transcribeAll((Float32List, List<double>, String, int) args) {
  var (x, off, meterText, arp) = args;
  if (x.length > sampleRate * _maxSeconds) x = x.sublist(0, sampleRate * _maxSeconds);
  if (x.length < _np * 2) return ('', '');
  var peak = 0.0;
  for (var i = 0; i < x.length; i += 7) {
    if (x[i].abs() > peak) peak = x[i].abs();
  }
  if (peak < 1e-4) return ('', '');

  final strs = _reachable(off);
  final m = _parseMeter(meterText);
  final nfp = (x.length - _np) ~/ _hp + 1;
  final nfo = (x.length - _no) ~/ _ho + 1;

  final sal = _salience(x, nfp);
  final (fa, fl) = _flux(x, nfo);
  final pa = _peaks(fa), pl = _peaks(fl);

  final (melodyPath, g) = _viterbi(sal, nfp, 52, 90, .35);
  final (bassPath, _) = _viterbi(sal, nfp, 38, 59, 0);
  final melody = _notes(melodyPath, strs, pa, sal);
  final bassNotes = _notes(bassPath, strs, pl, sal);
  if (melody.isEmpty) return ('', '');

  // شبکهٔ ریتم از همهٔ onsetها
  final times = [for (final j in pa) _tOnset(j)];
  final strength = [for (final j in pa) fa[j]];
  final grid = _fitGrid(times, strength, m.group);
  final bpm = (30 / grid.e).round().clamp(40, 160).toInt();

  var mel = _quantize(melody, grid);
  var bas = _quantize(bassNotes, grid);

  // محل خط میزان: جایی که ضربه‌های (به‌ویژه باس) بیشتر می‌افتد
  final score = List<double>.filled(m.barUnits, 0);
  for (final e in mel) {
    if (e.s >= 0) score[e.start % m.barUnits] += 1;
  }
  for (final e in bas) {
    if (e.s >= 0) score[e.start % m.barUnits] += 2;
  }
  var phase = 0;
  for (var j = 2; j < m.barUnits; j += 2) {
    if (score[j] > score[phase]) phase = j;
  }
  var first = mel.firstWhere((e) => e.s >= 0).start;
  for (final e in bas) {
    if (e.s >= 0) first = min(first, e.start);
  }
  final barStart = ((first - phase) / m.barUnits).floor() * m.barUnits + phase;
  mel = _shift(mel, -barStart);
  bas = _shift(bas, -barStart);
  mel = [for (final e in mel) if (e.start >= 0) e];
  bas = [for (final e in bas) if (e.start >= 0) e];

  var end = 0;
  for (final e in [...mel, ...bas]) {
    end = max(end, e.start + e.dur);
  }
  final bars = max(1, min(1500, (end / m.barUnits).ceil()));
  final acc = _accompany(sal, nfp, g, grid, m, bars, barStart, arp, strs);

  // متن نت برنامه (فقط ملودی؛ سکوت اول حذف می‌شود)
  final words = <String>['=$bpm'];
  final line = _fill(mel, bars * m.barUnits);
  var lead = true;
  for (final e in line) {
    if (e.s < 0 && lead) continue;
    lead = false;
    final b = e.dur / 4;
    final name = e.s < 0 ? '-' : _names[strs[e.s].n] + (strs[e.s].r == 0 ? '_' : strs[e.s].r == 2 ? '+' : '');
    words.add(b == 1 ? name : '$name:$b');
  }
  while (words.length > 1 && words.last.startsWith('-')) {
    words.removeLast();
  }

  final parts = [
    _partXml('P1', 'Melody', false, mel, strs, m, bars, bpm),
    _partXml('P2', 'Accompaniment', false, acc, strs, m, bars, bpm),
    _partXml('P3', 'Bass', true, bas, strs, m, bars, bpm),
  ];
  final xml = '<?xml version="1.0" encoding="UTF-8"?>'
      '<score-partwise version="3.1"><work><work-title>Santur draft</work-title></work>'
      '<part-list>${parts.map((p) => p.split('|').first).join()}</part-list>'
      '${parts.map((p) => p.substring(p.indexOf('|') + 1)).join()}</score-partwise>';
  return (words.join(' '), xml);
}

/// args: (نمونه‌ها، انحراف نت‌ها در کوک فعلی) -> متن نت (۶/۸، بدون همراهی)
String transcribe((Float32List, List<double>) args) =>
    transcribeAll((args.$1, args.$2, '6/8', 0)).$1;

/// امتیاز F1 نت‌ها. هر نت: (شروع بر حسب ثانیه، شمارهٔ MIDI).
/// برای F1 فقط‌ onset، [checkPitch] را false بده.
double noteF1(List<(double, double)> found, List<(double, double)> truth,
    {double tol = .07, double pitchTol = .6, bool checkPitch = true}) {
  final used = <int>{};
  var tp = 0;
  for (final f in found) {
    for (var k = 0; k < truth.length; k++) {
      if (used.contains(k)) continue;
      if ((f.$1 - truth[k].$1).abs() <= tol && (!checkPitch || (f.$2 - truth[k].$2).abs() <= pitchTol)) {
        used.add(k);
        tp++;
        break;
      }
    }
  }
  if (found.isEmpty || truth.isEmpty || tp == 0) return 0;
  final p = tp / found.length, r = tp / truth.length;
  return 2 * p * r / (p + r);
}
