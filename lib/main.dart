import 'dart:convert' show utf8;
import 'dart:math';
import 'dart:typed_data';
import 'dart:io';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:printing/printing.dart' show Printing;
import 'transcribe.dart';
import 'lesson.dart';
import 'playalong.dart';
import 'course.dart';
import 'game.dart';
import 'sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await SoLoud.instance.init();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const Directionality(textDirection: TextDirection.rtl, child: Home()),
  ));
}

const names = ['دو', 'ر', 'می', 'فا', 'سل', 'لا', 'سی'];
const semi = [0, 2, 4, 5, 7, 9, 11];
// index of note -> change in semitones (koron = -0.5, sori = 0.5)
const kooks = <String, Map<int, double>>{
  'ماهور دو': {},
  'شور ر': {2: -.5, 6: -1},
  'سه‌گاه می کرن': {2: -.5, 5: -.5, 6: -1},
  'چهارگاه دو': {1: -.5, 5: -.5},
  'همایون ر': {2: -.5, 3: 1, 6: -1},
  'اصفهان سل': {2: -.5, 3: 1, 6: -1},
  'راست‌پنجگاه فا': {6: -1},
};

String fa(int n) => '۰۱۲۳۴۵۶۷۸۹'[n];

/// سیمی که همین الان در «نت به آهنگ» نواخته می‌شود (برای نمایش روی سنتور)
final santurLive = ValueNotifier<Str?>(null);

class Str {
  Str(this.r, this.i);
  final int r, i; // r: 0 yellow, 1 white, 2 behind bridge
  double off = 0;
  int get n => (i + 2) % 7;
  int get octave => 3 + r + (i + 2) ~/ 7;
  String get label =>
      names[n] +
      (off == -1 ? ' بمل' : off == -.5 ? ' کرن' : off == .5 ? ' سری' : off == 1 ? ' دیز' : '');
  double get freq =>
      440 * pow(2, (12 * (octave + 1) + semi[n] + off - 69) / 12).toDouble();
}

// Geometry, in a 1080 x 399 canvas (bottom row i = 0)
double whiteY(int i) => 326 - i * 29.8;
double whiteBridge(int i) => 428 + i * 7;
double yellowBridge(int i) => 762 - i * 13;
double leftEnd(int i) => 125 + i * 25.1;
double rightEnd(int i) => 963 - i * 25;

Rect zone(Str s) {
  final i = s.i;
  final mid = (whiteBridge(i) + yellowBridge(i)) / 2;
  final y = whiteY(i) + (s.r == 0 ? 12 : 0);
  final a = [leftEnd(i), whiteBridge(i), leftEnd(i)][s.r];
  final b = [yellowBridge(i) + 30, mid, whiteBridge(i)][s.r];
  return Rect.fromLTRB(a, y - 15, b, y + 15);
}

final cache = <int, AudioSource>{};
final ringing = <int, SoundHandle>{};

/// صدای یک سیم سنتور. [hard]: ۰ مضراب نمدی نرم، ۱ معمولی، ۲ مضراب چوبی سخت.
/// هر نت سه سیم کمی ناهم‌کوک دارد (مثل چهار سیم هر خرک)، ضربهٔ اول چوب،
/// و تشدید جعبهٔ چوبی؛ سیم‌های بم‌تر طولانی‌تر می‌مانند.
Uint8List wav(double f, [int hard = 1]) {
  const sr = 44100;
  final len = sr * (f < 300 ? 22 : f < 600 ? 19 : 16) ~/ 10;
  final out = Float64List(len);
  final rnd = Random(1);
  final k = const [.72, .45, .12][hard]; // نرمی مضراب: فیلتر پایین‌گذر روی ضربه
  final norm = sqrt((1 + k) / (1 - k));
  for (final det in const [1.0, 1.0022, .9981]) {
    final p = sr / (f * det) - .5;
    final n = p.ceil() + 2;
    final y = Float64List(len);
    var prev = 0.0;
    for (var j = 0; j < len; j++) {
      if (j < n) {
        prev = prev * k + (rnd.nextDouble() * 2 - 1) * (1 - k);
        y[j] = prev * norm;
      } else {
        final x = j - p;
        final a = x.floor();
        final q = x - a;
        final u = y[a] * (1 - q) + y[a + 1] * q;
        final v = y[a - 1] * (1 - q) + y[a] * q;
        y[j] = (u + v) * .4985;
      }
      out[j] += y[j] * .2;
    }
  }
  // تق کوتاه برخورد مضراب
  for (var j = 0; j < 240 && j < len; j++) {
    out[j] += (rnd.nextDouble() * 2 - 1) * exp(-j / 45) * const [.05, .12, .22][hard];
  }
  // تشدید جعبه
  final dry = Float64List.fromList(out);
  void body(double hz, double q, double mix) {
    final w = 2 * pi * hz / sr, al = sin(w) / (2 * q);
    final b0 = al / (1 + al), a1 = -2 * cos(w) / (1 + al), a2 = (1 - al) / (1 + al);
    var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
    for (var j = 0; j < len; j++) {
      final x = dry[j];
      final yy = b0 * x - b0 * x2 - a1 * y1 - a2 * y2;
      x2 = x1;
      x1 = x;
      y2 = y1;
      y1 = yy;
      out[j] += yy * mix;
    }
  }

  body(210, 5, .25);
  body(480, 6, .18);
  var peak = 1e-6;
  for (var j = 0; j < len; j++) {
    peak = max(peak, out[j].abs());
  }
  final g = .8 / peak;
  const tail = 3000;
  for (var j = 0; j < len; j++) {
    out[j] *= g * (j > len - tail ? (len - j) / tail : 1);
  }
  final d = ByteData(44 + len * 2);
  void tag(int at, String s) {
    for (var k = 0; k < 4; k++) {
      d.setUint8(at + k, s.codeUnitAt(k));
    }
  }
  tag(0, 'RIFF');
  d.setUint32(4, 36 + len * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  d.setUint32(16, 16, Endian.little);
  d.setUint16(20, 1, Endian.little);
  d.setUint16(22, 1, Endian.little);
  d.setUint32(24, sr, Endian.little);
  d.setUint32(28, sr * 2, Endian.little);
  d.setUint16(32, 2, Endian.little);
  d.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  d.setUint32(40, len * 2, Endian.little);
  for (var j = 0; j < len; j++) {
    d.setInt16(44 + j * 2, (out[j].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return d.buffer.asUint8List();
}

void _fade(SoundHandle h, int ms) {
  SoLoud.instance.fadeVolume(h, 0, Duration(milliseconds: ms));
  SoLoud.instance.scheduleStop(h, Duration(milliseconds: ms + 10));
}

Future<void> pluck(Str s, [double volume = 1, int hard = 1]) async {
  final id = (s.freq * 100).round();
  final key = id * 3 + hard;
  final src = cache[key] ??= await SoLoud.instance.loadMem('$key.wav', wav(s.freq, hard));
  // ضربهٔ تازه روی همان سیم: صدای قبلی نرم محو می‌شود (ریز طبیعی می‌ماند)
  final old = ringing[id];
  if (old != null) _fade(old, 220);
  ringing[id] = await SoLoud.instance.play(src, volume: volume);
}

/// دست یا انگشت روی سیم: صدا را زود قطع می‌کند (نت کوتاه)
void damp(Str s, [int ms = 110]) {
  final h = ringing.remove((s.freq * 100).round());
  if (h != null) _fade(h, ms);
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final strings = [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];
  final text = TextEditingController(text: 'سل لا سی دو دو سی لا سل~ - می فا سل^ فا می ر دو~');
  String kook = 'ماهور دو', info = 'روی سیم‌ها بزن';
  bool editing = false;
  double bpm = 80;
  String meter = '6/8'; // وزن آهنگ برای «آهنگ به نت»
  int arp = 1; // همراهی: ۰ ندارد، ۱ آرپژ بالا، ۲ آرپژ شکسته
  String? lastXml;
  Str? active;
  int run = 0;

  void show(Str s, [String hand = '']) => setState(() {
        active = s;
        info = '${s.label} | خرک ${fa(s.i + 1)} $hand';
      });

  void tap(Offset p) {
    final hits = strings.where((s) => zone(s).contains(p)).toList()
      ..sort((a, b) => (zone(a).center.dy - p.dy).abs().compareTo((zone(b).center.dy - p.dy).abs()));
    if (hits.isEmpty) return;
    final s = hits.first;
    if (editing) {
      const steps = [-1.0, -.5, 0.0, .5, 1.0];
      s.off = steps[(steps.indexOf(s.off) + 1) % steps.length];
    }
    pluck(s);
    show(s);
  }

  Future<void> play() async {
    final id = ++run;
    var quarter = 60000 / bpm;
    var hand = 0;
    Future<void> wait(int ms) => Future.delayed(Duration(milliseconds: ms));
    bool stopped() => !mounted || id != run;
    final words = text.text
        .replaceAllMapped(RegExp(r'\s+([~^+_])'), (m) => m[1]!)
        .trim()
        .split(RegExp(r'\s+'));
    for (final w in words) {
      if (stopped()) return;
      if (w.startsWith('=')) {
        final t = double.tryParse(w.substring(1));
        if (t != null && t > 0) quarter = 60000 / t;
        continue;
      }
      final parts = w.split(':');
      final beat = (quarter * (parts.length > 1 ? double.tryParse(parts[1]) ?? 1 : 1)).round();
      final name = parts[0].replaceAll(RegExp(r'[~^+_]'), '').replaceAll('ِ', '');
      final n = names.indexOf(name);
      if (n < 0) {
        if (name == '-') await wait(beat);
        continue;
      }
      final r = w.contains('+') ? 2 : w.contains('_') ? 0 : 1;
      final s = strings.firstWhere((s) => s.r == r && s.n == n);
      Future<void> hit(double v) async {
        show(s, hand++ % 2 == 0 ? '| دست راست' : '| دست چپ');
        await pluck(s, v);
      }

      if (w.contains('~')) {
        for (var t = 0; t < beat && !stopped(); t += 90) {
          await hit(.6);
          await wait(90);
        }
      } else if (w.contains('^')) {
        await hit(.4);
        await wait(70);
        await hit(.5);
        await wait(70);
        await hit(1);
        await wait(max(0, beat - 140));
      } else {
        await hit(1);
        await wait(beat);
      }
    }
  }

  Future<void> fromAudio() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'audio or video', mimeTypes: ['audio/*', 'video/*'])
    ]);
    if (file == null || !mounted) return;
    run++;
    setState(() => info = 'در حال استخراج نت…');
    try {
      final raw = File('${Directory.systemTemp.path}/input.f32');
      final session = await FFmpegKit.executeWithArguments(
          ['-y', '-i', file.path, '-vn', '-ac', '1', '-ar', '$sampleRate', '-f', 'f32le', raw.path]);
      if (!ReturnCode.isSuccess(await session.getReturnCode())) {
        throw 'این فایل صدا ندارد یا قالبش پشتیبانی نمی‌شود';
      }
      final samples = (await raw.readAsBytes()).buffer.asFloat32List();
      await raw.delete();
      final off = [for (var n = 0; n < 7; n++) kooks[kook]![n] ?? 0.0];
      final (notes, xml) = await compute(transcribeAll, (samples, off, meter, arp));
      lastXml = xml.isEmpty ? null : xml;
      if (!mounted) return;
      setState(() {
        info = notes.isEmpty ? 'نتی تشخیص داده نشد' : 'نت آماده است';
        if (notes.isNotEmpty) {
          text.text = notes;
          bpm = double.parse(notes.split(' ').first.substring(1));
        }
      });
      if (notes.isNotEmpty) editNotes();
    } catch (e) {
      if (mounted) setState(() => info = 'خطا در خواندن فایل: $e');
    }
  }

  Future<void> shareXml() async {
    final xml = lastXml;
    if (xml == null) {
      setState(() => info = 'اول «آهنگ به نت» را اجرا کن');
      return;
    }
    await Printing.sharePdf(bytes: Uint8List.fromList(utf8.encode(xml)), filename: 'santur.musicxml');
  }

  Future<void> fromSheet() async {
    run++;
    sheetPlayOnSantur = false;
    final notes = await Navigator.push<String>(
        context,
        MaterialPageRoute(
            builder: (_) => Directionality(
                textDirection: TextDirection.rtl,
                child: SheetPlayerPage(
                    bpm: bpm,
                    label: (r, n) => strings.firstWhere((s) => s.r == r && s.n == n).label,
                    onPluck: (r, n) {
                      final s = strings.firstWhere((s) => s.r == r && s.n == n);
                      santurLive.value = s;
                      if (mounted) show(s);
                      pluck(s);
                    },
                    onStrike: (r, n, v, hard) {
                      final s = strings.firstWhere((s) => s.r == r && s.n == n);
                      santurLive.value = s;
                      if (mounted) show(s);
                      pluck(s, v, hard);
                    },
                    onDamp: (r, n) => damp(strings.firstWhere((s) => s.r == r && s.n == n))))));
    santurLive.value = null;
    if (notes == null || !mounted) return;
    setState(() {
      text.text = notes;
      bpm = double.parse(notes.split(' ').first.substring(1));
      info = 'نت آماده است';
    });
    if (sheetPlayOnSantur) {
      sheetPlayOnSantur = false;
      play();
    }
  }

  void editNotes() => showDialog(
        context: context,
        builder: (c) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            scrollable: true,
            title: const Text('نت‌ها'),
            content: TextField(controller: text, minLines: 2, maxLines: 5),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF131017),
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Column(children: [
            SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
              DropdownButton<String>(
                value: kook,
                items: [for (final k in kooks.keys) DropdownMenuItem(value: k, child: Text(k))],
                onChanged: (k) => setState(() {
                  kook = k!;
                  for (final s in strings) {
                    s.off = kooks[k]![s.n] ?? 0;
                  }
                }),
              ),
              FilterChip(label: const Text('تنظیم کوک'), selected: editing, onSelected: (v) => setState(() => editing = v)),
              TextButton(onPressed: editNotes, child: const Text('نت‌ها')),
              DropdownButton<String>(
                value: meter,
                items: [for (final m in const ['6/8', '4/4', '3/4', '2/4']) DropdownMenuItem(value: m, child: Text('وزن $m'))],
                onChanged: (v) => setState(() => meter = v!),
              ),
              DropdownButton<int>(
                value: arp,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('آرپژ بالا')),
                  DropdownMenuItem(value: 2, child: Text('آرپژ شکسته')),
                  DropdownMenuItem(value: 0, child: Text('بدون همراهی')),
                ],
                onChanged: (v) => setState(() => arp = v!),
              ),
              TextButton(onPressed: fromAudio, child: const Text('آهنگ به نت')),
              TextButton(onPressed: shareXml, child: const Text('خروجی MusicXML')),
              TextButton(onPressed: fromSheet, child: const Text('نت به آهنگ')),
              TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => Directionality(
                            textDirection: TextDirection.rtl,
                            child: LessonPage(
                                onPluck: (r, n, [v = 1.0]) =>
                                    pluck(strings.firstWhere((s) => s.r == r && s.n == n), v))))),
                child: const Text('آموزش سنتور'),
              ),
              TextButton(
                onPressed: () {
                  run++;
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => Directionality(
                              textDirection: TextDirection.rtl,
                              child: CoursePage(
                                  strings: strings,
                                  onPluck: (r, n, [v = 1.0]) =>
                                      pluck(strings.firstWhere((s) => s.r == r && s.n == n), v)))));
                },
                child: const Text('مسیر آموزش'),
              ),
              TextButton(
                onPressed: () {
                  run++;
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => Directionality(
                              textDirection: TextDirection.rtl,
                              child: PlayAlongPage(text: text.text, bpm: bpm, strings: strings))));
                },
                child: const Text('با من بنواز'),
              ),
              TextButton(
                onPressed: () {
                  run++;
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const Directionality(
                              textDirection: TextDirection.rtl, child: GamePage())));
                },
                child: const Text('بازی ملودی‌ها'),
              ),
              IconButton(tooltip: 'پخش', onPressed: play, icon: const Icon(Icons.play_arrow)),
              IconButton(tooltip: 'توقف', onPressed: () => run++, icon: const Icon(Icons.stop)),
              SizedBox(width: 150, child: Slider(value: bpm, min: 40, max: 160, onChanged: (v) => setState(() => bpm = v))),
            ])),
            Text(info),
            Expanded(
              // crop the empty margins and fill the whole area
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: 980,
                  height: 355,
                  child: Stack(children: [
                    Positioned(
                      left: -50,
                      top: -20,
                      child: Listener(
                        onPointerDown: (e) => tap(e.localPosition),
                        child: CustomPaint(size: const Size(1080, 399), painter: SanturPainter(active)),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      );
}

class SanturPainter extends CustomPainter {
  SanturPainter(this.active);
  final Str? active;

  @override
  void paint(Canvas c, Size size) {
    Paint fill(int color) => Paint()..color = Color(color);
    Paint line(int color, double w) => Paint()
      ..color = Color(color)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w;
    Path trapezoid(List<double> v) => Path()
      ..moveTo(v[0], v[1])
      ..lineTo(v[2], v[1])
      ..lineTo(v[3], v[4])
      ..lineTo(v[5], v[4])
      ..close();
    void text(String s, Offset at, double fs, Color color) {
      final t = TextPainter(
          text: TextSpan(text: s, style: TextStyle(fontSize: fs, color: color)),
          textDirection: TextDirection.rtl)
        ..layout();
      t.paint(c, at - Offset(t.width / 2, t.height / 2));
    }

    c.drawPath(trapezoid([322, 59, 758, 1020, 369, 60]), fill(0xFF6E4429));
    c.drawPath(trapezoid([342, 72, 737, 992, 356, 88]), fill(0xFFB67F50));
    for (final x in [342.0, 738.0]) {
      c.drawCircle(Offset(x, 242), 27, line(0xFF2E1A0E, 5));
    }
    for (var i = 0; i < 9; i++) {
      final y = whiteY(i);
      c.drawLine(Offset(leftEnd(i), y), Offset(rightEnd(i), y), line(0xFFCBC7D1, 3));
      c.drawLine(Offset(leftEnd(i), y + 12), Offset(rightEnd(i), y + 12), line(0xFFD3A965, 4));
      for (final p in [Offset(whiteBridge(i), y), Offset(yellowBridge(i), y + 12)]) {
        c.drawCircle(p, 8, fill(p.dy == y ? 0xFFEDE6D8 : 0xFFD3A965));
        c.drawCircle(p, 8, line(0xFF2E1A0E, 3));
      }
      for (final dy in [0.0, 12.0]) {
        c.drawCircle(Offset(rightEnd(i) + 12, y + dy), 4, fill(0xFF9B97A5));
      }
      final on = active?.i == i;
      final num = Offset(94 + i * 25.2, y + 5);
      c.drawCircle(num, 16, fill(on ? 0xFFFFBE33 : 0xDD201C26));
      text(fa(i + 1), num, 18, on ? Colors.black : Colors.white);
    }
    final s = active;
    if (s == null) return;
    final z = zone(s);
    final y = z.center.dy;
    final x = s.r == 0 ? yellowBridge(s.i) - 25 : s.r == 1 ? whiteBridge(s.i) + 25 : whiteBridge(s.i) - 25;
    c.drawLine(Offset(z.left, y), Offset(min(z.right, yellowBridge(s.i)), y), line(0xCCFFBE33, 7));
    c.drawCircle(Offset(x, y), 10, fill(0xFFFFBE33));
    final bubble = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y - 45), width: 100, height: 40), const Radius.circular(20));
    c.drawRRect(bubble, fill(0xFF26222B));
    c.drawRRect(bubble, line(0xFFFFBE33, 2));
    text(s.label, Offset(x, y - 45), 20, const Color(0xFFFFBE33));
  }

  @override
  bool shouldRepaint(SanturPainter old) => true;
}
