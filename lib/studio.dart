part of 'main.dart';

const _gold = Color(0xFFE8C27A);
const _panel = BoxDecoration(
    color: Color(0xF02A2623),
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

extension _Studio on _HomeState {
  /// نت‌های متن برنامه به صورت سیم
  List<Str> get melody => [
        for (final w in text.text.replaceAll(RegExp(r'\s+(?=[~^+_])'), '').trim().split(RegExp(r'\s+')))
          if (names.contains(w.split(':').first.replaceAll(RegExp(r'[~^+_ِ]'), '')))
            strings.firstWhere((s) =>
                s.r == (w.contains('+') ? 2 : w.contains('_') ? 0 : 1) &&
                s.n == names.indexOf(w.split(':').first.replaceAll(RegExp(r'[~^+_ِ]'), '')))
      ];

  void open(Widget page) {
    run++;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: page)));
  }

  void play2(int r, int n, [double v = 1]) => pluck(strings.firstWhere((s) => s.r == r && s.n == n), v);

  void stop() => setState(() {
        run++;
        pos = -1;
      });

  void metronome() {
    if (metro != null) {
      setState(() {
        metro!.cancel();
        metro = null;
      });
      return;
    }
    setState(() => metro = Timer.periodic(Duration(milliseconds: (60000 / bpm).round()),
        (_) => SystemSound.play(SystemSoundType.click)));
  }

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
          child: Text('$label ▾', style: const TextStyle(fontSize: 14))));

  Widget rail(List<(IconData, String, VoidCallback, bool)> items) => Container(
      width: 66,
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
    final notes = melody;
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
                Positioned(
                    left: 100,
                    top: 300,
                    width: 1144,
                    height: 440,
                    child: FittedBox(
                        fit: BoxFit.fill,
                        child: Listener(
                            onPointerDown: (e) => tap(e.localPosition),
                            child: CustomPaint(
                                size: const Size(1080, 399), painter: _WoodSantur(active))))),
                Positioned(
                    left: 50,
                    top: 42,
                    width: 1244,
                    height: 150,
                    child: Container(
                        decoration: _panel,
                        child: CustomPaint(painter: _Staff(notes, pos)))),
                Positioned(
                    right: 64,
                    top: 48,
                    child: Row(children: [
                      Switch(value: false, onChanged: (_) => open(const GamePage())),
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
                          icon(Icons.play_arrow, () {
                            stop();
                            play();
                          }),
                          icon(Icons.stop, stop),
                          Text('♩= ${bpm.round()}'),
                          SizedBox(
                              width: 100,
                              child: Slider(
                                  activeColor: _gold,
                                  value: bpm.clamp(40, 160).toDouble(),
                                  min: 40,
                                  max: 160,
                                  onChanged: (v) => setState(() => bpm = v))),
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
                          icon(Icons.settings_outlined, settings),
                        ]))),
                Positioned(
                    left: 0,
                    right: 0,
                    top: 270,
                    child: Center(
                        child: Text(info, style: const TextStyle(fontSize: 17, color: _gold)))),
                Positioned(
                    left: 34,
                    top: 296,
                    child: rail([
                      (Icons.tune, 'کوک', () => setState(() => editing = !editing), editing),
                      (Icons.timer_outlined, 'مترونوم', metronome, metro != null),
                      (Icons.fiber_manual_record, 'ضبط',
                          () => open(PlayAlongPage(text: text.text, bpm: bpm, strings: strings)), false),
                      (Icons.lightbulb_outline, 'راهنما', help, false),
                    ])),
                Positioned(
                    right: 34,
                    top: 296,
                    child: rail([
                      (Icons.queue_music, 'نت‌خوانی', fromSheet, true),
                      (Icons.graphic_eq, 'آهنگ به نت', fromAudio, false),
                      (Icons.bar_chart, 'ریتم', () => open(const GamePage()), false),
                      (Icons.settings_outlined, 'تنظیمات', settings, false),
                    ])),
                Positioned(
                    left: 50,
                    bottom: 16,
                    width: 300,
                    child: Container(
                        decoration: _panel,
                        padding: const EdgeInsets.all(10),
                        child: Column(children: [
                          Text(
                              pos < 0
                                  ? '${_faNum(notes.length)} نت آمادهٔ اجرا'
                                  : 'نت ${_faNum(pos + 1)} از ${_faNum(notes.length)}'),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                              color: _gold,
                              value: notes.isEmpty ? 0 : ((pos + 1) / notes.length).clamp(0.0, 1.0)),
                        ]))),
                Positioned(
                    right: 50,
                    bottom: 16,
                    child: Container(
                        decoration: _panel,
                        child: Row(textDirection: TextDirection.ltr, children: [
                          chip('${bpm.round()} BPM', () => setState(() => bpm = 80)),
                          icon(Icons.repeat, () => setState(() => loop = !loop),
                              loop ? _gold : Colors.white38),
                        ]))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Staff extends CustomPainter {
  _Staff(this.notes, this.pos);
  final List<Str> notes;
  final int pos;

  @override
  void paint(Canvas c, Size size) {
    final line = Paint()
      ..color = const Color(0x88E8C27A)
      ..strokeWidth = 1;
    for (var k = 0; k < 5; k++) {
      c.drawLine(Offset(16, 56 + k * 10), Offset(size.width - 16, 56 + k * 10), line);
    }
    _text(c, '𝄞', const Offset(36, 76), 56, _gold);
    const latin = ['Do', 'Re', 'Mi', 'Fa', 'Sol', 'La', 'Si'];
    final first = max(0, pos - 12);
    for (var i = first; i < min(notes.length, first + 26); i++) {
      final s = notes[i];
      final x = 80 + (i - first) * 44.0;
      // خط پایین حامل = می۴
      final y = 96 - (s.octave * 7 + s.n - 30) * 5.0;
      final color = i == pos ? Colors.white : _gold;
      final p = Paint()
        ..color = color
        ..strokeWidth = 1.5;
      if (i == pos) c.drawCircle(Offset(x, y), 15, Paint()..color = const Color(0x55FFD98A));
      for (var l = 106.0; l <= y; l += 10) {
        c.drawLine(Offset(x - 10, l), Offset(x + 10, l), line);
      }
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 12, height: 9), p);
      c.drawLine(Offset(x + 6, y), Offset(x + 6, y - 30), p);
      _text(c, latin[s.n], Offset(x, 134), 13, color);
    }
  }

  @override
  bool shouldRepaint(_Staff old) => true;
}

/// سنتور چوبی؛ همان هندسهٔ لمس برنامه
class _WoodSantur extends CustomPainter {
  _WoodSantur(this.active);
  final Str? active;

  @override
  void paint(Canvas c, Size size) {
    final body = Path()
      ..moveTo(150, 42)
      ..lineTo(930, 42)
      ..lineTo(1045, 355)
      ..lineTo(35, 355)
      ..close();
    c.drawShadow(body, Colors.black, 14, false);
    c.drawPath(
        body,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF5A3420), Color(0xFF8A5432), Color(0xFF4A2A18)])
              .createShader(Offset.zero & size));
    c.drawRect(const Rect.fromLTRB(35, 355, 1045, 376), Paint()..color = const Color(0xFF3A2012));
    for (var x = 60.0; x < 1030; x += 16) {
      c.drawCircle(Offset(x, 366), 4, Paint()..color = const Color(0xFF9A7A4A));
    }
    for (final x in [320.0, 850.0]) {
      final o = Offset(x, 210);
      c.drawCircle(o, 34, Paint()..color = const Color(0xFF1E0F08));
      final p = Paint()
        ..color = const Color(0xFFB08A5A)
        ..style = PaintingStyle.stroke;
      for (var k = 0; k < 8; k++) {
        c.drawCircle(o + Offset(cos(k * pi / 4), sin(k * pi / 4)) * 15, 15, p);
      }
    }
    for (var i = 0; i < 9; i++) {
      final y = whiteY(i);
      for (final (dy, color) in [(0.0, const Color(0xFFDDDDD5)), (12.0, const Color(0xFFD9AE55))]) {
        for (var k = -1; k <= 1; k++) {
          c.drawLine(Offset(leftEnd(i), y + dy + k * 2), Offset(rightEnd(i), y + dy + k * 2),
              Paint()..color = color.withOpacity(.75));
        }
      }
      for (final o in [Offset(whiteBridge(i), y), Offset(yellowBridge(i), y + 12)]) {
        c.drawOval(Rect.fromCenter(center: o + const Offset(0, 8), width: 22, height: 14),
            Paint()..color = const Color(0xFF2E180C));
        c.drawCircle(o, 8, Paint()..color = const Color(0xFFF0D8A8));
      }
      final peg = Offset(leftEnd(i) - 28, y + 5);
      c.drawCircle(peg, 14, Paint()..color = const Color(0xFF6A3E24));
      _text(c, fa(i + 1), peg, 17, const Color(0xFFFFE6B8));
      c.drawLine(Offset(rightEnd(i), y + 6), Offset(rightEnd(i) + 30, y + 6),
          Paint()
            ..color = const Color(0xFF7A4A2A)
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round);
    }
    for (final side in [-1.0, 1.0]) {
      final head = Offset(540 + side * 300, 300);
      c.drawLine(
          head,
          head + Offset(side * 80, 100),
          Paint()
            ..color = const Color(0xFFA0653A)
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round);
      c.drawOval(Rect.fromCenter(center: head, width: 16, height: 34),
          Paint()..color = const Color(0xFFF2E6CF));
    }
    final s = active;
    if (s != null) {
      final at = Offset(
          s.r == 1 ? whiteBridge(s.i) + 25 : s.r == 0 ? yellowBridge(s.i) - 25 : whiteBridge(s.i) - 25,
          zone(s).center.dy);
      c.drawLine(Offset(at.dx, -60), at,
          Paint()
            ..color = const Color(0xAAFFD98A)
            ..strokeWidth = 4);
      for (final r in [9.0, 17.0, 25.0]) {
        c.drawCircle(at, r, Paint()..color = const Color(0x55FFD98A));
      }
    }
  }

  @override
  bool shouldRepaint(_WoodSantur old) => true;
}
