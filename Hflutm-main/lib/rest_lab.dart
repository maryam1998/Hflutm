import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// آزمایشگاه سکوت: کارت هر سکوت + مترونوم تصویری + نوار «بزن و سکوت کن».
// فقط تصویری و لمسی است (لرزش سبک روی ضربه‌ها)؛ به بخش صدا دست نمی‌زند.

const _gold = Color(0xFFFFBE33);
const _panel = Color(0xFF1D1823);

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
  const RestLab({super.key});

  @override
  State<RestLab> createState() => _RestLabState();
}

class _RestLabState extends State<RestLab> {
  int sel = 0, bpm = 60, cur = -1, _step = 0;
  Timer? _timer;

  _RestCard get card => _cards[sel];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _advance() {
    final n = card.hits.length;
    if (!mounted) return;
    if (_step >= n * 2) {
      _timer?.cancel();
      setState(() => cur = -1);
      return;
    }
    setState(() => cur = _step % n);
    if (card.hits[cur]) HapticFeedback.selectionClick();
    _step++;
  }

  void _start() {
    _timer?.cancel();
    _step = 0;
    _timer = Timer.periodic(Duration(milliseconds: (card.unit * 60000 / bpm).round()), (_) => _advance());
    _advance();
  }

  String _label(int i) {
    final pos = i * card.unit;
    if (pos == pos.floorToDouble()) return '۱۲۳۴'[pos.toInt() % 4];
    return 'و';
  }

  @override
  Widget build(BuildContext context) {
    final hits = card.hits;
    final status = cur == -1
        ? 'یکی از سکوت‌ها را بزن تا اجرا شود'
        : hits[cur]
            ? 'بزن!'
            : 'سکوت — فقط بشمار!';
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('بزن و سکوت کن', style: TextStyle(fontSize: 16, color: _gold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (var i = 0; i < _cards.length; i++)
            ChoiceChip(
              label: Text('${_cards[i].name} · ${_cards[i].dur}'),
              selected: sel == i,
              onSelected: (_) {
                setState(() {
                  sel = i;
                  cur = -1;
                });
                _start();
              },
            ),
        ]),
        const SizedBox(height: 8),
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
                if (cur != -1) _start();
              },
            ),
        ]),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(children: [
            for (var i = 0; i < hits.length; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 80),
                  margin: const EdgeInsets.all(2),
                  height: 64,
                  decoration: BoxDecoration(
                    color: cur == i
                        ? (hits[i] ? _gold : const Color(0x44FFFFFF))
                        : (hits[i] ? const Color(0x40FFBE33) : const Color(0x14FFFFFF)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: cur == i ? _gold : Colors.white24, width: cur == i ? 2.5 : 1),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(hits[i] ? Icons.circle : Icons.remove,
                        size: 16, color: cur == i && hits[i] ? Colors.black87 : Colors.white70),
                    const SizedBox(height: 4),
                    Text(_label(i),
                        style: TextStyle(
                            fontSize: cur == i ? 22 : 16,
                            fontWeight: FontWeight.bold,
                            color: cur == i && hits[i] ? Colors.black87 : Colors.white)),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Center(
            child: Text(status,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: cur == -1 ? Colors.white60 : (hits[cur] ? _gold : Colors.lightBlueAccent)))),
        const SizedBox(height: 4),
        const Text('دایره = ضربه، خط تیره = سکوت. عدد همیشه ادامه دارد؛ حتی وقتی نمی‌زنی!',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.white54)),
      ]),
    );
  }
}
