import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// آزمایشگاه سکوت، سه حالت:
// ۰ ببین و بشنو: کارت هر سکوت + مترونوم تصویری
// ۱ مقایسه: اول فقط نت‌ها، بعد همان ریتم با سکوت
// ۲ خودت بزن: روی خانهٔ سکوت ضربه بزنی، همان لحظه هشدار می‌گیری

const _gold = Color(0xFFFFBE33);
const _panel = Color(0xFF1D1823);
const _good = Color(0xFF4CD08A);
const _warn = Color(0xFFFFA24C);
const _bad = Color(0xFFFF5C6C);
const _melody = [0, 2, 4, 5, 4, 2, 0, 2];

class _RestCard {
  const _RestCard(this.name, this.dur, this.unit, this.hits);
  final String name, dur;

  /// طول هر خانه بر حسب ضرب
  final double unit;

  /// true = بزن، false = سکوت
  final List<bool> hits;
}

const _cards = [
  _RestCard('سکوت سیاه', '۱ ضرب', 1, [true, true, false, true]),
  _RestCard('سکوت سفید', '۲ ضرب', 1, [true, true, false, false]),
  _RestCard('سکوت گرد', '۴ ضرب', 1, [true, true, true, true, false, false, false, false]),
  _RestCard('سکوت چنگ', 'نیم ضرب', .5, [true, false, true, false, true, false, true, true]),
];

class RestLab extends StatefulWidget {
  const RestLab({super.key, this.onPluck});

  /// row: ۰ زرد، ۱ سفید، ۲ پشت خرک — note: ۰ تا ۶ — volume: ۰ تا ۱
  final void Function(int row, int note, [double volume])? onPluck;

  @override
  State<RestLab> createState() => _RestLabState();
}

class _RestLabState extends State<RestLab> {
  int mode = 0, sel = 0, bpm = 60, cur = -1, step = 0;
  bool running = false;
  Timer? _timer;
  DateTime _cellStart = DateTime.now();
  final taps = <int, int>{};
  List<int> res = [];
  int ok = 0, bad = 0;
  String msg = '', summary = '';

  _RestCard get card => _cards[sel];
  int get n => card.hits.length;
  int get total => n * 2;
  int get cellMs => (card.unit * 60000 / bpm).round();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool _hitAt(int s) => mode == 1 ? (s < n ? true : card.hits[s - n]) : card.hits[s % n];

  void _play(int idx) {
    HapticFeedback.selectionClick();
    widget.onPluck?.call(1, _melody[idx % _melody.length], .8);
  }

  void _eval(int s) {
    final idx = s % n, t = taps[s] ?? 0;
    final expected = card.hits[idx];
    final r = expected ? (t > 0 ? 1 : 2) : (t > 0 ? 3 : 1);
    res[idx] = r;
    if (r == 1) {
      ok++;
    } else {
      bad++;
    }
  }

  void _advance() {
    if (!mounted) return;
    if (mode == 2 && step > 0) _eval(step - 1);
    if (step >= total) {
      _timer?.cancel();
      setState(() {
        running = false;
        cur = -1;
        msg = '';
        if (mode == 2) {
          summary = bad == 0
              ? 'عالی! همه درست بود ($ok از ${ok + bad}) 🎉'
              : 'درست: $ok از ${ok + bad}. خانه‌های قرمز جای ضربهٔ اشتباه و نارنجی ضربهٔ جاافتاده است؛ دوباره امتحان کن.';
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
    if (mode != 2 && _hitAt(s)) _play(s % n);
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
    _timer = Timer.periodic(Duration(milliseconds: cellMs), (_) => _advance());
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
    if (mode != 2 || !running || cur == -1) return;
    final s = step - 1;
    final f = DateTime.now().difference(_cellStart).inMilliseconds / cellMs;
    final target = f > .5 ? s + 1 : s;
    if (target >= total) return;
    taps[target] = (taps[target] ?? 0) + 1;
    widget.onPluck?.call(1, _melody[(target % n) % _melody.length], .8);
    if (!card.hits[target % n]) {
      HapticFeedback.heavyImpact();
      setState(() => msg = 'اینجا سکوت است؛ فقط بشمار!');
    }
  }

  String _label(int i) {
    final pos = i * card.unit;
    if (pos == pos.floorToDouble()) return '۱۲۳۴'[pos.toInt() % 4];
    return 'و';
  }

  Widget _row(List<bool> h, int active, {List<int>? result}) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(children: [
        for (var i = 0; i < h.length; i++) _cell(h, i, active == i, result != null ? result[i] : 0),
      ]),
    );
  }

  Widget _cell(List<bool> h, int i, bool on, int r) {
    Color bg = on
        ? (h[i] ? _gold : const Color(0x44FFFFFF))
        : (h[i] ? const Color(0x40FFBE33) : const Color(0x14FFFFFF));
    Color border = on ? _gold : Colors.white24;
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
    final dark = on && h[i];
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        margin: const EdgeInsets.all(2),
        height: 64,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border, width: on || r != 0 ? 2.5 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(h[i] ? Icons.circle : Icons.remove, size: 16, color: dark ? Colors.black87 : Colors.white70),
          const SizedBox(height: 4),
          Text(_label(i),
              style: TextStyle(
                  fontSize: on ? 22 : 16, fontWeight: FontWeight.bold, color: dark ? Colors.black87 : Colors.white)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hits = card.hits;
    final phase = mode == 1 && running ? (step <= n ? 0 : 1) : -1;
    String status;
    Color statusCol;
    if (!running) {
      status = mode == 2
          ? (summary.isEmpty ? 'روی «شروع» بزن، بعد روی خانه‌های دایره‌دار دکمهٔ بزرگ را لمس کن' : summary)
          : 'یکی از سکوت‌ها را بزن تا اجرا شود';
      statusCol = Colors.white60;
    } else if (mode == 1) {
      status = phase == 0 ? '۱) فقط نت‌ها، بدون سکوت' : '۲) همان ریتم، این بار با سکوت';
      statusCol = phase == 0 ? _gold : Colors.lightBlueAccent;
    } else if (msg.isNotEmpty) {
      status = msg;
      statusCol = _bad;
    } else {
      status = hits[cur] ? 'بزن!' : 'سکوت — فقط بشمار!';
      statusCol = hits[cur] ? _gold : Colors.lightBlueAccent;
    }
    final allHits = List<bool>.filled(n, true);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('آزمایشگاه سکوت', style: TextStyle(fontSize: 16, color: _gold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final m in const [(0, 'ببین و بشنو'), (1, 'مقایسهٔ نت و سکوت'), (2, 'خودت بزن')])
            ChoiceChip(
              label: Text(m.$2),
              selected: mode == m.$1,
              onSelected: (_) {
                _timer?.cancel();
                setState(() {
                  mode = m.$1;
                  running = false;
                  cur = -1;
                  msg = '';
                  summary = '';
                  res = List.filled(n, 0);
                });
              },
            ),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (var i = 0; i < _cards.length; i++)
            ChoiceChip(
              label: Text('${_cards[i].name} · ${_cards[i].dur}'),
              selected: sel == i,
              onSelected: (_) {
                _timer?.cancel();
                setState(() {
                  sel = i;
                  running = false;
                  cur = -1;
                  summary = '';
                  res = List.filled(_cards[i].hits.length, 0);
                });
                if (mode != 2) _start();
              },
            ),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const Text('سرعت:', style: TextStyle(color: Colors.white70)),
          for (final b in const [60, 80, 100])
            ChoiceChip(
              label: Text(b == 60
                  ? 'آرام ۶۰'
                  : b == 80
                      ? 'متوسط ۸۰'
                      : 'تندتر ۱۰۰'),
              selected: bpm == b,
              onSelected: (_) {
                setState(() => bpm = b);
                if (running) _start();
              },
            ),
        ]),
        const SizedBox(height: 12),
        if (mode == 1) ...[
          const Text('فقط نت', style: TextStyle(fontSize: 12, color: Colors.white54)),
          _row(allHits, phase == 0 ? cur : -1),
          const SizedBox(height: 6),
          const Text('با سکوت', style: TextStyle(fontSize: 12, color: Colors.white54)),
          _row(hits, phase == 1 ? cur : -1),
        ] else
          _row(hits, cur, result: mode == 2 && res.length == n ? res : null),
        const SizedBox(height: 10),
        Center(
            child: Text(status,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: statusCol))),
        if (mode == 2) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              flex: 3,
              child: Listener(
                // با لمس‌کردن (نه رها کردن) فوری حساب می‌شود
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
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 72,
                child: OutlinedButton(
                    onPressed: running ? _stop : _start, child: Text(running ? 'توقف' : 'شروع')),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 6),
        const Text('دایره = ضربه، خط تیره = سکوت. عدد همیشه ادامه دارد؛ حتی وقتی نمی‌زنی!',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.white54)),
      ]),
    );
  }
}
