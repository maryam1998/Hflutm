import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'main.dart';

class _Song {
  const _Song(this.meter, this.title, this.hint, this.len, this.accents, this.counts, this.bars);
  final String meter, title, hint, bars;
  final int len; // تعداد چنگ در هر میزان
  final Set<int> accents; // جای تأکیدها
  final List<String> counts; // شمارش هر چنگ
}

// هر نت «درجه:طول»؛ درجه ۰ = دو، ۷ = دوی بالا؛ طول به چنگ. میزان‌ها با | جدا می‌شوند.
const _simple = [
  _Song('۲/۴', 'برادر ژاک (ترانهٔ کودکانهٔ فرانسوی)', 'مثل قدم‌زدن: یک، دو. ضرب اول محکم‌تر است.', 4, {0},
      ['۱', 'و', '۲', 'و'], '0:1 1:1 2:1 0:1|0:1 1:1 2:1 0:1|2:1 3:1 4:2|2:1 3:1 4:2'),
  _Song('۳/۴', 'مینوئه (پتزولد)', 'مثل تاب خوردن: «یک» محکم، «دو، سه» سبک.', 6, {0},
      ['۱', 'و', '۲', 'و', '۳', 'و'], '4:2 0:1 1:1 2:1 3:1|4:2 0:2 0:2|5:2 3:1 4:1 5:1 6:1|7:2 0:2 0:2'),
  _Song('۴/۴', 'سرود شادی (بتهوون)', 'چهار ضرب: اول محکم، سوم نیمه‌محکم.', 8, {0, 4},
      ['۱', 'و', '۲', 'و', '۳', 'و', '۴', 'و'],
      '2:2 2:2 3:2 4:2|4:2 3:2 2:2 1:2|0:2 0:2 1:2 2:2|2:3 1:1 1:4'),
];
const _compound = [
  _Song('۶/۸', 'قایقت را پارو بزن (ترانهٔ کهن انگلیسی)', 'دو موج سه‌تایی: «یک»۲۳ «چهار»۵۶.', 6, {0, 3},
      ['۱', '۲', '۳', '۴', '۵', '۶'],
      '0:3 0:3|0:2 1:1 2:3|2:2 1:1 2:2 3:1|4:6|7:1 7:1 7:1 4:1 4:1 4:1|2:1 2:1 2:1 0:1 0:1 0:1|4:2 3:1 2:2 1:1|0:6'),
  _Song('۱۲/۸', 'لالایی تمرینی', 'چهار موج سه‌تایی؛ روی ۱، ۴، ۷ و ۱۰ تأکید کن.', 12, {0, 3, 6, 9},
      ['۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹', '۱۰', '۱۱', '۱۲'],
      '2:1 4:1 7:1 6:1 5:1 4:1 5:1 4:1 3:1 2:3|1:1 3:1 5:1 4:1 3:1 2:1 1:1 2:1 1:1 0:3'),
  _Song('۵/۸', 'رقص لنگ (ملودی تمرینی)', 'دو تا و سه تا: «یک دو» سپس «یک دو سه».', 5, {0, 2},
      ['۱', '۲', '۱', '۲', '۳'], '0:1 1:1 2:1 3:1 4:1|5:1 4:1 3:1 2:1 1:1|2:1 3:1 4:1 5:1 4:1|1:1 1:1 0:3'),
];

const _names = ['دو', 'ر', 'می', 'فا', 'سل', 'لا', 'سی'];

class _N {
  _N(this.at, this.len, this.d);
  final int at, len, d;
}

List<_N> _parse(_Song s) {
  var at = 0;
  return [
    for (final w in s.bars.split(RegExp(r'[ |]+')))
      () {
        final p = w.split(':');
        final n = _N(at, int.parse(p[1]), int.parse(p[0]));
        at += n.len;
        return n;
      }()
  ];
}

class MeterSongs extends StatefulWidget {
  const MeterSongs({super.key, required this.compound, required this.onPluck});
  final bool compound;
  final void Function(int row, int note, [double volume]) onPluck;
  @override
  State<MeterSongs> createState() => _MeterSongsState();
}

class _MeterSongsState extends State<MeterSongs> {
  late final songs = widget.compound ? _compound : _simple;
  int pick = 0, slot = -1;
  double bpm = 130; // چنگ در دقیقه
  bool click = true, melody = true;
  Timer? timer;
  AudioSource? tick;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void stop() {
    timer?.cancel();
    timer = null;
    if (mounted) setState(() => slot = -1);
  }

  Future<void> start() async {
    stop();
    final s = songs[pick];
    final notes = _parse(s);
    final total = notes.last.at + notes.last.len;
    tick ??= await SoLoud.instance.loadMem('meter_tick.wav', wav(1760, 2));
    if (!mounted) return;
    timer?.cancel();
    var i = -s.len; // یک میزان شمارش پیش از شروع
    Future<void> step() async {
      if (i >= total) return stop();
      final beat = i % s.len;
      final now = i++;
      setState(() => slot = now < 0 ? -2 - beat : now);
      if (click || now < 0) {
        final h = await SoLoud.instance.play(tick!,
            volume: beat == 0 ? .7 : s.accents.contains(beat) ? .4 : .12);
        SoLoud.instance.scheduleStop(h, const Duration(milliseconds: 50));
      }
      if (melody && now >= 0) {
        for (final n in notes) {
          if (n.at == now) {
            widget.onPluck(n.d < 2 ? 0 : 1, n.d % 7, s.accents.contains(beat) ? 1 : .65);
          }
        }
      }
    }

    step();
    timer = Timer.periodic(Duration(milliseconds: (60000 / bpm).round()), (_) => step());
  }

  @override
  Widget build(BuildContext context) {
    final s = songs[pick];
    final notes = _parse(s);
    final total = notes.last.at + notes.last.len;
    final perRow = s.len > 8 ? 1 : 2;
    final rows = (total / s.len / perRow).ceil();
    // هنگام شمارش آماده‌باش، slot برابر ‎-2-beat است
    final beat = slot == -1 ? -1 : slot < -1 ? -2 - slot : slot % s.len;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (var i = 0; i < songs.length; i++)
          ChoiceChip(
              label: Text('میزان ${songs[i].meter}'),
              selected: i == pick,
              onSelected: (_) {
                stop();
                setState(() => pick = i);
              }),
      ]),
      Text(s.title, style: const TextStyle(fontSize: 19, color: Color(0xFFFFBE33))),
      Text(s.hint, style: const TextStyle(fontSize: 15)),
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        FilledButton.icon(
            onPressed: timer == null ? start : stop,
            icon: Icon(timer == null ? Icons.play_arrow : Icons.stop),
            label: Text(timer == null ? 'بشنو و بشمار' : 'توقف')),
        FilterChip(label: const Text('ملودی'), selected: melody, onSelected: (v) => setState(() => melody = v)),
        FilterChip(label: const Text('ضربِ شمارش'), selected: click, onSelected: (v) => setState(() => click = v)),
        SizedBox(
            width: 160,
            child: Slider(
                value: bpm,
                min: 70,
                max: 240,
                onChanged: (v) => setState(() => bpm = v),
                onChangeEnd: (_) {
                  if (timer != null) start();
                })),
        const Text('سرعت'),
      ]),
      // شمارندهٔ بزرگ
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [
          for (var k = 0; k < s.len; k++)
            Expanded(
                child: Container(
                    height: 56,
                    margin: const EdgeInsets.all(2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: k == beat ? const Color(0xFFFFBE33) : const Color(0xFF26222E),
                        border: s.accents.contains(k) ? Border.all(color: const Color(0xFFFFBE33), width: 2) : null,
                        borderRadius: BorderRadius.circular(8)),
                    child: Text(s.counts[k],
                        style: TextStyle(
                            fontSize: s.accents.contains(k) ? 28 : 19,
                            color: k == beat ? Colors.black : Colors.white)))),
        ]),
      ),
      if (slot < -1) const Text('آماده… یک میزان بشمار', style: TextStyle(fontSize: 16)),
      LayoutBuilder(
          builder: (c, box) => CustomPaint(
              size: Size(box.maxWidth, rows * 170),
              painter: _Score(s, notes, perRow, slot))),
    ]);
  }
}

/// حامل با نت، نام نت و شمارش زیر هر چنگ (از چپ به راست)
class _Score extends CustomPainter {
  _Score(this.s, this.notes, this.perRow, this.slot);
  final _Song s;
  final List<_N> notes;
  final int perRow, slot;

  @override
  void paint(Canvas c, Size size) {
    void text(String t, Offset at, double fs, Color color) {
      final p = TextPainter(
          text: TextSpan(text: t, style: TextStyle(fontSize: fs, color: color)),
          textDirection: TextDirection.rtl)
        ..layout();
      p.paint(c, at - Offset(p.width / 2, p.height / 2));
    }

    const gold = Color(0xFFFFBE33);
    final line = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    final total = notes.last.at + notes.last.len;
    final perLine = s.len * perRow;
    final w = (size.width - 48) / perLine;
    double xOf(int at) => 44 + (at % perLine) * w + w / 2;
    for (var row = 0; row * perLine < total; row++) {
      final top = row * 170.0 + 30;
      for (var k = 0; k < 5; k++) {
        c.drawLine(Offset(4, top + k * 12), Offset(size.width - 4, top + k * 12), line);
      }
      text(s.meter.split('/').join('\n'), Offset(22, top + 24), 19, Colors.white);
      for (var b = 1; b <= perRow; b++) {
        final x = 44 + b * s.len * w;
        c.drawLine(Offset(x, top), Offset(x, top + 48), line);
      }
      for (var k = 0; k < perLine && row * perLine + k < total; k++) {
        final beat = k % s.len;
        final on = slot == row * perLine + k;
        if (on) {
          c.drawRect(Rect.fromLTWH(44 + k * w, top - 26, w, 160), Paint()..color = const Color(0x44FFBE33));
        }
        text(s.counts[beat], Offset(xOf(k), top + 122), s.accents.contains(beat) ? 20 : 14,
            s.accents.contains(beat) ? gold : Colors.white70);
      }
    }
    for (final n in notes) {
      final top = (n.at ~/ perLine) * 170.0 + 30;
      final x = xOf(n.at);
      // خط پایین حامل = می
      final y = top + 48 - (n.d - 2) * 6.0;
      final on = slot >= n.at && slot < n.at + n.len;
      final p = Paint()
        ..color = on ? gold : Colors.white
        ..strokeWidth = 1.8;
      if (n.d == 0) c.drawLine(Offset(x - 11, y), Offset(x + 11, y), line);
      p.style = n.len >= 4 ? PaintingStyle.stroke : PaintingStyle.fill;
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 14, height: 10), p);
      p.style = PaintingStyle.stroke;
      final stem = Offset(x + 7, y - 34);
      if (!(n.len == 6 && s.len == 6 && s.accents.length == 1) && n.len < 8) {
        c.drawLine(Offset(x + 7, y), stem, p);
      }
      if (n.len == 1) c.drawLine(stem, stem + Offset(min(8, w / 3), 12), p..strokeWidth = 3);
      if (n.len == 3 || n.len == 6) {
        c.drawCircle(Offset(x + 13, y - 3), 2.5, Paint()..color = p.color);
      }
      text(_names[n.d % 7], Offset(x, top + 94), 14, on ? gold : Colors.white);
    }
  }

  @override
  bool shouldRepaint(_Score old) => true;
}
