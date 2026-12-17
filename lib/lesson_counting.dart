import 'package:flutter/material.dart';
import 'engrave.dart' show Score, ScoreView;
import 'main.dart' show Str, SanturPainter, pluck, zone, fa;
import 'sheet.dart' show SheetNote, parseMusicXml;

/// شمردن چنگ و دولاچنگ: نت واقعی روی حامل، شمارهٔ ضرب‌ها زیر هر نت
/// (مثل شمارهٔ مدادی کتاب: «۱ و ۲ و ...» و «۱ ای و آ ...») و پخش روی سنتور.

const _gold = Color(0xFFFFBE33);
const _panel = Color(0xFF1D1924);
const _cell = Color(0xFF26222B);
const _paper = Color(0xFFF4EFE8);

// نت‌ها روی حامل (اندیس دیاتونیک: اکتاو × ۷ + نت، دو = ۰)
// سکوت: اندیس -۱ (شمارهٔ زیر آن، زیر نت قبلی با رنگ آبی نوشته می‌شود)
const _r = -1;
const _e = 30, _f = 31, _g = 32, _a = 33, _b = 34, _c = 35, _d = 36;

/// (نت، کشش به ضرب سیاه، شمارهٔ زیر نت)
typedef _N = (int, double, String);

class _Practice {
  const _Practice(this.title, this.bars);
  final String title;
  final List<List<_N>> bars;
}

const _groups = <List<_Practice>>[
  // چنگ: هر ضرب دو بخش، «۱ و ۲ و ۳ و ۴ و»
  [
    _Practice('چنگ‌های پشت‌سرهم', [
      [(_e, .5, '۱'), (_f, .5, 'و'), (_g, .5, '۲'), (_a, .5, 'و'), (_b, .5, '۳'), (_a, .5, 'و'), (_g, .5, '۴'), (_f, .5, 'و')],
      [(_g, .5, '۱'), (_a, .5, 'و'), (_b, .5, '۲'), (_c, .5, 'و'), (_d, .5, '۳'), (_c, .5, 'و'), (_b, .5, '۴'), (_a, .5, 'و')],
      [(_b, .5, '۱'), (_a, .5, 'و'), (_g, .5, '۲'), (_f, .5, 'و'), (_e, .5, '۳'), (_f, .5, 'و'), (_g, .5, '۴'), (_a, .5, 'و')],
      [(_g, 2, '۱'), (_e, 2, '۳')],
    ]),
    _Practice('سیاه و چنگ با هم', [
      [(_e, 1, '۱'), (_f, 1, '۲'), (_g, .5, '۳'), (_a, .5, 'و'), (_b, 1, '۴')],
      [(_c, .5, '۱'), (_b, .5, 'و'), (_a, 1, '۲'), (_g, .5, '۳'), (_f, .5, 'و'), (_e, 1, '۴')],
      [(_e, 1, '۱'), (_g, .5, '۲'), (_f, .5, 'و'), (_a, 1, '۳'), (_g, .5, '۴'), (_f, .5, 'و')],
      [(_g, 2, '۱'), (_e, 2, '۳')],
    ]),
  ],
  // دولاچنگ: هر ضرب چهار بخش، «۱ ای و آ ۲ ای و آ ...»
  [
    _Practice('چهار دولاچنگ در یک ضرب', [
      [(_e, .25, '۱'), (_f, .25, 'ای'), (_g, .25, 'و'), (_f, .25, 'آ'), (_g, 1, '۲'), (_a, .25, '۳'), (_g, .25, 'ای'), (_f, .25, 'و'), (_e, .25, 'آ'), (_f, 1, '۴')],
      [(_g, .25, '۱'), (_a, .25, 'ای'), (_b, .25, 'و'), (_a, .25, 'آ'), (_b, 1, '۲'), (_c, .25, '۳'), (_d, .25, 'ای'), (_c, .25, 'و'), (_b, .25, 'آ'), (_a, 1, '۴')],
      [(_g, .25, '۱'), (_a, .25, 'ای'), (_g, .25, 'و'), (_f, .25, 'آ'), (_e, .25, '۲'), (_f, .25, 'ای'), (_g, .25, 'و'), (_f, .25, 'آ'), (_e, 1, '۳'), (_g, 1, '۴')],
      [(_e, 4, '۱')],
    ]),
    _Practice('چنگ و دولاچنگ ترکیبی', [
      [(_e, .5, '۱'), (_f, .25, 'و'), (_g, .25, 'آ'), (_a, .25, '۲'), (_g, .25, 'ای'), (_f, .5, 'و'), (_e, .5, '۳'), (_f, .25, 'و'), (_g, .25, 'آ'), (_a, .25, '۴'), (_g, .25, 'ای'), (_f, .5, 'و')],
      [(_g, .5, '۱'), (_a, .25, 'و'), (_b, .25, 'آ'), (_c, .25, '۲'), (_b, .25, 'ای'), (_a, .5, 'و'), (_g, 1, '۳'), (_e, 1, '۴')],
      [(_g, .25, '۱'), (_f, .25, 'ای'), (_e, .25, 'و'), (_f, .25, 'آ'), (_g, .5, '۲'), (_a, .5, 'و'), (_b, 1, '۳'), (_a, 1, '۴')],
      [(_e, 4, '۱')],
    ]),
  ],
  // سخت‌ترین حالت‌ها: سکوت بین نت‌ها، نقطه‌دار، دولاچنگ با سکوت، سنکوپ
  [
    _Practice('سکوت بین نت‌ها', [
      [(_g, 1, '۱'), (_r, 1, '۲'), (_r, 1, '۳'), (_a, .5, '۴'), (_g, .5, 'و')],
      [(_a, 1, '۱'), (_r, .5, '۲'), (_g, .5, 'و'), (_f, 1, '۳'), (_r, 1, '۴')],
      [(_e, .5, '۱'), (_r, .5, 'و'), (_f, .5, '۲'), (_g, .5, 'و'), (_a, .5, '۳'), (_r, .5, 'و'), (_g, 1, '۴')],
      [(_e, 2, '۱'), (_r, 2, '۳')],
    ]),
    _Practice('نقطه‌دار: سه‌چهارم + یک‌چهارم', [
      [(_g, .75, '۱'), (_f, .25, 'آ'), (_e, .75, '۲'), (_f, .25, 'آ'), (_g, .75, '۳'), (_a, .25, 'آ'), (_g, 1, '۴')],
      [(_a, .75, '۱'), (_g, .25, 'آ'), (_f, .75, '۲'), (_g, .25, 'آ'), (_a, 1.5, '۳'), (_g, .5, 'و')],
      [(_e, 1.5, '۱'), (_f, .5, 'و'), (_g, .75, '۳'), (_a, .25, 'آ'), (_b, .75, '۴'), (_a, .25, 'آ')],
      [(_g, 2, '۱'), (_e, 2, '۳')],
    ]),
    _Practice('دولاچنگ پشت‌سرهم با سکوت', [
      [(_e, .25, '۱'), (_f, .25, 'ای'), (_g, .25, 'و'), (_a, .25, 'آ'), (_b, .5, '۲'), (_r, .5, 'و'), (_a, 1, '۳'), (_r, 1, '۴')],
      [(_g, .25, '۱'), (_r, .25, 'ای'), (_a, .25, 'و'), (_g, .25, 'آ'), (_f, .5, '۲'), (_e, .5, 'و'), (_f, .25, '۳'), (_g, .25, 'ای'), (_a, .25, 'و'), (_r, .25, 'آ'), (_g, 1, '۴')],
      [(_a, .25, '۱'), (_g, .25, 'ای'), (_f, .25, 'و'), (_e, .25, 'آ'), (_f, .25, '۲'), (_g, .25, 'ای'), (_a, .5, 'و'), (_b, .5, '۳'), (_a, .25, 'و'), (_g, .25, 'آ'), (_f, 1, '۴')],
      [(_e, 4, '۱')],
    ]),
    _Practice('سنکوپ (ضرب‌های جابه‌جا)', [
      [(_e, .5, '۱'), (_f, 1, 'و'), (_g, .5, 'و'), (_a, 1, '۳'), (_g, 1, '۴')],
      [(_g, 1, '۱'), (_a, .5, '۲'), (_b, 1, 'و'), (_a, .5, 'و'), (_g, 1, '۴')],
      [(_e, .5, '۱'), (_f, 1, 'و'), (_g, 1, 'و'), (_a, 1.5, 'و')],
      [(_e, 4, '۱')],
    ]),
  ],
];

const _groupNames = ['چنگ', 'دولاچنگ', 'حالت‌های سخت'];
const _groupInfo = ['نیم‌ضرب', 'یک‌چهارم ضرب', 'نقطه‌دار، سکوت، سنکوپ'];
const _groupHelp = [
  'چنگ نیم‌ضرب است: هر ضرب را دو بخش کن و بگو «۱ و ۲ و ۳ و ۴ و». عدد روی ضرب می‌افتد و «و» وسط دو ضرب.',
  'دولاچنگ یک‌چهارم ضرب است: هر ضرب را چهار بخش کن و بگو «۱ ای و آ ۲ ای و آ ...». عدد روی ضرب می‌افتد. اول آهسته بشمار.',
  'سخت‌ترین حالت‌ها: سکوت وسط نت‌ها (عدد آبی زیر نت قبلی یعنی نزن ولی بشمار)، سه‌چهارم + یک‌چهارم (فقط ۱ و «آ» نواخته می‌شود)، و سنکوپ (نتی که روی «و» شروع می‌شود و تا ضرب بعد کشیده می‌شود). آهسته شروع کن.',
];

String _xml(List<List<_N>> bars) {
  String type(double d) => d >= 4 ? 'whole' : d >= 2 ? 'half' : d >= 1 ? 'quarter' : d >= .5 ? 'eighth' : '16th';
  final b = StringBuffer('<?xml version="1.0"?><score-partwise version="3.1"><part-list><score-part id="P1"><part-name>S</part-name></score-part></part-list><part id="P1">');
  for (var i = 0; i < bars.length; i++) {
    b.write('<measure number="${i + 1}">');
    if (i == 0) {
      b.write('<attributes><divisions>4</divisions><key><fifths>0</fifths></key><time><beats>4</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>');
    }
    for (final n in bars[i]) {
      if (n.$1 < 0) {
        b.write('<note><rest/><duration>${(n.$2 * 4).round()}</duration><voice>1</voice><type>${type(n.$2)}</type></note>');
        continue;
      }
      b.write('<note><pitch><step>${'CDEFGAB'[n.$1 % 7]}</step><octave>${n.$1 ~/ 7}</octave></pitch>'
          '<duration>${(n.$2 * 4).round()}</duration><voice>1</voice><type>${type(n.$2)}</type></note>');
    }
    b.write('</measure>');
  }
  b.write('</part></score-partwise>');
  return b.toString();
}

class LessonCounting extends StatefulWidget {
  const LessonCounting({super.key});

  @override
  State<LessonCounting> createState() => _LessonCountingState();
}

class _LessonCountingState extends State<LessonCounting> {
  final strings = [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];
  int group = 0, ex = 0, run = 0, rev = 0, beat = -1;
  double bpm = 60, s = 10;
  late Score score;
  Map<SheetNote, String> labels = {}, restLabels = {};
  List<(double, double, int)> events = []; // (شروع، کشش، اندیس نت یا -۱ برای سکوت)
  Map<SheetNote, Offset> pos = {};
  SheetNote? now;
  Str? active;
  bool playing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    run++;
    super.dispose();
  }

  void _load() {
    final p = _groups[group][ex];
    score = parseMusicXml(_xml(p.bars));
    final flat = <String>[];
    final rl = <int, String>{};
    events = [];
    var at = 0.0;
    for (final b in p.bars) {
      for (final n in b) {
        if (n.$1 < 0) {
          if (flat.isNotEmpty) rl[flat.length - 1] = '${rl[flat.length - 1] ?? ''} ${n.$3}'.trim();
          events.add((at, n.$2, -1));
        } else {
          events.add((at, n.$2, flat.length));
          flat.add(n.$3);
        }
        at += n.$2;
      }
    }
    labels = {for (var i = 0; i < score.notes.length && i < flat.length; i++) score.notes[i]: flat[i]};
    restLabels = {for (final e in rl.entries) if (e.key < score.notes.length) score.notes[e.key]: e.value};
    pos = {};
    now = null;
    active = null;
    beat = -1;
    playing = false;
    rev++;
  }

  Str _str(SheetNote n) => strings.firstWhere((x) => x.r == n.r && x.n == n.n);

  void pick(int g, int e) {
    run++;
    setState(() {
      group = g;
      ex = e;
      bpm = g == 0 ? 60 : g == 1 ? 50 : 45;
      _load();
    });
  }

  void stop() {
    run++;
    setState(() {
      now = null;
      active = null;
      beat = -1;
      playing = false;
    });
  }

  Future<void> play() async {
    final my = ++run;
    final ms = 60000 / bpm;
    final sw = Stopwatch()..start();
    setState(() => playing = true);
    for (final e in events) {
      final wait = (e.$1 * ms).round() - sw.elapsedMilliseconds;
      if (wait > 0) await Future.delayed(Duration(milliseconds: wait));
      if (!mounted || my != run) return;
      if (e.$3 < 0) {
        // سکوت: نزن، ولی ضرب را نشان بده
        setState(() {
          now = null;
          active = null;
          beat = (e.$1 % 4).floor();
        });
        continue;
      }
      final n = score.notes[e.$3];
      final st = _str(n);
      final onBeat = (n.at % 1).abs() < .01;
      pluck(st, onBeat ? 1 : .75, onBeat ? 2 : 1);
      setState(() {
        now = n;
        active = st;
        beat = (n.at % 4).floor();
      });
    }
    final end = (events.last.$1 + events.last.$2) * ms - sw.elapsedMilliseconds;
    if (end > 0) await Future.delayed(Duration(milliseconds: end.round()));
    if (mounted && my == run) {
      setState(() {
        now = null;
        active = null;
        beat = -1;
        playing = false;
      });
    }
  }

  void tapSantur(Offset p) {
    final hits = strings.where((x) => zone(x).contains(p)).toList()
      ..sort((a, b) => (zone(a).center.dy - p.dy).abs().compareTo((zone(b).center.dy - p.dy).abs()));
    if (hits.isEmpty) return;
    run++;
    pluck(hits.first);
    setState(() {
      active = hits.first;
      playing = false;
      beat = -1;
    });
  }

  /// شمارهٔ هر نت، زیر خودش روی کاغذ
  List<Widget> _labels() {
    final out = <Widget>[];
    labels.forEach((n, t) {
      final p = pos[n];
      if (p == null) return;
      final top = p.dy - 4 * s + (n.d - 30) * s / 2; // بالای حامل
      final isBeat = '۱۲۳۴'.contains(t);
      final on = now == n;
      out.add(Positioned(
        left: p.dx - 30,
        top: top + 4 * s + 3.2 * s,
        width: 60,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: on ? _gold : Colors.transparent, borderRadius: BorderRadius.circular(8)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(t,
                style: TextStyle(
                    fontSize: (s * (isBeat ? 1.9 : 1.5)).clamp(12.0, 22.0),
                    height: 1.1,
                    fontWeight: isBeat ? FontWeight.w900 : FontWeight.w600,
                    color: on ? Colors.black : (isBeat ? const Color(0xFF8A3B00) : Colors.black54))),
              if (restLabels[n] != null)
                Text('(${restLabels[n]})', style: TextStyle(fontSize: (s * 1.4).clamp(11.0, 18.0), height: 1.1, fontWeight: FontWeight.w700, color: const Color(0xFF0277BD))),
            ]),
          ),
        ),
      ));
    });
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final p = _groups[group][ex];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('بشمار و بنواز: چنگ و دولاچنگ', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(children: [
            for (var g = 0; g < _groups.length; g++)
              Expanded(
                child: GestureDetector(
                  onTap: () => pick(g, 0),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: group == g ? const Color(0x33FFBE33) : _cell,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: group == g ? _gold : Colors.white24, width: 2),
                    ),
                    child: Column(children: [
                      Text(_groupNames[g], style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: group == g ? _gold : Colors.white)),
                      Text(_groupInfo[g], style: const TextStyle(fontSize: 11, color: Colors.white60)),
                    ]),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 6, children: [
            for (var e = 0; e < _groups[group].length; e++)
              ChoiceChip(
                label: Text('${fa(e + 1)}. ${_groups[group][e].title}'),
                selected: ex == e,
                onSelected: (_) => pick(group, e),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(_groupHelp[group], style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.6)),
          ),
          Container(
            decoration: BoxDecoration(color: _paper, borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Stack(children: [
              ScoreView(
                score: score,
                current: now,
                names: false,
                rev: rev,
                label: (n) => '',
                onTap: (n) {
                  run++;
                  final st = _str(n);
                  pluck(st);
                  setState(() {
                    now = n;
                    active = st;
                    playing = false;
                    beat = -1;
                  });
                },
                onLayout: (m, size) {
                  if (!mounted) return;
                  setState(() {
                    pos = Map.of(m);
                    s = size;
                  });
                },
              ),
              ..._labels(),
            ]),
          ),
          const SizedBox(height: 8),
          // ضرب‌های میزان: ضرب جاری روشن می‌شود
          Row(children: [
            for (var b = 0; b < 4; b++)
              Expanded(
                child: Container(
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: beat == b ? _gold : _cell, borderRadius: BorderRadius.circular(8)),
                  child: Text(fa(b + 1), style: TextStyle(fontWeight: FontWeight.bold, color: beat == b ? Colors.black : Colors.white70)),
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
          Row(children: [
            FilledButton(onPressed: playing ? stop : play, child: Text(playing ? 'توقف' : 'بنواز')),
            const SizedBox(width: 8),
            Text('تمپو ${bpm.round()}', style: const TextStyle(fontSize: 13, color: Colors.white70)),
            Expanded(
              child: Slider(
                min: 40,
                max: 100,
                divisions: 12,
                value: bpm,
                onChanged: playing ? null : (v) => setState(() => bpm = v),
              ),
            ),
          ]),
          Text('«${p.title}»: هم‌زمان با نواختن، شمارهٔ زیر هر نت را بلند بگو. روی هر نت بزنی همان نت نواخته می‌شود.',
              style: const TextStyle(fontSize: 13, color: Colors.white70)),
        ]),
      ),
    );
  }
}
