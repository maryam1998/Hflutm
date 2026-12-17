import 'package:flutter/material.dart';
import 'main.dart' show Str, SanturPainter, pluck, zone, fa;

const _gold = Color(0xFFFFBE33);
const _panel = Color(0xFF1D1924);
const _cell = Color(0xFF26222B);

List<Str> _allStrings() => [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];

/// سنتور لمسی کوچک؛ هر سیم را بزنی [onHit] صدا می‌زند
class _SanturStrip extends StatelessWidget {
  const _SanturStrip({required this.strings, required this.active, required this.onHit});
  final List<Str> strings;
  final Str? active;
  final void Function(Str) onHit;

  @override
  Widget build(BuildContext context) => AspectRatio(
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
                if (hits.isNotEmpty) onHit(hits.first);
              },
              child: CustomPaint(painter: SanturPainter(active)),
            ),
          ),
        ),
      );
}

// ===========================================================================
// سکوت‌ها: نزن، ولی بشمار
// ===========================================================================

/// رویداد: (طول به ضرب، سکوت است؟)
typedef _Ev = (double, bool);

const _restNames = ['سکوت گرد', 'سکوت سفید', 'سکوت سیاه', 'سکوت چنگ'];
const _restInfo = ['۴ ضرب', '۲ ضرب', '۱ ضرب', '½ ضرب'];
const List<List<_Ev>> _restBars = [
  [(4.0, true)],
  [(1.0, false), (1.0, false), (2.0, true)],
  [(1.0, false), (1.0, true), (1.0, false), (1.0, true)],
  [(.5, false), (.5, true), (.5, false), (.5, true), (.5, false), (.5, true), (.5, false), (.5, true)],
];
const List<_Ev> _refBar = [(1.0, false), (1.0, false), (1.0, false), (1.0, false)];

class LessonRests extends StatefulWidget {
  const LessonRests({super.key});

  @override
  State<LessonRests> createState() => _LessonRestsState();
}

class _LessonRestsState extends State<LessonRests> {
  final strings = _allStrings();
  late final Str sol = strings.firstWhere((s) => s.r == 1 && s.i == 2);
  int sel = -1, run = 0;
  Str? active;
  double pos = -1;
  bool resting = false;
  String bar = '';

  @override
  void dispose() {
    run++;
    super.dispose();
  }

  Future<void> _bar(String name, List<_Ev> events, int my) async {
    var at = 0.0;
    for (final e in events) {
      if (!mounted || my != run) return;
      if (!e.$2) pluck(sol);
      setState(() {
        bar = name;
        pos = at;
        resting = e.$2;
        active = e.$2 ? null : sol;
      });
      await Future.delayed(Duration(milliseconds: (e.$1 * 600).round()));
      at += e.$1;
    }
  }

  Future<void> play(int k) async {
    final my = ++run;
    setState(() => sel = k);
    await _bar('میزان ۱: چهار ضربهٔ پشت‌سرهم', _refBar, my);
    await _bar('میزان ۲: ${_restNames[k]} (${_restInfo[k]})', _restBars[k], my);
    if (mounted && my == run) {
      setState(() {
        active = null;
        pos = -1;
        resting = false;
        bar = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('سکوت را بشنو: نزن، ولی بشمار', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(children: [
            for (var k = 0; k < 4; k++)
              Expanded(
                child: GestureDetector(
                  onTap: () => play(k),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: sel == k ? const Color(0x33FFBE33) : _cell,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: sel == k ? _gold : Colors.white24, width: 2),
                    ),
                    child: Column(children: [
                      Text(_restNames[k], style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: sel == k ? _gold : Colors.white)),
                      Text(_restInfo[k], style: const TextStyle(fontSize: 11, color: Colors.white60)),
                    ]),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          // ضرب‌های میزان؛ هنگام سکوت خانه آبی می‌شود و سیم روشن نیست
          Row(children: [
            for (var b = 0; b < 4; b++)
              Expanded(
                child: Container(
                  height: 34,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: pos >= 0 && pos.floor() == b ? (resting ? const Color(0xFF4FC3F7) : _gold) : _cell,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(pos >= 0 && pos.floor() == b && resting ? '${fa(b + 1)} سکوت' : fa(b + 1),
                      style: TextStyle(fontWeight: FontWeight.bold, color: pos >= 0 && pos.floor() == b ? Colors.black : Colors.white70)),
                ),
              ),
          ]),
          const SizedBox(height: 4),
          _SanturStrip(
              strings: strings,
              active: active,
              onHit: (s) {
                run++;
                pluck(s);
                setState(() {
                  active = s;
                  pos = -1;
                });
              }),
          Text(bar.isEmpty ? 'روی یک سکوت بزن؛ اول چهار ضربه، بعد میزانی با آن سکوت' : bar,
              style: const TextStyle(fontSize: 14, color: Colors.white70)),
        ]),
      ),
    );
  }
}

// ===========================================================================
// میزان و ضرب: ضرب قوی و ضعیف
// ===========================================================================

const _meters = ['۲/۴', '۳/۴', '۴/۴', '۶/۸'];
// قدرت هر ضرب (۱ قوی، کم‌تر = ضعیف‌تر)
const _power = [
  [1.0, .45],
  [1.0, .45, .45],
  [1.0, .45, .75, .45],
  [1.0, .45, .45, .75, .45, .45],
];

class LessonMeter extends StatefulWidget {
  const LessonMeter({super.key});

  @override
  State<LessonMeter> createState() => _LessonMeterState();
}

class _LessonMeterState extends State<LessonMeter> {
  final strings = _allStrings();
  late final Str sol = strings.firstWhere((s) => s.r == 1 && s.i == 2);
  int sel = -1, run = 0, now = -1;
  Str? active;

  @override
  void dispose() {
    run++;
    super.dispose();
  }

  Future<void> play(int m) async {
    final my = ++run;
    setState(() => sel = m);
    final p = _power[m];
    final ms = m == 3 ? 340 : 620;
    for (var bar = 0; bar < 3; bar++) {
      for (var b = 0; b < p.length; b++) {
        if (!mounted || my != run) return;
        pluck(sol, p[b], p[b] > .9 ? 2 : p[b] > .6 ? 1 : 0);
        setState(() {
          now = b;
          active = sol;
        });
        await Future.delayed(Duration(milliseconds: ms));
      }
    }
    if (mounted && my == run) {
      setState(() {
        now = -1;
        active = null;
      });
    }
  }

  void stop() {
    run++;
    setState(() {
      now = -1;
      active = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = sel < 0 ? const <double>[] : _power[sel];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('ضرب قوی و ضعیف را بشنو', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(children: [
            for (var m = 0; m < 4; m++)
              Expanded(
                child: GestureDetector(
                  onTap: () => sel == m && now >= 0 ? stop() : play(m),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel == m ? const Color(0x33FFBE33) : _cell,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: sel == m ? _gold : Colors.white24, width: 2),
                    ),
                    child: Text(_meters[m], style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: sel == m ? _gold : Colors.white)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          // ستون هر ضرب: بلندی = قدرت ضرب؛ ضرب جاری روشن می‌شود
          SizedBox(
            height: 74,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (p.isEmpty)
                const Expanded(child: Center(child: Text('یک میزان را انتخاب کن', style: TextStyle(color: Colors.white54))))
              else
                for (var b = 0; b < p.length; b++)
                  Expanded(
                    child: Container(
                      height: 24 + 48 * p[b],
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: now == b ? _gold : Color.lerp(_cell, const Color(0xFF6D6A78), p[b]),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(fa(b + 1), style: TextStyle(fontWeight: FontWeight.bold, color: now == b ? Colors.black : Colors.white)),
                    ),
                  ),
            ]),
          ),
          const SizedBox(height: 4),
          _SanturStrip(
              strings: strings,
              active: active,
              onHit: (s) {
                run++;
                pluck(s);
                setState(() {
                  active = s;
                  now = -1;
                });
              }),
          Text(sel < 0 ? 'روی یک میزان بزن' : 'ضرب ۱ قوی‌ترین است${sel == 2 ? '، ضرب ۳ نیمه‌قوی' : sel == 3 ? '، ضرب ۴ نیمه‌قوی' : ''}',
              style: const TextStyle(fontSize: 14, color: Colors.white70)),
        ]),
      ),
    );
  }
}
