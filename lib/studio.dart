part of 'main.dart';

const _gold = Color(0xFFE8C27A);
const _panel = BoxDecoration(
    color: Color(0xFF2A2623),
    borderRadius: BorderRadius.all(Radius.circular(12)),
    border: Border.fromBorderSide(BorderSide(color: Color(0xFF5A4E40))));

void _text(Canvas c, String s, Offset at, double size, Color color) {
  final t = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color)),
      textDirection: TextDirection.rtl)
    ..layout();
  t.paint(c, at - Offset(t.width / 2, t.height / 2));
}

String _faNum(int v) => '$v'.split('').map((d) => fa(int.parse(d))).join();

// مختصات خرک‌ها روی عکس (۱۳۴۴×۷۵۶)، از خرک پایین به بالا
const _wb = [(537.0, 615.0), (546.0, 579.0), (554.0, 544.0), (563.0, 509.0), (572.0, 474.0), (580.0, 439.0), (589.0, 405.0), (596.0, 371.0), (604.0, 338.0)];
const _yb = [(930.0, 627.0), (915.0, 590.0), (899.0, 557.0), (884.0, 520.0), (869.0, 484.0), (855.0, 449.0), (842.0, 415.0), (826.0, 381.0), (811.0, 348.0)];

Offset _at(Str s) => s.r == 0
    ? Offset(_yb[s.i].$1 - 50, _yb[s.i].$2)
    : Offset(_wb[s.i].$1 + (s.r == 1 ? 55 : -70), _wb[s.i].$2);

String _clock(double ms) {
  final t = max(0, ms ~/ 1000);
  return '${t ~/ 60}:${'${t % 60}'.padLeft(2, '0')}';
}

extension _Player on _HomeState {
  List<Ev> get own => parseNotes(text.text, bpm, strings);
  List<Ev> get current => running || at > -2000 ? song : (source < 0 ? own : tracks[source].$2);
  String get title => source < 0 ? 'نت‌های من' : tracks[source].$1;

  Future<void> loadTracks() async {
    final data = jsonDecode(await rootBundle.loadString('assets/santur_long_melodies.json'));
    const latin = ['Do', 'Re', 'Mi', 'Fa', 'Sol', 'La', 'Si'];
    const zones = ['yellow', 'white', 'behind'];
    final list = <(String, List<Ev>)>[];
    for (final t in data['tracks']) {
      list.add((
        t['titleFa'] as String,
        [
          for (final n in t['notes'])
            Ev(
                (n['time'] as num) * 1000.0,
                strings.firstWhere((s) {
                  final name = n['note'] as String;
                  return s.r == zones.indexOf((n['stringId'] as String).split('_').first) &&
                      s.n == latin.indexOf(name.substring(0, name.length - 1)) &&
                      s.octave == int.parse(name.substring(name.length - 1));
                }),
                (n['velocity'] as num? ?? .9).toDouble(),
                -1)
        ]
      ));
    }
    if (mounted) setState(() => tracks = list);
  }

  void stop() {
    tick?.cancel();
    setState(() {
      running = false;
      at = -2000;
      idx = 0;
      active = null;
    });
  }

  void pause() {
    tick?.cancel();
    setState(() => running = false);
  }

  void start() {
    if (running) return;
    if (at <= -2000) {
      song = List.of(current);
      idx = score = 0;
      judged.clear();
    }
    if (song.isEmpty) return;
    var last = DateTime.now();
    setState(() => running = true);
    tick = Timer.periodic(const Duration(milliseconds: 16), (_) {
      final now = DateTime.now();
      at += (now.difference(last).inMicroseconds / 1000) * speed * (source < 0 ? 1 : bpm / 80);
      last = now;
      while (idx < song.length && song[idx].t <= at) {
        final e = song[idx++];
        active = e.s;
        if (sound) pluck(e.s, e.v);
      }
      if (at > song.last.t + 1200) {
        stop();
        if (loop) start();
      } else {
        setState(() {});
      }
    });
  }

  void seek(double ms) => setState(() {
        if (at <= -2000) song = List.of(current);
        at = ms;
        idx = song.where((e) => e.t <= ms).length;
        judged.removeWhere((i) => i >= idx);
      });

  void press(Offset p) {
    Str? best;
    var d = 19.0;
    for (final s in strings) {
      final w = _wb[s.i].$1, y = _yb[s.i].$1, mid = (w + y) / 2;
      final (a, b) = switch (s.r) { 0 => (mid, y + 60), 1 => (w - 12, mid), _ => (w - 320 + s.i * 8, w - 12) };
      final dy = (p.dy - _at(s).dy).abs();
      if (p.dx >= a && p.dx <= b && dy < d) {
        best = s;
        d = dy;
      }
    }
    final s = best;
    if (s == null) return;
    if (editing) {
      const steps = [-1.0, -.5, 0.0, .5, 1.0];
      s.off = steps[(steps.indexOf(s.off) + 1) % steps.length];
    }
    pluck(s);
    // امتیاز: سیم درست در فاصلهٔ کمتر از ۰٫۳۵ ثانیه
    if (running) {
      for (var i = 0; i < song.length; i++) {
        if (song[i].s == s && (song[i].t - at).abs() < 350 && judged.add(i)) {
          score += 100;
          break;
        }
      }
    }
    show(s);
  }
}

extension _Studio on _HomeState {
  void open(Widget page) {
    pause();
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: page)));
  }

  void play2(int r, int n, [double v = 1]) => pluck(strings.firstWhere((s) => s.r == r && s.n == n), v);

  void help() => showDialog(
      context: context,
      builder: (c) => const AlertDialog(
          content: Text('روی سیم‌ها بزن. «کوک» را روشن کن تا با هر ضربه کوک سیم عوض شود.',
              textDirection: TextDirection.rtl)));

  Widget icon(IconData i, VoidCallback? f, [Color color = _gold]) =>
      IconButton(onPressed: f, icon: Icon(i, color: color));

  Widget chip(String label, VoidCallback? f, [bool on = false]) => TextButton(
      onPressed: f,
      style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          backgroundColor: on ? const Color(0xFF7A6238) : Colors.transparent),
      child: Text(label, style: const TextStyle(fontSize: 14)));

  Widget menu<T>(String label, Map<T, String> items, void Function(T) pick) => PopupMenuButton<T>(
      onSelected: pick,
      itemBuilder: (_) => [for (final e in items.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
      child: Padding(
          padding: const EdgeInsets.all(8),
          child: Text('$label ▾', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14))));

  Widget rail(List<(IconData, String, VoidCallback, bool)> items) => Container(
      width: 64,
      height: 252,
      decoration: _panel,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, label, f, on) in items)
          InkWell(
              onTap: f,
              child: Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  color: on ? const Color(0x447A6238) : null,
                  child: Column(children: [
                    Icon(i, color: label == 'ضبط' ? Colors.redAccent : _gold),
                    Text(label, style: const TextStyle(fontSize: 11)),
                  ]))),
      ]));

  Widget studio() {
    final ev = current;
    final len = ev.isEmpty ? 1.0 : ev.last.t + 1200;
    final passed = max(idx, judged.length);
    void chooseKook(String k) => setState(() {
          kook = k;
          for (final s in strings) {
            s.off = kooks[k]![s.n] ?? 0;
          }
        });
    void settings() => showModalBottomSheet(
        context: context,
        builder: (c) => Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(children: [
              for (final (label, f) in <(String, VoidCallback)>[
                ('نت‌ها', editNotes),
                ('نت به آهنگ', fromSheet),
                for (final m in const ['6/8', '4/4', '3/4', '2/4'])
                  ('وزن $m', () => setState(() => meter = m)),
              ])
                chip(label, () {
                  Navigator.pop(c);
                  f();
                }, label == 'وزن $meter'),
            ])));

    return Scaffold(
      backgroundColor: const Color(0xFF161210),
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Center(
          child: FittedBox(
            child: SizedBox(
              width: 1344,
              height: 756,
              child: Stack(children: [
                Positioned.fill(
                    child: Listener(
                        onPointerDown: (e) => press(e.localPosition),
                        child: Image.asset('assets/media/studio_bg.jpg', fit: BoxFit.fill))),
                Positioned(
                    left: 50,
                    top: 42,
                    width: 1244,
                    height: 150,
                    child: Container(decoration: _panel, child: CustomPaint(painter: _Staff(ev, idx)))),
                Positioned(
                    right: 64,
                    top: 48,
                    child: Row(children: [
                      Switch(value: falling, onChanged: (v) => setState(() => falling = v)),
                      const Text('نمایش نت / گیم'),
                    ])),
                Positioned(
                    left: 50,
                    top: 204,
                    width: 1244,
                    height: 48,
                    child: Container(
                        decoration: _panel,
                        child: Row(textDirection: TextDirection.ltr, children: [
                          icon(Icons.play_arrow, start),
                          icon(running ? Icons.pause : Icons.stop, running ? pause : stop),
                          Text('♩= ${bpm.round()}'),
                          SizedBox(
                              width: 80,
                              child: Slider(
                                  activeColor: _gold,
                                  value: bpm.clamp(40, 160).toDouble(),
                                  min: 40,
                                  max: 160,
                                  onChanged: (v) => setState(() => bpm = v),
                                  onChangeEnd: (_) {
                                    if (source < 0) stop();
                                    if (metro != null) startMetronome();
                                  })),
                          icon(muted ? Icons.volume_off : Icons.volume_up, () {
                            setState(() => muted = !muted);
                            SoLoud.instance.setGlobalVolume(muted ? 0 : 1);
                          }),
                          const Spacer(),
                          chip('آموزش سنتور', () => open(LessonPage(onPluck: play2))),
                          chip('مسیر آموزش', () => open(CoursePage(strings: strings, onPluck: play2))),
                          chip('با من بنواز',
                              () => open(PlayAlongPage(text: text.text, bpm: bpm, strings: strings)), true),
                          const Spacer(),
                          chip('♫ آهنگ به نت', fromAudio),
                          chip('خروجی MusicXML', shareXml),
                          menu<int>(const ['بدون همراهی', 'آرپژ بالا', 'آرپژ شکسته'][arp],
                              const {1: 'آرپژ بالا', 2: 'آرپژ شکسته', 0: 'بدون همراهی'},
                              (v) => setState(() => arp = v)),
                          menu<String>('کوک: $kook', {for (final k in kooks.keys) k: k}, chooseKook),
                          icon(Icons.person_outline, profile),
                          icon(Icons.settings_outlined, settings),
                        ]))),
                Positioned(
                    left: 50,
                    top: 296,
                    child: rail([
                      (Icons.tune, 'کوک', () => setState(() => editing = !editing), editing),
                      (Icons.timer_outlined, 'مترونوم', metronome, metro != null),
                      (Icons.fiber_manual_record, 'ضبط',
                          record, recording),
                      (Icons.lightbulb_outline, 'راهنما', help, false),
                    ])),
                Positioned(
                    right: 50,
                    top: 296,
                    child: rail([
                      (Icons.queue_music, 'نت‌خوانی', fromSheet, true),
                      (Icons.graphic_eq, 'آهنگ به نت', fromAudio, false),
                      (Icons.bar_chart, 'ریتم', rhythm, false),
                      (Icons.settings_outlined, 'تنظیمات', settings, false),
                    ])),
                Positioned(
                    left: 50,
                    top: 685,
                    width: 296,
                    height: 62,
                    child: Container(
                        decoration: _panel,
                        child: Column(children: [
                          menu<int>(title, {-1: 'نت‌های من', for (var i = 0; i < tracks.length; i++) i: tracks[i].$1},
                              (v) {
                            stop();
                            setState(() => source = v);
                          }),
                          SizedBox(
                              height: 20,
                              child: Row(textDirection: TextDirection.ltr, children: [
                                Text('  ${_clock(at)}', style: const TextStyle(fontSize: 11)),
                                Expanded(
                                    child: Slider(
                                        activeColor: _gold,
                                        value: at.clamp(0, len).toDouble(),
                                        max: len,
                                        onChanged: seek)),
                                Text('${_clock(len)}  ', style: const TextStyle(fontSize: 11)),
                              ])),
                        ]))),
                Positioned(
                    left: 580,
                    top: 682,
                    width: 188,
                    height: 56,
                    child: Container(
                        decoration: _panel,
                        alignment: Alignment.center,
                        child: Text(
                            'امتیاز: ${_faNum(score)}  |  دقت: ${_faNum(passed == 0 ? 0 : (judged.length * 100 / passed).round())}٪',
                            style: const TextStyle(fontSize: 15, color: _gold)))),
                Positioned(
                    left: 1160,
                    top: 685,
                    width: 135,
                    height: 50,
                    child: Container(
                        decoration: _panel,
                        child: Row(textDirection: TextDirection.ltr, children: [
                          Expanded(
                              child: chip('$speed×', () => setState(() => speed = speed >= 1.25 ? .5 : speed + .25))),
                          InkWell(
                              onTap: () => setState(() => loop = !loop),
                              child: Icon(Icons.repeat, color: loop ? _gold : Colors.white38)),
                          const SizedBox(width: 10),
                          InkWell(
                              onTap: () => setState(() => sound = !sound),
                              child: Icon(sound ? Icons.headphones : Icons.headset_off, color: _gold)),
                          const SizedBox(width: 10),
                        ]))),
                Positioned.fill(
                    child: IgnorePointer(
                        child: CustomPaint(painter: _Fx(ev, at, idx, running && falling, active, info)))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Staff extends CustomPainter {
  _Staff(this.ev, this.idx);
  final List<Ev> ev;
  final int idx;

  @override
  void paint(Canvas c, Size size) {
    final line = Paint()
      ..color = const Color(0x88E8C27A)
      ..strokeWidth = 1;
    for (var k = 0; k < 5; k++) {
      c.drawLine(Offset(16, 56 + k * 10), Offset(size.width - 16, 56 + k * 10), line);
    }
    _text(c, '𝄞', const Offset(36, 76), 56, _gold);
    _text(c, '۴\n۴', const Offset(68, 76), 17, _gold);
    const latin = ['Do', 'Re', 'Mi', 'Fa', 'Sol', 'La', 'Si'];
    final cur = max(0, idx - 1);
    final first = max(0, cur - 12);
    for (var i = first; i < min(ev.length, first + 25); i++) {
      final s = ev[i].s;
      final x = 100 + (i - first) * 46.0;
      final y = 96 - (s.octave * 7 + s.n - 30) * 5.0;
      final now = i == cur && idx > 0;
      final color = now ? Colors.white : _gold;
      final p = Paint()
        ..color = color
        ..strokeWidth = 1.5;
      if (now) {
        c.drawRect(Rect.fromLTWH(x - 12, 20, 24, 126), Paint()..color = const Color(0x33FFD98A));
        c.drawLine(Offset(x + 12, 20), Offset(x + 12, 146), p);
      }
      if (i > first && i % 4 == 0) c.drawLine(Offset(x - 23, 56), Offset(x - 23, 96), line);
      for (var l = 106.0; l <= y; l += 10) {
        c.drawLine(Offset(x - 10, l), Offset(x + 10, l), line);
      }
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 13, height: 9), p);
      c.drawLine(Offset(x + 6, y), Offset(x + 6, y - 30), p);
      _text(c, latin[s.n], Offset(x, 134), 13, color);
    }
  }

  @override
  bool shouldRepaint(_Staff old) => true;
}

/// پالس‌های فرودآینده، حلقهٔ نور و نام نت روی سیم
class _Fx extends CustomPainter {
  _Fx(this.ev, this.at, this.idx, this.falling, this.active, this.info);
  final String info;
  final List<Ev> ev;
  final double at;
  final int idx;
  final bool falling;
  final Str? active;

  @override
  void paint(Canvas c, Size size) {
    Paint glow(int color, [double blur = 6]) => Paint()
      ..color = Color(color)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    if (falling) {
      for (final e in ev.skip(idx)) {
        final wait = e.t - at;
        if (wait > 2000) break;
        final end = _at(e.s);
        final y = 46 + (end.dy - 46) * (1 - wait / 2000);
        c.drawLine(Offset(end.dx, max(46, y - 130)), Offset(end.dx, y),
            glow(0x99FFD98A, 3)..strokeWidth = 4);
        final pad = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(end.dx, y), width: 28, height: 10), const Radius.circular(5));
        c.drawRRect(pad, glow(0xFFFFC85A, 9));
        c.drawRRect(pad, Paint()..color = const Color(0xFFFFEDBE));
      }
    }
    final s = active;
    if (s != null) {
      final p = _at(s);
      c.drawCircle(p, 10, glow(0xFFFFD98A, 10));
      for (final r in [13.0, 22.0]) {
        c.drawCircle(p, r, Paint()
          ..color = const Color(0xAAFFD98A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      }
      _text(c, '♪', p - const Offset(22, 28), 34, _gold);
      _text(c, '${s.label} (${const ['زرد', 'سفید', 'پشت خرک'][s.r]})', p + const Offset(58, -14), 17, Colors.white);
    }
    _text(c, '〰  $info  〰', const Offset(672, 281), 17, _gold);
  }

  @override
  bool shouldRepaint(_Fx old) => true;
}
