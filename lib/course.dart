import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'progress.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'lesson.dart';
import 'techniques.dart';
import 'playalong.dart';
import 'handcam.dart';
import 'figures.dart';
import 'meter_songs.dart';

class Stage {
  const Stage(this.title, this.points, {this.links = const [], this.drills = const {}});
  final String title;
  final List<String> points, links; // links: hand, motion, tech, camera
  final Map<String, String> drills; // name -> notes
}

const stages = [
  Stage('آشنایی با سنتور و اجزای آن', [
    'سنتور جعبه‌ای ذوزنقه‌ای است که سیم‌هایش با دو مضراب نواخته می‌شود.',
    'سنتور معمول ۹ خرک در راست و ۹ خرک در چپ دارد و روی هر خرک چهار سیم هم‌کوک قرار می‌گیرد.',
    'سیم‌های زرد صدای بم، سیم‌های سفید صدای میانی و بخش پشتِ خرکِ سفید صدای زیر می‌دهند.',
    'گوشی‌ها برای کوک کردن سیم‌ها، سیم‌گیرها برای مهار کردن سیم و خرک‌ها برای انتقال ارتعاش سیم به صفحه و بدنهٔ ساز هستند.',
    'تمرین: در صفحهٔ اصلی اپ هر سه ناحیه (سیم زرد، سیم سفید و پشت خرک سفید) را بزن و تفاوت صدای بم، میانی و زیر را با دقت گوش کن.',
  ]),
  Stage('نشستن و قرارگیری بدن', [
    'روی صندلی بدون دسته، دقیقاً روبه‌روی وسط سنتور بنشین و کف پاها را صاف روی زمین بگذار تا تعادل بدنت حفظ شود.',
    'ارتفاع پایهٔ سنتور را طوری تنظیم کن که ساعدها هنگام نواختن تقریباً افقی باشند.',
    'پشت را صاف ولی بدون خشکی نگه دار، شانه‌ها را رها کن و آرنج‌ها را کمی جلوتر از بدن و آزاد قرار بده.',
    'اگر در گردن، شانه یا مچ احساس خستگی یا گرفتگی کردی، همان لحظه مکث کن و استراحت بده.',
  ], links: ['camera']),
  Stage('گرفتن مضراب', [
    'مضراب را سبک و متعادل بین انگشت اشاره و میانه نگه دار و شست را از بالا روی آن قرار بده تا کنترل کاملی روی مضراب داشته باشی.',
    'مضراب را نه آن‌قدر سفت بگیر که دست خشک و خسته شود، و نه آن‌قدر شل که در دست بچرخد یا بیفتد.',
    'پس از برخورد مضراب به سیم، انگشتان باید آزاد باشند تا مضراب به راحتی و بدون فشار از روی سیم برگردد.',
  ], links: ['hand']),
  Stage('حرکت صحیح مچ و دست', [
    'حرکت اصلی ضربه زدن باید از مچ دست انجام شود؛ بازو و شانه آرام و ثابت می‌مانند.',
    'مضراب را با حرکت نرم مچ بالا بیاور، روی سیم رها کن و بگذار بلافاصله از روی سیم برگردد تا صدای سیم خفه نشود.',
  ], links: ['hand', 'camera']),
  Stage('ضربه‌های راست و چپ', [
    'صدای مضراب راست و چپ باید از نظر بلندی و زمان‌بندی تا حد امکان هم‌اندازه و یکسان باشد.',
    'ابتدا هر دست را جداگانه تمرین کن و بعد ضرب‌های راست و چپ را یکی‌درمیان و منظم بزن.',
  ], links: ['motion'], drills: {'یکی‌درمیان روی سل': '=60 سل سل سل سل سل سل سل سل'}),
  Stage('تمرین‌های مقدماتی', [
    'همیشه آهسته، شمرده و با دقت بزن؛ فقط وقتی یک الگو بدون خطا و روان اجرا شد، سرعت را کمی زیاد کن.',
    'روزی ۱۵ تا ۲۰ دقیقه تمرین منظم، بسیار مؤثرتر از یک جلسهٔ طولانی و پراکنده در طول هفته است.',
  ], drills: {
    'بالا رفتن و برگشتن': '=70 دو ر می فا سل لا سی سی لا سل فا می ر دو',
    'پرش سه‌تایی': '=70 دو می سل - ر فا لا - می سل سی',
  }),
  Stage('تکنیک‌های پایه', [
    'تکنیک‌های پایهٔ سنتور را عجله‌ای کنار هم نگذار؛ ریز، تکیه و دُراب را یکی‌یکی و با حوصله تمرین کن.',
    'پیش از رفتن به سراغ سرعت یا تزیین بیشتر، مطمئن شو ضرب‌های اصلی و صدای دو دست کاملاً منظم است.',
  ], links: ['tech'], drills: {'ریز کوتاه': '=60 دو~:2 ر~:2 می~:2', 'دُراب': '=60 سل^ لا^ سی^ لا^'}),
  Stage('تکنیک‌های پیشرفته', [
    'در سطح پیشرفته‌تر روی تریل، پاساژ، آرپژ، استکاتو، لگاتو، گلیساندو و کنترل شدت ریز کار می‌کنی.',
    'ورود به این مرحله زمانی نتیجه می‌دهد که در تمرین‌های پایه تسلط و امتیاز پایدار داشته باشی.',
  ], links: ['tech']),
  Stage('ردیف و دستگاه‌های ایرانی', [
    'موسیقی دستگاهی ایران شامل هفت دستگاه (شور، ماهور، همایون، سه‌گاه، چهارگاه، نوا و راست‌پنجگاه) و پنج آواز (ابوعطا، بیات ترک، افشاری و دشتی وابسته به شور، و بیات اصفهان وابسته به همایون) است.',
    'در صفحهٔ اصلی کوک‌ها را تغییر بده و تفاوت رنگ و حال‌وهوای هر کوک را بشنو.',
    'یادگیری گوشه‌ها و ردیف را در کنار تمرین با اپ، از منابع معتبر و زیر نظر استاد دنبال کن تا ظرافت‌های بیانی و ریتمیک موسیقی ایرانی را درست بگیری.',
  ]),
  Stage('قطعات کامل و بداهه‌نوازی', [
    'قطعهٔ جدید را خط‌به‌خط و جمله‌به‌جمله یاد بگیر، سپس جمله‌ها را با حفظ تداوم ریتم به هم وصل کن.',
    'برای شروع بداهه‌نوازی، با دو یا سه نت ساده شروع کن: یک جملهٔ کوتاه شبیه «سؤال» بزن و با فرود روی نت ایست، «جواب» بده.',
    'می‌توانی نت قطعهٔ خودت را در بخش «نت‌ها» وارد کنی یا با «آهنگ به نت» بسازی و در بخش «با من بنواز» با سرعت پایین تمرین کنی.',
  ], drills: {'سؤال و جواب (ماهور)': '=72 دو ر می سل می - سل می ر دو:2'}),
];

class CoursePage extends StatefulWidget {
  const CoursePage({super.key, required this.strings, required this.onPluck});
  final List<Str> strings;
  final void Function(int row, int note, [double volume]) onPluck;
  @override
  State<CoursePage> createState() => _CourseState();
}

class _CourseState extends State<CoursePage> {
  int at = 0;
  Set<String> done = {};
  List<Stage> all = stages;
  Map<int, List> quiz = {}, photos = {};
  Map<String, int> scores = {};
  List<String> history = [];

  /// Merges assets/lessons.json, so lessons can be added without code.
  Future<void> load() async {
    final list = [...stages];
    quiz = {};
    photos = {};
    try {
      final data = jsonDecode(await rootBundle.loadString('assets/lessons.json'));
      for (final m in data['items']) {
        var i = m['stage'] as int;
        if (i >= list.length) {
          i = list.length;
          list.add(const Stage('درس تازه', []));
        }
        final s = list[i];
        list[i] = Stage(m['title'] ?? s.title, [...s.points, ...List<String>.from(m['points'] ?? [])],
            links: [...s.links, ...List<String>.from(m['links'] ?? [])],
            drills: {...s.drills, ...Map<String, String>.from(m['drills'] ?? {})});
        (quiz[i] ??= []).addAll(m['quiz'] ?? []);
        (photos[i] ??= []).addAll(m['photos'] ?? []);
      }
    } catch (e) {
      debugPrint('lessons.json: $e');
    }
    // ترتیب آموزشی: از مبتدی تا حرفه‌ای (درس‌های تازه به‌جای انتهای فهرست، سر جای خودشان می‌نشینند)
    const learningOrder = [0, 1, 2, 3, 4, 10, 11, 12, 13, 5, 6, 14, 7, 15, 8, 9, 16];
    final order = [
      ...learningOrder.where((i) => i < list.length),
      for (var i = 0; i < list.length; i++)
        if (!learningOrder.contains(i)) i,
    ];
    final oldQuiz = quiz, oldPhotos = photos;
    quiz = {for (var n = 0; n < order.length; n++) if (oldQuiz[order[n]] != null) n: oldQuiz[order[n]]!};
    photos = {for (var n = 0; n < order.length; n++) if (oldPhotos[order[n]] != null) n: oldPhotos[order[n]]!};
    final sorted = [for (final i in order) list[i]];
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      all = sorted;
      done = (p.getStringList('course') ?? []).toSet();
      history = p.getStringList('history') ?? [];
      scores = {
        for (var i = 0; i < list.length; i++)
          if (p.getInt('score_$i') != null) '$i': p.getInt('score_$i')!
      };
    });
  }

  Future<void> exam() async {
    final qs = quiz[at] ?? [];
    final options = [for (final q in qs) (List.from(q).sublist(1)..shuffle())];
    final picked = List<String?>.filled(qs.length, null);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (c, set) => AlertDialog(
            scrollable: true,
            title: const Text('آزمون پایان درس'),
            content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < qs.length; i++) ...[
                Text(qs[i][0]),
                Wrap(spacing: 6, children: [
                  for (final o in options[i])
                    ChoiceChip(label: Text(o), selected: picked[i] == o, onSelected: (_) => set(() => picked[i] = o)),
                ]),
              ],
            ]),
            actions: [
              TextButton(
                  onPressed: picked.contains(null)
                      ? null
                      : () {
                          final right = [for (var i = 0; i < qs.length; i++) if (picked[i] == qs[i][1]) i].length;
                          Navigator.pop(c, right >= qs.length * .7);
                        },
                  child: const Text('ثبت')),
            ],
          ),
        ),
      ),
    );
    if (ok == null || !mounted) return;
    final practised = all[at].drills.isEmpty || (scores['$at'] ?? 0) >= 70;
    if (ok && practised) await toggle(true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(!ok ? 'درس را مرور کن و دوباره آزمون بده.' : practised ? 'قبول شدی.' : 'آزمون درست بود؛ در یکی از تمرین‌ها به ۷۰٪ برس.')));
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> toggle(bool passed) async {
    setState(() => passed ? done.add('$at') : done.remove('$at'));
    (await SharedPreferences.getInstance()).setStringList('course', done.toList());
  }

  Future<void> open(Widget page) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: page)))
      .then((_) => load());

  Widget link(String k) {
    final (label, page) = switch (k) {
      'hand' => ('نمایش تصویری دست', LessonPage(onPluck: widget.onPluck) as Widget),
      'motion' => ('حرکت دو دست', MotionPage(onPluck: widget.onPluck)),
      'tech' => ('درس تکنیک‌ها', TechniquePage(onPluck: widget.onPluck)),
      _ => ('بررسی دست با دوربین', const HandCamPage()),
    };
    return FilledButton.tonal(onPressed: () => open(page), child: Text(label));
  }

  /// برچسب سطح بالای فهرست (فقط وقتی هر ۱۷ مرحله بارگذاری شده باشد)
  String? _level(int i) => all.length < 17 ? null : switch (i) { 0 => 'مبتدی', 9 => 'متوسط', 13 => 'حرفه‌ای', _ => null };

  @override
  Widget build(BuildContext context) {
    final s = all[at];
    final average = scores.isEmpty ? 0 : scores.values.reduce((a, b) => a + b) ~/ scores.length;
    return Scaffold(
      backgroundColor: const Color(0xFF131017),
      appBar: AppBar(toolbarHeight: 40, title: Text('${done.length} از ${all.length} درس | سطح: ${Progress.level(done.length, average)}'), actions: [
        TextButton(
            onPressed: () => showDialog(
                context: context,
                builder: (c) => SimpleDialog(title: const Text('سابقهٔ تمرین'), children: [
                      for (final h in history)
                        Padding(padding: const EdgeInsets.all(6), child: Text('${h.split('|')[0]}  ${h.split('|')[1] == 'free' ? 'تمرین آزاد' : all[int.parse(h.split('|')[1])].title}: ${h.split('|')[2]}٪', textDirection: TextDirection.rtl)),
                    ])),
            child: const Text('سابقه')),
      ]),
      body: SafeArea(
        child: Row(children: [
          SizedBox(
            width: 250,
            child: ListView(children: [
              for (var i = 0; i < all.length; i++) ...[
                if (_level(i) != null)
                  Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(_level(i)!, style: const TextStyle(fontSize: 13, color: Color(0xFFFFBE33), fontWeight: FontWeight.bold))),
                ListTile(
                  dense: true,
                  selected: i == at,
                  title: Text('${i + 1}. ${all[i].title}'),
                  subtitle: scores['$i'] == null ? null : Text('بهترین تمرین: ${scores['$i']}٪'),
                  trailing: done.contains('$i') ? const Icon(Icons.check, size: 18) : null,
                  onTap: () => setState(() => at = i),
                ),
              ],
            ]),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Text(s.title, style: const TextStyle(fontSize: 22, color: Color(0xFFFFBE33))),
              if (s.title.contains('میزان'))
                MeterSongs(
                    key: ValueKey(s.title),
                    compound: s.title.contains('مرکب'),
                    onPluck: widget.onPluck),
              for (final f in photos[at] ?? [])
                Image.asset(f,
                    height: 360,
                    errorBuilder: (_, __, ___) => Text('جای عکس واقعی: $f', style: const TextStyle(color: Colors.white54))),
              for (var n = 0; n < s.points.length; n++) ...[
                Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(s.points[n], style: const TextStyle(fontSize: 16, height: 1.7))),
                ...lessonFigures(s.title, n),
              ],
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in s.links) link(k),
                for (final d in s.drills.entries)
                  OutlinedButton(
                      onPressed: () => open(PlayAlongPage(text: d.value, bpm: 70, strings: widget.strings, lesson: '$at')),
                      child: Text('تمرین: ${d.key}')),
                FilledButton(
                    onPressed: (quiz[at] ?? []).isEmpty ? () => toggle(true) : exam,
                    child: Text(done.contains('$at') ? 'قبول شده ✓' : 'آزمون پایان درس')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
