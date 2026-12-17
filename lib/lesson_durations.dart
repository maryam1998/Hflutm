import 'package:flutter/material.dart';
import 'main.dart' show Str, SanturPainter, pluck, zone, fa;

/// کشش نت‌ها روی سنتور، هم‌زمان با شکل نت.
/// لمس هر نت = یک میزان ۴ضربی با همان نت روی سیم «سل» نواخته می‌شود؛
/// سیم روی سنتور روشن می‌شود و ضرب‌ها شمرده می‌شوند.
class LessonDurations extends StatefulWidget {
  const LessonDurations({super.key});

  @override
  State<LessonDurations> createState() => _LessonDurationsState();
}

const _gold = Color(0xFFFFBE33);
const _kinds = ['گرد', 'سفید', 'سیاه', 'چنگ', 'دولاچنگ'];
const _beatsText = ['۴ ضرب', '۲ ضرب', '۱ ضرب', '½ ضرب', '¼ ضرب'];
const _beats = [4.0, 2.0, 1.0, .5, .25];
const _beatMs = 650; // هر ضرب (حدود تمپوی ۹۰)

class _LessonDurationsState extends State<LessonDurations> {
  final strings = [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];
  int sel = -1;
  int run = 0;
  Str? active;
  double pos = -1; // جای فعلی در میزان، برحسب ضرب (۰ تا ۴)
  late final Str sol = strings.firstWhere((s) => s.r == 1 && s.i == 2);

  @override
  void dispose() {
    run++;
    super.dispose();
  }

  Future<void> playBar(int kind) async {
    final my = ++run;
    final b = _beats[kind];
    final count = (4 / b).round();
    setState(() => sel = kind);
    for (var k = 0; k < count; k++) {
      if (!mounted || my != run) return;
      pluck(sol);
      setState(() {
        active = sol;
        pos = k * b;
      });
      await Future.delayed(Duration(milliseconds: (b * _beatMs).round()));
    }
    if (mounted && my == run) {
      setState(() {
        active = null;
        pos = -1;
      });
    }
  }

  void tapSantur(Offset p) {
    final hits = strings.where((s) => zone(s).contains(p)).toList()
      ..sort((a, b) => (zone(a).center.dy - p.dy).abs().compareTo((zone(b).center.dy - p.dy).abs()));
    if (hits.isEmpty) return;
    run++;
    pluck(hits.first);
    setState(() {
      active = hits.first;
      pos = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF1D1924), borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('کشش نت‌ها را بشنو و ببین', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(children: [
            for (var k = 0; k < 5; k++)
              Expanded(
                child: GestureDetector(
                  onTap: () => playBar(k),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: sel == k ? const Color(0x33FFBE33) : const Color(0xFF26222B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: sel == k ? _gold : Colors.white24, width: 2),
                    ),
                    child: Column(children: [
                      SizedBox(height: 70, child: AspectRatio(aspectRatio: .5, child: CustomPaint(painter: _NoteIcon(k, sel == k ? _gold : Colors.white)))),
                      Text(_kinds[k], style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: sel == k ? _gold : Colors.white)),
                      Text(_beatsText[k], style: const TextStyle(fontSize: 11, color: Colors.white60)),
                    ]),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          // یک میزان ۴ضربی: ضربِ جاری روشن می‌شود
          Row(children: [
            for (var b = 0; b < 4; b++)
              Expanded(
                child: Container(
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: pos >= 0 && pos.floor() == b ? _gold : const Color(0xFF26222B),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(fa(b + 1),
                      style: TextStyle(fontWeight: FontWeight.bold, color: pos >= 0 && pos.floor() == b ? Colors.black : Colors.white70)),
                ),
              ),
          ]),
          const SizedBox(height: 4),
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
          Text(sel < 0 ? 'روی یک نت بزن تا یک میزان ۴ضربی با آن نواخته شود' : 'یک میزان: ${_kinds[sel]} = ${_beatsText[sel]}',
              style: const TextStyle(fontSize: 14, color: Colors.white70)),
        ]),
      ),
    );
  }
}

/// شکل نت: ۰ گرد، ۱ سفید، ۲ سیاه، ۳ چنگ، ۴ دولاچنگ
class _NoteIcon extends CustomPainter {
  _NoteIcon(this.kind, this.color);
  final int kind;
  final Color color;

  @override
  bool shouldRepaint(_NoteIcon old) => old.kind != kind || old.color != color;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 60);
    Paint stroke(double w) => Paint()
      ..color = color
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    c.save();
    c.translate(22, 100);
    c.rotate(-.3);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 34, height: 24), kind < 2 ? stroke(5) : (Paint()..color = color));
    c.restore();
    if (kind == 0) return;
    c.drawLine(const Offset(37, 97), const Offset(37, 25), stroke(3));
    for (var f = 0; f < kind - 2; f++) {
      final top = 25.0 + f * 18;
      c.drawPath(Path()..moveTo(37, top)..quadraticBezierTo(60, top + 14, 50, top + 38), stroke(4));
    }
  }
}
