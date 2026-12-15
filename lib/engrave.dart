import 'dart:math';
import 'package:flutter/material.dart';
import 'sheet.dart';

// حکاکی نت: رسم حامل، کلید، علامت‌ها، نت‌ها، سکوت‌ها و خط اتصال مثل برنامه‌های نت‌نویسی

class SheetRest {
  SheetRest(this.at, this.dur, this.voice, this.bar);
  final double at, dur;
  final int voice, bar;
}

class Score {
  Score(this.notes, this.rests, this.barStarts, this.fifths, this.beats, this.beatType);
  final List<SheetNote> notes;
  final List<SheetRest> rests;
  final List<double> barStarts; // start of every measure, in quarter notes
  final int fifths, beats, beatType;
  final tempos = <double, double>{}; // beat -> bpm (from <sound tempo>)
  final dynamics = <(double, double)>[]; // (beat, velocity 0..1)
  final wedges = <(double, String)>[]; // (beat, crescendo | diminuendo | stop)
}

/// Alteration that the key signature gives to a note letter (0 = دو … 6 = سی).
int keyAlter(int n, int fifths) {
  const sharps = [3, 0, 4, 1, 5, 2, 6], flats = [6, 2, 5, 1, 4, 0, 3];
  if (fifths > 0) return sharps.take(fifths).contains(n) ? 1 : 0;
  if (fifths < 0) return flats.take(-fifths).contains(n) ? -1 : 0;
  return 0;
}

const _flatPos = [34, 37, 33, 36, 32, 35, 31];
const _sharpPos = [38, 35, 39, 36, 33, 37, 34];

double _base(double d) {
  var b = 4.0;
  while (b > d + 1e-6 && b > .0625) {
    b /= 2;
  }
  return b;
}

class _Ev {
  _Ev(this.at, this.voice);
  final double at;
  final int voice;
  final notes = <SheetNote>[];
  SheetRest? rest;
  double dur = 0, px = 0, top = 0;
  bool up = true, multi = false;
}

class _Beam {
  final evs = <_Ev>[];
}

class _Bar {
  _Bar(this.index, this.start, this.len);
  final int index;
  final double start, len;
  final evs = <_Ev>[];
  final beams = <_Beam>[];
  final slots = <double>[];
  final pads = <double>[];
  double x = 0, w = 0, scale = 1;
  double get natural => 1.4 + slots.fold(0.0, (a, b) => a + b) + .8;
}

class _Layout {
  _Layout(this.s, this.left, this.avail);
  final double s, left, avail;
  final systems = <List<_Bar>>[];
  final pos = <SheetNote, Offset>{};
  final accs = <SheetNote, int>{};
  double height = 0;
  double yTop(int i) => (i * 22 + 9) * s;
}

_Layout _layout(Score sc, double width, double s) {
  final lay = _Layout(s, s, width - 2 * s);
  final nb = sc.barStarts.length;
  final tail = sc.notes.fold<double>(0.0, (a, n) => max(a, n.at + n.dur));
  final barLen = sc.beats * 4 / sc.beatType;
  final beatLen = sc.beatType >= 8 ? (sc.beats % 3 == 0 ? 1.5 : 1.0) : 4.0 / sc.beatType;
  final bars = <_Bar>[];
  for (var i = 0; i < max(nb, 1); i++) {
    final start = i < nb ? sc.barStarts[i] : 0.0;
    final end = i + 1 < nb ? sc.barStarts[i + 1] : max(tail, start + barLen);
    bars.add(_Bar(i, start, end - start));
  }
  final map = <String, _Ev>{};
  _Ev evOf(int bar, int voice, double at) {
    final b = bars[min(bar, bars.length - 1)];
    final a = double.parse(at.toStringAsFixed(3));
    return map.putIfAbsent('${b.index}|$voice|$a', () {
      final e = _Ev(a, voice);
      b.evs.add(e);
      return e;
    });
  }

  for (final n in sc.notes) {
    final e = evOf(n.bar, n.voice, n.at);
    e.notes.add(n);
    e.dur = e.dur == 0 ? n.dur : min(e.dur, n.dur);
  }
  for (final r in sc.rests) {
    final e = evOf(r.bar, r.voice, r.at);
    e.rest = r;
    e.dur = r.dur;
  }
  for (final b in bars) {
    b.evs.sort((a, c) => a.at.compareTo(c.at));
    final voices = {for (final e in b.evs) e.voice};
    for (final e in b.evs) {
      e.multi = voices.length > 1;
      if (e.notes.isNotEmpty) {
        final avg = e.notes.fold<double>(0, (a, n) => a + n.d) / e.notes.length;
        e.up = e.multi ? e.voice.isOdd : avg < 34;
      }
    }
    // accidentals: only when the note differs from key signature / earlier note in the bar
    final state = <int, int>{};
    final ordered = [for (final e in b.evs) ...e.notes]..sort((a, c) => a.at.compareTo(c.at));
    for (final n in ordered) {
      final have = state[n.d] ?? keyAlter(n.n, sc.fifths);
      if (n.alter != have) lay.accs[n] = n.alter;
      state[n.d] = n.alter;
    }
    // beams: consecutive short notes of one voice inside one beat
    int beat(double at) => ((at - b.start + 1e-6) / beatLen).floor();
    for (final v in voices) {
      _Beam? cur;
      _Ev? prev;
      void close() {
        if (cur != null && cur!.evs.length > 1) {
          final avg = cur!.evs.expand((e) => e.notes).fold<double>(0, (a, n) => a + n.d) /
              cur!.evs.expand((e) => e.notes).length;
          final up = voices.length > 1 ? v.isOdd : avg < 34;
          for (final e in cur!.evs) {
            e.up = up;
          }
          b.beams.add(cur!);
        }
        cur = null;
      }

      for (final e in b.evs.where((e) => e.voice == v)) {
        final ok = e.notes.isNotEmpty && _base(e.dur) <= .5 + 1e-6;
        final join = ok && cur != null && prev != null && (prev.at + prev.dur - e.at).abs() < .02 && beat(prev.at) == beat(e.at);
        if (join) {
          cur!.evs.add(e);
        } else {
          close();
          if (ok) cur = _Beam()..evs.add(e);
        }
        prev = e;
      }
      close();
    }
    final on = {for (final e in b.evs) e.at}.toList()..sort();
    for (var i = 0; i < on.length; i++) {
      final gap = max(.125, (i + 1 < on.length ? on[i + 1] : b.start + b.len) - on[i]);
      final acc = b.evs.any((e) => e.at == on[i] && e.notes.any(lay.accs.containsKey));
      b.pads.add(acc ? 1.4 : 0);
      b.slots.add(2.6 + 2.0 * sqrt(gap) + (acc ? 1.4 : 0));
    }
  }
  // systems
  final keyW = sc.fifths.abs() * 1.25 + (sc.fifths != 0 ? .8 : 0);
  final availS = lay.avail / s;
  var i = 0;
  while (i < bars.length) {
    final head = 3.8 + keyW + (i == 0 ? 3.2 : 0);
    var sum = 0.0;
    final sys = <_Bar>[];
    while (i < bars.length && (sys.isEmpty || head + sum + bars[i].natural <= availS)) {
      sys.add(bars[i]);
      sum += bars[i].natural;
      i++;
    }
    final fit = (i >= bars.length && head + sum < availS * .7) ? 1.0 : (availS - head) / sum;
    var x = head;
    for (final b in sys) {
      b.x = x;
      b.scale = fit;
      b.w = b.natural * fit;
      x += b.w;
    }
    lay.systems.add(sys);
  }
  for (var si = 0; si < lay.systems.length; si++) {
    final top = lay.yTop(si);
    for (final b in lay.systems[si]) {
      final on = {for (final e in b.evs) e.at}.toList()..sort();
      for (final e in b.evs) {
        final k = on.indexOf(e.at);
        final before = b.slots.take(k).fold(0.0, (a, c) => a + c);
        e.top = top;
        e.px = lay.left + (b.x + (1.4 + before + b.pads[k] + .7) * b.scale) * s;
        if (e.rest != null && e.dur >= b.len - .05) e.px = lay.left + (b.x + b.w / 2) * s;
        for (final n in e.notes) {
          lay.pos[n] = Offset(e.px, top + 4 * s - (n.d - 30) * s / 2);
        }
      }
    }
  }
  lay.height = lay.systems.length * 22 * s + 4 * s;
  return lay;
}

class ScoreView extends StatefulWidget {
  const ScoreView({
    super.key,
    required this.score,
    required this.current,
    required this.names,
    required this.label,
    required this.rev,
    required this.onTap,
    required this.onLayout,
  });
  final Score score;
  final SheetNote? current;
  final bool names;
  final String Function(SheetNote) label;
  final int rev;
  final void Function(SheetNote) onTap;
  final void Function(Map<SheetNote, Offset>, double) onLayout;
  @override
  State<ScoreView> createState() => _ScoreViewState();
}

class _ScoreViewState extends State<ScoreView> {
  _Layout? lay;
  double w = 0;
  int rev = -1;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth;
        if (lay == null || w != width || rev != widget.rev) {
          lay = _layout(widget.score, width, (width / 90).clamp(7.0, 12.0));
          w = width;
          rev = widget.rev;
          final l = lay!;
          WidgetsBinding.instance.addPostFrameCallback((_) => widget.onLayout(l.pos, l.s));
        }
        final l = lay!;
        return GestureDetector(
          onTapUp: (d) {
            SheetNote? best;
            var dist = l.s * 1.6;
            l.pos.forEach((n, p) {
              final v = (p - d.localPosition).distance;
              if (v < dist) {
                dist = v;
                best = n;
              }
            });
            if (best != null) widget.onTap(best!);
          },
          child: CustomPaint(
            size: Size(width, l.height),
            painter: _ScorePainter(l, widget.score, widget.current, widget.names, widget.label),
          ),
        );
      });
}

class _ScorePainter extends CustomPainter {
  _ScorePainter(this.lay, this.sc, this.current, this.names, this.label);
  final _Layout lay;
  final Score sc;
  final SheetNote? current;
  final bool names;
  final String Function(SheetNote) label;

  double get s => lay.s;
  Paint stroke(double w) => Paint()
    ..color = Colors.black
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.0, w * s)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Paint get fill => Paint()..color = Colors.black;

  void text(Canvas c, String t, Offset at, double size, Color col, {bool bold = false, bool halo = false}) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(
              color: col,
              fontSize: size,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
              height: 1,
              shadows: halo ? const [Shadow(color: Colors.white, blurRadius: 2), Shadow(color: Colors.white, blurRadius: 3)] : null)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, tp.height / 2));
  }

  Offset o(Offset p, double x, double y) => p + Offset(x * s, y * s);

  void clef(Canvas c, Offset p) {
    final spine = Path()
      ..moveTo(p.dx + .1 * s, p.dy - 4.3 * s)
      ..cubicTo(p.dx, p.dy - s, p.dx - .1 * s, p.dy + 2 * s, p.dx - .1 * s, p.dy + 3 * s)
      ..cubicTo(p.dx - .1 * s, p.dy + 4 * s, p.dx - 1.2 * s, p.dy + 4 * s, p.dx - 1.1 * s, p.dy + 3.2 * s);
    final loop = Path()
      ..moveTo(p.dx + .1 * s, p.dy - 4.3 * s)
      ..cubicTo(p.dx + 1.5 * s, p.dy - 3.6 * s, p.dx + 1.4 * s, p.dy - 1.8 * s, p.dx, p.dy - .8 * s)
      ..cubicTo(p.dx - 1.6 * s, p.dy + .1 * s, p.dx - s, p.dy + 2 * s, p.dx + .5 * s, p.dy + 1.9 * s)
      ..cubicTo(p.dx + 1.6 * s, p.dy + 1.8 * s, p.dx + 1.6 * s, p.dy + .2 * s, p.dx + .5 * s, p.dy)
      ..cubicTo(p.dx - .4 * s, p.dy - .1 * s, p.dx - .5 * s, p.dy + 1.1 * s, p.dx + .1 * s, p.dy + 1.2 * s);
    c.drawPath(spine, stroke(.22));
    c.drawPath(loop, stroke(.28));
  }

  void line(Canvas c, Offset p, double x0, double y0, double x1, double y1, double w) =>
      c.drawLine(o(p, x0, y0), o(p, x1, y1), stroke(w));

  void flat(Canvas c, Offset p) {
    line(c, p, 0, -2.6, 0, .45, .16);
    final bowl = Path()
      ..moveTo(p.dx, p.dy + .45 * s)
      ..cubicTo(p.dx + .9 * s, p.dy - .05 * s, p.dx + 1.15 * s, p.dy - .75 * s, p.dx + .55 * s, p.dy - s)
      ..cubicTo(p.dx + .2 * s, p.dy - 1.1 * s, p.dx + .05 * s, p.dy - .8 * s, p.dx, p.dy - .55 * s);
    c.drawPath(bowl, stroke(.2));
  }

  void sharp(Canvas c, Offset p) {
    line(c, p, -.32, -1.4, -.32, 1.5, .12);
    line(c, p, .32, -1.6, .32, 1.3, .12);
    line(c, p, -.7, .45, .7, -.15, .34);
    line(c, p, -.7, -.55, .7, -1.15, .34);
  }

  void natural(Canvas c, Offset p) {
    line(c, p, -.35, -1.6, -.35, .7, .12);
    line(c, p, .35, -.7, .35, 1.6, .12);
    line(c, p, -.35, -.45, .35, -.75, .3);
    line(c, p, -.35, .75, .35, .45, .3);
  }

  void head(Canvas c, Offset p, Color col, bool hollow, bool whole) {
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(-.35);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: (whole ? 1.6 : 1.3) * s, height: .92 * s), Paint()..color = col);
    if (hollow) {
      c.rotate(whole ? 1.0 : -.3);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: (whole ? .8 : 1.0) * s, height: .4 * s), Paint()..color = Colors.white);
    }
    c.restore();
  }

  void flags(Canvas c, double sx, double tip, bool up, int count) {
    final m = up ? 1.0 : -1.0;
    for (var k = 0; k < count; k++) {
      final t = tip + m * k * 1.1 * s;
      final p = Path()
        ..moveTo(sx, t)
        ..cubicTo(sx, t + m * 1.2 * s, sx + 1.6 * s, t + m * 1.2 * s, sx + 1.2 * s, t + m * 3 * s);
      c.drawPath(p, stroke(.34));
    }
  }

  void rest(Canvas c, _Ev e) {
    final base = _base(e.dur);
    final whole = e.dur >= 4 - 1e-6 || (e.rest != null && base >= 4);
    final cy = e.top + 2 * s + (e.multi ? (e.voice.isOdd ? -1.2 : 1.2) * s : 0);
    final p = Offset(e.px, cy);
    if (whole || base >= 4) {
      c.drawRect(Rect.fromLTWH(p.dx - .75 * s, e.top + s, 1.5 * s, .5 * s), fill);
    } else if (base >= 2) {
      c.drawRect(Rect.fromLTWH(p.dx - .75 * s, e.top + 1.5 * s, 1.5 * s, .5 * s), fill);
    } else if (base >= 1) {
      final z = Path()
        ..moveTo(p.dx - .2 * s, p.dy - 1.5 * s)
        ..lineTo(p.dx + .45 * s, p.dy - .7 * s)
        ..lineTo(p.dx - .25 * s, p.dy)
        ..lineTo(p.dx + .4 * s, p.dy + .8 * s)
        ..cubicTo(p.dx - .5 * s, p.dy + .55 * s, p.dx - .6 * s, p.dy + 1.5 * s, p.dx + .1 * s, p.dy + 1.9 * s);
      c.drawPath(z, stroke(.3));
    } else {
      final n = base <= .25 ? 2 : 1;
      for (var k = 0; k < n; k++) {
        final q = Offset(p.dx + k * -.45 * s, p.dy - .6 * s + k * 1.3 * s);
        c.drawCircle(q + Offset(-.3 * s, 0), .38 * s, fill);
        c.drawLine(q + Offset(.5 * s, -.3 * s), q + Offset(-.2 * s + (n - 1 - k) * 0, 1.6 * s + (n - 1 - k) * 1.0 * s), stroke(.2));
      }
    }
    if (e.dur > base * 1.25) c.drawCircle(Offset(p.dx + 1.1 * s, p.dy - .5 * s), .22 * s, fill);
  }

  double yOf(_Ev e, int d) => e.top + 4 * s - (d - 30) * s / 2;

  void note(Canvas c, _Ev e, bool beamed) {
    final ns = [...e.notes]..sort((a, b) => a.d.compareTo(b.d));
    final base = _base(e.dur), dotted = e.dur > base * 1.25;
    final whole = base >= 4, hollow = base >= 2;
    final disp = List<bool>.filled(ns.length, false);
    if (e.up) {
      for (var i = 1; i < ns.length; i++) {
        disp[i] = !disp[i - 1] && ns[i].d - ns[i - 1].d == 1;
      }
    } else {
      for (var i = ns.length - 2; i >= 0; i--) {
        disp[i] = !disp[i + 1] && ns[i + 1].d - ns[i].d == 1;
      }
    }
    for (var i = 0; i < ns.length; i++) {
      final n = ns[i];
      final px = e.px + (disp[i] ? (e.up ? 1.2 : -1.2) * s : 0), py = yOf(e, n.d);
      for (var l = 28; l >= n.d; l -= 2) {
        c.drawLine(Offset(px - 1.1 * s, yOf(e, l)), Offset(px + 1.1 * s, yOf(e, l)), stroke(.13));
      }
      for (var l = 40; l <= n.d; l += 2) {
        c.drawLine(Offset(px - 1.1 * s, yOf(e, l)), Offset(px + 1.1 * s, yOf(e, l)), stroke(.13));
      }
      if (n == current) {
        // note being played: bright glow + ring so it is easy to follow
        c.drawCircle(Offset(px, py), 2.6 * s, Paint()..color = const Color(0x33FFC107));
        c.drawCircle(Offset(px, py), 1.8 * s, Paint()..color = const Color(0xAAFFC107));
        c.drawCircle(
            Offset(px, py),
            1.8 * s,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .35 * s
              ..color = const Color(0xFFFF6F00));
      }
      head(c, Offset(px, py), n.color, hollow, whole);
      final a = lay.accs[n];
      if (a != null) {
        final ap = Offset(px - 1.9 * s, py);
        if (a < 0) {
          flat(c, ap);
        } else if (a > 0) {
          sharp(c, ap);
        } else {
          natural(c, ap);
        }
      }
      if (dotted) c.drawCircle(Offset(px + 1.3 * s, py + (n.d.isEven ? -.5 * s : 0)), .22 * s, fill);
      if (names) {
        text(c, label(n), Offset(px, py + (e.up ? 1.9 : -1.9) * s), max(8.0, s * 1.35), n.color, bold: true, halo: true);
      }
    }
    if (whole || beamed) return;
    final top = yOf(e, ns.last.d), bot = yOf(e, ns.first.d), mid = e.top + 2 * s;
    final sx = e.px + (e.up ? .6 : -.6) * s;
    final tip = e.up ? min(top - 3.5 * s, mid) : max(bot + 3.5 * s, mid);
    c.drawLine(Offset(sx, e.up ? bot : top), Offset(sx, tip), stroke(.13));
    if (base <= .5 + 1e-6) flags(c, sx, tip, e.up, base <= .125 ? 3 : base <= .25 ? 2 : 1);
  }

  void beam(Canvas c, _Beam bm) {
    final evs = bm.evs, up = evs.first.up, m = up ? 1.0 : -1.0;
    int hi(_Ev e) => e.notes.map((n) => n.d).reduce(max);
    int lo(_Ev e) => e.notes.map((n) => n.d).reduce(min);
    double sx(_Ev e) => e.px + (up ? .6 : -.6) * s;
    double edge(_Ev e) => yOf(e, up ? hi(e) : lo(e));
    final x0 = sx(evs.first), x1 = sx(evs.last);
    var y0 = edge(evs.first) - m * 3.5 * s;
    final y1o = edge(evs.last) - m * 3.5 * s;
    var y1 = y0 + ((y1o - y0) * .6).clamp(-1.4 * s, 1.4 * s);
    double at(double x) => y0 + (y1 - y0) * (x - x0) / (x1 - x0);
    var shift = 0.0;
    for (final e in evs) {
      final need = edge(e) - m * 3.0 * s - at(sx(e));
      shift = up ? min(shift, need) : max(shift, need);
    }
    y0 += shift;
    y1 += shift;
    for (final e in evs) {
      final far = yOf(e, up ? lo(e) : hi(e));
      c.drawLine(Offset(sx(e), far), Offset(sx(e), at(sx(e))), stroke(.13));
    }
    final t = .5 * s;
    void bar(double xa, double xb, double off) => c.drawPath(
        Path()
          ..moveTo(xa, at(xa) + m * off)
          ..lineTo(xb, at(xb) + m * off)
          ..lineTo(xb, at(xb) + m * (off + t))
          ..lineTo(xa, at(xa) + m * (off + t))
          ..close(),
        fill);
    bar(x0, x1, 0);
    bool sixteenth(int i) => i >= 0 && i < evs.length && _base(evs[i].dur) <= .25 + 1e-6;
    for (var i = 0; i < evs.length; i++) {
      if (!sixteenth(i)) continue;
      final off = t + .3 * s, xa = sx(evs[i]);
      if (sixteenth(i + 1)) {
        bar(xa, sx(evs[i + 1]), off);
      } else if (!sixteenth(i - 1)) {
        if (i + 1 < evs.length) {
          bar(xa, xa + 1.3 * s, off);
        } else {
          bar(xa - 1.3 * s, xa, off);
        }
      }
    }
  }

  @override
  void paint(Canvas c, Size size) {
    c.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final keyW = sc.fifths.abs() * 1.25 + (sc.fifths != 0 ? .8 : 0);
    final x0 = lay.left, x1 = lay.left + lay.avail;
    for (var si = 0; si < lay.systems.length; si++) {
      final top = lay.yTop(si);
      for (var k = 0; k < 5; k++) {
        c.drawLine(Offset(x0, top + k * s), Offset(x1, top + k * s), stroke(.1));
      }
      c.drawLine(Offset(x0, top), Offset(x0, top + 4 * s), stroke(.12));
      clef(c, Offset(x0 + 1.8 * s, top + 2 * s));
      for (var i = 0; i < sc.fifths.abs(); i++) {
        final d = (sc.fifths < 0 ? _flatPos : _sharpPos)[i];
        final p = Offset(x0 + (3.8 + i * 1.25) * s, top + 4 * s - (d - 30) * s / 2);
        if (sc.fifths < 0) {
          flat(c, p);
        } else {
          sharp(c, p + Offset(.4 * s, 0));
        }
      }
      if (si == 0) {
        final cx = x0 + (3.8 + keyW + 1.6) * s;
        text(c, '${sc.beats}', Offset(cx, top + s), 2.9 * s, Colors.black, bold: true);
        text(c, '${sc.beatType}', Offset(cx, top + 3 * s), 2.9 * s, Colors.black, bold: true);
      } else {
        text(c, '${lay.systems[si].first.index + 1}', Offset(x0 + 1.5 * s, top - 1.6 * s), 1.6 * s, Colors.black);
      }
      for (final b in lay.systems[si]) {
        for (final e in b.evs) {
          if (e.rest != null) {
            rest(c, e);
          } else {
            note(c, e, b.beams.any((bm) => bm.evs.contains(e)));
          }
        }
        for (final bm in b.beams) {
          beam(c, bm);
        }
        final x = x0 + (b.x + b.w) * s;
        if (b == lay.systems.last.last) {
          c.drawLine(Offset(x - .9 * s, top), Offset(x - .9 * s, top + 4 * s), stroke(.12));
          c.drawLine(Offset(x - .25 * s, top), Offset(x - .25 * s, top + 4 * s), stroke(.5));
        } else {
          c.drawLine(Offset(x, top), Offset(x, top + 4 * s), stroke(.12));
        }
      }
    }
    // ties
    for (final n in sc.notes) {
      if (!n.tieStart) continue;
      final next = sc.notes.where((m) => m.tiedStop && m.d == n.d && (m.at - (n.at + n.dur)).abs() < .02);
      final a = lay.pos[n], b = next.isEmpty ? null : lay.pos[next.first];
      if (a == null || b == null || (a.dy - b.dy).abs() > 3 * s) continue;
      final m = n.up ? 1.0 : -1.0;
      final p = Path()
        ..moveTo(a.dx + .6 * s, a.dy + m * .7 * s)
        ..quadraticBezierTo((a.dx + b.dx) / 2, a.dy + m * 2.2 * s, b.dx - .6 * s, b.dy + m * .7 * s);
      c.drawPath(p, stroke(.22));
    }
  }

  @override
  bool shouldRepaint(_ScorePainter old) => true;
}
