import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'lesson.dart';
import 'techniques.dart';
import 'playalong.dart';
import 'handcam.dart';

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

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        done = (p.getStringList('course') ?? []).toSet();
        while (at < stages.length - 1 && done.contains('$at')) {
          at++;
        }
      });
    });
  }

  Future<void> toggle() async {
    setState(() => done.contains('$at') ? done.remove('$at') : done.add('$at'));
    (await SharedPreferences.getInstance()).setStringList('course', done.toList());
  }

  void open(Widget page) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: page)));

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
    final s = stages[at];
    return Scaffold(
      backgroundColor: const Color(0xFF131017),
      appBar: AppBar(toolbarHeight: 40, title: Text('مسیر آموزش: ${done.length} از ${stages.length}')),
      body: SafeArea(
        child: Row(children: [
          SizedBox(
            width: 250,
            child: ListView(children: [
              for (var i = 0; i < stages.length; i++)
                ListTile(
                  dense: true,
                  selected: i == at,
                  title: Text('${i + 1}. ${stages[i].title}'),
                  trailing: done.contains('$i') ? const Icon(Icons.check, size: 18) : null,
                  onTap: () => setState(() => at = i),
                ),
            ]),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Text(s.title, style: const TextStyle(fontSize: 22, color: Color(0xFFFFBE33))),
              for (final p in s.points)
                Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(p, style: const TextStyle(fontSize: 16, height: 1.7))),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in s.links) link(k),
                for (final d in s.drills.entries)
                  OutlinedButton(
                      onPressed: () => open(PlayAlongPage(text: d.value, bpm: 70, strings: widget.strings)),
                      child: Text('تمرین: ${d.key}')),
                FilledButton(onPressed: toggle, child: Text(done.contains('$at') ? 'برداشتن تیک' : 'یاد گرفتم')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
