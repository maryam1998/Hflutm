import 'package:flutter/material.dart';

/// تصویرهای «مسیر آموزش»: شمارهٔ نکته -> تصویری که زیر آن می‌آید.
List<Widget> lessonFigures(String lesson, int point) => [
      if (lesson == 'آشنایی با سنتور و اجزای آن' && point == 1) const _Figure(_Santur(false), 'اجزای سنتور'),
      if (lesson == 'آشنایی با سنتور و اجزای آن' && point == 2) const _Figure(_Santur(true), 'سه ناحیهٔ صدا و جای ضربه'),
    ];

class _Figure extends StatelessWidget {
  const _Figure(this.painter, this.caption);
  final CustomPainter painter;
  final String caption;

  Widget get picture => AspectRatio(aspectRatio: 1080 / 560, child: CustomPaint(painter: painter));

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
