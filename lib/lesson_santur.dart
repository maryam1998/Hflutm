import 'package:flutter/material.dart';
import 'main.dart' show Str, SanturPainter, pluck, zone, names, fa;

/// سنتور و حاملِ هم‌زمان داخل خود درس.
/// • لمس سیم ← صدا + نت همان لحظه روی حامل
/// • لمس نت روی حامل ← صدا + سیم روی سنتور روشن می‌شود
/// • «پخش گام»: نت‌های ردیف سفید یکی‌یکی، با صدا و هایلایت هر دو طرف
class LessonSantur extends StatefulWidget {
  const LessonSantur({super.key});

  @override
  State<LessonSantur> createState() => _LessonSanturState();
}

const _gold = Color(0xFFFFBE33);

/// جای نت روی حامل: ۰ = دو۴ (خط کمکی)، هر پله یک نت (خط/فاصله)
int _step(Str s) => (s.octave - 4) * 7 + s.n;

class _LessonSanturState extends State<LessonSantur> {
  final strings = [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];
  Str? active;
  int run = 0;
  bool playing = false;

  List<Str> get white => [for (final s in strings) if (s.r == 1) s];

  @override
  void dispose() {
    run++;
    super.dispose();
  }

  void hit(Str s) {
    pluck(s);
    if (mounted) setState(() => active = s);
  }

  void tapSantur(Offset p) {
    final hits = strings.where((s) => zone(s).contains(p)).toList()
      ..sort((a, b) => (zone(a).center.dy - p.dy).abs().compareTo((zone(b).center.dy - p.dy).abs()));
    if (hits.isNotEmpty) hit(hits.first);
  }

  void tapStaff(Offset p) {
    final w = white;
    var best = 0;
    for (var i = 1; i < w.length; i++) {
      if ((p.dx - _noteX(i)).abs() < (p.dx - _noteX(best)).abs()) best = i;
    }
    if ((p.dx - _noteX(best)).abs() < 55) hit(w[best]);
  }

  Future<void> playScale() async {
    final my = ++run;
    setState(() => playing = true);
    for (final s in white) {
      if (!mounted || my != run) return;
      hit(s);
      await Future.delayed(const Duration(milliseconds: 560));
    }
    if (mounted && my == run) setState(() => playing = false);
  }

  void stop() {
    run++;
    setState(() => playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = active;
    final row = s == null ? '' : ['ردیف زرد', 'ردیف سفید', 'پشت خرک'][s.r];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF1D1924), borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('نت و سنتور، هم‌زمان', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          AspectRatio(
            aspectRatio: 1080 / 390,
            child: FittedBox(
              child: SizedBox(
                width: 1080,
                height: 390,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => tapStaff(d.localPosition),
                  child: CustomPaint(painter: _StaffPainter(active, white)),
                ),
              ),
            ),
          ),
          AspectRatio(
            aspectRatio: 1080 / 399,
            child: FittedBox(
              child: SizedBox(
                width: 1080,
                height: 399,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => tapSantur(d.localPosition),
                  child: CustomPaint(painter: SanturPainter(active)),
                ),
              ),
            ),
          ),
          Text(s == null ? 'روی نت یا روی سیم بزن' : '${s.label} | خرک ${fa(s.i + 1)} | $row',
              style: const TextStyle(fontSize: 15, color: Colors.white70)),
          const SizedBox(height: 6),
          playing
              ? OutlinedButton.icon(onPressed: stop, icon: const Icon(Icons.stop), label: const Text('توقف'))
              : FilledButton.icon(
                  onPressed: playScale, icon: const Icon(Icons.play_arrow), label: const Text('پخش گام (ردیف سفید)')),
        ]),
      ),
    );
  }
}

double _noteX(int i) => 190.0 + i * 100;
// پایین‌ترین خط حامل (می۴) روی y=250 و هر پله ۱۲ پیکسل
double _noteY(int step) => 274.0 - 12 * step;

class _StaffPainter extends CustomPainter {
  _StaffPainter(this.active, this.white);
  final Str? active;
  final List<Str> white;

  @override
  bool shouldRepaint(_StaffPainter old) => old.active != active;

  Paint _p(double w, Color c) => Paint()
    ..color = c
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  void _text(Canvas c, String s, Offset at, Color color, double size) {
    final t = TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.rtl)
      ..layout();
    t.paint(c, at - Offset(t.width / 2, t.height / 2));
  }

  void _head(Canvas c, double x, int step, Color color, {bool ghost = false}) {
    final y = _noteY(step);
    for (var l = 0; l >= step; l -= 2) {
      c.drawLine(Offset(x - 32, _noteY(l)), Offset(x + 32, _noteY(l)), _p(2, Colors.white54));
    }
    for (var l = 12; l <= step; l += 2) {
      c.drawLine(Offset(x - 32, _noteY(l)), Offset(x + 32, _noteY(l)), _p(2, Colors.white54));
    }
    c.save();
    c.translate(x, y);
    c.rotate(-.3);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 34, height: 24),
        ghost ? _p(3, color) : (Paint()..color = color));
    c.restore();
    if (ghost) return;
    if (step < 6) {
      c.drawLine(Offset(x + 15, y - 3), Offset(x + 15, y - 70), _p(3, color));
    } else {
      c.drawLine(Offset(x - 15, y + 3), Offset(x - 15, y + 70), _p(3, color));
    }
  }

  @override
  void paint(Canvas c, Size size) {
    for (var i = 0; i < 5; i++) {
      final y = 250 - i * 24.0;
      c.drawLine(Offset(20, y), Offset(1060, y), _p(2, Colors.white54));
    }
    // کلید سل (همان شکل نمای درس، کوچک‌شده تا روی حامل فشرده بنشیند)
    c.save();
    c.translate(16, 250);
    c.scale(.6);
    c.translate(-45, -260);
    c.drawPath(
        Path()
          ..moveTo(92, 224)
          ..cubicTo(72, 205, 96, 188, 110, 206)
          ..cubicTo(132, 252, 52, 266, 50, 218)
          ..cubicTo(48, 180, 118, 150, 108, 95)
          ..cubicTo(100, 55, 72, 90, 82, 135)
          ..lineTo(106, 285)
          ..cubicTo(112, 322, 64, 322, 72, 295),
        _p(6, _gold));
    c.restore();
    // نت‌های ردیف سفید: کم‌رنگ و قابل لمس
    for (var i = 0; i < white.length; i++) {
      _head(c, _noteX(i), _step(white[i]), Colors.white38, ghost: true);
      _text(c, names[white[i].n], Offset(_noteX(i), 362), Colors.white54, 26);
    }
    final s = active;
    if (s == null) return;
    final x = _noteX(s.i);
    _head(c, x, _step(s), _gold);
    _text(c, s.label, Offset(x, 362), _gold, 28);
  }
}
