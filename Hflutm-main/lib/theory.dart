import 'dart:math';
import 'package:flutter/material.dart';

// «آموزش نت‌خوانی»: کشش نت‌ها، سکوت‌ها، نقطه، میزان (۴/۴، ۶/۸ و …) و ساختن میزان
// این فایل مستقل است و فقط از طریق onPluck به صدای برنامه وصل می‌شود.

String _fa(Object v) => '$v'.replaceAllMapped(RegExp(r'[0-9]'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);

/// طول بر حسب «شانزدهم» (۴ شانزدهم = یک ضرب سیاه) را به متن ضرب تبدیل می‌کند
String _beats(int u) {
  const f = ['', '¼', '½', '¾'];
  final w = u ~/ 4, r = u % 4;
  return w == 0 ? f[r] : _fa(w) + f[r];
}

class _Val {
  const _Val(this.name, this.rest, this.u);
  final String name, rest;
  final int u; // شانزدهم
}

const _vals = [
  _Val('گرد', 'سکوت گرد', 16),
  _Val('سفید', 'سکوت سفید', 8),
  _Val('سیاه', 'سکوت سیاه', 4),
  _Val('چنگ', 'سکوت چنگ', 2),
  _Val('دولاچنگ', 'سکوت دولاچنگ', 1),
];

class _Item {
  _Item(this.kind, [this.rest = false, this.dot = false]);
  final int kind;
  final bool rest, dot;
  int get u => dot ? _vals[kind].u * 3 ~/ 2 : _vals[kind].u;
}

class _Meter {
  const _Meter(this.top, this.bottom, this.strong, this.group, this.text);
  final int top, bottom, group;
  final List<int> strong;
  final String text;
  int get cap => top * 16 ~/ bottom; // ظرفیت میزان بر حسب شانزدهم
  String get label => '${_fa(top)}/${_fa(bottom)}';
}

const _meters = [
  _Meter(2, 4, [0], 2, 'هر میزان ۲ شمارش دارد و هر شمارش یک سیاه است (جمعاً ۲ سیاه). می‌شماریم: ۱ ۲ — شمارش اول قوی است.'),
  _Meter(3, 4, [0], 3, 'هر میزان ۳ شمارش دارد و هر شمارش یک سیاه است (جمعاً ۳ سیاه). می‌شماریم: ۱ ۲ ۳ — مثل والس، شمارش اول قوی است.'),
  _Meter(4, 4, [0, 2], 4, 'هر میزان ۴ شمارش دارد و هر شمارش یک سیاه است (جمعاً ۴ سیاه). می‌شماریم: ۱ ۲ ۳ ۴ — شمارش ۱ خیلی قوی و شمارش ۳ کمی قوی است.'),
  _Meter(6, 8, [0, 3], 3,
      'عدد بالا (۶) یعنی هر میزان ۶ شمارش دارد. عدد پایین (۸) یعنی هر شمارش یک چنگ است. پس یک میزان = ۶ چنگ = ۳ سیاه.\n'
      'شمارش دو دستهٔ سه‌تایی است: «۱ ۲ ۳ ۴ ۵ ۶» و روی ۱ و ۴ تکیه می‌کنیم. در عمل دو «ضرب بزرگ» حس می‌شود و هر کدام یک سیاهِ نقطه‌دار (۳ چنگ) است.'),
];

List<List<_Item>> _presets(int mi) {
  _Item q() => _Item(2);
  _Item e() => _Item(3);
  _Item rq() => _Item(2, true);
  switch (mi) {
    case 0:
      return [
        [q(), q()],
        [e(), e(), q()],
        [q(), rq()],
      ];
    case 1:
      return [
        [q(), q(), q()],
        [_Item(1, false, true)],
        [q(), e(), e(), q()],
      ];
    case 2:
      return [
        [q(), q(), q(), q()],
        [_Item(1), q(), q()],
        [q(), e(), e(), q(), rq()],
      ];
    default:
      return [
        [_Item(2, false, true), _Item(2, false, true)],
        [e(), e(), e(), e(), e(), e()],
        [q(), e(), q(), e()],
        [_Item(2, false, true), e(), e(), e()],
        [_Item(2, false, true), _Item(2, true, true)],
      ];
  }
}

class TheoryPage extends StatefulWidget {
  const TheoryPage({super.key, required this.onPluck});
  final void Function(int row, int note, [double volume]) onPluck;
  @override
  State<TheoryPage> createState() => _TheoryState();
}

class _TheoryState extends State<TheoryPage> {
  int _run = 0;
  double bpm = 80;
  int m = 3; // اندیسِ میزان؛ پیش‌فرض ۶/۸
  int lit = -1, playItem = -1, pick = 2, preset = 0;
  bool restMode = false, dotMode = false;
  String count = '', playing = '';
  final bar = <_Item>[];

  double get qms => 60000 / bpm; // میلی‌ثانیه برای هر سیاه
  int get used => bar.fold(0, (a, e) => a + e.u);

  @override
  void dispose() {
    _run++;
    super.dispose();
  }

  Future<void> _wait(int ms) => Future.delayed(Duration(milliseconds: ms));

  void _stop() {
    _run++;
    setState(() {
      lit = -1;
      playItem = -1;
      playing = '';
    });
  }

  /// یک نت (یا سکوت) را با شمارش ضرب‌ها می‌نوازد
  Future<void> _hold(int u, bool rest, String key) async {
    final id = ++_run;
    setState(() {
      playing = key;
      count = '';
      lit = -1;
      playItem = -1;
    });
    if (!rest) widget.onPluck(1, 4, 1.0);
    var left = u, q = 1;
    while (left > 0) {
      if (!mounted || id != _run) return;
      final step = min(left, 4);
      setState(() => count = count.isEmpty ? _fa(q) : '$count  ${_fa(q)}');
      widget.onPluck(2, 0, .25);
      await _wait((step * qms / 4).round());
      left -= step;
      q++;
    }
    if (mounted && id == _run) {
      setState(() {
        playing = '';
        count = 'جمعاً ${_beats(u)} ضرب ${rest ? '(بی‌صدا)' : ''}';
      });
    }
  }

  /// شمارشِ میزان با تکیه‌ها
  Future<void> _count() async {
    final id = ++_run;
    final mt = _meters[m];
    final tick = (qms * 4 / mt.bottom).round();
    setState(() {
      playing = '';
      playItem = -1;
    });
    for (var b = 0; b < 3; b++) {
      for (var i = 0; i < mt.top; i++) {
        if (!mounted || id != _run) return;
        setState(() => lit = i);
        if (i == 0) {
          widget.onPluck(1, 0, 1.0);
        } else if (mt.strong.contains(i)) {
          widget.onPluck(1, 2, .8);
        } else {
          widget.onPluck(1, 4, .45);
        }
        await _wait(tick);
      }
    }
    if (mounted && id == _run) setState(() => lit = -1);
  }

  /// پخش میزانی که ساخته‌ای، همراه با شمارش آرام
  Future<void> _playBar() async {
    if (bar.isEmpty) return;
    final id = ++_run;
    final mt = _meters[m];
    final ev = <(int, int, int)>[]; // (زمان بر حسب شانزدهم، نوع، اندیس)
    var t = 0;
    for (var i = 0; i < bar.length; i++) {
      ev.add((t, 0, i));
      t += bar[i].u;
    }
    final total = max(t, mt.cap);
    final tickU = 16 ~/ mt.bottom;
    var k = 0;
    for (var c = 0; c < total; c += tickU) {
      ev.add((c, 1, k % mt.top));
      k++;
    }
    ev.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    setState(() {
      playing = '';
      lit = -1;
      playItem = -1;
    });
    var now = 0;
    for (final e in ev) {
      if (!mounted || id != _run) return;
      if (e.$1 > now) {
        await _wait(((e.$1 - now) * qms / 4).round());
        now = e.$1;
      }
      if (!mounted || id != _run) return;
      if (e.$2 == 0) {
        setState(() => playItem = e.$3);
        if (!bar[e.$3].rest) widget.onPluck(1, 4, 1.0);
      } else {
        widget.onPluck(2, 0, e.$3 == 0 ? .5 : (mt.strong.contains(e.$3) ? .35 : .2));
        setState(() => lit = e.$3);
      }
    }
    await _wait(((total - now) * qms / 4).round());
    if (mounted && id == _run) {
      setState(() {
        playItem = -1;
        lit = -1;
      });
    }
  }

  void _add() {
    final it = _Item(pick, restMode, dotMode && pick < 4);
    if (used + it.u > _meters[m].cap) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('جا نیست: این کشش از ظرفیت میزان بیشتر می‌شود')));
      return;
    }
    setState(() => bar.add(it));
  }

  Widget _glyph(int kind, bool rest, bool dot, {double h = 56}) => SizedBox(
        width: h * .75,
        height: h,
        child: CustomPaint(painter: _GlyphPainter(kind, rest, dot, Theme.of(context).colorScheme.onSurface)),
      );

  Widget _card(String title, List<Widget> kids) => Card(
        margin: const EdgeInsets.only(bottom: 14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...kids,
          ]),
        ),
      );

  Widget _valueRow(int kind, {bool dot = false}) {
    final v = _vals[kind];
    final u = dot ? v.u * 3 ~/ 2 : v.u;
    final key = 'v$kind$dot';
    final sum = dot ? '${_beats(v.u)} + ${_beats(v.u ~/ 2)} = ${_beats(u)} ضرب' : '${_beats(u)} ضرب';
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: playing == key ? Theme.of(context).colorScheme.primaryContainer : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        _glyph(kind, false, dot),
        _glyph(kind, true, dot),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${v.name}${dot ? ' نقطه‌دار' : ''}: $sum', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(v.rest, style: const TextStyle(fontSize: 12)),
          ]),
        ),
        OutlinedButton(onPressed: () => _hold(u, false, key), child: const Text('نت')),
        const SizedBox(width: 6),
        OutlinedButton(onPressed: () => _hold(u, true, key), child: const Text('سکوت')),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mt = _meters[m];
    final cs = Theme.of(context).colorScheme;
    final full = used == mt.cap;
    return Scaffold(
      appBar: AppBar(title: const Text('آموزش نت‌خوانی (ریتم)')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        _card('۱) ضرب و سرعت', [
          const Text('ضرب مثل تیک‌تاک ساعت است. هر نت دو چیز دارد: کدام صدا (کدام سیم) و چقدر کشیده شود (کشش). '
              'کشش را با شمردن ضرب‌ها می‌سنجیم. «سیاه» را یک ضرب می‌گیریم و بقیه نسبت به آن سنجیده می‌شوند.'),
          Row(children: [
            Text('تندی: ${_fa(bpm.round())} ضرب در دقیقه'),
            Expanded(child: Slider(value: bpm, min: 50, max: 160, onChanged: (v) => setState(() => bpm = v))),
          ]),
          Text(count.isEmpty ? 'شمارش اینجا نشان داده می‌شود' : 'شمارش: $count', style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold)),
          Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: _stop, child: const Text('توقف'))),
        ]),
        _card('۲) کشش نت‌ها و سکوت‌ها', [
          const Text('هر نت یک سکوتِ هم‌اندازه دارد. سکوت یعنی «ساکت بمان، ولی همان مقدار بشمار».'),
          const SizedBox(height: 6),
          for (var k = 0; k < _vals.length; k++) _valueRow(k),
          const SizedBox(height: 6),
          const Text('۱ گرد = ۲ سفید = ۴ سیاه = ۸ چنگ = ۱۶ دولاچنگ. هر نت نصف نتِ قبلی است.',
              style: TextStyle(fontWeight: FontWeight.w600)),
        ]),
        _card('۳) نقطه: «یک و نیم»', [
          const Text('نقطه‌ای که کنار نت می‌آید، نصفِ خودِ نت را به آن اضافه می‌کند. '
              'مثلاً سیاه = ۱ ضرب است؛ سیاهِ نقطه‌دار = ۱ + نصفِ ۱ = ۱½ ضرب. '
              'در ۶/۸ سیاهِ نقطه‌دار دقیقاً ۳ چنگ است و نصف میزان را پر می‌کند.'),
          const SizedBox(height: 6),
          _valueRow(1, dot: true),
          _valueRow(2, dot: true),
          _valueRow(3, dot: true),
        ]),
        _card('۴) میزان و عددهای ۴/۴ و ۶/۸', [
          const Text('خط‌های عمودیِ نت، آن را به قطعه‌های مساوی به نام «میزان» تقسیم می‌کنند. '
              'دو عددِ ابتدای نت می‌گویند هر میزان چقدر جا دارد: عدد بالا = تعداد شمارش‌ها در هر میزان، '
              'عدد پایین = هر شمارش چه نتی است (۴ = سیاه، ۸ = چنگ، ۲ = سفید).'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (var i = 0; i < _meters.length; i++)
              ChoiceChip(
                label: Text(_meters[i].label),
                selected: m == i,
                onSelected: (_) {
                  _stop();
                  setState(() {
                    m = i;
                    bar.clear();
                    preset = 0;
                  });
                },
              ),
          ]),
          const SizedBox(height: 8),
          Text(mt.text),
          const SizedBox(height: 10),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (var i = 0; i < mt.top; i++) ...[
              if (i > 0 && i % mt.group == 0) const SizedBox(width: 16),
              Container(
                width: 38,
                height: 38,
                margin: const EdgeInsets.all(3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: lit == i ? cs.primary : (mt.strong.contains(i) ? cs.secondaryContainer : cs.surfaceContainerHighest),
                  border: Border.all(color: cs.outline, width: i == 0 ? 3 : 1),
                ),
                child: Text(_fa(i + 1),
                    style: TextStyle(fontWeight: FontWeight.bold, color: lit == i ? cs.onPrimary : cs.onSurface)),
              ),
            ],
          ]),
          const SizedBox(height: 8),
          Row(children: [
            FilledButton(onPressed: _count, child: const Text('شمارش با صدا')),
            const SizedBox(width: 8),
            TextButton(onPressed: _stop, child: const Text('توقف')),
          ]),
        ]),
        _card('۵) خودت یک میزان بساز', [
          Text('ظرفیت میزان ${mt.label}: ${_fa(mt.cap ~/ 2)} چنگ (= ${_beats(mt.cap)} سیاه). '
              'کشش‌ها را پشت سر هم بچین تا میزان دقیقاً پر شود؛ نه کمتر، نه بیشتر. سکوت‌ها هم جا می‌گیرند.'),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            for (var k = 0; k < _vals.length; k++)
              ChoiceChip(label: Text(_vals[k].name), selected: pick == k, onSelected: (_) => setState(() => pick = k)),
          ]),
          Wrap(spacing: 6, children: [
            FilterChip(label: const Text('سکوت'), selected: restMode, onSelected: (v) => setState(() => restMode = v)),
            FilterChip(
                label: const Text('نقطه‌دار'),
                selected: dotMode && pick < 4,
                onSelected: pick < 4 ? (v) => setState(() => dotMode = v) : null),
            FilledButton(onPressed: _add, child: const Text('افزودن به میزان')),
          ]),
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(minHeight: 96),
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: full ? Colors.green : cs.outline, width: full ? 2.5 : 1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: bar.isEmpty
                ? const Text('میزان خالی است. از بالا کشش اضافه کن (برای حذف، روی هر نت بزن).')
                : Wrap(spacing: 6, runSpacing: 6, children: [
                    for (var i = 0; i < bar.length; i++)
                      InkWell(
                        onTap: () => setState(() => bar.removeAt(i)),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: playItem == i ? cs.primaryContainer : null,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(children: [
                            _glyph(bar[i].kind, bar[i].rest, bar[i].dot, h: 52),
                            Text(_beats(bar[i].u), style: const TextStyle(fontSize: 12)),
                          ]),
                        ),
                      ),
                  ]),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (used / mt.cap).clamp(0.0, 1.0)),
          const SizedBox(height: 4),
          Text(
            full ? 'میزان کامل است ✓' : 'پر شده: ${_beats(used)} از ${_beats(mt.cap)} ضرب — باقی‌مانده: ${_beats(mt.cap - used)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: full ? Colors.green : null),
          ),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            FilledButton(onPressed: bar.isEmpty ? null : _playBar, child: const Text('پخش')),
            OutlinedButton(onPressed: _stop, child: const Text('توقف')),
            OutlinedButton(
              onPressed: () {
                _stop();
                final ps = _presets(m);
                setState(() {
                  bar
                    ..clear()
                    ..addAll(ps[preset % ps.length]);
                  preset++;
                });
              },
              child: const Text('نمونه'),
            ),
            OutlinedButton(onPressed: () => setState(bar.clear), child: const Text('پاک کردن')),
          ]),
        ]),
        _card('تمرین پیشنهادی', [
          const Text('۱) میزان ۶/۸ را فقط با «سیاهِ نقطه‌دار» پر کن (چند تا لازم است؟).\n'
              '۲) همان میزان را با ۶ چنگ پر کن و با دکمهٔ پخش مقایسه کن؛ هر دو یک اندازه‌اند.\n'
              '۳) در ۴/۴ یک سفید، یک سیاه و یک سکوتِ سیاه بگذار؛ سکوت را بشمار ولی نزن.\n'
              '۴) نمونه‌ها را بشنو و بعد خودت همان را بدون نگاه کردن بساز.'),
        ]),
      ]),
    );
  }
}

/// شکل ساده‌شدهٔ نت و سکوت؛ فقط برای یادگیری (در بوم ۴۸×۶۴)
class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.kind, this.rest, this.dot, this.color);
  final int kind;
  final bool rest, dot;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 64);
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (rest) {
      _rest(canvas, fill, line);
    } else {
      _note(canvas, fill, line);
    }
    if (dot) canvas.drawCircle(Offset(rest ? 39 : 37, rest ? 30 : 46), 2.8, fill);
  }

  void _note(Canvas canvas, Paint fill, Paint line) {
    canvas.save();
    canvas.translate(18, 48);
    canvas.rotate(-0.4);
    final oval = Rect.fromCenter(center: Offset.zero, width: kind == 0 ? 21 : 17, height: kind == 0 ? 14 : 12);
    if (kind <= 1) {
      canvas.drawOval(oval, line);
    } else {
      canvas.drawOval(oval, fill);
    }
    canvas.restore();
    if (kind >= 1) canvas.drawLine(const Offset(25.5, 46), const Offset(25.5, 8), line);
    if (kind >= 3) {
      final f = Path()
        ..moveTo(25.5, 8)
        ..quadraticBezierTo(41, 20, 33, 36);
      canvas.drawPath(f, line);
    }
    if (kind >= 4) {
      final f = Path()
        ..moveTo(25.5, 19)
        ..quadraticBezierTo(41, 31, 33, 47);
      canvas.drawPath(f, line);
    }
  }

  void _rest(Canvas canvas, Paint fill, Paint line) {
    switch (kind) {
      case 0: // گرد: از خط آویزان است
        canvas.drawLine(const Offset(6, 26), const Offset(42, 26), line..strokeWidth = 1.5);
        canvas.drawRect(Rect.fromLTWH(13, 26, 22, 8), fill);
        break;
      case 1: // سفید: روی خط نشسته است
        canvas.drawLine(const Offset(6, 34), const Offset(42, 34), line..strokeWidth = 1.5);
        canvas.drawRect(Rect.fromLTWH(13, 26, 22, 8), fill);
        break;
      case 2: // سیاه: زیگزاگ
        final z = Path()
          ..moveTo(20, 10)
          ..lineTo(29, 22)
          ..lineTo(19, 32)
          ..lineTo(29, 44)
          ..quadraticBezierTo(18, 44, 21, 56);
        canvas.drawPath(z, line..strokeWidth = 4);
        break;
      case 3: // چنگ: یک گوی
        canvas.drawCircle(const Offset(17, 22), 4.2, fill);
        canvas.drawPath(
            Path()
              ..moveTo(17, 22)
              ..quadraticBezierTo(27, 22, 30, 15),
            line);
        canvas.drawLine(const Offset(30, 15), const Offset(21, 50), line);
        break;
      default: // دولاچنگ: دو گوی
        canvas.drawCircle(const Offset(17, 20), 4, fill);
        canvas.drawCircle(const Offset(13, 33), 4, fill);
        canvas.drawPath(
            Path()
              ..moveTo(17, 20)
              ..quadraticBezierTo(27, 20, 31, 13)
              ..moveTo(13, 33)
              ..quadraticBezierTo(23, 33, 27, 26),
            line);
        canvas.drawLine(const Offset(31, 13), const Offset(18, 52), line);
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) =>
      old.kind != kind || old.rest != rest || old.dot != dot || old.color != color;
}
