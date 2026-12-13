import 'dart:async';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hand_landmarker/hand_landmarker.dart';

/// Posture of one hand, in units of the preview height.
class Pose {
  Pose(this.wrist, this.tip, this.angle, this.size);
  final Offset wrist, tip;
  final double angle, size;
}

class HandCamPage extends StatefulWidget {
  const HandCamPage({super.key});
  @override
  State<HandCamPage> createState() => _HandCamState();
}

class _HandCamState extends State<HandCamPage> {
  CameraController? cam;
  HandLandmarkerPlugin? plugin;
  StreamSubscription<List<Hand>>? sub;
  double aspect = 16 / 9;
  List<Hand> hands = [];
  List<Pose>? base; // [left, right] as taught by the player or teacher
  final samples = <List<Pose>>[];
  final history = [<Pose>[], <Pose>[]];
  final streak = <String, int>{};
  List<String> warnings = [];
  bool calibrating = false;
  int good = 0, bad = 0, missed = 0;
  String msg = 'گوشی را ثابت بگذار تا هر دو دست از بالا دیده شوند.';

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    try {
      final all = await availableCameras();
      final c = CameraController(
          all.firstWhere((d) => d.lensDirection == CameraLensDirection.back, orElse: () => all.first),
          ResolutionPreset.medium,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.yuv420);
      await c.initialize();
      if (!mounted) return c.dispose();
      final p = HandLandmarkerPlugin.create(numHands: 2, delegate: HandLandmarkerDelegate.gpu);
      plugin = p;
      cam = c;
      sub = p.landmarkStream.listen(onHands);
      await c.startImageStream((img) {
        // the app is landscape, so correct the sensor angle by the device angle
        final turn = c.value.deviceOrientation == DeviceOrientation.landscapeRight ? 270 : 90;
        p.processFrame(img, (c.description.sensorOrientation - turn + 360) % 360);
      });
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => msg = 'دوربین باز نشد: $e');
    }
  }

  @override
  void dispose() {
    sub?.cancel();
    cam?.dispose();
    plugin?.dispose();
    super.dispose();
  }

  Pose pose(Hand h) {
    Offset p(int i) => Offset(h.landmarks[i].x * aspect, h.landmarks[i].y);
    final d = p(9) - p(0);
    return Pose(p(0), p(8), d.direction, max(d.distance, .01));
  }

  double path(Iterable<Offset> v) {
    var sum = 0.0;
    Offset? last;
    for (final o in v) {
      if (last != null) sum += (o - last).distance;
      last = o;
    }
    return sum;
  }

  void onHands(List<Hand> found) {
    if (!mounted) return;
    final s = cam!.value.previewSize!;
    aspect = s.width / s.height;
    hands = [...found]..sort((a, b) => a.landmarks[0].x.compareTo(b.landmarks[0].x));
    final now = <String>{};
    if (hands.length == 2) {
      final poses = hands.map(pose).toList();
      if (calibrating) samples.add(poses);
      for (var i = 0; i < 2; i++) {
        final q = poses[i];
        final h = history[i]..add(q);
        if (h.length > 20) h.removeAt(0);
        final b = base?[i];
        if (b == null || calibrating) continue;
        final name = i == 0 ? 'دست چپ' : 'دست راست';
        final turn = atan2(sin(q.angle - b.angle), cos(q.angle - b.angle)).abs();
        if (turn > .45) now.add('$name: مچ را صاف کن');
        if ((q.wrist - b.wrist).dy < -b.size) now.add('$name: دست را زیاد بالا نبر');
        final wrist = path(h.map((e) => e.wrist)), tip = path(h.map((e) => e.tip));
        if (wrist > b.size * 2 && wrist > tip * .8) now.add('$name: حرکت از مچ باشد، نه از بازو');
      }
      if (base != null && !calibrating) {
        final gap = (poses[1].wrist.dx - poses[0].wrist.dx) / (base![1].wrist.dx - base![0].wrist.dx);
        if (gap > 1.8) now.add('دست‌ها از هم زیاد دور شده‌اند');
      }
    } else {
      history[0].clear();
      history[1].clear();
    }
    // show a warning only after it lasts several frames
    streak.removeWhere((k, _) => !now.contains(k));
    for (final w in now) {
      streak[w] = (streak[w] ?? 0) + 1;
    }
    setState(() => warnings = [for (final e in streak.entries) if (e.value >= 8) e.key]);
  }

  Future<void> calibrate() async {
    setState(() {
      calibrating = true;
      samples.clear();
      msg = 'وضعیت درست دست را بگیر و سه ثانیه بی‌حرکت بمان…';
    });
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    setState(() {
      calibrating = false;
      if (samples.length < 10) {
        msg = 'هر دو دست واضح دیده نشد؛ دوباره امتحان کن.';
        return;
      }
      final m = samples[samples.length ~/ 2];
      base = m;
      msg = 'الگو ثبت شد؛ حالا بنواز. دایرهٔ سبز جای درست مچ است.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = cam;
    final score = good + bad == 0 ? '—' : '${(good * 100 / (good + bad)).round()}٪';
    return Scaffold(
      backgroundColor: const Color(0xFF131017),
      appBar: AppBar(toolbarHeight: 40, title: const Text('وضعیت دست با دوربین')),
      body: SafeArea(
        child: Row(children: [
          Expanded(
            child: Center(
              child: c == null
                  ? const CircularProgressIndicator()
                  : CameraPreview(c, child: CustomPaint(painter: GuidePainter(hands, base, warnings, [for (final h in history) [for (final q in h) q.tip]]))),
            ),
          ),
          SizedBox(
            width: 240,
            child: ListView(padding: const EdgeInsets.all(8), children: [
              Text(msg),
              FilledButton(
                  onPressed: c == null || calibrating ? null : calibrate,
                  child: const Text('ثبت وضعیت درست')),
              for (final w in warnings)
                Text(w, style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 16)),
              const Divider(),
              const Text('آزمون اعتبار (با نظر استاد)'),
              TextButton(
                  onPressed: warnings.isEmpty ? null : () => setState(() => good++),
                  child: const Text('هشدار درست بود')),
              TextButton(
                  onPressed: warnings.isEmpty ? null : () => setState(() => bad++),
                  child: const Text('هشدار اشتباه بود')),
              TextButton(onPressed: () => setState(() => missed++), child: const Text('ایراد بود، هشدار نداد')),
              Text('دقت هشدارها: $score | جاافتاده: $missed'),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Hand points, fingertip path, and an arrow back to the taught wrist position.
class GuidePainter extends CustomPainter {
  GuidePainter(this.hands, this.base, this.warnings, this.trails);
  final List<List<Offset>> trails;
  final List<Hand> hands;
  final List<Pose>? base;
  final List<String> warnings;

  @override
  void paint(Canvas c, Size size) {
    final yellow = Paint()
      ..color = const Color(0xFFFFBE33)
      ..strokeWidth = 2;
    for (final t in trails) {
      for (var i = 1; i < t.length; i++) {
        c.drawLine(t[i - 1] * size.height, t[i] * size.height, yellow);
      }
    }
    for (var i = 0; i < hands.length; i++) {
      final name = i == 0 ? 'دست چپ' : 'دست راست';
      final wrong = hands.length == 2 && warnings.any((w) => w.startsWith(name));
      final paint = Paint()
        ..color = wrong ? const Color(0xFFFF6B6B) : const Color(0xFF5CC8FF)
        ..strokeWidth = 3;
      final pts = [for (final l in hands[i].landmarks) Offset(l.x * size.width, l.y * size.height)];
      for (var f = 1; f <= 17; f += 4) {
        var from = pts[0];
        for (var j = f; j < f + 4; j++) {
          c.drawLine(from, pts[j], paint);
          c.drawCircle(pts[j], 3, paint);
          from = pts[j];
        }
      }
      if (hands.length == 2 && base != null) {
        final b = base![i].wrist;
        final target = Offset(b.dx * size.height, b.dy * size.height);
        final green = Paint()
          ..color = const Color(0xFF6BE58A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        c.drawCircle(target, 16, green);
        if (wrong) c.drawLine(pts[0], target, green);
      }
    }
  }

  @override
  bool shouldRepaint(GuidePainter old) => true;
}
