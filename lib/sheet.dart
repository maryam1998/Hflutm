import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

// «نت به آهنگ»: خواندن نت چاپی (کلید سل) از عکس یا PDF و نواختن آن

// رنگ پیش‌فرض هر نت: دو ر می فا سل لا سی
const noteColors = [
  Color(0xFFD32F2F), Color(0xFFEF6C00), Color(0xFFF9A825), Color(0xFF2E7D32),
  Color(0xFF00838F), Color(0xFF1565C0), Color(0xFF7B1FA2),
];

class SheetNote {
  SheetNote(this.x, this.y, this.s, this.staff, this.d, this.beats);
  final double x, y, s; // position in image, staff spacing
  final int staff;
  int d; // diatonic index: octave * 7 + note (0 = دو)
  double beats;
  Color? custom; // chosen by the user
  Color get color => custom ?? noteColors[n];
  int get n => d % 7;
  int get r => (d ~/ 7 - (n < 2 ? 4 : 3)).clamp(0, 2);
}

class SheetPageData {
  SheetPageData(this.rgba, this.w, this.h, this.notes);
  final Uint8List rgba;
  final int w, h;
  final List<SheetNote> notes;
  ui.Image? image;
}

class _Blob {
  int x0 = 1 << 30, y0 = 1 << 30, x1 = 0, y1 = 0, area = 0;
  bool border = false;
  int get w => x1 - x0 + 1;
  int get h => y1 - y0 + 1;
  double get cx => (x0 + x1) / 2;
  double get cy => (y0 + y1) / 2;
}

List<_Blob> _blobs(Uint8List m, int w, int h) {
  final seen = Uint8List(w * h);
  final out = <_Blob>[];
  final stack = <int>[];
  for (var i = 0; i < w * h; i++) {
    if (m[i] == 0 || seen[i] == 1) continue;
    final b = _Blob();
    seen[i] = 1;
    stack.add(i);
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      final x = p % w, y = p ~/ w;
      b.area++;
      b.x0 = min(b.x0, x);
      b.x1 = max(b.x1, x);
      b.y0 = min(b.y0, y);
      b.y1 = max(b.y1, y);
      if (x == 0 || y == 0 || x == w - 1 || y == h - 1) b.border = true;
      for (final q in [if (x > 0) p - 1, if (x < w - 1) p + 1, if (y > 0) p - w, if (y < h - 1) p + w]) {
        if (m[q] == 1 && seen[q] == 0) {
          seen[q] = 1;
          stack.add(q);
        }
      }
    }
    out.add(b);
  }
  return out;
}

/// Black = 1. Local-mean threshold so that uneven light in photos is fine.
Uint8List _binarize(Uint8List c, int w, int h) {
  final g = Uint8List(w * h);
  for (var i = 0; i < w * h; i++) {
    final a = c[i * 4 + 3];
    final v = (c[i * 4] * 3 + c[i * 4 + 1] * 6 + c[i * 4 + 2]) ~/ 10;
    g[i] = (v * a + 255 * (255 - a)) ~/ 255;
  }
  final sum = Int32List((w + 1) * (h + 1));
  for (var y = 0; y < h; y++) {
    var row = 0;
    for (var x = 0; x < w; x++) {
      row += g[y * w + x];
      sum[(y + 1) * (w + 1) + x + 1] = sum[y * (w + 1) + x + 1] + row;
    }
  }
  final k = max(15, w ~/ 60);
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final a = max(0, y - k), b = min(h, y + k);
    for (var x = 0; x < w; x++) {
      final l = max(0, x - k), r = min(w, x + k);
      final s = sum[b * (w + 1) + r] - sum[a * (w + 1) + r] - sum[b * (w + 1) + l] + sum[a * (w + 1) + l];
      final v = g[y * w + x];
      if (v < 200 && v * (r - l) * (b - a) < s * .85) out[y * w + x] = 1;
    }
  }
  return out;
}

/// Straightens a slightly rotated photo by shifting columns.
Uint8List _deskew(Uint8List rgba, Uint8List bin, int w, int h) {
  var best = 0.0, bestScore = -1.0;
  for (var k = -20; k <= 20; k++) {
    final t = k * .004;
    final rows = Float64List(h);
    for (var y = 0; y < h; y += 1) {
      for (var x = 0; x < w; x += 4) {
        if (bin[y * w + x] == 1) {
          final yy = (y + (x - w / 2) * t).round();
          if (yy >= 0 && yy < h) rows[yy]++;
        }
      }
    }
    final score = rows.fold(0.0, (a, v) => a + v * v);
    if (score > bestScore) {
      bestScore = score;
      best = t;
    }
  }
  if (best == 0) return rgba;
  final out = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255);
  for (var x = 0; x < w; x++) {
    final shift = ((x - w / 2) * best).round();
    for (var y = 0; y < h; y++) {
      final from = y - shift;
      if (from >= 0 && from < h) {
        out.setRange((y * w + x) * 4, (y * w + x) * 4 + 4, rgba, (from * w + x) * 4);
      }
    }
  }
  return out;
}

SheetPageData readSheet((Uint8List, int, int) args) {
  var (rgba, w, h) = args;
  rgba = _deskew(rgba, _binarize(rgba, w, h), w, h);
  final bin = _binarize(rgba, w, h);
  // staff lines: rows that are mostly black
  final lines = <(double, int)>[]; // (center, thickness)
  var start = -1;
  for (var y = 0; y <= h; y++) {
    var count = 0;
    if (y < h) {
      for (var x = 0; x < w; x++) {
        count += bin[y * w + x];
      }
    }
    if (count > w * .4) {
      if (start < 0) start = y;
    } else if (start >= 0) {
      lines.add(((start + y - 1) / 2, y - start));
      start = -1;
    }
  }
  final staves = <List<(double, int)>>[];
  for (var i = 0; i + 4 < lines.length;) {
    final g = lines.sublist(i, i + 5);
    final s = (g[4].$1 - g[0].$1) / 4;
    if (s >= 6 && [for (var k = 0; k < 4; k++) g[k + 1].$1 - g[k].$1].every((v) => (v - s).abs() < s * .25)) {
      staves.add(g);
      i += 5;
    } else {
      i++;
    }
  }
  final notes = <SheetNote>[];
  for (var si = 0; si < staves.length; si++) {
    final st = staves[si];
    final s = (st[4].$1 - st[0].$1) / 4;
    final thick = st.map((l) => l.$2).reduce(max);
    var top = max(0, (st[0].$1 - 5 * s).round()), bottom = min(h, (st[4].$1 + 5 * s).round());
    if (si > 0) top = max(top, ((staves[si - 1][4].$1 + st[0].$1) / 2).round());
    if (si + 1 < staves.length) bottom = min(bottom, ((st[4].$1 + staves[si + 1][0].$1) / 2).round());
    final rh = bottom - top;
    final img = Uint8List.fromList(Uint8List.sublistView(bin, top * w, bottom * w));
    var left = 0;
    final mid = st[2].$1.round();
    while (left < w - 1 && bin[mid * w + left] == 0) {
      left++;
    }
    // remove staff lines, keeping symbols that cross them
    for (final l in st) {
      final c = l.$1.round() - top;
      for (var x = 0; x < w; x++) {
        int? at;
        for (final o in [0, -1, 1]) {
          if (c + o >= 0 && c + o < rh && img[(c + o) * w + x] == 1) {
            at = c + o;
            break;
          }
        }
        if (at == null) continue;
        var a = at, b = at;
        while (a > 0 && img[(a - 1) * w + x] == 1) {
          a--;
        }
        while (b < rh - 1 && img[(b + 1) * w + x] == 1) {
          b++;
        }
        if (b - a + 1 <= thick + 1) {
          for (var y = a; y <= b; y++) {
            img[y * w + x] = 0;
          }
        }
      }
    }
    bool black(int x, int y) => x >= 0 && x < w && y >= 0 && y < rh && img[y * w + x] == 1;

    // longest stem touching a head: (x, tip y, length)
    (int, int, int) stem(_Blob b) {
      var res = (0, 0, 0);
      for (var x = (b.cx - s * .85).round(); x <= (b.cx + s * .85).round(); x++) {
        var y = b.cy.round();
        final from = [0, -1, 1, -2, 2, -3, 3].map((o) => y + (o * s * .15).round()).where((v) => black(x, v));
        if (from.isEmpty) continue;
        y = from.first;
        var a = y, z = y;
        while (black(x, a - 1)) {
          a--;
        }
        while (black(x, z + 1)) {
          z++;
        }
        if (z - a > res.$3) res = (x, b.cy - a > z - b.cy ? a : z, z - a);
      }
      return res;
    }

    int flags((int, int, int) t, double headY) {
      final dir = headY > t.$2 ? 1 : -1;
      var level = 0;
      for (final dx in [-s * .4, s * .4]) {
        var run = 0, found = 0;
        for (var k = 0; k <= (s * 2.3).round(); k++) {
          final y = t.$2 + dir * k;
          if ((y - headY).abs() < s * .8) break;
          if (black((t.$1 + dx).round(), y)) {
            run++;
          } else {
            if (run >= s * .25) found++;
            run = 0;
          }
        }
        if (run >= s * .25) found++;
        level = max(level, found);
      }
      return min(level, 3);
    }

    // filled heads: places where a box of about one head is almost all black
    final bw = max(3, (s * .7).round()), bh = max(3, (s * .65).round());
    final core = Uint8List(w * rh);
    final col = Int32List(w);
    for (var y = 0; y < rh; y++) {
      for (var x = 0; x < w; x++) {
        col[x] += img[y * w + x] - (y >= bh ? img[(y - bh) * w + x] : 0);
      }
      if (y < bh - 1) continue;
      var acc = 0;
      for (var x = 0; x < w; x++) {
        acc += col[x] - (x >= bw ? col[x - bw] : 0);
        if (x >= bw - 1 && acc >= bw * bh * .9) core[(y - bh ~/ 2) * w + x - bw ~/ 2] = 1;
      }
    }
    final heads = <(_Blob, double)>[]; // (head, beats)
    final skip = left + s * 3.5; // clef
    for (final c in _blobs(core, w, rh)) {
      if (c.cx < skip || c.w > s * 1.4) continue;
      final t = stem(c);
      if (t.$3 < s * 2.4) continue;
      final k = max(1, ((c.h - s * .35) / s).round() + 1); // stacked chord
      for (var j = 0; j < min(k, 4); j++) {
        final b = _Blob()
          ..x0 = c.x0
          ..x1 = c.x1
          ..y0 = (c.cy + (j - (k - 1) / 2) * s).round()
          ..area = 1;
        b.y1 = b.y0;
        heads.add((b, 1 / (1 << flags(t, b.cy))));
      }
    }
    // hollow heads: closed white holes wider than tall
    final white = Uint8List(w * rh);
    for (var i = 0; i < w * rh; i++) {
      white[i] = 1 - img[i];
    }
    for (final b in _blobs(white, w, rh)) {
      if (b.border || b.cx < skip || b.w < s * .5 || b.w > s * 1.3 || b.h < s * .25 || b.h > s) continue;
      if (b.w < b.h || b.area < b.w * b.h * .45) continue;
      if (heads.any((e) => (e.$1.cx - b.cx).abs() < s && (e.$1.cy - b.cy).abs() < s * .6)) continue;
      // a head has a thin outline: white again just beyond it
      if (black(b.cx.round(), b.y0 - (s * .8).round()) && black(b.cx.round(), b.y1 + (s * .8).round())) continue;
      heads.add((b, stem(b).$3 >= s * 2.4 ? 2 : 4));
    }
    final dots = _blobs(img, w, rh)
        .where((d) => d.w >= s * .2 && d.w <= s * .6 && d.h >= s * .2 && d.h <= s * .6)
        .toList();
    heads.sort((a, b) => a.$1.cx.compareTo(b.$1.cx));
    for (final (b, beats) in heads) {
      final y = b.cy + top;
      // bottom line of the treble staff = می (octave 4)
      final d = 30 + ((st[4].$1 - y) / (s / 2)).round();
      final dotted = dots.any((o) => o.cx - b.cx > s * .85 && o.cx - b.cx < s * 1.8 && (o.cy - b.cy).abs() < s * .7);
      notes.add(SheetNote(b.cx, y, s, si, d, dotted ? beats * 1.5 : beats));
    }
  }
  return SheetPageData(rgba, w, h, notes);
}

Future<(Uint8List, int, int)> _decode(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final desc = await ui.ImageDescriptor.encoded(buffer);
  final codec = await desc.instantiateCodec(targetWidth: desc.width > 2000 ? 2000 : null);
  final img = (await codec.getNextFrame()).image;
  final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  return (data!.buffer.asUint8List(), img.width, img.height);
}

class SheetPlayerPage extends StatefulWidget {
  const SheetPlayerPage({super.key, required this.onPluck, required this.label, required this.bpm});
  final void Function(int r, int n) onPluck;
  final String Function(int r, int n) label;
  final double bpm;
  @override
  State<SheetPlayerPage> createState() => _SheetPlayerPageState();
}

class _SheetPlayerPageState extends State<SheetPlayerPage> {
  final pages = <SheetPageData>[];
  final keys = <SheetNote, GlobalKey>{};
  SheetNote? current;
  late double bpm = widget.bpm;
  String info = 'عکس یا PDF نت (کلید سل) را انتخاب کن';
  bool busy = false;
  int run = 0;

  List<SheetNote> get all => [for (final p in pages) ...p.notes];

  /// Notes that sound together form one group.
  List<List<SheetNote>> get groups {
    final out = <List<SheetNote>>[];
    for (final n in all) {
      final g = out.isEmpty ? null : out.last.first;
      if (g != null && g.staff == n.staff && (n.x - g.x).abs() < n.s * .6) {
        out.last.add(n);
      } else {
        out.add([n]);
      }
    }
    return out;
  }

  Future<void> load() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'image or pdf', mimeTypes: ['image/*', 'application/pdf'])
    ]);
    if (file == null || !mounted) return;
    run++;
    setState(() {
      busy = true;
      info = 'در حال خواندن نت…';
      pages.clear();
      keys.clear();
      current = null;
    });
    try {
      final bytes = await file.readAsBytes();
      Future<void> add((Uint8List, int, int) raw) async {
        final p = await compute(readSheet, raw);
        final done = Completer<ui.Image>();
        ui.decodeImageFromPixels(p.rgba, p.w, p.h, ui.PixelFormat.rgba8888, done.complete);
        p.image = await done.future;
        if (mounted) setState(() => pages.add(p));
      }

      if (bytes.length > 4 && String.fromCharCodes(bytes.sublist(0, 4)) == '%PDF') {
        await for (final r in Printing.raster(bytes, dpi: 180)) {
          // transparent PDF background is treated as white
          final c = Uint8List.fromList(r.pixels);
          for (var i = 0; i < c.length; i += 4) {
            final a = c[i + 3];
            if (a == 255) continue;
            for (var k = 0; k < 3; k++) {
              c[i + k] = (c[i + k] * a + 255 * (255 - a)) ~/ 255;
            }
            c[i + 3] = 255;
          }
          await add((c, r.width, r.height));
          if (!mounted || pages.length >= 8) break;
        }
      } else {
        await add(await _decode(bytes));
      }
      info = all.isEmpty ? 'نتی پیدا نشد؛ تصویر واضح و صاف‌تری بده' : '${all.length} نت پیدا شد. برای اصلاح روی هر نت بزن';
    } catch (e) {
      info = 'خطا در خواندن فایل: $e';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> play() async {
    final id = ++run;
    final list = groups;
    var from = list.indexWhere((g) => g.contains(current));
    if (from < 0 || from == list.length - 1) from = 0;
    for (final g in list.skip(from)) {
      if (!mounted || id != run) return;
      setState(() => current = g.first);
      final c = keys[g.first]?.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: .4, duration: const Duration(milliseconds: 200));
      for (final n in g) {
        widget.onPluck(n.r, n.n);
      }
      await Future.delayed(Duration(milliseconds: (60000 / bpm * g.first.beats).round()));
    }
  }

  void edit(void Function(SheetNote) f) {
    final n = current;
    if (n == null) return;
    setState(() => f(n));
    if (all.contains(n)) widget.onPluck(n.r, n.n);
  }

  /// Same text format as the home page (top note of each chord).
  String get text => [
        '=${bpm.round()}',
        for (final g in groups)
          () {
            final n = g.reduce((a, b) => a.d > b.d ? a : b);
            final name = widget.label(n.r, n.n).split(' ').first;
            final suffix = n.r == 0 ? '_' : n.r == 2 ? '+' : '';
            return '$name$suffix${n.beats == 1 ? '' : ':${n.beats}'}';
          }()
      ].join(' ');

  @override
  void dispose() {
    run++;
    super.dispose();
  }

  Widget page(SheetPageData p) => LayoutBuilder(builder: (context, box) {
        final k = box.maxWidth / p.w;
        return SizedBox(
          height: p.h * k,
          child: Stack(children: [
            Positioned.fill(child: RawImage(image: p.image, fit: BoxFit.fill)),
            // colored note heads
            for (final n in p.notes)
              Positioned(
                left: (n.x - n.s * .65) * k,
                top: (n.y - n.s * .5) * k,
                width: n.s * 1.3 * k,
                height: n.s * k,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: n.color.withAlpha(190),
                      borderRadius: BorderRadius.all(Radius.elliptical(n.s * .65 * k, n.s * .5 * k)),
                      border: n == current ? Border.all(color: Colors.black, width: 2) : null,
                    ),
                  ),
                ),
              ),
            for (final n in p.notes)
              Positioned(
                key: keys[n] ??= GlobalKey(),
                left: n.x * k - 14,
                top: (n.y + n.s * .7) * k,
                width: 28,
                child: GestureDetector(
                  onTap: () {
                    run++;
                    setState(() => current = n);
                    widget.onPluck(n.r, n.n);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: n.color,
                      border: n == current ? Border.all(color: Colors.black, width: 2) : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(widget.label(n.r, n.n).split(' ').first,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
          ]),
        );
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('نت به آهنگ'), toolbarHeight: 40),
        body: SafeArea(
          child: Column(children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                TextButton(onPressed: busy ? null : load, child: const Text('انتخاب عکس / PDF')),
                IconButton(tooltip: 'پخش', onPressed: busy ? null : play, icon: const Icon(Icons.play_arrow)),
                IconButton(tooltip: 'توقف', onPressed: () => run++, icon: const Icon(Icons.stop)),
                Text('تمپو ${bpm.round()}'),
                SizedBox(width: 130, child: Slider(value: bpm, min: 40, max: 160, onChanged: (v) => setState(() => bpm = v))),
                TextButton(onPressed: () => edit((n) => n.d++), child: const Text('نت بالاتر')),
                TextButton(onPressed: () => edit((n) => n.d--), child: const Text('نت پایین‌تر')),
                TextButton(
                    onPressed: () => edit((n) => n.beats = n.beats >= 4 ? .25 : n.beats * 2),
                    child: const Text('کشش')),
                TextButton(
                    onPressed: () => edit((n) {
                          for (final p in pages) {
                            p.notes.remove(n);
                          }
                          current = null;
                        }),
                    child: const Text('حذف')),
                TextButton(
                    onPressed: busy || all.isEmpty ? null : () => Navigator.pop(context, text),
                    child: const Text('ارسال به سنتور')),
              ]),
            ),
            Text(current == null ? info : '${widget.label(current!.r, current!.n)} | کشش ${current!.beats}'),
            if (current != null)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('رنگ نت: '),
                for (final c in [...noteColors, Colors.black])
                  GestureDetector(
                    onTap: () => setState(() => current!.custom = c),
                    child: Container(width: 24, height: 24, margin: const EdgeInsets.all(3), color: c),
                  ),
              ]),
            if (busy) const LinearProgressIndicator(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(children: [for (final p in pages) page(p)]),
              ),
            ),
          ]),
        ),
      );
}
