import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// آزمایشگاه گروه‌بندی ضرب: ۶/۸ و ۱۲/۸ (دسته‌های سه‌تایی)، ۵/۸ با سوییچ ۲+۳ و ۳+۲،
// و ۳/۴ برای مقایسه. دو حالت: «بشنو» و «ضرب بگیر» (روی ضرب اصلی هر دسته بزن).

const _gold = Color(0xFFFFBE33);
const _panel = Color(0xFF1D1823);
const _good = Color(0xFF4CD08A);
const _warn = Color(0xFFFFA24C);
const _bad = Color(0xFFFF5C6C);

class _Meter {
  const _Meter(this.name, this.variants);
  final String name;

  /// هر گزینه: اندازهٔ دسته‌ها بر حسب چنگ
  final List<List<int>> variants;
}

const _meters = [
  _Meter('۶/۸', [
    [3, 3]
  ]),
  _Meter('۱۲/۸', [
    [3, 3, 3, 3]
  ]),
  _Meter('۵/۸', [
    [2, 3],
    [3, 2]
  ]),
  _Meter('۳/۴ (برای مقایسه)', [
    [2, 2, 2]
  ]),
];

class MeterLab extends StatefulWidget {
  const MeterLab({super.key, this.onPluck});

  /// row: ۰ زرد، ۱ سفید، ۲ پشت خرک — note: ۰ تا ۶ — volume: ۰ تا ۱
  final void Function(int row, int note, [double volume])? onPluck;

  @override
  State<MeterLab> createState() => _MeterLabState();
}

class _MeterLabState extends State<MeterLab> {
  int mode = 0, sel = 0, variant = 0, ms = 400, cur = -1, step = 0;
  bool running = false;
  Timer? _timer;
  DateTime _cellStart = DateTime.now();
  final taps = <int, int>{};
  List<int> res = [];
  int ok = 0, bad = 0;
  String msg = '', summary = '';

  List<int> get groups => _meters[sel].variants[variant];
  int get n => groups.fold(0, (a, b) => a + b);
  int get total => n * 2;

  /// آیا خانهٔ i اول یک دسته (ضرب اصلی) است؟
  bool _isStart(int i) {
    var p = 0;
    for (final g in groups) {
      if (i == p) return true;
      p += g;
    }
    return false;
  }

  String get _desc => groups.map((g) => g == 2 ? 'یک‌دو' : 'یک‌دوسه').join('  ،  ');

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _play(int idx) {
    final strong = _isStart(idx);
    if (strong) HapticFeedback.selectionClick();
    widget.onPluck?.call(1, 2, strong ? 1.0 : .35);
  }

  void _eval(int s) {
    final idx = s % n, t = taps[s] ?? 0;
    int r;
    if (_isStart(idx)) {
      r = t > 0 ? 1 : 2;
    } else {
      r = t > 0 ? 3 : 0;
    }
    res[idx] = r;
    if (r == 1) {
      ok++;
    } else if (r != 0) {
      bad++;
    }
  }

  void _advance() {
    if (!mounted) return;
    if (mode == 1 && step > 0) _eval(step - 1);
    if (step >= total) {
      _timer?.cancel();
      setState(() {
        running = false;
        cur = -1;
        msg = '';
        if (mode == 1) {
          summary = bad == 0
              ? 'عالی! همهٔ ضرب‌های اصلی را درست زدی ($ok ضرب) 🎉'
              : 'درست: $ok. ضربهٔ جاافتاده یا اضافه: $bad. خانه‌های نارنجی ضرب اصلی جاافتاده و قرمز ضربهٔ اضافه است؛ دوباره امتحان کن.';
        }
      });
      return;
    }
    final s = step;
    setState(() {
      cur = s % n;
      msg = '';
      _cellStart = DateTime.now();
    });
    if (mode == 0) _play(s % n);
    step++;
  }

  void _start() {
    _timer?.cancel();
    step = 0;
    taps.clear();
    res = List.filled(n, 0);
    ok = 0;
    bad = 0;
    summary = '';
    running = true;
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) => _advance());
    _advance();
  }

  void _stop() {
    _timer?.cancel();
    setState(() {
      running = false;
      cur = -1;
      msg = '';
    });
  }

  void _tap() {
    if (mode != 1 || !running || cur == -1) return;
    final s = step - 1;
    final f = DateTime.now().difference(_cellStart).inMilliseconds / ms;
    final target = f > .5 ? s + 1 : s;
    if (target >= total) return;
    taps[target] = (taps[target] ?? 0) + 1;
    final strong = _isStart(target % n);
    widget.onPluck?.call(1, 2, strong ? 1.0 : .6);
    if (!strong) {
      HapticFeedback.heavyImpact();
      setState(() => msg = 'این ضرب اصلی نیست؛ فقط اول هر دسته بزن!');
    }
  }

  void _reset({int? m, int? v}) {
    _timer?.cancel();
    setState(() {
      if (m != null) sel = m;
      if (v != null) variant = v;
      running = false;
      cur = -1;
      msg = '';
      summary = '';
      res = List.filled(n, 0);
    });
  }

  Widget _group(int start, int size, int gi) {
    return Expanded(
      flex: size,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
            color: const Color(0x10FFFFFF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24)),
        child: Row(children: [
          for (var k = 0; k < size; k++) _cell(start + k, k),
        ]),
      ),
    );
  }

  Widget _cell(int i, int posInGroup) {
    final on = cur == i, start = posInGroup == 0;
    final r = (mode == 1 && res.length == n) ? res[i] : 0;
    Color bg = on ? (start ? _gold : const Color(0x66FFBE33)) : (start ? const Color(0x40FFBE33) : const Color(0x14FFFFFF));
    Color border = on ? _gold : Colors.transparent;
    if (r == 1) {
      bg = const Color(0x664CD08A);
      border = _good;
    } else if (r == 2) {
      bg = const Color(0x66FFA24C);
      border = _warn;
    } else if (r == 3) {
      bg = const Color(0x66FF5C6C);
      border = _bad;
    }
    final dark = on && start;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        margin: const EdgeInsets.all(1.5),
        height: start ? 58 : 46,
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(7), border: Border.all(color: border, width: 2)),
        child: Center(
          child: Text('۱۲۳'[posInGroup],
              style: TextStyle(
                  fontSize: start ? 18 : 14,
                  fontWeight: start ? FontWeight.bold : FontWeight.normal,
                  color: dark ? Colors.black87 : (start ? _gold : Colors.white70))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String status;
    Color col;
    if (!running) {
      status = mode == 1
          ? (summary.isEmpty ? 'روی «شروع» بزن و فقط اول هر دسته دکمهٔ بزرگ را لمس کن' : summary)
          : 'یک میزان را انتخاب کن و «بشنو» را بزن';
      col = Colors.white60;
    } else if (msg.isNotEmpty) {
      status = msg;
      col = _bad;
    } else {
      status = _isStart(cur) ? 'ضرب اصلی!' : 'ضعیف';
      col = _isStart(cur) ? _gold : Colors.white70;
    }
    final cells = <Widget>[];
    var p = 0;
    for (var gi = 0; gi < groups.length; gi++) {
      cells.add(_group(p, groups[gi], gi));
      p += groups[gi];
    }
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('آزمایشگاه گروه‌بندی ضرب', style: TextStyle(fontSize: 16, color: _gold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (var i = 0; i < _meters.length; i++)
            ChoiceChip(
                label: Text(_meters[i].name), selected: sel == i, onSelected: (_) => _reset(m: i, v: 0)),
        ]),
        if (_meters[sel].variants.length > 1) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (var v = 0; v < _meters[sel].variants.length; v++)
              ChoiceChip(
                  label: Text(_meters[sel].variants[v].join('+')),
                  selected: variant == v,
                  onSelected: (_) => _reset(v: v)),
          ]),
        ],
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final m in const [(0, 'بشنو'), (1, 'ضرب بگیر')])
            ChoiceChip(label: Text(m.$2), selected: mode == m.$1, onSelected: (_) {
              _reset();
              setState(() => mode = m.$1);
            }),
          const Text('سرعت:', style: TextStyle(color: Colors.white70)),
          for (final s in const [(500, 'آرام'), (400, 'متوسط'), (300, 'تندتر')])
            ChoiceChip(
                label: Text(s.$2),
                selected: ms == s.$1,
                onSelected: (_) {
                  setState(() => ms = s.$1);
                  if (running) _start();
                }),
        ]),
        const SizedBox(height: 12),
        Directionality(textDirection: TextDirection.ltr, child: Row(children: cells)),
        const SizedBox(height: 8),
        Center(child: Text('بگو:  $_desc', style: const TextStyle(fontSize: 14, color: Colors.white70))),
        const SizedBox(height: 8),
        Center(
            child: Text(status,
                textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: col))),
        const SizedBox(height: 10),
        Row(children: [
          if (mode == 1)
            Expanded(
              flex: 3,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _tap(),
                child: SizedBox(
                  height: 72,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: Colors.black87),
                    onPressed: () {},
                    child: const Text('بزن!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ),
          if (mode == 1) const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: mode == 1 ? 72 : 48,
              child: OutlinedButton(
                  onPressed: running ? _stop : _start, child: Text(running ? 'توقف' : (mode == 1 ? 'شروع' : 'بشنو'))),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        const Text('خانهٔ بزرگ و طلایی اول هر دسته ضرب اصلی است؛ بقیه فقط شمرده می‌شوند.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.white54)),
      ]),
    );
  }
}
