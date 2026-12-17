import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'main.dart';

const _latin = ['Do', 'Re', 'Mi', 'Fa', 'Sol', 'La', 'Si'];
const _zones = ['yellow', 'white', 'behind']; // همان ترتیب Str.r
const _zoneFa = ['زرد', 'سفید', 'پشت خرک'];
const _colors = [Color(0xFFFFC23D), Color(0xFFF4F4F4), Color(0xFF5CE1E6)];
const _lead = 2.0; // ثانیه‌ای که پالس پیش از فرود دیده می‌شود
const _top = 130.0; // فضای بالای سنتور برای فرود پالس‌ها

class _Note {
  _Note(this.time, this.s, this.label, this.v);
  final double time, v;
  final Str s;
  final String label;
}

class _Track {
  _Track(this.title, this.notes);
  final String title;
  final List<_Note> notes;
}

/// نقطهٔ فرود روی سیم
Offset _spot(Str s) => Offset(
    s.r == 0
        ? yellowBridge(s.i) - 25
        : s.r == 1
            ? whiteBridge(s.i) + 25
            : whiteBridge(s.i) - 25,
    zone(s).center.dy);

class GamePage extends StatefulWidget {
  const GamePage({super.key});
  @override
  State<GamePage> createState() => _GameState();
}

class _GameState extends State<GamePage> with SingleTickerProviderStateMixin {
  final strings = [for (var r = 0; r < 3; r++) for (var i = 0; i < 9; i++) Str(r, i)];
  late final Ticker ticker;
  final shown = <Str, (String, double)>{}; // برچسب روی سیم و زمان نمایش
  final clock = Stopwatch()..start();
  List<_Track> tracks = [];
  _Track? track;
  Str? active;
  String? error;
  bool playing = false, sound = true;
  double start = 0;
  int next = 0;

  double get now => clock.elapsedMicroseconds / 1e6;
  double get pos => now - start;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((_) => step())..start();
    load();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final data = jsonDecode(await rootBundle.loadString('assets/santur_long_melodies.json'));
      final list = <_Track>[];
      for (final t in data['tracks']) {
        final notes = <_Note>[];
        for (final n in t['notes']) {
          // سیم از روی ناحیه و ارتفاع صدا پیدا می‌شود تا صدا و برچسب همیشه یکی باشند
          final r = _zones.indexOf((n['stringId'] as String).split('_').first);
          final name = n['note'] as String;
          final degree = _latin.indexOf(name.substring(0, name.length - 1));
          final octave = int.parse(name.substring(name.length - 1));
          final s = strings.firstWhere((s) => s.r == r && s.n == degree && s.octave == octave);
          notes.add(_Note((n['time'] as num).toDouble(), s, n['label'] as String,
              (n['velocity'] as num? ?? .9).toDouble()));
        }
        notes.sort((a, b) => a.time.compareTo(b.time));
        list.add(_Track(t['titleFa'] as String, notes));
      }
      if (mounted) setState(() => (tracks = list, track = list.first));
    } catch (e) {
      if (mounted) setState(() => error = 'ملودی‌ها خوانده نشد: $e');
    }
  }

  void toggle() => setState(() {
        playing = !playing;
        next = 0;
        shown.clear();
        start = now + _lead;
      });

  void choose(_Track t) => setState(() {
        track = t;
        playing = false;
        shown.clear();
      });

  void step() {
    final notes = track?.notes;
    if (playing && notes != null) {
      while (next < notes.length && notes[next].time <= pos) {
        final n = notes[next++];
        shown[n.s] = (n.label, now);
        active = n.s;
        if (sound) pluck(n.s, n.v);
      }
      if (next >= notes.length && pos > notes.last.time + 1.5) playing = false;
    }
    shown.removeWhere((_, v) => now - v.$2 > 1.1);
    if (shown.isEmpty) active = null;
    setState(() {});
  }

  void tap(Offset p) {
    final q = p - const Offset(0, _top);
    final hits = strings.where((s) => zone(s).contains(q)).toList()
      ..sort((a, b) => (zone(a).center.dy - q.dy).abs().compareTo((zone(b).center.dy - q.dy).abs()));
    if (hits.isEmpty) return;
    final s = hits.first;
    pluck(s);
    shown[s] = ('${s.label} (${_zoneFa[s.r]})', now);
    active = s;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF131017),
        appBar: AppBar(toolbarHeight: 40, title: const Text('بازی ملودی‌ها')),
        body: SafeArea(
          child: Column(children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                const SizedBox(width: 8),
                FilledButton(
                    onPressed: track == null ? null : toggle, child: Text(playing ? 'توقف' : 'شروع')),
                for (final t in tracks)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: ChoiceChip(
                        label: Text(t.title), selected: t == track, onSelected: (_) => choose(t)),
                  ),
                const SizedBox(width: 8),
                FilterChip(
                    label: const Text('صدای خودکار'),
                    selected: sound,
                    onSelected: (v) => setState(() => sound = v)),
              ]),
            ),
            if (error != null) Text(error!),
            Expanded(
              child: FittedBox(
                child: Listener(
                  onPointerDown: (e) => tap(e.localPosition),
                  child: SizedBox(
                    width: 1080,
                    height: 399 + _top,
                    child: Stack(children: [
                      Positioned(
                          top: _top,
                          child: CustomPaint(
                              size: const Size(1080, 399), painter: SanturPainter(active))),
                      Positioned.fill(child: CustomPaint(painter: _Pulses(this))),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

class _Pulses extends CustomPainter {
  _Pulses(this.g);
  final _GameState g;

  @override
  void paint(Canvas c, Size size) {
    if (g.playing) {
      for (final n in g.track!.notes.skip(g.next)) {
        final wait = n.time - g.pos;
        if (wait > _lead) break;
        final end = _spot(n.s) + const Offset(0, _top);
        final p = Offset(end.dx, end.dy * (1 - wait / _lead));
        final color = _colors[n.s.r];
        c.drawCircle(end, 13, Paint()
          ..color = color.withOpacity(.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
        c.drawCircle(p, 18, Paint()..color = color.withOpacity(.3));
        c.drawCircle(p, 10, Paint()..color = color);
      }
    }
    for (final e in g.shown.entries) {
      final at = _spot(e.key) + const Offset(0, _top);
      final t = TextPainter(
          text: TextSpan(
              text: e.value.$1,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
          textDirection: TextDirection.rtl)
        ..layout();
      final box = Rect.fromCenter(center: at, width: t.width + 18, height: t.height + 4);
      c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(8)),
          Paint()..color = _colors[e.key.r]);
      t.paint(c, at - Offset(t.width / 2, t.height / 2));
    }
  }

  @override
  bool shouldRepaint(_Pulses old) => true;
}
