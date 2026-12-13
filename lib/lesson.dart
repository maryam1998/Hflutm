import 'dart:math';
import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// بخش آموزش سنتور: آموزش تصویری، صوتی و تعاملی نحوه نوازندگی
// این فایل مستقل است و فقط از طریق onPluck به صدای برنامه وصل می‌شود.
// ---------------------------------------------------------------------------

const _skin = Color(0xFFE2AE8C);
const _skinShade = Color(0xFFC98F6B);
const _edge = Color(0xFF5E3B27);
const _wood = Color(0xFFC08A55);
const _woodDark = Color(0xFF6E4429);
const _sleeve = Color(0xFF3B3550);
const _ok = Color(0xFF4CD08A);
const _bad = Color(0xFFFF5C6C);
const _gold = Color(0xFFFFBE33);
const _panel = Color(0xFF1D1823);

String _fa(int n) {
  const d = '۰۱۲۳۴۵۶۷۸۹';
  return n.toString().split('').map((e) => d[int.parse(e)]).join();
}

// ---------------------------------------------------------------------------
// ابزارهای نقاشی
// ---------------------------------------------------------------------------

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeWidth = w;

Offset _lerp(Offset a, Offset b, double t) => Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);

Offset _unit(Offset v) {
  final d = v.distance;
  return d == 0 ? Offset.zero : v / d;
}

Offset _rot(Offset v, double a) => Offset(v.dx * cos(a) - v.dy * sin(a), v.dx * sin(a) + v.dy * cos(a));

/// عضو مخروطی (ساعد، کف دست، مضراب) با دورخط
void _limb(Canvas c, Offset a, Offset b, double w1, double w2, Color color, {Color edge = _edge}) {
  void pass(Color col, double grow) {
    final d = b - a;
    final len = d.distance;
    if (len < .01) return;
    final n = Offset(-d.dy, d.dx) / len;
    final h1 = w1 / 2 + grow, h2 = w2 / 2 + grow;
    final p = Path()
      ..moveTo(a.dx + n.dx * h1, a.dy + n.dy * h1)
      ..lineTo(b.dx + n.dx * h2, b.dy + n.dy * h2)
      ..lineTo(b.dx - n.dx * h2, b.dy - n.dy * h2)
      ..lineTo(a.dx - n.dx * h1, a.dy - n.dy * h1)
      ..close();
    final paint = _fill(col);
    c.drawCircle(a, h1, paint);
    c.drawCircle(b, h2, paint);
    c.drawPath(p, paint);
  }

  pass(edge, 1.8);
  pass(color, 0);
}

/// انگشت: چند پاره‌خط پشت سر هم، باریک‌شونده
void _finger(Canvas c, List<Offset> pts, double w1, double w2, {Color color = _skin, Color edge = _edge}) {
  for (final pass in [0, 1]) {
    for (var i = 0; i < pts.length - 1; i++) {
      final t1 = i / (pts.length - 1), t2 = (i + 1) / (pts.length - 1);
      final a = w1 + (w2 - w1) * t1, b = w1 + (w2 - w1) * t2;
      final d = pts[i + 1] - pts[i];
      final len = d.distance;
      if (len < .01) continue;
      final n = Offset(-d.dy, d.dx) / len;
      final g = pass == 0 ? 1.8 : 0.0;
      final h1 = a / 2 + g, h2 = b / 2 + g;
      final col = pass == 0 ? edge : color;
      final paint = _fill(col);
      c.drawCircle(pts[i], h1, paint);
      c.drawCircle(pts[i + 1], h2, paint);
      c.drawPath(
          Path()
            ..moveTo(pts[i].dx + n.dx * h1, pts[i].dy + n.dy * h1)
            ..lineTo(pts[i + 1].dx + n.dx * h2, pts[i + 1].dy + n.dy * h2)
            ..lineTo(pts[i + 1].dx - n.dx * h2, pts[i + 1].dy - n.dy * h2)
            ..lineTo(pts[i].dx - n.dx * h1, pts[i].dy - n.dy * h1)
            ..close(),
          paint);
    }
  }
}

void _text(Canvas c, String s, Offset at, double fs, Color color, {bool bold = false}) {
  final t = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(fontSize: fs, color: color, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      textDirection: TextDirection.rtl)
    ..layout();
  t.paint(c, at - Offset(t.width / 2, t.height / 2));
}

/// برچسب با خط راهنما
void _tag(Canvas c, String s, Offset anchor, Offset pos, Color color) {
  final t = TextPainter(
      text: TextSpan(text: s, style: const TextStyle(fontSize: 13, color: Colors.white)),
      textDirection: TextDirection.rtl)
    ..layout();
  final r = Rect.fromCenter(center: pos, width: t.width + 16, height: t.height + 8);
  final end = Offset(anchor.dx.clamp(r.left, r.right).toDouble(), anchor.dy.clamp(r.top, r.bottom).toDouble());
  c.drawLine(anchor, end, _stroke(color, 1.6));
  c.drawCircle(anchor, 3.5, _fill(color));
  final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
  c.drawRRect(rr, _fill(const Color(0xEE1D1823)));
  c.drawRRect(rr, _stroke(color, 1.5));
  t.paint(c, r.topLeft + const Offset(8, 4));
}

void _dashed(Canvas c, Offset a, Offset b, Color color) {
  final d = b - a;
  final len = d.distance;
  if (len == 0) return;
  final u = d / len;
  for (var s = 0.0; s < len; s += 12) {
    c.drawLine(a + u * s, a + u * min(s + 6, len), _stroke(color, 1.5));
  }
}

void _burst(Canvas c, Offset p) {
  c.drawCircle(p, 13, _stroke(const Color(0xCCFFBE33), 3));
  c.drawCircle(p, 22, _stroke(const Color(0x66FFBE33), 2));
}

// ---------------------------------------------------------------------------
// نمای کلی دست و بازو: بالا، روبه‌رو، کنار
// mode: 0 درست | 1 مچ بالا و سفت | 2 مشت‌کردن | 3 زاویه نادرست مضراب
// ---------------------------------------------------------------------------

class HandPainter extends CustomPainter {
  HandPainter({required this.anim, required this.view, required this.mode, this.fixed, this.notes = true})
      : super(repaint: anim);

  final Animation<double> anim;
  final int view; // 0 بالا، 1 روبه‌رو، 2 کنار
  final int mode;
  final double? fixed;
  final bool notes;

  double get _t => fixed ?? anim.value;
  // 1 = مضراب در بالاترین نقطه، 0 = برخورد با سیم
  double get _lift => 0.5 + 0.5 * cos(2 * pi * _t);

  Color get _okOrBad => mode == 0 ? _ok : _bad;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 600, size.height / 360);
    c.clipRect(const Rect.fromLTWH(0, 0, 600, 360));
    c.drawRect(const Rect.fromLTWH(0, 0, 600, 360), _fill(const Color(0xFF17131C)));
    if (view == 0) {
      _top(c);
    } else if (view == 1) {
      _front(c);
    } else {
      _side(c);
    }
    _banner(c);
    c.restore();
  }

  void _banner(Canvas c) {
    const wrong = ['', 'اشتباه: مچ بالا و سفت', 'اشتباه: مشت‌کردن مضراب', 'اشتباه: زاویه نادرست مضراب'];
    final s = mode == 0 ? 'حالت درست' : wrong[mode];
    final t = TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontSize: 14, color: _okOrBad, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.rtl)
      ..layout();
    final r = Rect.fromLTWH(12, 10, t.width + 22, t.height + 10);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(12));
    c.drawRRect(rr, _fill(const Color(0xEE1D1823)));
    c.drawRRect(rr, _stroke(_okOrBad, 2));
    t.paint(c, r.topLeft + const Offset(11, 5));
  }

  // ----- نمای کنار -----
  void _side(Canvas c) {
    final bad1 = mode == 1, tight = mode == 2, flat = mode == 3;
    const sx = 380.0, sy = 262.0;
    // کاسه و خرک
    c.drawRect(const Rect.fromLTWH(0, 282, 600, 78), _fill(_woodDark));
    c.drawRect(const Rect.fromLTWH(0, 282, 600, 8), _fill(_wood));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(sx - 13, 266, 26, 18), const Radius.circular(4)),
        _fill(const Color(0xFFEDE6D8)));
    c.drawCircle(const Offset(sx, sy), 3.5, _fill(const Color(0xFFCBC7D1)));
    c.drawCircle(const Offset(sx + 46, sy + 8), 2.5, _fill(const Color(0x99CBC7D1)));
    c.drawCircle(const Offset(sx - 46, sy + 8), 2.5, _fill(const Color(0x99CBC7D1)));

    final h0 = tight ? 82.0 : 44.0;
    final tip = Offset(sx, sy - 3 - h0 * _lift);
    final a = (flat ? 24 : 64) * pi / 180;
    final d = Offset(cos(a), sin(a));
    const len = 150.0;
    final g = tip - d * len;
    final p = g + d * (len * .32);
    final w = p + Offset(-72, bad1 ? -52 : -16);
    final e = w + Offset(-175, bad1 ? 46 : -8);

    // ساعد
    final fa = _unit(w - e);
    _limb(c, e, w, 44, 28, _skin);
    _limb(c, e - fa * 6, e + fa * 62, 52, 48, _sleeve);
    // مضراب
    _limb(c, g, tip, 8, 4.5, _wood);
    // کف دست
    _limb(c, w, p, 32, 26, _skin);
    if (tight) {
      c.drawCircle(p + const Offset(-6, 0), 27, _fill(_skin));
      c.drawCircle(p + const Offset(-6, 0), 27, _stroke(_bad, 3));
      for (var i = -1; i <= 1; i++) {
        c.drawLine(p + Offset(-2, i * 9.0), p + Offset(14, i * 9.0), _stroke(_skinShade, 2));
      }
      for (var k = 0; k < 8; k++) {
        final an = k * pi / 4;
        c.drawLine(p + Offset(-6, 0) + Offset(cos(an), sin(an)) * 33, p + Offset(-6, 0) + Offset(cos(an), sin(an)) * 41,
            _stroke(_bad, 2));
      }
    } else {
      final k = _lerp(w, p, .7);
      _finger(c, [k + const Offset(0, -8), k + const Offset(20, -9), p + const Offset(8, -9), p + const Offset(10, 2)], 13, 10);
      _finger(c, [_lerp(w, p, .6) + const Offset(0, 8), p + const Offset(-8, 17), p + const Offset(10, 14)], 12, 9);
      c.drawCircle(_lerp(w, p, .5) + const Offset(2, 15), 9, _fill(_skinShade));
      c.drawCircle(_lerp(w, p, .4) + const Offset(-6, 17), 8, _fill(_skinShade));
      _finger(c, [_lerp(w, p, .4) + const Offset(0, 12), p + const Offset(-14, 9), p + const Offset(0, 3)], 15, 11);
    }
    if (_lift < .06) _burst(c, tip);

    // زاویه
    final tipRef = Offset(sx, sy - 3);
    _dashed(c, tip, tip + const Offset(-110, 0), Colors.white54);
    c.drawArc(Rect.fromCircle(center: tip, radius: 46), -pi, a, false, _stroke(_gold, 3));
    final mid = -pi + a / 2;
    _text(c, '${_fa((a * 180 / pi).round())}°', tip + Offset(cos(mid), sin(mid)) * 70, 17, _gold, bold: true);
    if (!notes) return;
    final armCol = bad1 ? _bad : _ok;
    _tag(c, 'ساعد', _lerp(e, w, .5), _lerp(e, w, .5) + const Offset(0, -52), _ok);
    _tag(c, bad1 ? 'مچ بالا و سفت' : 'مچ شل و هم‌راستا', w, w + const Offset(-10, -58), armCol);
    _tag(c, tight ? 'مشت محکم' : 'انگشتان نرم', p + const Offset(-6, 6), p + const Offset(-6, 62), tight ? _bad : _ok);
    _tag(c, 'مضراب', _lerp(g, tip, .78), _lerp(g, tip, .78) + const Offset(112, -26), flat ? _bad : _ok);
    _tag(c, 'سیم و خرک', tipRef + const Offset(0, 14), const Offset(sx + 104, 322), Colors.white70);
    _text(c, 'زاویه با سطح سنتور', tip + const Offset(-80, 26), 12, Colors.white70);
  }

  // ----- نمای بالا -----
  void _top(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 600, 360), _fill(_woodDark));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 14, 560, 196), const Radius.circular(10)),
        _fill(const Color(0xFFB67F50)));
    for (var i = 0; i < 9; i++) {
      final y = 34.0 + i * 19;
      c.drawLine(Offset(30, y), Offset(570, y), _stroke(i % 2 == 0 ? const Color(0xFFCBC7D1) : const Color(0xFFD3A965), 2));
      c.drawCircle(Offset(250 + i * 2, y), 3.5, _fill(const Color(0xFFEDE6D8)));
      c.drawCircle(Offset(410 - i * 2, y), 3.5, _fill(const Color(0xFFEDE6D8)));
    }
    final bad1 = mode == 1, tight = mode == 2, flat = mode == 3;
    final th = (flat ? 40 : 82) * pi / 180;
    final tip = const Offset(300, 72);
    final d = Offset(cos(th), -sin(th));
    const len = 118.0;
    final g = tip - d * len;
    final p = g + d * (len * .32);
    final hd = _unit(const Offset(-.55, -.83));
    final w = p - hd * 72;
    final fd = bad1 ? _rot(hd, .62) : hd;
    final e = w - fd * 200;

    _limb(c, e, w, 46, 30, _skin);
    _limb(c, e + fd * 4, e + fd * 70, 54, 50, _sleeve);
    _limb(c, g, tip, 8, 4.5, _wood);
    _limb(c, w, p, 36, 28, _skin);

    final perp = Offset(-hd.dy, hd.dx);
    final n1 = Offset(sin(th), cos(th));
    if (tight) {
      final f = _lerp(w, p, .8);
      c.drawCircle(f, 25, _fill(_skin));
      c.drawCircle(f, 25, _stroke(_bad, 3));
      for (var k = 0; k < 8; k++) {
        final an = k * pi / 4;
        c.drawLine(f + Offset(cos(an), sin(an)) * 31, f + Offset(cos(an), sin(an)) * 39, _stroke(_bad, 2));
      }
    } else {
      final aT = _lerp(w, p, .5) + perp * 14;
      _finger(c, [aT, _lerp(aT, p, .6) + n1 * 2, p + n1 * 6], 16, 12);
      final bI = _lerp(w, p, .55) - perp * 14;
      _finger(c, [bI, _lerp(bI, p, .7), p - n1 * 5], 14, 10);
      for (var k = 0; k < 3; k++) {
        c.drawCircle(_lerp(w, p, .5) - perp * (24.0 + k * 3), 8.5 - k, _fill(_skinShade));
      }
    }
    // زاویه
    _dashed(c, tip, tip + const Offset(-120, 0), Colors.white70);
    c.drawArc(Rect.fromCircle(center: tip, radius: 46), pi - th, th, false, _stroke(_gold, 3));
    final mid = pi - th / 2;
    _text(c, '${_fa((th * 180 / pi).round())}°', tip + Offset(cos(mid), sin(mid)) * 70, 17, _gold, bold: true);
    if (_lift < .06) _burst(c, tip);
    if (!notes) return;
    final armCol = bad1 ? _bad : _ok;
    _tag(c, 'ساعد', _lerp(e, w, .6), _lerp(e, w, .6) + const Offset(-90, 8), _ok);
    _tag(c, bad1 ? 'مچ کج و سفت' : 'مچ در امتداد ساعد', w, w + const Offset(-110, -26), armCol);
    _tag(c, tight ? 'مشت محکم' : 'شست و اشاره', p, p + const Offset(-100, -12), tight ? _bad : _ok);
    _tag(c, 'مضراب', _lerp(g, tip, .85), _lerp(g, tip, .85) + const Offset(110, 20), flat ? _bad : _ok);
    _tag(c, 'سیم‌ها', const Offset(520, 129), const Offset(520, 232), Colors.white70);
  }

  // ----- نمای روبه‌رو -----
  void _front(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 300, 600, 60), _fill(_woodDark));
    c.drawRect(const Rect.fromLTWH(0, 296, 600, 8), _fill(_wood));
    for (var i = 0; i < 3; i++) {
      c.drawLine(Offset(10, 286.0 + i * 4), Offset(590, 286.0 + i * 4), _stroke(const Color(0xFFCBC7D1), 1.6));
    }
    for (final x in [80.0, 220.0, 380.0, 520.0]) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 5, 281, 10, 18), const Radius.circular(3)),
          _fill(const Color(0xFFEDE6D8)));
      c.drawLine(Offset(x - 5, 286), Offset(x + 5, 286), _stroke(const Color(0xFFCBC7D1), 1.6));
    }
    final bad1 = mode == 1, tight = mode == 2, flat = mode == 3;
    final h0 = tight ? 70.0 : 40.0;
    final tip = Offset(300, 286 - h0 * _lift);
    final ph = (flat ? 38 : 8) * pi / 180;
    final u = Offset(-sin(ph), -cos(ph));
    const len = 150.0;
    final g = tip + u * len;
    final p = tip + u * (len * .68);
    final q = p + u * 40;
    final wr = bad1 ? q + const Offset(-34, -62) : q + const Offset(0, -62);
    final e = bad1 ? wr + const Offset(120, -70) : wr + const Offset(12, -110);

    _limb(c, e, wr, 56, 34, _skin);
    _limb(c, e, e + _unit(wr - e) * 60, 66, 60, _sleeve);
    _limb(c, wr, q, 34, 48, _skin);
    _limb(c, g, tip, 9, 5, _wood);
    c.drawOval(Rect.fromCenter(center: q, width: 84, height: 62), _fill(_edge));
    c.drawOval(Rect.fromCenter(center: q, width: 80, height: 58), _fill(_skin));
    if (tight) {
      c.drawCircle(p, 28, _fill(_skin));
      c.drawCircle(p, 28, _stroke(_bad, 3));
      for (var k = 0; k < 8; k++) {
        final an = k * pi / 4;
        c.drawLine(p + Offset(cos(an), sin(an)) * 34, p + Offset(cos(an), sin(an)) * 42, _stroke(_bad, 2));
      }
    } else {
      _finger(c, [q + const Offset(-30, 8), p + const Offset(-13, -6), p + const Offset(-2, 6)], 17, 12);
      _finger(c, [q + const Offset(26, -2), p + const Offset(17, -12), p + const Offset(9, 4), p + const Offset(-2, 8)], 15, 11);
      for (var k = 0; k < 3; k++) {
        c.drawCircle(q + Offset(-12.0 + k * 13, -22), 8, _fill(_skinShade));
      }
    }
    // زاویه نسبت به خط عمود
    _dashed(c, tip, tip + const Offset(0, -130), Colors.white54);
    final base = -pi / 2;
    c.drawArc(Rect.fromCircle(center: tip, radius: 54), base - ph, ph, false, _stroke(_gold, 3));
    _text(c, '${_fa((ph * 180 / pi).round())}°', tip + Offset(-sin(ph / 2) * 82 - 4, -cos(ph / 2) * 82), 16, _gold, bold: true);
    if (_lift < .06) _burst(c, tip);
    if (!notes) return;
    final armCol = bad1 ? _bad : _ok;
    _tag(c, bad1 ? 'آرنج باز، مچ خم' : 'ساعد', _lerp(e, wr, .5), _lerp(e, wr, .5) + const Offset(-110, 10), armCol);
    _tag(c, bad1 ? 'مچ سفت' : 'مچ شل', wr, wr + const Offset(104, 30), armCol);
    _tag(c, tight ? 'مشت محکم' : 'شست', p + const Offset(-13, -2), p + const Offset(-110, 22), tight ? _bad : _ok);
    _tag(c, 'اشاره', p + const Offset(17, -12), p + const Offset(100, -8), tight ? _bad : _ok);
    _tag(c, flat ? 'مضراب کج' : 'مضراب تقریباً عمود', _lerp(g, tip, .85), _lerp(g, tip, .85) + const Offset(-120, 40), flat ? _bad : _ok);
  }

  @override
  bool shouldRepaint(HandPainter old) =>
      old.view != view || old.mode != mode || old.fixed != fixed || old.notes != notes;
}

// ---------------------------------------------------------------------------
// نمای نزدیک انگشتان هنگام گرفتن مضراب
// variant: 0 درست | 1 مشت‌کردن | 2 گرفتن از نزدیک سر مضراب
// ---------------------------------------------------------------------------

class GripPainter extends CustomPainter {
  GripPainter({required this.variant});
  final int variant;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 480, size.height / 300);
    c.clipRect(const Rect.fromLTWH(0, 0, 480, 300));
    c.drawRect(const Rect.fromLTWH(0, 0, 480, 300), _fill(const Color(0xFF17131C)));
    c.save();
    c.translate(250, 160);
    c.rotate(-0.2);
    final gx = variant == 2 ? 95.0 : -105.0;
    final good = variant == 0;

    // کف دست
    _limb(c, Offset(gx - 190, -80), Offset(gx - 45, -40), 84, 62, _skin);
    // حلقه و کوچک (شل)
    if (variant != 1) {
      _finger(c, [Offset(gx - 80, -2), Offset(gx - 72, 38), Offset(gx - 50, 54)], 20, 16, color: _skinShade);
      _finger(c, [Offset(gx - 100, 6), Offset(gx - 96, 44), Offset(gx - 76, 66)], 18, 14, color: _skinShade);
    }
    // مضراب
    _limb(c, const Offset(-220, 0), const Offset(215, 0), 13, 6, _wood);
    c.drawCircle(const Offset(-220, 0), 8, _fill(_woodDark));
    if (variant == 1) {
      final f = Offset(gx - 28, -2);
      c.drawCircle(f, 56, _fill(_skin));
      c.drawCircle(f, 56, _stroke(_bad, 4));
      for (var i = -2; i <= 1; i++) {
        c.drawLine(f + Offset(8, i * 16.0 + 8), f + Offset(40, i * 16.0 + 8), _stroke(_skinShade, 3));
      }
      for (var k = 0; k < 10; k++) {
        final an = k * pi / 5;
        c.drawLine(f + Offset(cos(an), sin(an)) * 64, f + Offset(cos(an), sin(an)) * 76, _stroke(_bad, 2.5));
      }
    } else {
      // انگشت میانی: تکیه‌گاه زیر مضراب
      _finger(c, [Offset(gx - 70, -16), Offset(gx - 40, 22), Offset(gx - 4, 27)], 19, 15);
      // شست: بالشتک روی مضراب از پایین
      _finger(c, [Offset(gx - 120, 92), Offset(gx - 56, 60), Offset(gx - 14, 26), Offset(gx + 2, 10)], 24, 17);
      // اشاره: از بالا، بند اول روی مضراب
      _finger(c, [Offset(gx - 66, -62), Offset(gx - 22, -48), Offset(gx + 2, -24), Offset(gx + 5, -6)], 22, 16);
    }

    final col = good ? _ok : _bad;
    if (good) {
      final r = RRect.fromRectAndRadius(const Rect.fromLTRB(-175, -88, -35, 78), const Radius.circular(18));
      c.drawRRect(r, _stroke(const Color(0x884CD08A), 2));
      _text(c, 'محل درست گرفتن (حدود یک‌سوم از سر ضخیم)', const Offset(-105, -105), 13, _ok);
      for (final m in [
        [1, Offset(gx + 2, 10) + const Offset(26, 18)],
        [2, Offset(gx + 5, -6) + const Offset(30, -22)],
        [3, Offset(gx - 4, 27) + const Offset(26, 22)],
        [4, Offset(gx - 50, 54) + const Offset(-6, 24)],
      ]) {
        final at = m[1] as Offset;
        c.drawCircle(at, 13, _fill(_gold));
        _text(c, _fa(m[0] as int), at, 15, Colors.black, bold: true);
      }
    } else if (variant == 1) {
      _text(c, 'همه انگشتان مضراب را می‌فشارند', Offset(gx - 28, -112), 14, col, bold: true);
    } else {
      _text(c, 'گرفتن از نزدیک سر مضراب', Offset(gx - 10, -75), 14, col, bold: true);
      _text(c, 'کنترل ضعیف، صدای خشک', Offset(gx - 10, -56), 13, col);
    }
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(GripPainter old) => old.variant != variant;
}

// ---------------------------------------------------------------------------
// صفحه آموزش
// ---------------------------------------------------------------------------

class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.onPluck});

  /// row: 0 سیم زرد، 1 سیم سفید، 2 پشت خرک — note: ۰ تا ۶ (دو تا سی)
  final void Function(int row, int note) onPluck;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> with SingleTickerProviderStateMixin {
  static const _steps = ['وضعیت دست و بازو', 'گرفتن مضراب', 'زاویه مضراب', 'ضربه زدن', 'درست و غلط'];
  static const _viewNames = ['از بالا', 'روبه‌رو', 'از کنار'];
  static const _noteNames = ['دو', 'ر', 'می', 'فا', 'سل', 'لا', 'سی'];

  late final AnimationController ctl;
  int step = 0, view = 2, bad = 1, grip = 0, note = 4;
  bool animate = false, slow = false, sound = true, labels = true;
  double last = 0;

  @override
  void initState() {
    super.initState();
    ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..addListener(_tick);
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  void _tick() {
    final v = ctl.value;
    if (animate && sound && step == 3 && last < .5 && v >= .5) widget.onPluck(1, note);
    last = v;
  }

  void _syncAnim() {
    if (animate) {
      ctl.duration = Duration(milliseconds: slow ? 2800 : 1300);
      ctl.repeat();
    } else {
      ctl.stop();
    }
  }

  void _go(int s) {
    setState(() {
      step = s.clamp(0, _steps.length - 1);
      animate = step == 3;
    });
    _syncAnim();
  }

  double? get _fixed => animate ? null : (step == 2 ? 0.5 : 0.3);

  Widget _chip(String label, bool on, VoidCallback f) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
          label: Text(label, style: const TextStyle(fontSize: 13)),
          selected: on,
          visualDensity: VisualDensity.compact,
          onSelected: (_) => f(),
        ),
      );

  Widget _scene(int mode, {Color? border}) => Container(
        decoration: BoxDecoration(
          border: Border.all(color: border ?? Colors.white24, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: AspectRatio(
            aspectRatio: 600 / 360,
            child: CustomPaint(
              painter: HandPainter(anim: ctl, view: view, mode: mode, fixed: _fixed, notes: labels),
            ),
          ),
        ),
      );

  Widget _viewChips() => Row(children: [
        for (var i = 0; i < 3; i++) _chip(_viewNames[i], view == i, () => setState(() => view = i)),
      ]);

  Widget _toggle(IconData icon, String tip, bool on, VoidCallback f) => IconButton(
        tooltip: tip,
        visualDensity: VisualDensity.compact,
        isSelected: on,
        onPressed: f,
        icon: Icon(icon, color: on ? _gold : Colors.white54),
      );

  Widget _controls() => Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (step != 1) _viewChips(),
        _toggle(animate ? Icons.pause_circle : Icons.play_circle, 'حرکت', animate, () {
          setState(() => animate = !animate);
          _syncAnim();
        }),
        _toggle(Icons.slow_motion_video, 'آهسته', slow, () {
          setState(() => slow = !slow);
          _syncAnim();
        }),
        _toggle(sound ? Icons.volume_up : Icons.volume_off, 'صدا', sound, () => setState(() => sound = !sound)),
        _toggle(Icons.label, 'برچسب‌ها', labels, () => setState(() => labels = !labels)),
      ]);

  Widget _visual() {
    if (step == 1) {
      return Column(children: [
        Row(children: [
          _chip('درست', grip == 0, () => setState(() => grip = 0)),
          _chip('مشت‌کردن', grip == 1, () => setState(() => grip = 1)),
          _chip('نزدیک سر مضراب', grip == 2, () => setState(() => grip = 2)),
        ]),
        Expanded(
          child: Center(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: grip == 0 ? _ok : _bad, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(
                  aspectRatio: 480 / 300,
                  child: CustomPaint(painter: GripPainter(variant: grip)),
                ),
              ),
            ),
          ),
        ),
      ]);
    }
    if (step == 4) {
      return Column(children: [
        _controls(),
        Row(children: [
          for (var i = 1; i <= 3; i++) _chip(['', 'مچ', 'مشت', 'زاویه'][i], bad == i, () => setState(() => bad = i)),
        ]),
        Expanded(
          child: Row(children: [
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('✓ درست', style: TextStyle(color: _ok, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Flexible(child: _scene(0, border: _ok)),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('✗ اشتباه', style: TextStyle(color: _bad, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Flexible(child: _scene(bad, border: _bad)),
              ]),
            ),
          ]),
        ),
      ]);
    }
    return Column(children: [
      _controls(),
      Expanded(child: Center(child: _scene(0, border: _ok))),
    ]);
  }

  Widget _h(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(s, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _gold)),
      );

  Widget _b(String s, {Color color = Colors.white, String mark = '•'}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$mark ', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          Expanded(child: Text(s, style: const TextStyle(fontSize: 14, height: 1.5))),
        ]),
      );

  List<Widget> _body() {
    switch (step) {
      case 0:
        return [
          _h('وضعیت دست، مچ و بازو'),
          _b('نشستن: پشت صاف، لبه سنتور نزدیک شکم، سنتور هم‌سطح و پایدار.'),
          _b('شانه پایین و آزاد؛ بالا نبرید. بار حرکت روی شانه نیفتد.'),
          _b('آرنج کمی باز و آزاد، نه چسبیده به بدن و نه خیلی دور؛ زاویه آرنج حدود ۹۰ تا ۱۱۰ درجه.'),
          _b('ساعد تقریباً موازی سطح سنتور است.'),
          _b('مچ شل و هم‌راستا با ساعد؛ ضربه از چرخش نرم مچ می‌آید، نه از آرنج یا شانه.'),
          _b('بین نمای «از بالا»، «روبه‌رو» و «از کنار» جابه‌جا شوید و دکمه حرکت را بزنید.', color: _gold, mark: '←'),
        ];
      case 1:
        return [
          _h('گرفتن مضراب'),
          _b('بالشتک شست روی مضراب، با فشار کم.', mark: '۱'),
          _b('بند اول انگشت اشاره از سمت دیگر؛ شست و اشاره مثل یک نیشگون ملایم مضراب را نگه می‌دارند.', mark: '۲'),
          _b('انگشت میانی زیر مضراب، تکیه‌گاه و کنترل.', mark: '۳'),
          _b('حلقه و کوچک شل و نیمه‌خمیده؛ روی هم فشار نمی‌آورند.', mark: '۴'),
          _b('مضراب حدود یک‌سوم بالایی (از سر ضخیم) گرفته می‌شود تا کمی انعطاف داشته باشد.'),
          _b('اگر مضراب را مشت کنید، دست زود خسته می‌شود و صدا خشک و سخت می‌شود.', color: _bad, mark: '✗'),
          _b('با دکمه‌های بالا، سه حالت را مقایسه کنید.', color: _gold, mark: '←'),
        ];
      case 2:
        return [
          _h('زاویه مضراب نسبت به سیم'),
          _b('از بالا: مضراب تقریباً عمود بر سیم‌ها، حدود ۸۰ تا ۹۰ درجه.'),
          _b('از کنار: مضراب حدود ۶۰ تا ۷۰ درجه با سطح سنتور؛ سر مضراب سیم را «می‌زند»، نه اینکه روی آن بکشد.'),
          _b('از روبه‌رو: مضراب تقریباً قائم است و کج نمی‌شود.'),
          _b('ضربه را کمی کنار خرک بزنید تا صدا روشن‌تر و واضح‌تر باشد.'),
          _b('این اعداد تقریبی هستند و استاد شما ممکن است کمی متفاوت توصیه کند.', color: Colors.white60, mark: '※'),
        ];
      case 3:
        return [
          _h('ضربه زدن'),
          _b('مضراب فقط حدود ۲ تا ۳ سانتی‌متر بالا می‌رود.'),
          _b('حرکت از چرخش نرم مچ است (مثل چکاندن آب از دست)، نه از آرنج.'),
          _b('بعد از برخورد، مضراب فوراً برمی‌گردد و روی سیم نمی‌ماند.'),
          _b('دو دست به‌نوبت می‌زنند (راست، چپ، راست...). تصویر دست راست است؛ دست چپ قرینه آن است.'),
          _b('با دکمه حرکت، ضربه تکرار می‌شود و در لحظه برخورد صدای نت انتخابی شنیده می‌شود.', color: _gold, mark: '←'),
          const SizedBox(height: 4),
          Wrap(spacing: 4, runSpacing: 2, children: [
            for (var i = 0; i < 7; i++)
              ChoiceChip(
                label: Text(_noteNames[i]),
                selected: note == i,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  setState(() => note = i);
                  widget.onPluck(1, i);
                },
              ),
          ]),
        ];
      default:
        const titles = ['', 'مچ بالا و سفت', 'مشت‌کردن مضراب', 'زاویه نادرست مضراب'];
        const why = [
          '',
          'ساعد و مچ هم‌راستا نیستند و مچ سفت است. ضربه ناگهانی و خشک می‌شود و مچ زود خسته یا دردناک می‌شود.',
          'انگشتان مضراب را می‌فشارند. مضراب انعطاف ندارد، صدا سخت و تند می‌شود و دست زود خسته می‌شود.',
          'مضراب خیلی خوابیده یا کج است و روی سیم کشیده می‌شود؛ ضربه تمیز نیست و صدا خش‌دار می‌شود.',
        ];
        const fix = [
          '',
          'مچ را شل کنید و هم‌سطح ساعد نگه دارید؛ آرنج را کمی پایین و آزاد کنید.',
          'فقط با شست و اشاره نگه دارید؛ میانی تکیه‌گاه و بقیه شل.',
          'مضراب را نزدیک ۶۰ تا ۷۰ درجه (از کنار) و عمود بر سیم‌ها (از بالا) نگه دارید.',
        ];
        return [
          _h('مقایسه درست و غلط'),
          _b(titles[bad], color: _bad, mark: '✗'),
          _b(why[bad]),
          _b(fix[bad], color: _ok, mark: '✓'),
          _b('نمای تصویر را عوض کنید تا تفاوت را از هر سه زاویه ببینید.', color: _gold, mark: '←'),
        ];
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF131017),
        body: SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(tooltip: 'بازگشت', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_forward)),
              const Text('آموزش سنتور', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (var i = 0; i < _steps.length; i++) _chip('${_fa(i + 1)}. ${_steps[i]}', step == i, () => _go(i)),
                  ]),
                ),
              ),
            ]),
            Expanded(
              child: Row(children: [
                Expanded(
                  flex: 5,
                  child: Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 6), child: _visual()),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      Expanded(child: ListView(children: _body())),
                      Row(children: [
                        TextButton(onPressed: step > 0 ? () => _go(step - 1) : null, child: const Text('قبلی')),
                        const Spacer(),
                        Text('${_fa(step + 1)} از ${_fa(_steps.length)}', style: const TextStyle(color: Colors.white54)),
                        const Spacer(),
                        FilledButton(
                          onPressed: step < _steps.length - 1 ? () => _go(step + 1) : null,
                          child: const Text('بعدی'),
                        ),
                      ]),
                    ]),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      );
}
