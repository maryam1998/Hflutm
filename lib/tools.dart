part of 'main.dart';

extension _Tools on _HomeState {
  /// مترونوم با صدای خود برنامه؛ با تغییر تمپو دوباره تنظیم می‌شود
  Future<void> startMetronome() async {
    final click = clickSound ??= await SoLoud.instance.loadMem('metro.wav', wav(1760, 2));
    if (!mounted) return;
    metro?.cancel();
    setState(() => metro = Timer.periodic(Duration(milliseconds: (60000 / bpm).round()), (_) async {
          final h = await SoLoud.instance.play(click, volume: .5);
          SoLoud.instance.scheduleStop(h, const Duration(milliseconds: 60));
        }));
  }

  void metronome() {
    if (metro == null) {
      startMetronome();
    } else {
      setState(() {
        metro!.cancel();
        metro = null;
      });
    }
  }

  /// ضربهٔ اول ضبط را شروع می‌کند، ضربهٔ دوم تمام می‌کند و پخش پیشنهاد می‌دهد
  Future<void> record() async {
    try {
      if (!recording) {
        if (!await recorder.hasPermission()) {
          setState(() => info = 'اجازهٔ میکروفون داده نشد');
          return;
        }
        final dir = await getApplicationDocumentsDirectory();
        await recorder.start(const RecordConfig(encoder: AudioEncoder.wav),
            path: '${dir.path}/take.wav');
        setState(() {
          recording = true;
          info = 'در حال ضبط… برای پایان دوباره «ضبط» را بزن';
        });
      } else {
        final path = await recorder.stop();
        setState(() {
          recording = false;
          info = 'ضبط تمام شد';
        });
        if (path == null || !mounted) return;
        final take = await SoLoud.instance.loadFile(path);
        if (!mounted) return;
        await showDialog(
            context: context,
            builder: (c) => AlertDialog(title: const Text('ضبط من', textDirection: TextDirection.rtl), actions: [
                  TextButton(onPressed: () => SoLoud.instance.play(take), child: const Text('پخش')),
                  TextButton(onPressed: () => Navigator.pop(c), child: const Text('بستن')),
                ]));
        await SoLoud.instance.disposeSource(take);
      }
    } catch (e) {
      if (mounted) setState(() => info = 'خطا در ضبط: $e');
    }
  }

  /// دکمهٔ آدمک: سابقهٔ تمرین‌های «با من بنواز»
  Future<void> profile() async {
    final p = await SharedPreferences.getInstance();
    final history = p.getStringList('history') ?? [];
    if (!mounted) return;
    showDialog(
        context: context,
        builder: (c) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
                scrollable: true,
                title: const Text('کارنامهٔ من'),
                content: Text(history.isEmpty
                    ? 'هنوز تمرینی ثبت نشده. از «با من بنواز» شروع کن.'
                    : history.take(15).map((h) {
                        final x = h.split('|');
                        return '${x.first}  امتیاز ${x.last}';
                      }).join('\n')),
                actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('بستن'))])));
  }

  void rhythm() => open(const Scaffold(body: SafeArea(child: SingleChildScrollView(child: LessonMeter()))));
}
