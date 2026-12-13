import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'main.dart';
import 'handcam.dart';
import 'progress.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

const _sr = 22050;

class Ev {
  Ev(this.t, this.s, this.v, this.trem);
  final double t, v; // t: milliseconds from start
  final Str s;
  final int trem; // tremolo group, -1 = single stroke
  bool get right => _right;
  bool _right = true;
}

/// Same note syntax and timing as the play button on the home page.
List<Ev> parseNotes(String text, double bpm, List<Str> strings, [double speed = 1]) {
  var quarter = 60000 / bpm / speed, t = 0.0;
  var group = 0;
  final out = <Ev>[];
  final words = text
      .replaceAllMapped(RegExp(r'\s+([~^+_])'), (m) => m[1]!)
      .trim()
      .split(RegExp(r'\s+'));
  for (final w in words) {
    if (w.startsWith('=')) {
      final v = double.tryParse(w.substring(1));
      if (v != null && v > 0) quarter = 60000 / v / speed;
      continue;
    }
    final parts = w.split(':');
    final beat = quarter * (parts.length > 1 ? double.tryParse(parts[1]) ?? 1 : 1);
    final name = parts[0].replaceAll(RegExp(r'[~^+_]'), '').replaceAll('ِ', '');
    final n = names.indexOf(name);
    if (n < 0) {
      if (name == '-') t += beat;
      continue;
    }
    final r = w.contains('+') ? 2 : w.contains('_') ? 0 : 1;
    final s = strings.firstWhere((s) => s.r == r && s.n == n);
    if (w.contains('~')) {
      for (var d = 0.0; d < beat; d += 110) {
        out.add(Ev(t + d, s, .6, group));
      }
      group++;
      t += beat;
    } else if (w.contains('^')) {
      out..add(Ev(t, s, .4, -1))..add(Ev(t + 90, s, .5, -1))..add(Ev(t + 180, s, 1, -1));
      t += max(beat, 300);
    } else {
      out.add(Ev(t, s, 1, -1));
      t += beat;
    }
  }
  for (var i = 0; i < out.length; i++) {
    out[i]._right = i.isEven;
  }
  return out;
}

double _amp(Float32List x, int from, double f) {
  const n = 2048;
  if (from < 0 || from + n > x.length) return 0;
  final k = 2 * cos(2 * pi * f / _sr);
  var a = 0.0, b = 0.0;
  for (var j = 0; j < n; j++) {
    final w = .5 - .5 * cos(2 * pi * j / n);
    final c = x[from + j] * w + k * a - b;
    b = a;
    a = c;
  }
  return sqrt(max(0, a * a + b * b - k * a * b));
}

/// Finds strokes: (time ms, frequency, loudness).
List<(double, double, double)> detect((Float32List, List<double>) args) {
  final (x, freqs) = args;
  const hop = 256, win = 512;
  final e = <double>[];
  for (var at = 0; at + win < x.length; at += hop) {
    var s = 0.0;
    for (var j = at + 1; j < at + win; j++) {
      final d = x[j] - x[j - 1];
      s += d * d;
    }
    e.add(sqrt(s / win));
  }
  if (e.length < 4) return [];
  final gate = max(.002, e.reduce(max) * .08);
  final out = <(double, double, double)>[];
  var last = -10;
  for (var k = 0; k < e.length - 1; k++) {
    final before = k < 3 ? 0.0 : (e[k - 1] + e[k - 2] + e[k - 3]) / 3;
    if (e[k] < gate || e[k] < before * 1.5 || k - last < 6) continue;
    last = k;
    final at = k * hop;
    var best = 0.0, freq = 0.0;
    for (final f in freqs) {
      // only the energy that is new after the stroke, so ringing strings are ignored
      final s = max(0.0, _amp(x, at + 200, f) - _amp(x, at - 2048, f)) +
          .5 * max(0.0, _amp(x, at + 200, 2 * f) - _amp(x, at - 2048, 2 * f));
      if (s > best) {
        best = s;
        freq = f;
      }
    }
    var peak = 0.0;
    for (var j = at; j < min(x.length, at + 1024); j++) {
      peak = max(peak, x[j].abs());
    }
    if (freq > 0) out.add((at * 1000 / _sr, freq, peak));
  }
  return out;
}

class Item {
  Item(this.title, this.score, this.problem, this.exercise);
  final String title, problem, exercise;
  final int score;
}

class Report {
  Report(this.items, this.from);
  final List<Item> items;
  final int from; // index of the first wrong or missed stroke
}

double _mean(Iterable<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
int _pct(double v) => (v.clamp(0, 1) * 100).round();

Report? evaluate(List<Ev> ex, List<(double, double, double)> got) {
  if (got.length < 2) return null;
  bool same(int i, int j) => (ex[i].s.freq / got[j].$2 - 1).abs() < .015;
  var a = got.first.$1 - ex.first.t, b = 1.0; // user time = a + b * teacher time
  var pairs = <(int, int)>[];
  for (var pass = 0; pass < 3; pass++) {
    final n = ex.length, m = got.length;
    final d = List.generate(n + 1, (i) => List<double>.filled(m + 1, 0));
    for (var i = 0; i <= n; i++) {
      d[i][0] = i * 1.0;
    }
    for (var j = 0; j <= m; j++) {
      d[0][j] = j * 1.0;
    }
    double cost(int i, int j) =>
        (same(i, j) ? 0 : .9) + min(1.5, (got[j].$1 - a - b * ex[i].t).abs() / 400);
    for (var i = 1; i <= n; i++) {
      for (var j = 1; j <= m; j++) {
        d[i][j] = min(d[i - 1][j - 1] + cost(i - 1, j - 1), min(d[i - 1][j], d[i][j - 1]) + 1);
      }
    }
    pairs = [];
    for (var i = n, j = m; i > 0 && j > 0;) {
      if (d[i][j] == d[i - 1][j - 1] + cost(i - 1, j - 1)) {
        pairs.add((--i, --j));
      } else if (d[i][j] == d[i - 1][j] + 1) {
        i--;
      } else {
        j--;
      }
    }
    pairs = pairs.reversed.toList();
    if (pairs.length > 1) {
      final mx = _mean(pairs.map((p) => ex[p.$1].t));
      final my = _mean(pairs.map((p) => got[p.$2].$1));
      var up = 0.0, down = 0.0;
      for (final p in pairs) {
        up += (ex[p.$1].t - mx) * (got[p.$2].$1 - my);
        down += pow(ex[p.$1].t - mx, 2);
      }
      if (down > 0) b = (up / down).clamp(.4, 2.5);
      a = my - b * mx;
    }
  }
  if (pairs.isEmpty) return null;

  final right = {for (final p in pairs) if (same(p.$1, p.$2)) p.$1};
  final wrong = [for (var i = 0; i < ex.length; i++) if (!right.contains(i)) i];
  final extra = max(0, got.length - pairs.length);
  final notes = right.length / (ex.length + extra);
  final late = [for (final p in pairs) got[p.$2].$1 - a - b * ex[p.$1].t];
  final err = _mean(late.map((v) => v.abs()));

  // tremolo evenness: variation of the gaps inside each tremolo
  final gaps = <int, List<double>>{};
  for (var k = 1; k < pairs.length; k++) {
    final g = ex[pairs[k].$1].trem;
    if (g >= 0 && ex[pairs[k - 1].$1].trem == g && pairs[k].$1 == pairs[k - 1].$1 + 1) {
      (gaps[g] ??= []).add(got[pairs[k].$2].$1 - got[pairs[k - 1].$2].$1);
    }
  }
  final cv = [
    for (final g in gaps.values)
      if (g.length > 1) sqrt(_mean(g.map((v) => pow(v - _mean(g), 2).toDouble()))) / _mean(g)
  ];

  double loud(bool r) => _mean([for (final p in pairs) if (ex[p.$1].right == r) got[p.$2].$3]);
  final rl = loud(true), ll = loud(false);
  final balance = rl == 0 || ll == 0 ? 1.0 : min(rl, ll) / max(rl, ll);
  final ref = _mean(pairs.map((p) => got[p.$2].$3)) / _mean(pairs.map((p) => ex[p.$1].v));
  final force = _mean(pairs.map((p) => (got[p.$2].$3 / ref - ex[p.$1].v).abs()));

  final bad = wrong.take(3).map((i) => 'ضربهٔ ${i + 1} (${ex[i].s.label})').join('، ');
  return Report([
    Item('صحت نت‌ها', _pct(notes),
        wrong.isEmpty && extra == 0 ? 'همهٔ نت‌ها درست بود.' : 'اشتباه یا جاافتاده: ${wrong.length}، اضافه: $extra. $bad',
        'از اولین اشتباه، چهار تا هشت ضربه را آهسته تکرار کن.'),
    Item('زمان‌بندی', _pct(1 - err / 200),
        'میانگین خطا ${err.round()} میلی‌ثانیه.',
        'با سرعت کمتر، ضرب‌ها را بلند بشمار و هم‌زمان بزن.'),
    Item('سرعت اجرا', _pct(1 - (b - 1).abs() * 2),
        b > 1.08 ? 'کندتر از استاد زدی.' : b < .92 ? 'تندتر از استاد زدی.' : 'سرعت مناسب بود.',
        'اول با ۷۰٪ سرعت تمرین کن و کم‌کم تندتر شو.'),
    if (cv.isNotEmpty)
      Item('یکنواختی ریز', _pct(1 - _mean(cv) * 2.5),
          _mean(cv) > .15 ? 'فاصلهٔ ضربه‌های ریز نامنظم است.' : 'ریز منظم بود.',
          'ریز را روی یک سیم، آرام و با حرکت مچ، یک دقیقه تمرین کن.'),
    Item('هماهنگی دو دست (برآورد از صدا)', _pct(balance),
        balance > .75 ? 'دو دست هم‌قدرت‌اند.' : 'دست ${rl < ll ? 'راست' : 'چپ'} ضعیف‌تر است.',
        'روی یک سیم، یکی‌درمیان راست و چپ با صدای برابر بزن.'),
    Item('شدت ضربه‌ها', _pct(1 - force * 1.5),
        force > .25 ? 'قدرت ضربه‌ها با نمونه فرق دارد.' : 'شدت ضربه‌ها خوب بود.',
        'مضراب را از ارتفاع ثابت رها کن؛ تکیه‌ها آرام‌تر از نت اصلی باشند.'),
  ], wrong.isEmpty ? 0 : wrong.first);
}

class PlayAlongPage extends StatefulWidget {
  const PlayAlongPage({super.key, required this.text, required this.bpm, required this.strings, this.lesson = 'free'});
  final String text, lesson;
  final double bpm;
  final List<Str> strings;
  @override
  State<PlayAlongPage> createState() => _PlayAlongState();
}

class _PlayAlongState extends State<PlayAlongPage> {
  final rec = AudioRecorder();
  final sw = Stopwatch();
  StreamSubscription<Uint8List>? sub;
  double speed = 1;
  late double tempo = widget.bpm.clamp(40, 200).toDouble();
  Timer? metro;
  int bar = 4, beat = 0, takes = 0;
  AudioSource? click, mine;
  Uint8List? take;
  List<Ev> takeOf = [];
  bool drill = false, headphones = false, busy = false;
  int from = 0, run = 0;
  String msg = 'اول اجرای استاد را ببین، بعد نوبت توست.';
  Str? active;
  Ev? rightHand, leftHand;

  List<Ev> get pattern {
    final all = parseNotes(widget.text, tempo, widget.strings, speed);
    if (!drill || all.isEmpty) return all;
    return all.sublist(min(from, max(0, all.length - 8))).take(8).toList();
  }

  @override
  void dispose() {
    run++;
    sub?.cancel();
    metro?.cancel();
    rec.dispose();
    super.dispose();
  }

  Future<bool> wait(int id, double ms) async {
    if (ms > 0) await Future.delayed(Duration(milliseconds: ms.round()));
    return mounted && id == run;
  }

  /// Animates the hands along the pattern, with or without sound.
  Future<bool> perform(int id, List<Ev> ev, bool sound) async {
    final start = ev.first.t;
    sw..reset()..start();
    for (final x in ev) {
      if (!await wait(id, x.t - start - sw.elapsedMilliseconds)) return false;
      setState(() {
        active = x.s;
        x.right ? rightHand = x : leftHand = x;
      });
      if (sound) pluck(x.s, x.v);
    }
    return wait(id, 700);
  }

  Future<void> stop([String m = 'متوقف شد.']) async {
    run++;
    done = null;
    await sub?.cancel();
    sub = null;
    if (await rec.isRecording()) await rec.stop();
    if (mounted) setState(() { busy = false; msg = m; });
  }

  Future<void> lesson() async {
    final ev = pattern;
    if (ev.isEmpty) {
      setState(() => msg = 'نتی نیست؛ اول در صفحهٔ اصلی «نت‌ها» را بنویس.');
      return;
    }
    final id = ++run;
    done = null;
    setState(() { busy = true; msg = 'استاد می‌نوازد؛ دست‌ها را ببین.'; });
    try {
      if (!await rec.hasPermission()) return stop('اجازهٔ میکروفون داده نشد.');
      if (!await perform(id, ev, true)) return;
      setState(() => msg = 'حالا نوبت توست، با من شروع کن.');
      if (!await wait(id, 1500)) return;
      for (var k = 3; k > 0; k--) {
        setState(() => msg = 'آماده… ${fa(k)}');
        if (!await wait(id, 60000 / (tempo * speed))) return;
      }
      final bytes = BytesBuilder();
      final stream = await rec.startStream(const RecordConfig(
          encoder: AudioEncoder.pcm16bits, sampleRate: _sr, numChannels: 1));
      sub = stream.listen(bytes.add);
      done = () => finish(ev, bytes).catchError((e) => stop('خطا در بررسی: $e'));
      setState(() => msg = 'بنواز! بعد از آخرین ضربه «تمام شد» را بزن.');
      if (!await perform(id, ev, headphones)) return;
      // leave time for a slower player
      if (!await wait(id, (ev.last.t - ev.first.t) * .5 + 2000)) return;
      await finish(ev, bytes);
    } catch (e) {
      await stop('خطا در ضبط: $e');
    }
  }

  VoidCallback? done;

  Future<void> finish(List<Ev> ev, BytesBuilder bytes) async {
    final id = ++run;
    done = null;
    await rec.stop();
    await sub?.cancel();
    sub = null;
    if (!mounted) return;
    setState(() => msg = 'در حال بررسی…');
    final data = ByteData.sublistView(bytes.takeBytes());
    final x = Float32List(data.lengthInBytes ~/ 2);
    for (var i = 0; i < x.length; i++) {
      x[i] = data.getInt16(i * 2, Endian.little) / 32768;
    }
    take = Uint8List.fromList(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    takeOf = ev;
    final got = await compute(detect, (x, widget.strings.map((s) => s.freq).toSet().toList()));
    if (!mounted || id != run) return;
    final report = evaluate(ev, got);
    setState(() {
      busy = false;
      msg = report == null ? 'صدای سنتور کافی شنیده نشد؛ گوشی را نزدیک‌تر بگذار.' : 'نتیجهٔ تمرین آماده است.';
    });
    if (report != null) {
      if (!drill) {
        final total = report.items.fold(0, (a, i) => a + i.score);
        await Progress.save(widget.lesson, (total / report.items.length).round());
      }
      if (mounted) show(report);
    }
  }

  /// Silent (visual only) while recording without headphones.
  Future<void> toggleMetro() async {
    if (metro != null) {
      setState(() { metro!.cancel(); metro = null; });
      return;
    }
    click ??= await SoLoud.instance.loadMem('click.wav', wav(1760));
    if (!mounted || metro != null) return;
    beat = 0;
    metro = Timer.periodic(Duration(milliseconds: (60000 / (tempo * speed)).round()), (_) {
      if (sub == null || headphones) {
        final h = SoLoud.instance.play(click!, volume: beat % bar == 0 ? .8 : .35);
        Future.delayed(const Duration(milliseconds: 60), () async => SoLoud.instance.stop(await h));
      }
      setState(() => beat++);
    });
    setState(() {});
  }

  void retime(VoidCallback change) {
    final on = metro != null;
    metro?.cancel();
    metro = null;
    setState(change);
    if (on) toggleMetro();
  }

  Future<void> playMine() async {
    final pcm = take!;
    final d = ByteData(44);
    void tag(int at, String s) {
      for (var k = 0; k < 4; k++) {
        d.setUint8(at + k, s.codeUnitAt(k));
      }
    }
    tag(0, 'RIFF');
    d.setUint32(4, 36 + pcm.length, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    d.setUint32(16, 16, Endian.little);
    d.setUint16(20, 1, Endian.little);
    d.setUint16(22, 1, Endian.little);
    d.setUint32(24, _sr, Endian.little);
    d.setUint32(28, _sr * 2, Endian.little);
    d.setUint16(32, 2, Endian.little);
    d.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    d.setUint32(40, pcm.length, Endian.little);
    if (mine != null) await SoLoud.instance.disposeSource(mine!);
    mine = await SoLoud.instance.loadMem('take${takes++}.wav', Uint8List.fromList([...d.buffer.asUint8List(), ...pcm]));
    SoLoud.instance.play(mine!);
  }

  Future<void> playTeacher() async {
    final id = ++run;
    setState(() => busy = true);
    if (await perform(id, takeOf, true)) setState(() => busy = false);
  }

  void show(Report r) {
    final worst = r.items.reduce((a, b) => a.score <= b.score ? a : b);
    final offset = drill ? from : 0;
    showDialog(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          scrollable: true,
          title: const Text('ارزیابی تمرین'),
          content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final i in r.items)
              ListTile(dense: true, title: Text('${i.title}: ${i.score}٪'), subtitle: Text(i.problem)),
            Text('تمرین اصلاحی (${worst.title}): ${worst.score >= 85 ? 'عالی بود؛ کمی تندتر امتحان کن.' : worst.exercise}'),
          ]),
          actions: [
            if (worst.score < 85)
              TextButton(
                onPressed: () {
                  Navigator.pop(c);
                  setState(() {
                    from = offset + r.from;
                    drill = true;
                    speed = .7;
                  });
                  lesson();
                },
                child: const Text('شروع تمرین اصلاحی'),
              ),
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('بستن')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF131017),
        appBar: AppBar(toolbarHeight: 40, title: const Text('با من بنواز')),
        body: SafeArea(
          child: Column(children: [
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              FilledButton(onPressed: busy ? null : lesson, child: const Text('شروع')),
              TextButton(onPressed: busy ? () => stop() : null, child: const Text('توقف')),
              TextButton(onPressed: busy ? done : null, child: const Text('تمام شد')),
              for (final v in [.5, .7, 1.0, 1.25])
                ChoiceChip(
                    label: Text('${(v * 100).round()}٪'),
                    selected: speed == v,
                    onSelected: busy ? null : (_) => retime(() => speed = v)),
              FilterChip(
                  label: Text(metro == null ? 'مترونوم' : 'مترونوم ${fa((beat - 1) % bar + 1)}'),
                  selected: metro != null,
                  onSelected: (_) => toggleMetro()),
              TextButton(onPressed: () => retime(() => bar = bar == 6 ? 2 : bar + 1), child: Text('میزان ${fa(bar)}تایی')),
              SizedBox(
                  width: 150,
                  child: Slider(value: tempo, min: 40, max: 200, onChanged: busy ? null : (v) => retime(() => tempo = v))),
              Text('${tempo.round()}'),
              if (take != null && !busy) ...[
                TextButton(onPressed: playMine, child: const Text('بازپخش من')),
                TextButton(onPressed: playTeacher, child: const Text('اجرای استاد')),
              ],
              FilterChip(
                  label: const Text('صدای استاد (فقط با هدفون)'),
                  selected: headphones,
                  onSelected: busy ? null : (v) => setState(() => headphones = v)),
              TextButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const Directionality(
                                  textDirection: TextDirection.rtl, child: HandCamPage()))),
                  child: const Text('دوربین دست‌ها')),
              if (drill)
                TextButton(
                    onPressed: busy ? null : () => setState(() => drill = false),
                    child: const Text('برگشت به کل قطعه')),
            ]),
            Text(msg, style: const TextStyle(fontSize: 18, color: Color(0xFFFFBE33))),
            Expanded(
              child: FittedBox(
                child: CustomPaint(
                  size: const Size(1080, 399),
                  painter: SanturPainter(active),
                  foregroundPainter: HandsPainter(rightHand, leftHand),
                ),
              ),
            ),
          ]),
        ),
      );
}

/// Two mallets resting on the last place each hand struck.
class HandsPainter extends CustomPainter {
  HandsPainter(this.right, this.left);
  final Ev? right, left;

  @override
  void paint(Canvas c, Size size) {
    void hand(Ev? e, bool isRight) {
      if (e == null) return;
      final s = e.s;
      final x = s.r == 0 ? yellowBridge(s.i) - 25 : s.r == 1 ? whiteBridge(s.i) + 25 : whiteBridge(s.i) - 25;
      final hit = Offset(x, zone(s).center.dy);
      final palm = hit + Offset(isRight ? 70 : -70, 65);
      final color = isRight ? const Color(0xFF5CC8FF) : const Color(0xFFFF7A9C);
      c.drawLine(palm, hit, Paint()..color = color..strokeWidth = 6..strokeCap = StrokeCap.round);
      c.drawCircle(palm, 20, Paint()..color = color);
      final t = TextPainter(
          text: TextSpan(text: isRight ? 'راست' : 'چپ', style: const TextStyle(fontSize: 15, color: Colors.black)),
          textDirection: TextDirection.rtl)
        ..layout();
      t.paint(c, palm - Offset(t.width / 2, t.height / 2));
    }

    hand(right, true);
    hand(left, false);
  }

  @override
  bool shouldRepaint(HandsPainter old) => true;
}
