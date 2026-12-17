import 'dart:math';
import 'package:flutter/material.dart';
import 'engrave.dart' show Score, ScoreView;
import 'main.dart' show Str, SanturPainter, pluck, zone, names, fa;
import 'sheet.dart' show SheetNote, parseMusicXml;

/// ملودی‌های تمرین سکوت: خط نت، شمارش و سنتور هم‌زمان.

const _gold = Color(0xFFFFBE33);
const _blue = Color(0xFF4FC3F7);
const _panel = Color(0xFF1D1924);
const _cell = Color(0xFF26222B);

// اندیس دیاتونیک: اکتاو × ۷ + نت (دو = ۰)؛ سکوت = -۱
const _r = -1;
const _e = 30, _f = 31, _g = 32, _a = 33, _b = 34;

/// (نت، کشش به ضرب)
typedef _N = (int, double);

const _titles = ['سکوت سیاه', 'سکوت سفید', 'سکوت گرد', 'سکوت چنگ', 'ترکیبی'];
const _help = [
  'سکوت سیاه ۱ ضرب است: مضراب نزن، ولی عددش را بلند بشمار.',
  'سکوت سفید ۲ ضرب است: دو عدد پشت سر هم را فقط بشمار.',
  'سکوت گرد یک میزان کامل است: «۱، ۲، ۳، ۴» را بدون ضربه بشمار.',
  'سکوت چنگ نیم ضرب است: روی عدد یا «و»یی که ✕ دارد نزن.',
  'همهٔ سکوت‌ها با هم؛ اول آهسته تمرین کن.',
];

const _songs = <List<List<_N>>>[
  [
    [(_e, 1), (_f, 1), (_g, 1), (_r, 1)],
    [(_a, 1), (_g, 1), (_f, 1), (_r, 1)],
    [(_g, 1), (_r, 1), (_a, 1), (_r, 1)],
    [(_g, 1), (_f, 1), (_e, 1), (_r, 1)],
  ],
  [
    [(_e, 1), (_g, 1), (_r, 2)],
    [(_f, 1), (_a, 1), (_r, 2)],
    [(_r, 2), (_b, 1), (_a, 1)],
    [(_g, 1), (_e, 1), (_r, 2)],
  ],
  [
    [(_e, 1), (_f, 1), (_g, 1), (_a, 1)],
    [(_r, 4)],
    [(_a, 1), (_g, 1), (_f, 1), (_e, 1)],
    [(_r, 4)],
  ],
  [
    [(_e, .5), (_r, .5), (_f, .5), (_r, .5), (_g, 1), (_g, 1)],
    [(_a, .5), (_r, .5), (_g, .5), (_r, .5), (_f, 2)],
    [(_r, .5), (_g, .5), (_r, .5), (_a, .5), (_b, 1), (_a, 1)],
    [(_g, .5), (_r, .5), (_f, .5), (_r, .5), (_e, 2)],
  ],
  [
    [(_g, 1), (_r, 1), (_a, .5), (_g, .5), (_f, 1)],
    [(_e, 1), (_f, .5), (_r, .5), (_r, 2)],
    [(_r, 4)],
    [(_g, .5), (_r, .5), (_f, 1), (_e, 2)],
  ],
];

/// دو میزان به صورت MusicXML
String _xml(List<List<_N>> bars) {
  String type(double d) => d >= 4 ? 'whole' : d >= 2 ? 'half' : d >= 1 ? 'quarter' : 'eighth';
  final b = StringBuffer('<?xml version="1.0"?><score-partwise version="3.1"><part-list><score-part id="P1"><part-name>S</part-name></score-part></part-list><part id="P1">');
  for (var i = 0; i < bars.length; i++) {
    b.write('<measure number="${i + 1}">');
    if (i == 0) {
      b.write('<attributes><divisions>4</divisions><key><fifths>0</fifths></key><time><beats>4</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>');
    }
    for (final n in bars[i]) {
      final head = n.$1 < 0 ? '<rest/>' : '<pitch><step>${'CDEFGAB'[n.$1 % 7]}</step><octave>${n.$1 ~/ 7}</octave></pitch>';
      b.write('<note>$head<duration>${(n.$2 * 4).round()}</duration><voice>1</voice><type>${type(n.$2)}</type></note>');
    }
    b.write('</measure>');
  }
  b.write('</part></score-partwise>');
  return b.toString();
}

class LessonRestMelody extends StatefulWidget {
  const LessonRestMelody({super.key});

  @override
  State<LessonRestMelody> createState() => _LessonRestMelodyState();
}

class _LessonRestMelodyState extends State<LessonRestMelody> {
  final strings = [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];
  final stage = GlobalKey();
  int song = 0, page = 0, run = 0, rev = 0, slot = -1, countIn = 0;
  double bpm = 60;
  late Score score;
  SheetNote? now;
  Str? active;
  bool playing = false;

  /// نت‌های دو میزانِ روی صفحه
  List<List<_N>> get bars => _songs[song].sublist(page * 2, page * 2 + 2);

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
    score = parseMusicXml(_xml(bars));
    now = null;
    rev++;
  }

  Str _str(SheetNote n) => strings.firstWhere((x) => x.r == n.r && x.n == n.n);

  void _reset() {
    run++;
    playing = false;
    slot = -1;
    countIn = 0;
    now = null;
    active = null;
  }

  void pick(int i) => setState(() {
        _reset();
        song = i;
        page = 0;
        _load();
      });

  void turn(int p) => setState(() {
        _reset();
        page = p;
        _load();
      });

  Future<void> play() async {
    turn(0);
    final my = ++run;
    setState(() => playing = true);
    // خط نت، شمارش و سنتور با هم در دید قرار بگیرند
    final box = stage.currentContext;
    if (box != null) Scrollable.ensureVisible(box, duration: const Duration(milliseconds: 300));
    final eighth = 30000 / bpm;
    final sw = Stopwatch()..start();
    var tick = 0;
    Future<bool> next() async {
      final wait = (tick++ * eighth).round() - sw.elapsedMilliseconds;
      if (wait > 0) await Future.delayed(Duration(milliseconds: wait));
      return mounted && my == run;
    }

    // پیش‌شمارش: ۱ ۲ ۳ ۴
    for (var i = 0; i < 8; i++) {
      if (!await next()) return;
      setState(() => countIn = i ~/ 2 + 1);
    }
    for (var p = 0; p < 2; p++) {
      for (var bar = 0; bar < 2; bar++) {
        var start = 0; // شروع هر رویداد داخل میزان (به نیم‌ضرب)
        var idx = bar == 0 ? 0 : _songs[song][p * 2].where((n) => n.$1 >= 0).length;
        final events = _songs[song][p * 2 + bar];
        for (final e in events) {
          final len = (e.$2 * 2).round();
          for (var k = 0; k < len; k++) {
            if (!await next()) return;
            setState(() {
              countIn = 0;
              if (page != p) {
                page = p;
                _load();
              }
              slot = bar * 8 + start + k;
              if (e.$1 < 0) {
                now = null;
                active = null;
              } else if (k == 0 && idx < score.notes.length) {
                now = score.notes[idx];
                active = _str(now!);
                pluck(active!);
              }
            });
          }
          start += len;
          if (e.$1 >= 0) idx++;
        }
      }
    }
    if (!await next()) return;
    setState(_reset);
  }

  void tapSantur(Offset p) {
    final hits = strings.where((x) => zone(x).contains(p)).toList()
      ..sort((a, b) => (zone(a).center.dy - p.dy).abs().compareTo((zone(b).center.dy - p.dy).abs()));
    if (hits.isEmpty) return;
    pluck(hits.first);
    setState(() {
      _reset();
      active = hits.first;
    });
  }

  /// نوار شمارش: نام نت = بزن، — کشش، ✕ سکوت
  Widget _counts() {
    final cells = <Widget>[];
    var i = 0;
    for (final bar in bars) {
      for (final e in bar) {
        for (var k = 0; k < (e.$2 * 2).round(); k++, i++) {
          final rest = e.$1 < 0;
          final on = slot == i;
          if (i == 8) cells.add(Container(width: 2, height: 36, color: Colors.white54));
          cells.add(Expanded(
            child: Container(
              height: 36,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: on ? (rest ? _blue : _gold) : (rest ? const Color(0x334FC3F7) : _cell),
                borderRadius: BorderRadius.circular(6),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(children: [
                  Text(i.isEven ? fa(i % 8 ~/ 2 + 1) : 'و',
                      style: TextStyle(fontSize: 14, fontWeight: i.isEven ? FontWeight.w900 : FontWeight.w400, color: on ? Colors.black : Colors.white)),
                  Text(rest ? '✕' : (k == 0 ? names[e.$1 % 7] : '—'),
                      style: TextStyle(fontSize: 11, color: on ? Colors.black : (rest ? _blue : Colors.white70))),
                ]),
              ),
            ),
          ));
        }
      }
    }
    return Directionality(textDirection: TextDirection.ltr, child: Row(children: cells));
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size.height;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('ملودی با سکوت: ببین، بشمار، بنواز', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, children: [
            for (var i = 0; i < _titles.length; i++)
              ChoiceChip(label: Text(_titles[i]), selected: song == i, onSelected: (_) => pick(i)),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(_help[song], style: const TextStyle(fontSize: 13, color: Colors.white70)),
          ),
          LayoutBuilder(builder: (context, c) {
            // ارتفاع‌ها محدود می‌شوند تا در گوشی افقی همه با هم دیده شوند
            final scoreH = min(c.maxWidth * 208 / 720, screen * .34);
            final santurH = min(c.maxWidth * 399 / 1080, max(100.0, screen * .30));
            return Column(key: stage, children: [
              Container(
                width: double.infinity,
                height: scoreH,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: FittedBox(
                  child: SizedBox(
                    width: 720,
                    child: ScoreView(
                      score: score,
                      current: now,
                      names: false,
                      rev: rev,
                      label: (n) => '',
                      onTap: (n) {
                        final st = _str(n);
                        pluck(st);
                        setState(() {
                          _reset();
                          now = n;
                          active = st;
                        });
                      },
                      onLayout: (_, __) {},
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _counts(),
              const SizedBox(height: 4),
              SizedBox(
                height: santurH,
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
                FilledButton(onPressed: playing ? () => setState(_reset) : play, child: Text(playing ? 'توقف' : 'بنواز')),
                const SizedBox(width: 8),
                Text(countIn > 0 ? 'آماده: ${fa(countIn)}' : 'تمپو ${bpm.round()}',
                    style: TextStyle(fontSize: 13, color: countIn > 0 ? _gold : Colors.white70)),
                Expanded(
                  child: Slider(min: 40, max: 100, divisions: 12, value: bpm, onChanged: playing ? null : (v) => setState(() => bpm = v)),
                ),
                TextButton(
                  onPressed: playing ? null : () => turn(1 - page),
                  child: Text(page == 0 ? 'میزان ۳ و ۴' : 'میزان ۱ و ۲'),
                ),
              ]),
            ]);
          }),
          const Text('نام نت = بزن، «—» = صدا ادامه دارد، ✕ آبی = سکوت (نزن، ولی بشمار).',
              style: TextStyle(fontSize: 12, color: Colors.white60)),
        ]),
      ),
    );
  }
}
