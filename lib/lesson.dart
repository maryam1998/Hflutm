import 'dart:math';
import 'package:flutter/material.dart';
import 'techniques.dart';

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
  HandPainter(
      {required this.anim,
      required this.view,
      required this.mode,
      this.fixed,
      this.notes = true,
      this.cycles = 1,
      this.pivot = false,
      this.wristMark = false,
      this.amp = 1})
      : super(repaint: anim);

  final Animation<double> anim;
  final int view; // 0 بالا، 1 روبه‌رو، 2 کنار
  final int mode;
  final double? fixed;
  final bool notes;
  final int cycles; // تعداد ضربه در یک دور کامل انیمیشن
  final bool pivot; // آرنج ثابت بماند و فقط مچ بچرخد
  final bool wristMark; // نمایش زاویه مچ
  final double amp; // ضریب ارتفاع مضراب (شدت)

  double get _t => fixed ?? ((anim.value * cycles) % 1.0);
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
    final since = _t >= .5 ? _t - .5 : _t + .5; // زمان از لحظه برخورد
    final vib = 4 * exp(-6 * since) * sin(since * 70);
    c.drawCircle(Offset(sx, sy + vib), 3.5, _fill(const Color(0xFFCBC7D1)));
    c.drawCircle(const Offset(sx + 46, sy + 8), 2.5, _fill(const Color(0x99CBC7D1)));
    c.drawCircle(const Offset(sx - 46, sy + 8), 2.5, _fill(const Color(0x99CBC7D1)));

    final h0 = (tight ? 82.0 : 44.0) * amp;
    final tip = Offset(sx, sy - 3 - h0 * _lift);
    final a = (flat ? 24 : 64) * pi / 180;
    final d = Offset(cos(a), sin(a));
    const len = 150.0;
    final g = tip - d * len;
    final p = g + d * (len * .32);
    final w = p + Offset(-72, bad1 ? -52 : -16);
    final tip0 = Offset(sx, sy - 3 - h0 * .5);
    final w0 = tip0 - d * len + d * (len * .32) + Offset(-72, bad1 ? -52 : -16);
    final e = (pivot ? w0 : w) + Offset(-175, bad1 ? 46 : -8);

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
    if (wristMark) {
      final dg = (atan2((p - w).dy, (p - w).dx) - atan2((w - e).dy, (w - e).dx)) * 180 / pi;
      _text(c, 'زاویه مچ: ${_fa(dg.abs().round())}° ${dg < 0 ? 'رو به بالا' : 'رو به پایین'}', const Offset(450, 32), 15, _gold,
          bold: true);
    }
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
      old.view != view ||
      old.mode != mode ||
      old.fixed != fixed ||
      old.notes != notes ||
      old.amp != amp ||
      old.cycles != cycles ||
      old.pivot != pivot ||
      old.wristMark != wristMark;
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
  final void Function(int row, int note, [double volume]) onPluck;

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

  void _openMotion() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => Directionality(textDirection: TextDirection.rtl, child: MotionPage(onPluck: widget.onPluck))));

  void _openTech() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => Directionality(textDirection: TextDirection.rtl, child: TechniquePage(onPluck: widget.onPluck))));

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
              const SizedBox(width: 6),
              TextButton.icon(
                onPressed: _openMotion,
                icon: const Icon(Icons.movie_creation_outlined, size: 18),
                label: const Text('انیمیشن حرکات'),
              ),
              TextButton.icon(
                onPressed: _openTech,
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('تکنیک‌ها'),
              ),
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

// ---------------------------------------------------------------------------
// انیمیشن حرکات دست: مچ، ضربه، دو دست، جابه‌جایی، سرعت و شدت
// ---------------------------------------------------------------------------

const _rc = Color(0xFF4C8DFF); // دست راست
const _lc = Color(0xFFFF8A4C); // دست چپ

class _Hit {
  const _Hit(this.beat, this.hand, this.i, this.r, [this.v = 1.0]);
  final double beat;
  final int hand; // 0 راست، 1 چپ
  final int i; // شماره خرک: ۰ پایین تا ۸ بالا
  final int r; // 0 سیم زرد، 1 سیم سفید، 2 پشت خرک
  final double v; // قدرت نسبی ضربه
}

class _Pattern {
  const _Pattern(this.beats, this.hits);
  final double beats;
  final List<_Hit> hits;
}

final _patterns = <_Pattern>[
  _Pattern(4, [for (var k = 0; k < 4; k++) _Hit(k + .5, 0, 3, 1)]),
  _Pattern(4, [for (var k = 0; k < 4; k++) _Hit(k + .5, 0, 3, 1)]),
  _Pattern(8, [for (var k = 0; k < 8; k++) _Hit(k.toDouble(), k % 2, 4, 1)]),
  const _Pattern(8, [
    _Hit(0, 0, 2, 1),
    _Hit(1, 1, 3, 1),
    _Hit(2, 0, 4, 1),
    _Hit(3, 1, 5, 1),
    _Hit(4, 0, 5, 0),
    _Hit(5, 1, 4, 0),
    _Hit(6, 0, 3, 2),
    _Hit(7, 1, 2, 2),
  ]),
  const _Pattern(8, [
    _Hit(0, 0, 5, 0),
    _Hit(0, 1, 1, 1, .7),
    _Hit(1, 0, 6, 0),
    _Hit(2, 0, 5, 0),
    _Hit(2, 1, 1, 1, .7),
    _Hit(3, 0, 4, 0),
    _Hit(4, 0, 5, 0),
    _Hit(4, 1, 2, 1, .7),
    _Hit(5, 0, 6, 0),
    _Hit(6, 0, 7, 0),
    _Hit(6, 1, 2, 1, .7),
    _Hit(7, 0, 6, 0),
  ]),
  _Pattern(8, [for (var k = 0; k < 8; k++) _Hit(k.toDouble(), k % 2, 4, 1)]),
];

class _HS {
  _HS(this.from, this.pos, this.h, this.p, this.v);
  final Offset from, pos;
  final double h, p, v;
}

/// نمای بالا با هر دو دست؛ مضراب بین سیم‌ها و خرک‌ها جابه‌جا می‌شود
class TwoHandPainter extends CustomPainter {
  TwoHandPainter({required this.anim, required this.pat, required this.intensity, required this.bpm})
      : super(repaint: anim);

  final Animation<double> anim;
  final _Pattern pat;
  final double intensity, bpm;

  static const _zx = [370.0, 290.0, 150.0];
  static Offset _at(_Hit h) => Offset(_zx[h.r], 34.0 + (8 - h.i) * 19);

  _HS _state(int hand, double beat) {
    final evs = pat.hits.where((e) => e.hand == hand).toList();
    if (evs.isEmpty) return _HS(const Offset(300, 150), const Offset(300, 150), .3, .5, .6);
    final ts = (140 / max(bpm, 60.0)).clamp(.5, 1.1).toDouble();
    var ip = -1;
    for (var k = 0; k < evs.length; k++) {
      if (evs[k].beat <= beat) ip = k;
    }
    final _Hit prev, next;
    final double pb, nb;
    if (ip == -1) {
      prev = evs.last;
      pb = prev.beat - pat.beats;
      next = evs.first;
      nb = next.beat;
    } else {
      prev = evs[ip];
      pb = prev.beat;
      if (ip + 1 < evs.length) {
        next = evs[ip + 1];
        nb = next.beat;
      } else {
        next = evs.first;
        nb = next.beat + pat.beats;
      }
    }
    final p = ((beat - pb) / (nb - pb)).clamp(0.0, 1.0).toDouble();
    final e = p < .5 ? 2 * p * p : 1 - 2 * (1 - p) * (1 - p);
    final a = _at(prev), b = _at(next);
    final v = prev.v + (next.v - prev.v) * p;
    final amp = (.3 + .7 * intensity * v) * ts;
    return _HS(a, _lerp(a, b, e), sin(pi * p) * amp, p, prev.v);
  }

  void _hand(Canvas c, int hand, _HS s) {
    final col = hand == 0 ? _rc : _lc;
    c.save();
    var tip = s.pos;
    if (hand == 1) {
      c.translate(600, 0);
      c.scale(-1, 1);
      tip = Offset(600 - tip.dx, tip.dy);
    }
    final th = 82 * pi / 180;
    final d = Offset(cos(th), -sin(th));
    final len = 118.0 * (1 + s.h * .06);
    final g = tip - d * len;
    final p = g + d * (len * .32);
    final hd = _unit(const Offset(-.55, -.83));
    final w = p - hd * 72;
    const e = Offset(470, 430);
    final fd = _unit(w - e);
    c.drawCircle(tip + Offset(5 + 16 * s.h, 7 + 20 * s.h), 5, _fill(const Color(0x66000000)));
    _limb(c, e, w, 46, 30, _skin);
    _limb(c, e, e + fd * 150, 54, 50, Color.lerp(_sleeve, col, .55)!);
    _limb(c, g, tip, 8 + s.h * 2, 4.5, _wood);
    _limb(c, w, p, 36, 28, _skin);
    final perp = Offset(-hd.dy, hd.dx);
    final n1 = Offset(sin(th), cos(th));
    final aT = _lerp(w, p, .5) + perp * 14;
    _finger(c, [aT, _lerp(aT, p, .6) + n1 * 2, p + n1 * 6], 16, 12);
    final bI = _lerp(w, p, .55) - perp * 14;
    _finger(c, [bI, _lerp(bI, p, .7), p - n1 * 5], 14, 10);
    for (var k = 0; k < 3; k++) {
      c.drawCircle(_lerp(w, p, .5) - perp * (24.0 + k * 3), 8.5 - k, _fill(_skinShade));
    }
    c.drawCircle(tip, 5.5 + s.h * 3, _fill(col));
    c.drawCircle(tip, 5.5 + s.h * 3, _stroke(Colors.white, 1.5));
    c.restore();
  }

  void _gauge(Canvas c, double x, double h, Color col, String label) {
    const top = 232.0, hh = 90.0;
    _text(c, 'ارتفاع', Offset(x, top - 12), 11, Colors.white70);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 8, top, 16, hh), const Radius.circular(6)),
        _fill(const Color(0x33FFFFFF)));
    final f = (h * 1.6).clamp(0.0, 1.0).toDouble() * hh;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 8, top + hh - f, 16, f), const Radius.circular(6)), _fill(col));
    _text(c, label, Offset(x, top + hh + 14), 13, col, bold: true);
  }

  @override
  void paint(Canvas c, Size size) {
    final beat = anim.value * pat.beats;
    c.save();
    c.scale(size.width / 600, size.height / 360);
    c.clipRect(const Rect.fromLTWH(0, 0, 600, 360));
    c.drawRect(const Rect.fromLTWH(0, 0, 600, 360), _fill(_woodDark));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 14, 560, 196), const Radius.circular(10)),
        _fill(const Color(0xFFB67F50)));
    c.drawRect(const Rect.fromLTWH(20, 14, 230, 196), _fill(const Color(0x33000000)));
    c.drawRect(const Rect.fromLTWH(330, 14, 80, 196), _fill(const Color(0x33FFD27A)));
    for (var j = 0; j < 9; j++) {
      final y = 34.0 + j * 19;
      c.drawLine(Offset(30, y), Offset(570, y), _stroke(j % 2 == 0 ? const Color(0xFFCBC7D1) : const Color(0xFFD3A965), 2));
      c.drawCircle(Offset(250, y), 3.5, _fill(const Color(0xFFEDE6D8)));
      c.drawCircle(Offset(410, y), 3.5, _fill(const Color(0xFFEDE6D8)));
      _text(c, _fa(9 - j), Offset(8, y), 10, Colors.white60);
    }
    const lab = Color(0xCC2E1A0E);
    _text(c, 'پشت خرک', const Offset(150, 24), 11, lab);
    _text(c, 'سفید', const Offset(290, 24), 11, lab);
    _text(c, 'زرد', const Offset(370, 24), 11, lab);

    // برجسته‌شدن سیمی که تازه زده شده
    for (final h in pat.hits) {
      final dt = (beat - h.beat) % pat.beats;
      if (dt < .45) {
        final k = 1 - dt / .45;
        final at = _at(h);
        c.drawLine(Offset(30, at.dy), Offset(570, at.dy), _stroke(Color.fromRGBO(255, 190, 51, .85 * k), 4));
      }
    }
    final sl = _state(1, beat), sr = _state(0, beat);
    _hand(c, 1, sl);
    _hand(c, 0, sr);
    for (final pair in [[sr, _rc], [sl, _lc]]) {
      final s = pair[0] as _HS;
      if (s.p < .3) {
        final k = 1 - s.p / .3;
        c.drawCircle(s.from, 8 + s.p * 100, _stroke((pair[1] as Color).withAlpha((200 * k * s.v).round()), 3));
      }
    }
    _gauge(c, 550, sr.h, _rc, 'راست');
    _gauge(c, 50, sl.h, _lc, 'چپ');
    c.restore();
  }

  @override
  bool shouldRepaint(TwoHandPainter old) => old.pat != pat || old.intensity != intensity || old.bpm != bpm;
}

/// خط زمانی ضربه‌ها برای دو دست
class _TimelinePainter extends CustomPainter {
  _TimelinePainter(this.anim, this.pat) : super(repaint: anim);
  final Animation<double> anim;
  final _Pattern pat;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 600, size.height / 64);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 600, 64), const Radius.circular(10)),
        _fill(const Color(0xFF1D1823)));
    double x(double b) => 40 + b / pat.beats * 540;
    for (var hand = 0; hand < 2; hand++) {
      final y = 20.0 + hand * 26;
      final col = hand == 0 ? _rc : _lc;
      c.drawLine(Offset(40, y), Offset(580, y), _stroke(Colors.white24, 1.5));
      _text(c, hand == 0 ? 'راست' : 'چپ', Offset(20, y), 11, col, bold: true);
      for (final h in pat.hits.where((e) => e.hand == hand)) {
        c.drawCircle(Offset(x(h.beat), y), 4 + 4 * h.v, _fill(col));
      }
    }
    for (var b = 0; b < pat.beats; b++) {
      c.drawLine(Offset(x(b.toDouble()), 6), Offset(x(b.toDouble()), 10), _stroke(Colors.white38, 1));
    }
    final px = 40 + anim.value * 540;
    c.drawLine(Offset(px, 4), Offset(px, 60), _stroke(_gold, 2));
    c.restore();
  }

  @override
  bool shouldRepaint(_TimelinePainter old) => old.pat != pat;
}

class MotionPage extends StatefulWidget {
  const MotionPage({super.key, required this.onPluck});
  final void Function(int row, int note, [double volume]) onPluck;

  @override
  State<MotionPage> createState() => _MotionPageState();
}

class _MotionPageState extends State<MotionPage> with SingleTickerProviderStateMixin {
  static const _names = ['حرکت مچ', 'ضربه به سیم', 'راست و چپ', 'بین سیم‌ها و خرک‌ها', 'هماهنگی دو دست', 'سرعت و شدت'];
  static const _speeds = [.25, .5, 1.0, 2.0];
  static const _speedNames = ['۰٫۲۵×', '۰٫۵×', '۱×', '۲×'];

  late final AnimationController ctl;
  int scen = 0;
  double speed = 1, bpm = 90, intensity = .7, last = 0;
  bool playing = true, sound = true, loop = true;

  _Pattern get _pat => _patterns[scen];

  @override
  void initState() {
    super.initState();
    ctl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..addListener(_tick)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && !loop && mounted) setState(() => playing = false);
      });
    _apply();
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  void _apply() {
    final ms = (_pat.beats * 60000 / bpm / speed).round();
    ctl.duration = Duration(milliseconds: ms);
    if (playing) {
      if (loop) {
        ctl.repeat();
      } else {
        ctl.forward(from: ctl.value >= 1 ? 0 : ctl.value);
      }
    } else {
      ctl.stop();
    }
  }

  void _tick() {
    final v = ctl.value;
    if (playing && sound) {
      final pb = last * _pat.beats, nb = v * _pat.beats;
      for (final h in _pat.hits) {
        final hit = v >= last ? (pb < h.beat && h.beat <= nb) : (h.beat > pb || h.beat <= nb);
        if (hit) {
          widget.onPluck(h.r, (h.i + 2) % 7, (0.25 + 0.75 * intensity * h.v).clamp(0.0, 1.0).toDouble());
        }
      }
    }
    last = v;
  }

  void _restart() {
    ctl.value = 0;
    last = 0;
    setState(() => playing = true);
    _apply();
  }

  void _toggle() {
    setState(() => playing = !playing);
    if (playing && ctl.value >= 1) {
      ctl.value = 0;
      last = 0;
    }
    _apply();
  }

  void _pick(int i) {
    setState(() => scen = i);
    ctl.value = 0;
    last = 0;
    _apply();
  }

  Widget _frame(Widget child, {Color border = Colors.white24}) => Container(
        decoration: BoxDecoration(border: Border.all(color: border, width: 2), borderRadius: BorderRadius.circular(12)),
        child: ClipRRect(borderRadius: BorderRadius.circular(10), child: child),
      );

  Widget _side(int view, {bool notes = false}) => _frame(AspectRatio(
        aspectRatio: 600 / 360,
        child: CustomPaint(
          painter: HandPainter(
              anim: ctl, view: view, mode: 0, cycles: 4, pivot: true, notes: notes, amp: .4 + intensity * .9, wristMark: view == 2 && scen == 0),
        ),
      ));

  Widget _scene() {
    if (scen == 0) return _side(2, notes: true);
    if (scen == 1) {
      return Row(children: [
        Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('نمای کنار', style: TextStyle(fontSize: 12)),
          Flexible(child: _side(2)),
        ])),
        const SizedBox(width: 6),
        Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('نمای بالا', style: TextStyle(fontSize: 12)),
          Flexible(child: _side(0)),
        ])),
      ]);
    }
    return _frame(AspectRatio(
      aspectRatio: 600 / 360,
      child: CustomPaint(painter: TwoHandPainter(anim: ctl, pat: _pat, intensity: intensity, bpm: bpm)),
    ));
  }

  Widget _h(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(s, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _gold)),
      );

  Widget _b(String s, {String mark = '•', Color color = Colors.white}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$mark ', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          Expanded(child: Text(s, style: const TextStyle(fontSize: 14, height: 1.5))),
        ]),
      );

  List<Widget> _text() {
    switch (scen) {
      case 0:
        return [
          _h('حرکت بالا و پایین مچ'),
          _b('آرنج و ساعد تقریباً ثابت‌اند؛ مچ مثل لولا بالا و پایین می‌رود.'),
          _b('زاویه مچ را بالای تصویر ببینید: دامنه کم است و مچ شل می‌ماند.'),
          _b('حرکت پیوسته و رفت‌وبرگشتی است؛ مضراب روی سیم نمی‌ماند.'),
          _b('ابتدا با سرعت ۰٫۲۵× ببینید و همراهش با دست خالی تمرین کنید.', mark: '←', color: _gold),
        ];
      case 1:
        return [
          _h('نحوه ضربه زدن به سیم'),
          _b('چهار مرحله: ۱) بالا رفتن با مچ  ۲) فرود  ۳) برخورد  ۴) جهش فوری.'),
          _b('در نمای کنار، لرزش سیم بعد از برخورد دیده می‌شود.'),
          _b('در نمای بالا، حلقه‌ی زرد لحظه‌ی برخورد را نشان می‌دهد.'),
          _b('با نوار زمان، تصویر را روی لحظه‌ی برخورد نگه دارید.', mark: '←', color: _gold),
        ];
      case 2:
        return [
          _h('حرکت متناوب دست راست و چپ'),
          _b('دو دست به‌نوبت روی یک سیم می‌زنند: راست، چپ، راست، چپ.'),
          _b('وقتی یک دست بالاست، دست دیگر پایین است (نوارهای ارتفاع).'),
          _b('فاصله‌ی ضربه‌ها یکنواخت و شدت هر دو دست برابر باشد.'),
          _b('رنگ آبی دست راست و نارنجی دست چپ است.', mark: '←', color: _gold),
        ];
      case 3:
        return [
          _h('جابه‌جایی بین سیم‌ها و خرک‌ها'),
          _b('مضراب به‌جای کشیده‌شدن روی سیم‌ها، با یک قوس کوتاه بالا می‌رود و به سیم بعدی می‌رسد.'),
          _b('این مسیر از سیم‌های سفید به سیم زرد و سپس پشت خرک می‌رود.'),
          _b('چشم همیشه جلوتر از مضراب باشد و سیم هدف را ببیند.'),
          _b('شماره‌ی سمت چپ، شماره‌ی خرک است.', mark: '←', color: _gold),
        ];
      case 4:
        return [
          _h('هماهنگی دو دست'),
          _b('دست راست (آبی) ملودی را روی سیم‌های بالاتر می‌زند.'),
          _b('دست چپ (نارنجی) روی ضرب‌های قوی سیم‌های پایین‌تر را می‌زند.'),
          _b('خط زمانی پایین نشان می‌دهد کدام ضربه‌ها همزمان‌اند.'),
          _b('در ضرب‌های مشترک هر دو دست با هم پایین می‌آیند.', mark: '←', color: _gold),
        ];
      default:
        return [
          _h('کنترل سرعت و شدت'),
          _b('شدت بیشتر یعنی مضراب بالاتر می‌رود، ضربه محکم‌تر و صدا بلندتر است.'),
          _b('وقتی سرعت زیاد می‌شود، ارتفاع مضراب خودبه‌خود کم می‌شود؛ حرکت کوچک و سبک می‌ماند.'),
          _b('با دو لغزنده‌ی زیر، هر دو را تغییر دهید و نوار ارتفاع را ببینید.', mark: '←', color: _gold),
          Text('سرعت: ${_fa(bpm.round())} ضرب در دقیقه'),
          Slider(
              value: bpm,
              min: 40,
              max: 200,
              onChanged: (v) {
                setState(() => bpm = v);
                _apply();
              }),
          Text('شدت ضربه: ${_fa((intensity * 100).round())}٪'),
          Slider(value: intensity, min: .1, max: 1, onChanged: (v) => setState(() => intensity = v)),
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
              const Text('انیمیشن حرکات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (var i = 0; i < _names.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(_names[i], style: const TextStyle(fontSize: 13)),
                          selected: scen == i,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => _pick(i),
                        ),
                      ),
                  ]),
                ),
              ),
            ]),
            Expanded(
              child: Row(children: [
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                    child: Column(children: [
                      Expanded(child: Center(child: _scene())),
                      if (scen >= 2)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: SizedBox(
                              height: 48,
                              width: double.infinity,
                              child: CustomPaint(painter: _TimelinePainter(ctl, _pat))),
                        ),
                      Row(children: [
                        IconButton(tooltip: 'از اول', onPressed: _restart, icon: const Icon(Icons.replay)),
                        IconButton(
                            tooltip: playing ? 'توقف' : 'پخش',
                            onPressed: _toggle,
                            icon: Icon(playing ? Icons.pause_circle : Icons.play_circle, color: _gold, size: 32)),
                        Expanded(
                          child: AnimatedBuilder(
                            animation: ctl,
                            builder: (_, __) => Slider(
                              value: ctl.value.clamp(0.0, 1.0).toDouble(),
                              onChanged: (v) {
                                playing = false;
                                ctl.value = v;
                                last = v;
                                setState(() {});
                              },
                            ),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
                    child: ListView(children: [
                      ..._text(),
                      const Divider(),
                      const Text('سرعت پخش', style: TextStyle(color: Colors.white70)),
                      Wrap(spacing: 4, children: [
                        for (var i = 0; i < _speeds.length; i++)
                          ChoiceChip(
                            label: Text(_speedNames[i]),
                            selected: speed == _speeds[i],
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              setState(() => speed = _speeds[i]);
                              _apply();
                            },
                          ),
                      ]),
                      SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('صدا'),
                          value: sound,
                          onChanged: (v) => setState(() => sound = v)),
                      SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('تکرار پیوسته'),
                          value: loop,
                          onChanged: (v) {
                            setState(() => loop = v);
                            _apply();
                          }),
                    ]),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      );
}
