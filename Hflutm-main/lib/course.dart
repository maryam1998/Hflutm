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

class Stage {
  const Stage(this.title, this.points, {this.links = const [], this.drills = const {}});
  final String title;
  final List<String> points, links; // links: hand, motion, tech, camera
  final Map<String, String> drills; // name -> notes
}

const stages = [
  Stage('آشنایی با سنتور و اجزای آن', [
    'سنتور جعبه‌ای ذوزنقه‌ای است که سیم‌هایش با دو مضراب نواخته می‌شود.',
    'سنتور معمول ۹ خرک در راست و ۹ خرک در چپ دارد و روی هر خرک چهار سیم هم‌کوک است.',
    'سیم‌های زرد صدای بم، سیم‌های سفید صدای میانی و پشت خرک سفید صدای زیر می‌دهند.',
    'گوشی‌ها برای کوک، سیم‌گیرها برای نگه داشتن سیم و خرک‌ها برای انتقال صدا به جعبه‌اند.',
    'تمرین: در صفحهٔ اصلی هر سه ناحیه را بزن و تفاوت بمی و زیری را گوش کن.',
  ]),
  Stage('نشستن و قرارگیری بدن', [
    'روی صندلی بدون دسته، روبه‌روی وسط سنتور بنشین و کف پاها را روی زمین بگذار.',
    'ساز را روی پایه طوری تنظیم کن که ساعدها تقریباً افقی باشند.',
    'پشت صاف، شانه‌ها رها و آرنج‌ها کمی جلوتر از بدن و آزاد باشند.',
    'اگر گردن، شانه یا مچ درد گرفت، بایست و استراحت کن.',
  ], links: ['camera']),
  Stage('گرفتن مضراب', [
    'مضراب را سبک بین انگشت اشاره و میانه بگیر و شست را از بالا روی آن بگذار.',
    'آن‌قدر محکم بگیر که نیفتد و آن‌قدر آزاد که پس از ضربه برگردد.',
  ], links: ['hand']),
  Stage('حرکت صحیح مچ و دست', [
    'حرکت اصلی از مچ است؛ بازو و شانه آرام می‌مانند.',
    'مضراب را بالا ببر، رها کن و بگذار از روی سیم برگردد.',
  ], links: ['hand', 'camera']),
  Stage('ضربه‌های راست و چپ', [
    'هر دست باید صدایی هم‌اندازه و زمان‌بندی یکسان داشته باشد.',
    'اول هر دست جدا، بعد یکی‌درمیان.',
  ], links: ['motion'], drills: {'یکی‌درمیان روی سل': '=60 سل سل سل سل سل سل سل سل'}),
  Stage('تمرین‌های مقدماتی', [
    'آهسته و شمرده بزن و فقط وقتی بی‌خطا شد سرعت را بالا ببر.',
    'روزی ۱۵ تا ۲۰ دقیقهٔ منظم بهتر از یک تمرین طولانی در هفته است.',
  ], drills: {
    'بالا رفتن و برگشتن': '=70 دو ر می فا سل لا سی سی لا سل فا می ر دو',
    'پرش سه‌تایی': '=70 دو می سل - ر فا لا - می سل سی',
  }),
  Stage('تکنیک‌های پایه', [
    'ریز، تکیه و دُراب را یکی‌یکی و با حوصله یاد بگیر.',
  ], links: ['tech'], drills: {'ریز کوتاه': '=60 دو~:2 ر~:2 می~:2', 'دُراب': '=60 سل^ لا^ سی^ لا^'}),
  Stage('تکنیک‌های پیشرفته', [
    'تریل، پاساژ، آرپژ، استکاتو، لگاتو، گلیساندو و تغییر شدت ریز را تمرین کن.',
    'پیش از این مرحله، امتیاز تمرین‌های پایه باید پایدار و خوب باشد.',
  ], links: ['tech']),
  Stage('ردیف و دستگاه‌های ایرانی', [
    'هفت دستگاه: شور، ماهور، همایون، سه‌گاه، چهارگاه، نوا و راست‌پنجگاه.',
    'پنج آواز: ابوعطا، بیات ترک، افشاری و دشتی (از شور) و بیات اصفهان (از همایون).',
    'در صفحهٔ اصلی کوک‌ها را عوض کن و تفاوت حال‌وهوا را بشنو.',
    'گوشه‌ها را از ردیف معتبر و با استاد یاد بگیر؛ برنامه هنوز نت ردیف ندارد.',
  ]),
  Stage('قطعات کامل و بداهه‌نوازی', [
    'قطعه را جمله‌جمله یاد بگیر، بعد جمله‌ها را به هم وصل کن.',
    'بداهه را با سه نت شروع کن: یک سؤال کوتاه بزن و با پایان روی نت ایست جواب بده.',
    'نت قطعهٔ خودت را در «نت‌ها» بنویس یا با «آهنگ به نت» بساز و با «با من بنواز» تمرین کن.',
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
  Map<int, List> quiz = {}, photos = {}, pro = {};
  Map<String, int> scores = {};
  List<String> history = [];

  /// Merges assets/lessons.json, so lessons can be added without code.
  Future<void> load() async {
    final list = [...stages];
    quiz = {};
    photos = {};
    pro = {};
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
        (pro[i] ??= []).addAll(m['pro'] ?? []);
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
    final oldQuiz = quiz, oldPhotos = photos, oldPro = pro;
    quiz = {for (var n = 0; n < order.length; n++) if (oldQuiz[order[n]] != null) n: oldQuiz[order[n]]!};
    photos = {for (var n = 0; n < order.length; n++) if (oldPhotos[order[n]] != null) n: oldPhotos[order[n]]!};
    pro = {for (var n = 0; n < order.length; n++) if (oldPro[order[n]] != null) n: oldPro[order[n]]!};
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
              for (var i = 0; i < all.length; i++)
                ListTile(
                  dense: true,
                  selected: i == at,
                  title: Text('${i + 1}. ${all[i].title}'),
                  subtitle: scores['$i'] == null ? null : Text('بهترین تمرین: ${scores['$i']}٪'),
                  trailing: done.contains('$i') ? const Icon(Icons.check, size: 18) : null,
                  onTap: () => setState(() => at = i),
                ),
            ]),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Text(s.title, style: const TextStyle(fontSize: 22, color: Color(0xFFFFBE33))),
              for (final f in photos[at] ?? [])
                Image.asset(f,
                    height: 360,
                    errorBuilder: (_, __, ___) => Text('جای عکس واقعی: $f', style: const TextStyle(color: Colors.white54))),
              for (var n = 0; n < s.points.length; n++) ...[
                Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(s.points[n], style: const TextStyle(fontSize: 16, height: 1.7))),
                ...lessonFigures(s.title, n, widget.onPluck),
              ],
              // توضیح دقیق‌تر برای کسانی که اصطلاح‌ها را می‌خواهند (مبتدی لازم نیست باز کند)
              if ((pro[at] ?? []).isNotEmpty)
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    key: ValueKey('pro$at'),
                    tilePadding: EdgeInsets.zero,
                    title: const Text('توضیح دقیق‌تر / حرفه‌ای', style: TextStyle(color: Color(0xFFFFBE33))),
                    children: [
                      for (final t in pro[at]!)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text('$t', style: const TextStyle(fontSize: 15, height: 1.7, color: Colors.white70))),
                    ],
                  ),
                ),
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
