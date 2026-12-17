import 'package:flutter/material.dart';
import 'main.dart' show Str, SanturPainter, pluck, zone, semi, names;

/// پرده و نیم‌پرده: بشنو، ببین، مقایسه کن.
/// خط نت‌ها: هر خانه یک نیم‌پرده؛ لمس هر خانه صدا می‌دهد و فاصله با نت قبلی می‌آید.
class LessonTones extends StatefulWidget {
  const LessonTones({super.key});

  @override
  State<LessonTones> createState() => _LessonTonesState();
}

const _gold = Color(0xFFFFBE33);
const _blue = Color(0xFF4FC3F7);
const _panel = Color(0xFF1D1924);

// دو۴ تا دو۵ روی سنتور: (ردیف، شمارهٔ خرک)
const _nat = [(0, 5), (0, 6), (1, 0), (1, 1), (1, 2), (1, 3), (1, 4), (1, 5)];
const _natSemi = [0, 2, 4, 5, 7, 9, 11, 12];

/// ارتفاع مطلق صدا برحسب نیم‌پرده
double _abs(Str s) => s.octave * 12 + semi[s.n] + s.off;

/// خانهٔ [t] از ۰ تا ۱۲ (دو تا دو بالا)؛ خانه‌های بین نت‌ها دیزِ نت پایین‌تر هستند
Str _tick(int t) {
  final k = _natSemi.indexOf(t);
  if (k >= 0) return Str(_nat[k].$1, _nat[k].$2);
  final b = _natSemi.indexOf(t - 1);
  return Str(_nat[b].$1, _nat[b].$2)..off = 1;
}

String _fa(Object n) => n
    .toString()
    .split('')
    .map((c) => '0123456789'.contains(c) ? '۰۱۲۳۴۵۶۷۸۹'[int.parse(c)] : (c == '.' ? '٫' : c))
    .join();

String _interval(double d) {
  d = d.abs();
  if (d == 0) return 'همان نت';
  if (d == .5) return 'ربع‌پرده (نصف یک نیم‌پرده)';
  if (d == 1) return 'یک نیم‌پرده';
  if (d == 2) return 'دو نیم‌پرده = یک پرده';
  return '${_fa(d == d.roundToDouble() ? d.toInt() : d)} نیم‌پرده';
}

class _LessonTonesState extends State<LessonTones> {
  final strings = [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];
  late final ticks = [for (var t = 0; t <= 12; t++) _tick(t)];
  Str? cur, prev;
  int run = 0;
  String caption = 'یک خانه را بزن، بعد خانهٔ دیگر؛ فاصله‌شان را می‌شنوی و می‌بینی';

  late final demos = <(String, List<Str>, String, int)>[
    ('می ← فا: نیم‌پرده', [ticks[4], ticks[5]], 'می تا فا: یک نیم‌پرده، کوچک‌ترین قدم', 800),
    ('دو ← ر: پرده', [ticks[0], ticks[2]], 'دو تا ر: دو نیم‌پرده = یک پرده', 800),
    ('پرده = دو نیم‌پرده', [ticks[0], ticks[1], ticks[2]], 'دو ← دو دیز ← ر: دو قدم کوچک پشت‌سرهم همان یک پرده است', 700),
    ('سی ← دو: نیم‌پرده', [ticks[11], ticks[12]], 'سی تا دو: یک نیم‌پرده', 800),
    ('ربع‌پرده: می ← می کرن', [ticks[4], Str(1, 0)..off = -.5], 'می تا می کرن: ربع‌پرده، نصف یک نیم‌پرده', 800),
    (
      'گام: پرده و نیم‌پرده',
      [for (final i in [0, 2, 4, 5, 7, 9, 11, 12]) ticks[i]],
      'پرده، پرده، نیم‌پرده، پرده، پرده، پرده، نیم‌پرده',
      560
    ),
    ('همهٔ نیم‌پرده‌ها', [for (var t = 0; t <= 12; t++) ticks[t]], 'همهٔ قدم‌ها برابرند: هر قدم یک نیم‌پرده', 320),
  ];

  @override
  void dispose() {
    run++;
    super.dispose();
  }

  void _hit(Str s) {
    pluck(s);
    if (!mounted) return;
    setState(() {
      prev = cur;
      cur = s;
      caption = prev == null ? s.label : '${prev!.label} ← ${s.label}: ${_interval(_abs(s) - _abs(prev!))}';
    });
  }

  void _tap(Str s) {
    run++;
    _hit(s);
  }

  Future<void> _seq(List<Str> list, String summary, int ms) async {
    final my = ++run;
    setState(() {
      prev = null;
      cur = null;
    });
    for (final s in list) {
      if (!mounted || my != run) return;
      _hit(s);
      await Future.delayed(Duration(milliseconds: ms));
    }
    if (mounted && my == run) setState(() => caption = summary);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('پرده و نیم‌پرده را بشنو و ببین', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          const Text(
              'نیم‌پرده کوچک‌ترین قدم بین دو صداست؛ هر خانهٔ زیر یک نیم‌پرده است. پرده یعنی دو نیم‌پرده (دو خانه). بعضی نت‌های کنار هم یک خانه فاصله دارند (می و فا) و بعضی دو خانه (دو و ر).',
              style: TextStyle(fontSize: 13, height: 1.7, color: Colors.white70)),
          const SizedBox(height: 6),
          AspectRatio(
            aspectRatio: 1080 / 270,
            child: FittedBox(
              child: SizedBox(
                width: 1080,
                height: 270,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) {
                    var best = 0;
                    for (var t = 1; t <= 12; t++) {
                      if ((d.localPosition.dx - _x(t.toDouble())).abs() < (d.localPosition.dx - _x(best.toDouble())).abs()) best = t;
                    }
                    if ((d.localPosition.dx - _x(best.toDouble())).abs() < 45) _tap(ticks[best]);
                  },
                  child: CustomPaint(painter: _RulerPainter(cur, prev)),
                ),
              ),
            ),
          ),
          Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.center, children: [
            for (final d in demos)
              ActionChip(label: Text(d.$1, style: const TextStyle(fontSize: 12)), onPressed: () => _seq(d.$2, d.$3, d.$4)),
          ]),
          const SizedBox(height: 6),
          AspectRatio(
            aspectRatio: 1080 / 399,
            child: FittedBox(
              child: SizedBox(
                width: 1080,
                height: 399,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) {
                    final p = d.localPosition;
                    final hits = strings.where((s) => zone(s).contains(p)).toList()
                      ..sort((a, b) => (zone(a).center.dy - p.dy).abs().compareTo((zone(b).center.dy - p.dy).abs()));
                    if (hits.isNotEmpty) _tap(hits.first);
                  },
                  child: CustomPaint(painter: SanturPainter(cur)),
                ),
              ),
            ),
          ),
          Text(caption, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: _gold, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}

double _x(double t) => 70 + t * (940 / 12);

class _RulerPainter extends CustomPainter {
  _RulerPainter(this.cur, this.prev);
  final Str? cur, prev;

  @override
  bool shouldRepaint(_RulerPainter old) => old.cur != cur || old.prev != prev;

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

  @override
  void paint(Canvas c, Size size) {
    const y = 100.0;
    c.drawLine(const Offset(40, y), const Offset(1040, y), _p(3, Colors.white24));
    for (var t = 0; t <= 12; t++) {
      final k = _natSemi.indexOf(t);
      if (k >= 0) {
        c.drawCircle(Offset(_x(t.toDouble()), y), 20, Paint()..color = Colors.white);
        final s = Str(_nat[k].$1, _nat[k].$2);
        _text(c, names[s.n], Offset(_x(t.toDouble()), 48), Colors.white, 26);
      } else {
        c.drawCircle(Offset(_x(t.toDouble()), y), 10, Paint()..color = Colors.white38);
      }
    }
    // زیر هر دو نت کنار هم: پرده (آبی) یا نیم‌پرده (طلایی)
    for (var k = 0; k < 7; k++) {
      final a = _x(_natSemi[k].toDouble()), b = _x(_natSemi[k + 1].toDouble());
      final tone = _natSemi[k + 1] - _natSemi[k] == 2;
      final col = tone ? _blue : _gold;
      c.drawLine(Offset(a + 6, 160), Offset(b - 6, 160), _p(9, col));
      _text(c, tone ? 'پرده' : 'نیم‌پرده', Offset((a + b) / 2, 192), col, 22);
    }
    final p = prev, q = cur;
    if (p != null) _ring(c, p, Colors.white70, 3);
    if (q != null) _ring(c, q, _gold, 5);
    if (p != null && q != null) {
      final a = _x(_abs(p) - 48), b = _x(_abs(q) - 48);
      c.drawLine(Offset(a, 238), Offset(b, 238), _p(8, _gold));
      c.drawLine(Offset(a, 226), Offset(a, 250), _p(4, _gold));
      c.drawLine(Offset(b, 226), Offset(b, 250), _p(4, _gold));
    }
  }

  void _ring(Canvas c, Str s, Color col, double w) {
    final t = _abs(s) - 48;
    if (t < -.01 || t > 12.01) return;
    c.drawCircle(Offset(_x(t), 100), 30, _p(w, col));
    if (t != t.roundToDouble()) c.drawCircle(Offset(_x(t), 100), 8, Paint()..color = col);
  }
}
