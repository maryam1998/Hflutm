import 'package:flutter/material.dart';
import 'handpics.dart';
import 'lesson_durations.dart';
import 'lesson_counting.dart';
import 'lesson_meter.dart';
import 'lesson_rest_melody.dart';
import 'lesson_santur.dart';
import 'lesson_tones.dart';

/// تصویرهای «مسیر آموزش»: شمارهٔ نکته -> تصویری که زیر آن می‌آید.
const _notes = 'نت‌خوانی: نام نت‌ها و علامت‌ها';
const _lengths = 'کشش نت‌ها (گرد، سفید، سیاه، چنگ…)';
const _rests = 'سکوت‌ها (نزن، ولی بشمار)';
const _meter = 'میزان و ضرب (۲/۴، ۳/۴، ۴/۴)';
const _compound = 'میزان مرکب: ۶/۸، ۱۲/۸ و ۵/۸';
const _rhythm = 'ریتم حرفه‌ای: سه‌گانه، سنکوپ و پیش‌ضرب';

List<Widget> lessonFigures(String lesson, int point) => [
      if (lesson == 'نشستن و قرارگیری بدن' && point == 1) const _PhotoFigure('assets/media/posture.png', 'نشستن درست (از پهلو)'),
      if (lesson == 'گرفتن مضراب' && point == 0) const _PhotoFigure('assets/media/grip_real.png', 'گرفتن مضراب'),
      if (lesson == 'حرکت صحیح مچ و دست' && point == 1) _Figure(_WristPhoto(), 'حرکت از مچ، ساعد ثابت', height: 360),
      if (lesson == 'ضربه‌های راست و چپ' && point == 1) const _Figure(_Music(_hands, 320), 'یکی‌درمیان', height: 320),
      if (lesson == _notes && point == 1) const _Figure(_Music(_scale, 380), 'نت‌ها روی حامل (از چپ به راست بخوان)', height: 380),
      if (lesson == _notes && point == 1) const LessonSantur(),
      if (lesson == _notes && point == 3) const _Figure(_Music(_accidentals, 300), 'علامت‌های تغییردهنده', height: 300),
      if (lesson == _notes && point == 3) const LessonTones(),
      if (lesson == _lengths && point == 1) const _Figure(_Music(_values, 340), 'شکل هر نت و تعداد ضرب', height: 340),
      if (lesson == _lengths && point == 1) const LessonDurations(),
      if (lesson == _lengths && point == 2) const _Figure(_Music(_halves, 440), 'هر ردیف، نصف ردیف بالایی', height: 440),
      if (lesson == _lengths && point == 5) const _Figure(_Music(_dotTie, 300), 'نقطه و خط پیوند', height: 300),
      if (lesson == _lengths && point == 6) const _Figure(_Music(_beams, 300), 'پرچم و بند', height: 300),
      if (lesson == _lengths && point == 6) const LessonCounting(),
      if (lesson == _rests && point == 0) const _Figure(_Music(_restValues, 340), 'شکل هر سکوت و تعداد ضرب', height: 340),
      if (lesson == _rests && point == 0) const LessonRests(),
      if (lesson == _rests && point == 0) const LessonRestMelody(),
      if (lesson == _rests && point == 1) const _Figure(_Music(_restPlace, 300), 'جای سکوت گرد و سفید', height: 300),
      if (lesson == _meter && point == 0) const _Figure(_Music(_bars, 320), 'خط میزان', height: 320),
      if (lesson == _meter && point == 1) const _Figure(_Music(_signature, 300), 'معنی کسر میزان', height: 300),
      if (lesson == _meter && point == 3) const _Figure(_Music(_strength, 320), 'قدرت ضرب‌ها در ۴/۴', height: 320),
      if (lesson == _meter && point == 3) const LessonMeter(),
      if (lesson == _compound && point == 1) const _Figure(_Music(_sixEight, 300), '۶/۸: دو گروه سه‌تایی', height: 300),
      if (lesson == _compound && point == 3) const _Figure(_Music(_compare, 440), 'تفاوت ۳/۴ و ۶/۸', height: 440),
      if (lesson == _compound && point == 5) const _Figure(_Music(_fiveEight, 300), '۵/۸ به شکل ۲+۳', height: 300),
      if (lesson == _rhythm && point == 0) const _Figure(_Music(_triplet, 300), 'سه‌گانه', height: 300),
      if (lesson == _rhythm && point == 1) const _Figure(_Music(_syncope, 320), 'سنکوپ', height: 320),
      if (lesson == _rhythm && point == 2) const _Figure(_Music(_pickup, 300), 'پیش‌ضرب', height: 300),
      if (lesson == _rhythm && point == 3) const _Figure(_Music(_syllables, 300), 'ریتم‌خوانی', height: 300),
      if (lesson == 'آشنایی با سنتور و اجزای آن' && point == 1) const _Figure(_Santur(false), 'اجزای سنتور'),
      if (lesson == 'آشنایی با سنتور و اجزای آن' && point == 2) const _Figure(_Santur(true), 'سه ناحیهٔ صدا و جای ضربه'),
    ];

/// عکس واقعی (مثل نشستن درست) روی زمینهٔ روشن؛ لمس = بزرگ‌نمایی
class _PhotoFigure extends StatelessWidget {
  const _PhotoFigure(this.asset, this.caption);
  final String asset, caption;

  Widget get picture => Container(
        decoration: BoxDecoration(color: const Color(0xFFF4EFE8), borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(8),
        child: Image.asset(asset,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                Text('جای عکس: $asset', style: const TextStyle(color: Colors.black54))),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: GestureDetector(
          onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(
                  backgroundColor: const Color(0xFF1D1924),
                  insetPadding: const EdgeInsets.all(8),
                  child: InteractiveViewer(maxScale: 4, child: picture))),
          child: Column(children: [
            ConstrainedBox(constraints: const BoxConstraints(maxHeight: 440), child: picture),
            Text('$caption (برای بزرگ شدن لمس کن)', style: const TextStyle(fontSize: 12, color: Colors.white54)),
          ]),
        ),
      );
}

class _Figure extends StatelessWidget {
  const _Figure(this.painter, this.caption, {this.height = 560});
  final double height;
  final CustomPainter painter;
  final String caption;

  Widget get picture => AspectRatio(aspectRatio: 1080 / height, child: CustomPaint(painter: painter));

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: GestureDetector(
          // لمس تصویر: بزرگ‌نمایی
          onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(
                  backgroundColor: const Color(0xFF1D1924),
                  insetPadding: const EdgeInsets.all(8),
                  child: InteractiveViewer(maxScale: 4, child: picture))),
          child: Column(children: [
            picture,
            Text('$caption (برای بزرگ شدن لمس کن)', style: const TextStyle(fontSize: 12, color: Colors.white54)),
          ]),
        ),
      );
}

/// «حرکت از مچ»: ساعد ثابت، دست واقعی حول مچ بالا و پایین می‌رود
class _WristPhoto extends CustomPainter {
  _WristPhoto() : super(repaint: RealHands.ready) {
    RealHands.load();
  }

  @override
  bool shouldRepaint(_WristPhoto old) => false;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 1080);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 1080, 360), const Radius.circular(16)),
        Paint()..color = const Color(0xFF1D1924));
    final p = _Pen(c);
    if (!RealHands.hasSide) {
      _wrist(p); // تا بارگذاری عکس، همان نقاشی ساده
      return;
    }
    const k = 1.5, armRot = -.12, down = 0.0, up = -.42;
    const w = Offset(560, 170);
    final tipDown = RealHands.sideAt(w, down, k, RealHands.sideTip);
    final tipUp = RealHands.sideAt(w, up, k, RealHands.sideTip);
    // سیم
    c.drawLine(Offset(690, tipDown.dy + 4), Offset(1050, tipDown.dy + 4), p.stroke(5, const Color(0xFFCBC7D1)));
    // دست در بالاترین نقطه (کم‌رنگ)، سپس ساعد و دست در لحظهٔ برخورد
    RealHands.paintSide(c, wrist: w, armRot: armRot, handRot: up, k: k, alpha: 90, drawArm: false);
    RealHands.paintSide(c, wrist: w, armRot: armRot, handRot: down, k: k);
    // آستین
    final cuff = RealHands.sideAt(w, armRot, k, RealHands.sideCuff);
    final far = cuff + (cuff - w) / (cuff - w).distance * 330;
    c.drawLine(
        far,
        cuff,
        Paint()
          ..color = const Color(0xFF3B3550)
          ..strokeWidth = 170
          ..strokeCap = StrokeCap.butt);
    c.drawCircle(w, 14, Paint()..color = Colors.redAccent);
    c.drawArc(Rect.fromCircle(center: w, radius: 262), -.04, .46, false, p.stroke(6, Colors.lightGreen));
    p.text('مچ: محور حرکت', 450, 318, Colors.redAccent);
    p.text('ساعد آرام', 250, 55, Colors.white);
    p.text('بالا', tipUp.dx + 10, tipUp.dy - 60);
    p.text('برگشت از روی سیم', 880, 325, Colors.white);
  }
}

class _Santur extends CustomPainter {
  const _Santur(this.zones);
  final bool zones;

  @override
  bool shouldRepaint(_Santur old) => old.zones != zones;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 1080);
    const yellow = Color(0xFFFFBE33), white = Color(0xFFE8E8E8);
    const blue = Color(0xFF4FC3F7), green = Color(0xFF81C784);

    Paint line(Color color, double w) => Paint()
      ..color = color
      ..strokeWidth = w
      ..style = PaintingStyle.stroke;

    void text(String s, Offset at, Color color) {
      final t = TextPainter(
          text: TextSpan(text: s, style: TextStyle(fontSize: 28, color: color, fontWeight: FontWeight.bold)),
          textDirection: TextDirection.rtl)
        ..layout();
      final r = Rect.fromCenter(center: at, width: t.width + 18, height: t.height + 6);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = const Color(0xE6000000));
      t.paint(c, at - Offset(t.width / 2, t.height / 2));
    }

    void label(String s, Offset at, Offset to, [Color color = Colors.white]) {
      c.drawLine(at, to, line(color, 2.5));
      c.drawCircle(to, 6, Paint()..color = color);
      text(s, at, color);
    }

    // جعبهٔ ذوزنقه‌ای
    final body = Path()
      ..moveTo(70, 470)
      ..lineTo(1015, 470)
      ..lineTo(790, 130)
      ..lineTo(310, 130)
      ..close();
    c.drawPath(body, Paint()..color = const Color(0xFF5D3A22));
    c.drawPath(body, line(const Color(0xFFB07A4A), 5));

    for (var i = 0; i < 9; i++) {
      final y = 430.0 - i * 32;
      final left = 125 + i * 25.1, right = 963 - i * 25.0;
      final wb = 428 + i * 7.0, yb = 762 - i * 13.0;
      if (zones) {
        void area(double a, double b, double at, Color color) =>
            c.drawLine(Offset(a, at), Offset(b, at), line(color.withAlpha(150), 12));
        area(yb - 110, yb - 16, y + 14, yellow);
        area(wb + 18, wb + 110, y, blue);
        area(wb - 110, wb - 18, y, green);
      }
      // هر خرک چهار سیم هم‌کوک دارد
      for (final d in const [-4.5, -1.5, 1.5, 4.5]) {
        c.drawLine(Offset(left, y + d), Offset(right, y + d), line(white, 1));
        c.drawLine(Offset(left, y + 14 + d), Offset(right, y + 14 + d), line(yellow, 1));
      }
      for (final b in [Offset(wb, y), Offset(yb, y + 14)]) {
        c.drawOval(Rect.fromCenter(center: b, width: 18, height: 26), Paint()..color = const Color(0xFFD9A066));
        c.drawOval(Rect.fromCenter(center: b, width: 18, height: 26), line(Colors.black, 2));
      }
      c.drawCircle(Offset(left, y + 7), 5, Paint()..color = Colors.grey); // سیم‌گیر
      c.drawCircle(Offset(right, y + 7), 7, Paint()..color = const Color(0xFFCFD8DC)); // گوشی
    }

    if (zones) {
      text('زیر: پشت خرک سفید (چپ)', const Offset(240, 515), green);
      text('میانی: سیم سفید', const Offset(580, 515), blue);
      text('بم: سیم زرد', const Offset(870, 515), yellow);
    } else {
      label('۹ خرک چپ', const Offset(370, 60), const Offset(484, 174));
      label('۹ خرک راست', const Offset(760, 60), const Offset(658, 188));
      label('سیم‌گیرها', const Offset(100, 200), const Offset(250, 277));
      label('گوشی‌ها (کوک)', const Offset(960, 200), const Offset(838, 277));
      label('سیم سفید', const Offset(210, 525), const Offset(300, 430), white);
      label('جعبهٔ صدا', const Offset(540, 525), const Offset(540, 470));
      label('سیم زرد', const Offset(870, 525), const Offset(850, 444), yellow);
    }
  }
}

const _gold = Color(0xFFFFBE33);

class _Music extends CustomPainter {
  const _Music(this.draw, this.height);
  final void Function(_Pen) draw;
  final double height;

  @override
  bool shouldRepaint(_Music old) => old.draw != draw;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 1080);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, 1080, height), const Radius.circular(16)),
        Paint()..color = const Color(0xFF1D1924));
    draw(_Pen(c));
  }
}

class _Pen {
  _Pen(this.c);
  final Canvas c;

  Paint stroke(double w, [Color color = Colors.white]) => Paint()
    ..color = color
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  Paint get fill => Paint()..color = Colors.white;

  void line(double x1, double y1, double x2, double y2, [double w = 3, Color color = Colors.white]) =>
      c.drawLine(Offset(x1, y1), Offset(x2, y2), stroke(w, color));

  void text(String s, double x, double y, [Color color = _gold, double size = 34]) {
    final t = TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.rtl)
      ..layout();
    t.paint(c, Offset(x - t.width / 2, y - t.height / 2));
  }

  /// kind: 0 گرد، 1 سفید، 2 سیاه، 3 چنگ، 4 دولاچنگ
  void note(double x, double y, int kind) {
    c.save();
    c.translate(x, y);
    c.rotate(-.3);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 46, height: 32), kind < 2 ? stroke(7) : fill);
    c.restore();
    if (kind == 0) return;
    line(x + 21, y - 6, x + 21, y - 110, 4);
    for (var f = 0; f < kind - 2; f++) {
      final top = y - 110 + f * 26;
      c.drawPath(
          Path()
            ..moveTo(x + 21, top)
            ..quadraticBezierTo(x + 58, top + 25, x + 45, top + 62),
          stroke(6));
    }
  }

  void rest(double x, double y, int kind) {
    if (kind < 2) {
      line(x - 45, y, x + 45, y, 3);
      c.drawRect(Rect.fromLTWH(x - 25, kind == 0 ? y : y - 20, 50, 20), fill);
    } else if (kind == 2) {
      c.drawPath(
          Path()
            ..moveTo(x - 10, y - 55)
            ..lineTo(x + 14, y - 22)
            ..lineTo(x - 8, y + 4)
            ..lineTo(x + 16, y + 34)
            ..quadraticBezierTo(x - 24, y + 22, x + 2, y + 56),
          stroke(8));
    } else {
      line(x + 20, y - 35, x - 8, y + 50, 5);
      for (var f = 0; f < kind - 2; f++) {
        final dy = y - 30 + f * 30, dx = x + 18 - f * 10;
        c.drawCircle(Offset(dx - 34, dy), 9, fill);
        c.drawPath(
            Path()
              ..moveTo(dx - 34, dy + 6)
              ..quadraticBezierTo(dx - 16, dy + 16, dx, dy - 5),
            stroke(5));
      }
    }
  }

  void staff(double bottom) {
    for (var i = 0; i < 5; i++) {
      line(30, bottom - i * 40, 1050, bottom - i * 40, 2, Colors.white54);
    }
  }
}

const _names = ['گرد', 'سفید', 'سیاه', 'چنگ', 'دولاچنگ'];
const _beats = ['۴ ضرب', '۲ ضرب', '۱ ضرب', '½ ضرب', '¼ ضرب'];

void _scale(_Pen p) {
  p.staff(260);
  // کلید سل: حلقه دور خط دوم (سل)
  p.c.drawPath(
      Path()
        ..moveTo(92, 224)
        ..cubicTo(72, 205, 96, 188, 110, 206)
        ..cubicTo(132, 252, 52, 266, 50, 218)
        ..cubicTo(48, 180, 118, 150, 108, 95)
        ..cubicTo(100, 55, 72, 90, 82, 135)
        ..lineTo(106, 285)
        ..cubicTo(112, 322, 64, 322, 72, 295),
      p.stroke(6, _gold));
  const names = ['دو', 'ر', 'می', 'فا', 'سل', 'لا', 'سی', 'دو'];
  for (var i = 0; i < 8; i++) {
    final x = 200.0 + i * 115, y = 300.0 - i * 20;
    if (i == 0) p.line(x - 35, y, x + 35, y, 3); // خط کمکی
    p.note(x, y, 0);
    p.text(names[i], x, 350);
  }
}

void _accidentals(_Pen p) {
  const names = ['دیز', 'بمل', 'کرن', 'سری'];
  const info = ['نیم‌پرده بالا', 'نیم‌پرده پایین', 'ربع‌پرده پایین', 'ربع‌پرده بالا'];
  for (var i = 0; i < 4; i++) {
    final x = 945.0 - i * 270;
    if (i == 0) {
      p.line(x - 14, 45, x - 14, 165, 5);
      p.line(x + 14, 35, x + 14, 155, 5);
      p.line(x - 32, 90, x + 32, 70, 11);
      p.line(x - 32, 135, x + 32, 115, 11);
    } else if (i == 1) {
      p.line(x - 14, 35, x - 14, 160, 5);
      p.c.drawPath(Path()..moveTo(x - 14, 110)..cubicTo(x + 35, 75, x + 45, 120, x - 14, 160), p.stroke(8));
    } else if (i == 2) {
      p.line(x - 14, 35, x - 14, 165, 5);
      p.c.drawPath(Path()..moveTo(x - 14, 90)..lineTo(x + 30, 112)..lineTo(x - 14, 155), p.stroke(8));
    } else {
      p.line(x, 40, x, 165, 5);
      p.c.drawPath(Path()..moveTo(x - 28, 65)..lineTo(x + 30, 90)..lineTo(x - 28, 105), p.stroke(7));
      p.c.drawPath(Path()..moveTo(x - 28, 105)..lineTo(x + 30, 125)..lineTo(x - 28, 145), p.stroke(7));
    }
    p.text(names[i], x, 210);
    p.text(info[i], x, 260, Colors.white, 28);
  }
}

void _values(_Pen p) {
  for (var k = 0; k < 5; k++) {
    final x = 970.0 - k * 215;
    p.note(x - 10, 170, k);
    p.text(_names[k], x, 240);
    p.text(_beats[k], x, 295, Colors.white);
  }
}

void _restValues(_Pen p) {
  for (var k = 0; k < 5; k++) {
    final x = 970.0 - k * 215;
    p.rest(x, 115, k);
    p.text('سکوت ${_names[k]}', x, 230);
    p.text(_beats[k], x, 290, Colors.white);
  }
}

void _halves(_Pen p) {
  for (var k = 0; k < 5; k++) {
    final y = 20.0 + k * 82, n = 1 << k;
    for (var i = 0; i < n; i++) {
      final r = Rect.fromLTWH(20 + i * 880 / n + 3, y, 880 / n - 6, 70);
      p.c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)),
          Paint()..color = Color.lerp(const Color(0xFF8A6A20), const Color(0xFF2E6E8E), k / 4)!);
      p.text(const ['۴', '۲', '۱', '½', '¼'][k], r.center.dx, r.center.dy, Colors.white, 30);
    }
    p.text(_names[k], 990, y + 35, _gold, 30);
  }
}

void _dotTie(_Pen p) {
  p.note(700, 160, 2);
  p.c.drawCircle(const Offset(745, 160), 8, p.fill);
  p.text('سیاه نقطه‌دار', 720, 215);
  p.text('۱ + ½ = ۱٫۵ ضرب', 720, 265, Colors.white);
  p.note(200, 160, 2);
  p.note(350, 160, 3);
  p.c.drawPath(Path()..moveTo(205, 185)..quadraticBezierTo(275, 230, 345, 185), p.stroke(6, _gold));
  p.text('خط پیوند', 280, 235);
  p.text('۱ + ½ = ۱٫۵ ضرب', 280, 275, Colors.white);
}

void _beams(_Pen p) {
  void pair(double x, int bars) {
    for (final dx in const [0.0, 110.0]) {
      p.note(x + dx, 170, 2);
    }
    for (var b = 0; b < bars; b++) {
      p.line(x + 21, 60 + b * 24, x + 131, 60 + b * 24, 12);
    }
  }

  p.note(930, 170, 3);
  p.note(820, 170, 3);
  p.text('دو چنگ جدا', 890, 235);
  pair(500, 1);
  p.text('چنگ با یک بند', 570, 235);
  pair(150, 2);
  p.text('دولاچنگ با دو بند', 220, 235);
}

void _restPlace(_Pen p) {
  p.staff(220);
  // خط چهارم = 100 ، خط سوم = 140
  p.c.drawRect(const Rect.fromLTWH(720, 100, 80, 20), p.fill);
  p.c.drawRect(const Rect.fromLTWH(280, 120, 80, 20), p.fill);
  p.text('گرد: آویزان از خط چهارم', 760, 262, _gold, 30);
  p.text('سفید: نشسته روی خط سوم', 320, 262, _gold, 30);
}

/// چند چنگ (یا سیاه، اگر bars صفر باشد) با بند مشترک
void _group(_Pen p, double x, int count, double gap, [int bars = 1, double y = 170]) {
  for (var i = 0; i < count; i++) {
    p.note(x + i * gap, y, 2);
  }
  if (bars > 0) p.line(x + 21, y - 110, x + (count - 1) * gap + 21, y - 110, 12);
}

void _barLine(_Pen p, double x) => p.line(x, 60, x, 220, 4);

void _bars(_Pen p) {
  p.staff(220);
  for (var m = 0; m < 2; m++) {
    for (var i = 0; i < 4; i++) {
      final x = 90.0 + m * 500 + i * 115;
      p.note(x, 180, 2);
      p.text(const ['۱', '۲', '۳', '۴'][i], x, 250);
    }
    p.text(m == 0 ? 'میزان اول' : 'میزان دوم', 260.0 + m * 500, 295, Colors.white);
  }
  _barLine(p, 520);
  _barLine(p, 1040);
}

void _signature(_Pen p) {
  p.text('۴', 540, 80, Colors.white, 100);
  p.line(490, 150, 590, 150, 6);
  p.text('۴', 540, 225, Colors.white, 100);
  p.line(610, 80, 690, 80, 3, _gold);
  p.text('چند ضرب در هر میزان', 870, 80);
  p.line(610, 225, 690, 225, 3, _gold);
  p.text('کدام نت یک ضرب است', 870, 225);
  p.text('۴ = سیاه', 250, 190, Colors.white);
  p.text('۸ = چنگ', 250, 235, Colors.white);
  p.text('۲ = سفید', 250, 280, Colors.white);
}

void _strength(_Pen p) {
  const power = [180.0, 70.0, 125.0, 70.0];
  const names = ['۱ قوی', '۲ ضعیف', '۳ نیمه‌قوی', '۴ ضعیف'];
  for (var i = 0; i < 4; i++) {
    final x = 150.0 + i * 260;
    p.c.drawRect(Rect.fromLTWH(x - 60, 230 - power[i], 120, power[i]), Paint()..color = _gold);
    p.text(names[i], x, 275, Colors.white);
  }
}

void _sixEight(_Pen p) {
  for (var g = 0; g < 2; g++) {
    final x = 150.0 + g * 480;
    _group(p, x, 3, 120);
    for (var i = 0; i < 3; i++) {
      p.text(const ['۱', '۲', '۳', '۴', '۵', '۶'][g * 3 + i], x + i * 120, 220, i == 0 ? _gold : Colors.white, i == 0 ? 46 : 32);
    }
    p.text('یک ضرب بزرگ', x + 120, 270);
  }
}

void _compare(_Pen p) {
  for (var g = 0; g < 3; g++) {
    _group(p, 100.0 + g * 260, 2, 100);
  }
  p.text('۳/۴', 960, 100, _gold, 48);
  p.text('۲ + ۲ + ۲', 450, 215, Colors.white);
  for (var g = 0; g < 2; g++) {
    _group(p, 100.0 + g * 390, 3, 100, 1, 380);
  }
  p.text('۶/۸', 960, 310, _gold, 48);
  p.text('۳ + ۳', 450, 420, Colors.white);
}

void _fiveEight(_Pen p) {
  _group(p, 150, 2, 120);
  _group(p, 540, 3, 120);
  p.text('۱ - ۲', 210, 230);
  p.text('۱ - ۲ - ۳', 660, 230);
  p.text('۵ چنگ = ۲ + ۳', 450, 275, Colors.white);
}

void _triplet(_Pen p) {
  _group(p, 150, 2, 160);
  p.text('دو چنگ = یک ضرب', 230, 235, Colors.white);
  _group(p, 650, 3, 120);
  p.text('۳', 790, 30, _gold, 40);
  p.text('سه‌گانه = همان یک ضرب', 790, 235);
}

void _syncope(_Pen p) {
  p.note(180, 160, 3);
  p.note(400, 160, 2);
  p.note(620, 160, 3);
  _barLine(p, 760);
  p.text('>', 400, 25, _gold, 48);
  p.text('۱', 180, 220, Colors.white);
  p.text('و', 290, 220, Colors.white);
  p.text('۲', 510, 220, Colors.white);
  p.text('و', 620, 220, Colors.white);
  p.text('نت بلند از «و» شروع می‌شود و از ضرب ۲ رد می‌شود', 540, 280);
}

void _pickup(_Pen p) {
  p.note(130, 170, 2);
  _barLine(p, 240);
  for (var i = 0; i < 3; i++) {
    p.note(350.0 + i * 130, 170, 2);
  }
  _barLine(p, 720);
  p.note(850, 170, 1);
  p.text('پیش‌ضرب ۱', 130, 250);
  p.text('میزان کامل ۳', 480, 250, Colors.white);
  p.text('آخر: ۲', 870, 250);
}

void _syllables(_Pen p) {
  p.note(870, 170, 2);
  p.text('تا', 870, 240);
  _group(p, 480, 2, 130);
  p.text('تی‌تی', 550, 240);
  p.rest(190, 120, 2);
  p.text('ساکت', 190, 240);
}

void _posture(_Pen p) {
  // صندلی
  p.line(720, 290, 840, 290, 10, Colors.brown);
  p.line(840, 160, 840, 410, 10, Colors.brown);
  p.line(730, 290, 730, 410, 10, Colors.brown);
  p.line(60, 410, 1020, 410, 3, Colors.white54); // زمین
  // بدن
  p.c.drawCircle(const Offset(785, 80), 36, p.fill);
  p.line(790, 125, 790, 280, 16); // پشت صاف
  p.line(790, 280, 640, 285, 16); // ران
  p.line(640, 285, 640, 402, 16); // ساق
  p.line(640, 405, 595, 405, 14); // کف پا
  p.line(785, 145, 730, 232, 13); // بازو
  p.line(730, 232, 560, 232, 13); // ساعد
  p.line(560, 232, 490, 242, 4, _gold); // مضراب
  // سنتور روی پایه
  p.line(360, 265, 560, 265, 18, const Color(0xFF8A5A32));
  p.line(390, 275, 530, 410, 7, Colors.brown);
  p.line(530, 275, 390, 410, 7, Colors.brown);
  p.text('پشت صاف', 950, 150);
  p.text('آرنج آزاد، کمی جلوتر', 900, 225, _gold, 28);
  p.text('ساعد افقی', 620, 180);
  p.text('کف پا روی زمین', 300, 395);
}

void _grip(_Pen p) {
  const skin = Color(0xFFE0AC7E);
  // انگشت اشاره و میانه زیر مضراب، شست از بالا
  p.line(900, 215, 700, 215, 46, skin);
  p.line(900, 275, 710, 265, 46, skin);
  p.line(910, 110, 735, 150, 52, skin);
  p.c.drawCircle(const Offset(720, 190), 34, p.stroke(10, _gold)); // حلقهٔ مضراب
  p.line(686, 190, 170, 190, 9, _gold);
  p.line(170, 190, 125, 160, 16, _gold);
  p.text('شست از بالا', 830, 55, Colors.white);
  p.text('اشاره و میانه', 800, 335, Colors.white);
  p.text('سر مضراب', 160, 110);
  p.text('سبک بگیر، نه سفت', 370, 270);
}

void _wrist(_Pen p) {
  const skin = Color(0xFFE0AC7E);
  p.line(880, 230, 620, 230, 50, skin); // ساعد
  for (final (end, a) in const [(Offset(480, 130), 80), (Offset(470, 230), 255)]) {
    p.line(620, 230, end.dx, end.dy, 38, skin.withAlpha(a));
    final d = end - const Offset(620, 230);
    p.line(end.dx, end.dy, end.dx + d.dx * 1.6, end.dy + d.dy * 1.6, 6, _gold.withAlpha(a));
  }
  p.c.drawCircle(const Offset(620, 230), 14, Paint()..color = Colors.redAccent);
  p.line(130, 275, 330, 275, 5); // سیم
  p.c.drawArc(Rect.fromCircle(center: const Offset(620, 230), radius: 330), 3.2, .38, false, p.stroke(6, Colors.lightGreen));
  p.text('مچ: محور حرکت', 640, 305, Colors.redAccent);
  p.text('ساعد آرام', 850, 160, Colors.white);
  p.text('بالا', 340, 60);
  p.text('برگشت از روی سیم', 230, 320, Colors.white);
}

void _hands(_Pen p) {
  for (var i = 0; i < 8; i++) {
    final x = 945.0 - i * 115, right = i.isEven;
    final color = right ? _gold : const Color(0xFF4FC3F7);
    p.c.drawCircle(Offset(x, right ? 90 : 190), 38, Paint()..color = color);
    p.text(right ? 'ر' : 'چ', x, right ? 90 : 190, Colors.black, 36);
    p.text('سل', x, 250, Colors.white, 30);
  }
  p.text('ر = دست راست ، چ = دست چپ (از راست به چپ بخوان)', 540, 295);
}
