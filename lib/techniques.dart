import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

// ---------------------------------------------------------------------------
// آموزش تکنیک‌های سنتور: هر تکنیک یک درس مستقل با توضیح، تصویر، انیمیشن،
// نمونه صوتی و تمرین عملی تعاملی.
// ---------------------------------------------------------------------------

const _skin = Color(0xFFE2AE8C);
const _skinShade = Color(0xFFC98F6B);
const _edge = Color(0xFF5E3B27);
const _wood = Color(0xFFC08A55);
const _woodDark = Color(0xFF6E4429);
const _sleeve = Color(0xFF3B3550);
const _ok = Color(0xFF4CD08A);
const _bad = Color(0xFFFF5C6C);
const _gold = Color(0xFFFFBE33);
const _panel = Color(0xFF1D1823);
const _rc = Color(0xFF4C8DFF); // دست راست
const _lc = Color(0xFFFF8A4C); // دست چپ

String _fa(int n) {
  const d = '۰۱۲۳۴۵۶۷۸۹';
  return n.toString().split('').map((e) => d[int.parse(e)]).join();
}

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeWidth = w;

Offset _lerp(Offset a, Offset b, double t) => Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);

Offset _unit(Offset v) {
  final d = v.distance;
  return d == 0 ? Offset.zero : v / d;
}

/// منحنی ضربه، u=0 لحظه برخورد: جهش فنری، بالا رفتن نرم، فرود سریع
double _bounce(double u) {
  if (u < .15) return .55 * sin(u / .15 * pi / 2);
  if (u < .72) {
    final k = (u - .15) / .57;
    return .55 + .45 * k * k * (3 - 2 * k);
  }
  final k = ((u - .72) / .28).clamp(0.0, 1.0);
  return 1 - pow(k, 2.4).toDouble();
}

/// مضراب: تیغه باریک کمی خمیده، سر نمدی و حلقه جای انگشت اشاره
void _mallet(Canvas c, Offset g, Offset tip) {
  final d = _unit(tip - g);
  var n = Offset(-d.dy, d.dx);
  if (n.dy > 0 || (n.dy == 0 && n.dx > 0)) n = -n;
  final len = (tip - g).distance;
  Offset at(double k, [double up = 0]) => g + d * (len * k) + n * up;
  void curve(Offset a, Offset m, Offset b, double w, Color col) => c.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(m.dx, m.dy, b.dx, b.dy),
      _stroke(col, w));
  const dark = Color(0xFF3B1F10);
  curve(at(0, -4), at(.5, -3), at(.9, 0), 6.5, dark);
  curve(at(.9, 0), at(1, -2), at(1.02, 9), 6, dark);
  curve(at(0, -4), at(.5, -3), at(.9, 0), 4.5, _wood);
  curve(at(.9, 0), at(1, -2), at(1.02, 9), 4, _wood);
  curve(at(.04, -3), at(.5, -1.5), at(.88, 1), 1, const Color(0x88FFD9A8));
  c.save();
  final o = at(.31, -5);
  c.translate(o.dx, o.dy);
  c.rotate(atan2(d.dy, d.dx));
  const ring = Rect.fromLTRB(-13, -9, 13, 11);
  c.drawOval(ring, _stroke(dark, 5.5));
  c.drawOval(ring, _stroke(_wood, 3.5));
  c.restore();
  curve(at(.99, -2), at(1.01, 1), at(1.02, 7), 7.5, const Color(0xFFF1E8D6));
}

/// عضو طبیعی با پهلوهای منحنی و سایه‌روشن ملایم
void _limb(Canvas c, Offset a, Offset b, double w1, double w2, Color color, {Color edge = _edge}) {
  final v = b - a;
  if (v.distance < .01) return;
  final u = v / v.distance, n = Offset(-u.dy, u.dx);
  final h1 = w1 / 2, h2 = w2 / 2;
  final a1 = a + n * h1, b1 = b + n * h2, b2 = b - n * h2, a2 = a - n * h1;
  final c1 = a + v * .3 + n * (h1 * 1.12), c2 = a + v * .75 + n * (h2 * .92);
  final c3 = a + v * .75 - n * (h2 * .92), c4 = a + v * .3 - n * (h1 * 1.12);
  final back = b + u * (h2 * 1.25), front = a - u * (h1 * 1.25);
  final path = Path()
    ..moveTo(a1.dx, a1.dy)
    ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b1.dx, b1.dy)
    ..quadraticBezierTo(back.dx, back.dy, b2.dx, b2.dy)
    ..cubicTo(c3.dx, c3.dy, c4.dx, c4.dy, a2.dx, a2.dy)
    ..quadraticBezierTo(front.dx, front.dy, a1.dx, a1.dy)
    ..close();
  c.drawPath(path, _fill(color));
  c.save();
  c.clipPath(path);
  final s = n.dy > 0 ? n : -n; // پهلوی پایینی در سایه
  c.drawLine(a + s * (h1 * .8), b + s * (h2 * .8), _stroke(const Color(0x30501E0A), min(h1, h2) * .8));
  c.drawLine(a - s * (h1 * .4), b - s * (h2 * .4), _stroke(const Color(0x28FFFFFF), min(h1, h2) * .5));
  c.restore();
  c.drawPath(path, _stroke(edge, 1.4));
}

/// انگشت نرم و باریک‌شونده؛ مفصل‌ها گرد می‌شوند
void _finger(Canvas c, List<Offset> pts, double w1, double w2, {Color color = _skin, Color edge = _edge}) {
  var p = pts;
  for (var r = 0; r < 3; r++) {
    p = [
      p.first,
      for (var i = 0; i + 1 < p.length; i++) ...[_lerp(p[i], p[i + 1], .25), _lerp(p[i], p[i + 1], .75)],
      p.last
    ];
  }
  double rad(int i) => (w1 + (w2 - w1) * i / (p.length - 1)) / 2;
  for (final grow in [1.4, 0.0]) {
    final paint = _fill(grow > 0 ? edge : color);
    for (var i = 0; i + 1 < p.length; i++) {
      final steps = max(1, ((p[i + 1] - p[i]).distance / 2).ceil());
      for (var k = 0; k <= steps; k++) {
        final t = k / steps;
        c.drawCircle(_lerp(p[i], p[i + 1], t), rad(i) + (rad(i + 1) - rad(i)) * t + grow, paint);
      }
    }
  }
  final shine = Path()..moveTo(p.first.dx, p.first.dy - w1 * .18);
  for (var i = 1; i < p.length; i++) {
    shine.lineTo(p[i].dx, p[i].dy - rad(i) * .36);
  }
  c.drawPath(shine, _stroke(const Color(0x33FFFFFF), w2 * .3));
}


void _text(Canvas c, String s, Offset at, double fs, Color color, {bool bold = false}) {
  final t = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(fontSize: fs, color: color, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      textDirection: TextDirection.rtl)
    ..layout();
  t.paint(c, at - Offset(t.width / 2, t.height / 2));
}

// ---------------------------------------------------------------------------
// داده‌ها
// ---------------------------------------------------------------------------

/// یک ضربه: زمان (بر حسب ضرب)، دست (۰ راست، ۱ چپ)، شماره خرک (۰ پایین تا ۸ بالا)،
/// ناحیه (۰ سیم زرد، ۱ سیم سفید، ۲ پشت خرک) و قدرت ضربه
class TEv {
  const TEv(this.beat, this.hand, this.i, this.r, [this.v = 1.0]);
  final double beat;
  final int hand, i, r;
  final double v;
}

class Tech {
  Tech({
    required this.name,
    required this.short,
    required this.beats,
    required this.bpm,
    required List<TEv> hits,
    required this.how,
    required this.mistakes,
    required this.exercises,
    this.style = 0,
    this.notation = '',
    this.soundNote = '',
  }) : hits = (List<TEv>.of(hits)..sort((a, b) => a.beat.compareTo(b.beat)));

  final String name, short, notation, soundNote;
  final double beats, bpm;
  final List<TEv> hits;
  final List<String> how, mistakes, exercises;

  /// 0 ساده، 1 لگاتو، 2 استکاتو، 3 آکسان، 4 گلیساندو، 5 جفت‌نوازی
  final int style;
}

List<Tech> _build() {
  const pairs = [
    [7, 0],
    [8, 1],
    [4, 2],
    [5, 3],
    [6, 4],
    [7, 5],
    [7, 0],
    [8, 1],
  ];
  final scale = [for (var i = 0; i <= 8; i++) i, for (var i = 7; i >= 1; i--) i];
  const arp = [0, 2, 4, 7, 4, 2];
  const accentV = [1.0, .35, .6, .35, 1.0, .35, .6, .35];
  const legI = [3, 4, 5, 6, 5, 4, 3, 4];
  const melody = [5, 6, 5, 4, 5, 6, 7, 6, 5, 6, 5, 4, 3, 4, 5, 4];
  const zones = [0, 1, 2, 1, 0, 1, 2, 1];
  const graceMain = [4, 3, 4, 2];

  return [
    Tech(
      name: 'ریز',
      short: 'ضربه‌های بسیار سریع و متناوب دو مضراب روی یک نت، به‌طوری که صدا پیوسته و کشیده شنیده شود.',
      notation: 'در نت‌نویسی برنامه بعد از نت علامت ~ بگذارید؛ مثل  سل~',
      beats: 4,
      bpm: 80,
      hits: [for (var k = 0; k < 16; k++) TEv(k * .25, k % 2, 4, 1, .6)],
      how: [
        'دو مضراب به‌نوبت (راست، چپ، راست، ...) روی همان سیم می‌زنند.',
        'ارتفاع مضراب خیلی کم است (حدود یک سانتی‌متر) و حرکت از مچ شل می‌آید.',
        'فاصله‌ی ضربه‌ها کاملاً یکنواخت و شدت دو دست برابر باشد.',
        'از آهسته شروع کنید و فقط وقتی یکنواخت شد سرعت را بالا ببرید.',
      ],
      mistakes: ['مچ سفت و آرنج پرتحرک', 'ضربه‌های ناهمسان (یکی بلند، یکی ضعیف)', 'بالا بردن بیش از حد مضراب'],
      exercises: [
        'سرعت ۰٫۵×: فقط روی یکنواختی فاصله‌ها تمرکز کنید (یک دقیقه).',
        'سرعت ۱×: بدون قطع شدن ۴ ضرب پشت‌سرهم بزنید.',
        'همین کار را روی سیم سفید، سیم زرد و پشت خرک تکرار کنید.',
      ],
    ),
    Tech(
      name: 'تکیه',
      short:
          'یک نت کوتاه و سبک که درست پیش از نت اصلی زده می‌شود و کمی به آن «تکیه» می‌کند؛ نت اصلی بعد از آن واضح و کامل شنیده می‌شود.',
      beats: 8,
      bpm: 70,
      soundNote: 'تعریف دقیق تکیه نزد استادان ممکن است کمی متفاوت باشد؛ این‌جا نت کوتاه همسایه پیش از نت اصلی نمایش داده شده است.',
      hits: [
        for (var g = 0; g < 4; g++) ...[
          TEv(g * 2.0, 0, graceMain[g] + 1, 1, .4),
          TEv(g * 2.0 + .18, 1, graceMain[g], 1),
        ],
      ],
      how: [
        'نت کوتاه (آبی) خیلی سبک و سریع است و نت اصلی (نارنجی) محکم‌تر.',
        'فاصله‌ی دو نت بسیار کم است تا به گوش یک گره‌ی صوتی بشنود.',
        'نت اصلی را کامل رها کنید تا طنین آن باقی بماند.',
      ],
      mistakes: ['نت کوتاه هم‌قدرت نت اصلی شود', 'فاصله‌ی دو نت زیاد شود و دو نت جدا شنیده شوند'],
      exercises: [
        'سرعت ۰٫۲۵×: نت کوتاه و اصلی را بسیار آهسته و جدا بزنید.',
        'سرعت ۰٫۵×: فاصله را کم کنید تا به هم بچسبند.',
        'با تمرین تعاملی دقت زمان‌بندی هر دو دست را بسنجید.',
      ],
    ),
    Tech(
      name: 'دُراب',
      short: 'سه ضربه‌ی پشت‌سرهم و سریع که ضربه‌ی آخر از دو ضربه‌ی اول قوی‌تر است.',
      notation: 'در نت‌نویسی برنامه بعد از نت علامت ^ بگذارید؛ مثل  سل^',
      beats: 4,
      bpm: 70,
      hits: [
        for (var g = 0; g < 4; g++)
          for (var k = 0; k < 3; k++) TEv(g + k * .17, (g * 3 + k) % 2, 4, 1, [.4, .5, 1.0][k]),
      ],
      how: [
        'دو ضربه‌ی نخست نرم و سریع‌اند، ضربه‌ی سوم تأکیددار است.',
        'دست‌ها متناوب می‌زنند و دست‌ها در هر دُراب جابه‌جا می‌شوند.',
        'ضربه‌ی آخر روی ضرب اصلی می‌نشیند.',
      ],
      mistakes: ['هر سه ضربه هم‌قدرت باشند', 'ضربه‌ی آخر دیر یا زود بیفتد'],
      exercises: [
        'سرعت ۰٫۵×: «ضعیف، ضعیف، قوی» را بشمارید و بزنید.',
        'سرعت ۱×: چهار دُراب پشت‌سرهم بدون وقفه.',
        'در صفحه‌ی اصلی نت‌هایی مثل سل^ بنویسید و پخش کنید تا دُراب را بشنوید.',
      ],
    ),
    Tech(
      name: 'تریل',
      short: 'تناوب سریع بین دو نت مجاور؛ هر دست روی یک سیم می‌زند.',
      beats: 4,
      bpm: 80,
      hits: [for (var k = 0; k < 16; k++) TEv(k * .25, k % 2, 4 + k % 2, 1, .6)],
      how: [
        'دست راست روی نت اصلی و دست چپ روی نت همسایه‌ی بالاتر می‌زند.',
        'بر خلاف ریز، دو دست روی دو سیم متفاوت‌اند.',
        'ضربه‌ها سبک، کوتاه و کاملاً منظم باشند.',
      ],
      mistakes: ['زدن اشتباهی سیم‌های دیگر', 'ضربه‌ی یک دست قوی‌تر از دیگری'],
      exercises: [
        'سرعت ۰٫۲۵×: فقط هدف‌گیری دو سیم را تمرین کنید.',
        'سرعت ۰٫۵×: بدون نگاه کردن به مضراب بزنید.',
        'سرعت ۱×: ۸ ضرب بدون توقف.',
      ],
    ),
    Tech(
      name: 'جفت‌نوازی',
      short: 'زدن همزمان دو سیم با دو مضراب، مثل اکتاو یا فاصله‌ی سوم.',
      style: 5,
      beats: 8,
      bpm: 70,
      hits: [
        for (var b = 0; b < 8; b++) ...[
          TEv(b.toDouble(), 0, pairs[b][0], 1, .9),
          TEv(b.toDouble(), 1, pairs[b][1], 1, .9),
        ],
      ],
      how: [
        'دو مضراب با هم و با یک ارتفاع فرود می‌آیند.',
        'اکتاو: دو سیم هم‌نام در دو سر محدوده (بخش اول). سوم موازی: بخش دوم.',
        'خط زرد بین دو ضربه‌ی همزمان کشیده می‌شود.',
      ],
      mistakes: ['یکی از دو ضربه زودتر برسد', 'شدت یک دست از دست دیگر بیشتر شود'],
      exercises: [
        'سرعت ۰٫۲۵×: هر جفت را جداگانه و با نگاه به هر دو مضراب بزنید.',
        'سرعت ۰٫۵×: چهار جفت پشت‌سرهم.',
        'در تمرین تعاملی هر دو دکمه را با هم و همزمان فشار دهید.',
      ],
    ),
    Tech(
      name: 'پاساژ',
      short: 'عبور سریع و روان از چند نت پشت‌سرهم، معمولاً پله‌ای بالا یا پایین.',
      beats: 8,
      bpm: 80,
      hits: [for (var k = 0; k < 16; k++) TEv(k * .5, k % 2, scale[k], 1, .8)],
      how: [
        'دست‌ها متناوب می‌زنند و هر ضربه روی سیم بعدی می‌رود.',
        'چشم یک نت جلوتر از مضراب است.',
        'بالا رفتن و برگشتن یک حرکت پیوسته و روان است، نه نت‌به‌نت.',
      ],
      mistakes: ['تند و ناهموار شدن در میانه', 'ضربه به سیم اشتباه'],
      exercises: [
        'سرعت ۰٫۲۵×: مسیر بالا رفتن و پایین آمدن را با نگاه کردن بزنید.',
        'سرعت ۰٫۵× و سپس ۱×.',
        'از سیم‌های زرد هم همین مسیر را تمرین کنید.',
      ],
    ),
    Tech(
      name: 'آرپژ',
      short: 'نواختن نت‌های یک آکورد به‌صورت پشت‌سرهم، نه همزمان.',
      beats: 6,
      bpm: 80,
      hits: [for (var k = 0; k < 12; k++) TEv(k * .5, k % 2, arp[k % 6], 1, .75)],
      how: [
        'نت‌ها یکی‌یکی از پایین به بالا و برگشت زده می‌شوند.',
        'فاصله‌ی نت‌ها برابر و شدت یکنواخت است.',
        'هر نت اجازه می‌یابد کمی بماند تا با بعدی ترکیب شود.',
      ],
      mistakes: ['ضربه‌های ناهماهنگ', 'سیم اشتباه به‌جای نت آکورد'],
      exercises: [
        'سرعت ۰٫۵×: فقط نت‌های آکورد را بشناسید و بزنید.',
        'سرعت ۱×: ۴ دور پشت‌سرهم.',
        'همین الگو را از نت‌های دیگر شروع کنید.',
      ],
    ),
    Tech(
      name: 'آکسان',
      short: 'تأکید بر ضرب‌های قوی؛ ضربه‌ی قوی بلندتر، ضربه‌ی ضعیف آرام‌تر.',
      style: 3,
      beats: 8,
      bpm: 80,
      hits: [for (var k = 0; k < 8; k++) TEv(k * 1.0, k % 2, 4, 1, accentV[k])],
      how: [
        'ضرب اول هر چهار ضرب قوی است، ضرب سوم متوسط و بقیه ضعیف.',
        'برای ضربه‌ی قوی مضراب را بالاتر ببرید و با سرعت بیشتر فرود بیاورید.',
        'حلقه‌ی برخورد و نشان > شدت را نشان می‌دهند.',
      ],
      mistakes: ['همه‌ی ضربه‌ها یک‌اندازه', 'ضربه‌ی ضعیف خیلی ضعیف و ناشنیدنی'],
      exercises: [
        'ابتدا فقط ضرب‌های قوی را بزنید، سپس ضعیف‌ها را اضافه کنید.',
        'سرعت ۰٫۵×: تفاوت صدا را بشنوید.',
        'در تمرین تعاملی ضربه‌ها را با همان الگوی قوی-ضعیف بزنید.',
      ],
    ),
    Tech(
      name: 'استکاتو',
      short: 'نت‌های کوتاه و جدا از هم؛ هر نت بلافاصله خفه می‌شود.',
      style: 2,
      beats: 4,
      bpm: 80,
      soundNote:
          'در استکاتو واقعی سیم با انگشت یا کف دست خفه می‌شود. صدای برنامه امکان خفه‌کردن ندارد، پس در نمونه‌ی صوتی فقط فاصله‌ی زمانی شنیده می‌شود و خفه‌شدن روی تصویر (مربع سفید) نشان داده می‌شود.',
      hits: [for (var b = 0; b < 4; b++) TEv(b.toDouble(), b % 2, [3, 4, 5, 4][b], 1, .8)],
      how: [
        'بعد از هر ضربه، مضراب را فوری بردارید و با انگشت یا لبه‌ی کف دست سیم را آرام خفه کنید.',
        'ضربه کوتاه و تمیز است و فاصله‌ی سکوت بین نت‌ها شنیده می‌شود.',
        'مربع سفید روی تصویر لحظه‌ی خفه‌کردن است.',
      ],
      mistakes: ['خفه‌کردن خیلی دیر یا خیلی محکم', 'ضربه‌ی بلند که نت را باز هم کشیده می‌کند'],
      exercises: [
        'سرعت ۰٫۲۵×: هر نت را بزنید و دقیقاً در همان لحظه خفه کنید.',
        'سرعت ۰٫۵×: چهار نت پشت‌سرهم با فاصله‌ی ثابت.',
        'همین تمرین را با دست چپ و راست جداگانه انجام دهید.',
      ],
    ),
    Tech(
      name: 'لگاتو',
      short: 'نت‌های به‌هم‌پیوسته و روان که بدون جدایی از هم و بدون خفه‌شدن شنیده می‌شوند.',
      style: 1,
      beats: 4,
      bpm: 70,
      soundNote: 'کمان‌های طلایی روی تصویر نشان می‌دهند نت‌ها به هم وصل‌اند.',
      hits: [for (var k = 0; k < 8; k++) TEv(k * .5, k % 2, legI[k], 1, .55)],
      how: [
        'ضربه‌ها نرم و کم‌ارتفاع‌اند و هر نت اجازه دارد تا نت بعدی بماند.',
        'سیم‌ها را خفه نکنید تا نت‌ها به هم بچسبند.',
        'شدت همه‌ی نت‌ها نزدیک به هم است تا خط ملودی کشیده شنیده شود.',
      ],
      mistakes: ['ضربه‌های جدا و خشک', 'بعضی نت‌ها بلندتر از بقیه'],
      exercises: [
        'سرعت ۰٫۵×: روی نرمی و یکدستی صدا تمرکز کنید.',
        'ملودی ساده‌ای را بدون خفه‌کردن نت‌ها بزنید.',
        'با تمرین تعاملی فاصله‌ها را منظم نگه دارید.',
      ],
    ),
    Tech(
      name: 'گلیساندو',
      short: 'لغزش سریع از یک نت به نت دور، با کشیدن مضراب روی سیم‌های پشت‌سرهم.',
      style: 4,
      beats: 4,
      bpm: 60,
      hits: [
        for (var k = 0; k < 9; k++) TEv(k * .11, 0, k, 1, .5 + .05 * k),
        for (var k = 0; k < 9; k++) TEv(2 + k * .11, 1, 8 - k, 1, 1 - .06 * k),
      ],
      soundNote: 'در گلیساندو واقعی مضراب روی سیم‌ها می‌لغزد؛ این‌جا همان لغزش با ضربه‌های بسیار سریع تقلید شده است.',
      how: [
        'مضراب تقریباً تخت‌تر و با یک حرکت پیوسته از سیمی به سیم دور می‌کشد.',
        'حرکت از کل ساعد و مچ می‌آید، نه از انگشتان.',
        'خط زرد مسیر لغزش را نشان می‌دهد.',
      ],
      mistakes: ['حرکت قطعه‌قطعه', 'فشار بیش از حد روی سیم‌ها'],
      exercises: [
        'سرعت ۰٫۲۵×: مسیر را آهسته کشیده و آسان بگذرانید.',
        'سرعت ۰٫۵×: سه بار بالا و سه بار پایین.',
        'در تمرین تعاملی دکمه‌ی راست برای بالا رفتن و چپ برای پایین آمدن است.',
      ],
    ),
    Tech(
      name: 'ریز با تغییر شدت',
      short: 'ریزی که به‌تدریج بلندتر (کرشندو) و سپس آرام‌تر (دیمینوئندو) می‌شود.',
      beats: 8,
      bpm: 70,
      hits: [for (var k = 0; k < 32; k++) TEv(k * .25, k % 2, 4, 1, .2 + .8 * sin(pi * k / 31))],
      how: [
        'ارتفاع مضراب را کم‌کم بیشتر کنید و سپس دوباره کم کنید.',
        'سرعت ضربه‌ها ثابت می‌ماند، فقط شدت عوض می‌شود.',
        'نوار ارتفاع بالا و پایین می‌رود و حلقه‌ی برخورد بزرگ و کوچک می‌شود.',
      ],
      mistakes: ['با بلندتر شدن سرعت هم زیاد شود', 'تغییر شدت ناگهانی'],
      exercises: [
        'سرعت ۰٫۵×: تغییر شدت را کاملاً نرم کنید.',
        'سرعت ۱×: دو چرخه‌ی کامل بدون توقف.',
        'همین کار را روی نت‌های مختلف انجام دهید.',
      ],
    ),
    Tech(
      name: 'نت پایه (درون)',
      short: 'یک دست یک نت ثابت و کم‌شدت را تکرار می‌کند و دست دیگر ملودی می‌زند.',
      beats: 8,
      bpm: 70,
      hits: [
        for (var b = 0; b < 8; b++) TEv(b.toDouble(), 1, 1, 1, .5),
        for (var k = 0; k < 16; k++) TEv(k * .5, 0, melody[k], 1, .85),
      ],
      how: [
        'دست چپ (نارنجی) نت پایه را آرام و منظم می‌زند.',
        'دست راست (آبی) ملودی را بالاتر می‌نوازد.',
        'دو دست مستقل‌اند؛ ملودی نباید ریتم نت پایه را به هم بزند.',
      ],
      mistakes: ['نت پایه بلندتر از ملودی', 'تغییر ریتم نت پایه هنگام ملودی'],
      exercises: [
        'سرعت ۰٫۲۵×: اول فقط دست چپ، بعد فقط راست.',
        'سرعت ۰٫۵×: هر دو با هم.',
        'در تمرین تعاملی دو دکمه را مستقل از هم بزنید.',
      ],
    ),
    Tech(
      name: 'پرش بین ثبت‌ها',
      short: 'جابه‌جایی یک نت بین سیم زرد، سفید و پشت خرک که ثبت صدا را عوض می‌کند.',
      beats: 8,
      bpm: 70,
      hits: [for (var k = 0; k < 8; k++) TEv(k * 1.0, k % 2, 4, zones[k], .8)],
      how: [
        'یک نت با تغییر ناحیه‌ی ضربه، در یک ثبت متفاوت شنیده می‌شود.',
        'برای رفتن بین ناحیه‌ها مضراب را کمی بالا ببرید و دقیق بنشانید.',
        'ناحیه‌های رنگی: سایه‌ی تیره پشت خرک، سفید وسط، زرد سمت راست.',
      ],
      mistakes: ['کشیدن مضراب روی خرک‌ها', 'نشانه‌گیری ناقص و زدن سیم همسایه'],
      exercises: [
        'سرعت ۰٫۲۵×: مسیر را با نگاه به ناحیه‌ی هدف بزنید.',
        'سرعت ۰٫۵×: بدون نگاه به مضراب.',
        'در تمرین تعاملی هر ضربه را در زمان خودش بنشانید.',
      ],
    ),
  ];
}

final _techs = _build();

// ---------------------------------------------------------------------------
// نقاش نمای بالا: دو دست، سیم‌ها، خرک‌ها و نشانه‌های مخصوص هر تکنیک
// ---------------------------------------------------------------------------

/// عکس واقعی دست‌ها (assets/media/hand_r.png و hand_l.png).
/// اگر بارگذاری نشد، همان دست‌های نقاشی‌شده نمایش داده می‌شوند.
class _HandPics {
  static ui.Image? right, left;
  static Future<void>? _loading;

  // نقطهٔ نوک مضراب و مرکز انتهای ساعد در خود عکس (پیکسل)
  static const rightTip = Offset(10, 0), rightEnd = Offset(134.5, 325);
  static const leftTip = Offset(163, 0), leftEnd = Offset(38.5, 325);

  static Future<void> load() => _loading ??= _go();

  static Future<ui.Image> _decode(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static Future<void> _go() async {
    try {
      final r = await _decode('assets/media/hand_r.png');
      final l = await _decode('assets/media/hand_l.png');
      right = r;
      left = l;
    } catch (_) {
      _loading = null;
    }
  }
}

class _HS {
  _HS(this.from, this.pos, this.h, this.p, this.v);
  final Offset from, pos;
  final double h, p, v;
}

class TechPainter extends CustomPainter {
  TechPainter({required this.anim, required this.tech, required this.bpm, this.photos = false}) : super(repaint: anim);
  final Animation<double> anim;
  final Tech tech;
  final double bpm;
  final bool photos;

  static const _zx = [370.0, 290.0, 150.0];
  static Offset _at(TEv h) => Offset(_zx[h.r], 34.0 + (8 - h.i) * 19);

  _HS _state(int hand, double beat) {
    final evs = tech.hits.where((e) => e.hand == hand).toList();
    if (evs.isEmpty) return _HS(const Offset(300, 150), const Offset(300, 150), .3, .5, .6);
    final ts = (140 / max(bpm, 60.0)).clamp(.5, 1.1).toDouble();
    var ip = -1;
    for (var k = 0; k < evs.length; k++) {
      if (evs[k].beat <= beat) ip = k;
    }
    final TEv prev, next;
    final double pb, nb;
    if (ip == -1) {
      prev = evs.last;
      pb = prev.beat - tech.beats;
      next = evs.first;
      nb = next.beat;
    } else {
      prev = evs[ip];
      pb = prev.beat;
      if (ip + 1 < evs.length) {
        next = evs[ip + 1];
        nb = next.beat;
      } else {
        next = evs.first;
        nb = next.beat + tech.beats;
      }
    }
    final span = nb - pb;
    final p = span <= 0 ? 0.0 : ((beat - pb) / span).clamp(0.0, 1.0).toDouble();
    final e = p < .5 ? 2 * p * p : 1 - 2 * (1 - p) * (1 - p);
    final a = _at(prev), b = _at(next);
    final v = prev.v + (next.v - prev.v) * p;
    return _HS(a, _lerp(a, b, e), _bounce(p) * (.3 + .7 * v) * ts, p, prev.v);
  }

  /// دست واقعی: عکس دست حول نوک مضراب می‌چرخد تا ساعد به سمت آرنج بماند،
  /// با بلند شدن دست کمی بزرگ‌تر می‌شود و سایهٔ آن از زیر دورتر می‌افتد.
  void _handPhoto(Canvas c, int hand, _HS s, ui.Image img) {
    final col = hand == 0 ? _rc : _lc;
    final tipN = hand == 0 ? _HandPics.rightTip : _HandPics.leftTip;
    final endN = hand == 0 ? _HandPics.rightEnd : _HandPics.leftEnd;
    final tip = s.pos;
    final elbow = hand == 0 ? const Offset(470, 430) : const Offset(130, 430);
    final k = 0.8 * (1 + s.h * .10);
    final nat = atan2(endN.dy - tipN.dy, endN.dx - tipN.dx);
    final want = atan2(elbow.dy - tip.dy, elbow.dx - tip.dx);
    var diff = want - nat;
    while (diff > pi) {
      diff -= 2 * pi;
    }
    while (diff < -pi) {
      diff += 2 * pi;
    }
    final rot = diff * .55 + (hand == 0 ? 1 : -1) * s.h * .06;

    void paintHand(Paint paint) {
      c.save();
      c.translate(tip.dx, tip.dy);
      c.rotate(rot);
      c.scale(k);
      c.translate(-tipN.dx, -tipN.dy);
      c.drawImage(img, Offset.zero, paint);
      c.restore();
    }

    // سایه
    c.save();
    c.translate(6 + 22 * s.h, 8 + 26 * s.h);
    paintHand(Paint()
      ..filterQuality = FilterQuality.high
      ..colorFilter = const ColorFilter.mode(Color(0x55000000), BlendMode.srcIn)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 + 5 * s.h));
    c.restore();
    paintHand(Paint()..filterQuality = FilterQuality.high);

    // آستین از انتهای ساعد تا آرنج
    final v = endN - tipN;
    final cs = cos(rot), sn = sin(rot);
    final end = tip + Offset(v.dx * cs - v.dy * sn, v.dx * sn + v.dy * cs) * k;
    final back = _unit(elbow - end);
    _limb(c, end - back * 16, elbow, 66 * k / .8, 58 * k / .8, Color.lerp(_sleeve, col, .55)!);

    c.drawCircle(tip, 4 + s.h * 3, _fill(col));
    c.drawCircle(tip, 4 + s.h * 3, _stroke(Colors.white, 1.5));
  }

  void _hand(Canvas c, int hand, _HS s) {
    final pr = _HandPics.right, pl = _HandPics.left;
    if (pr != null && pl != null) {
      _handPhoto(c, hand, s, hand == 0 ? pr : pl);
      return;
    }
    final col = hand == 0 ? _rc : _lc;
    c.save();
    var tip = s.pos;
    if (hand == 1) {
      c.translate(600, 0);
      c.scale(-1, 1);
      tip = Offset(600 - tip.dx, tip.dy);
    }
    final th = 82 * pi / 180;
    final d = Offset(cos(th), -sin(th));
    final len = 118.0 * (1 + s.h * .06);
    final g = tip - d * len;
    final p = g + d * (len * .32);
    final hd = _unit(const Offset(-.55, -.83));
    final w = p - hd * 72;
    const e = Offset(470, 430);
    final fd = _unit(w - e);
    c.drawCircle(tip + Offset(5 + 16 * s.h, 7 + 20 * s.h), 5, _fill(const Color(0x66000000)));
    _limb(c, e, w, 46, 30, _skin);
    _limb(c, e, e + fd * 150, 54, 50, Color.lerp(_sleeve, col, .55)!);
    _mallet(c, g, tip);
    _limb(c, w, p, 36, 28, _skin);
    final perp = Offset(-hd.dy, hd.dx);
    final n1 = Offset(sin(th), cos(th));
    final aT = _lerp(w, p, .5) + perp * 14;
    _finger(c, [aT, _lerp(aT, p, .6) + n1 * 2, p + n1 * 6], 16, 12);
    final bI = _lerp(w, p, .55) - perp * 14;
    _finger(c, [bI, _lerp(bI, p, .7), p - n1 * 5], 14, 10);
    for (var k = 0; k < 3; k++) {
      c.drawCircle(_lerp(w, p, .5) - perp * (24.0 + k * 3), 8.5 - k, _fill(_skinShade));
    }
    c.drawCircle(tip, 5.5 + s.h * 3, _fill(col));
    c.drawCircle(tip, 5.5 + s.h * 3, _stroke(Colors.white, 1.5));
    c.restore();
  }

  void _gauge(Canvas c, double x, double h, Color col, String label) {
    const top = 232.0, hh = 90.0;
    _text(c, 'ارتفاع', Offset(x, top - 12), 11, Colors.white70);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 8, top, 16, hh), const Radius.circular(6)),
        _fill(const Color(0x33FFFFFF)));
    final f = (h * 1.6).clamp(0.0, 1.0).toDouble() * hh;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 8, top + hh - f, 16, f), const Radius.circular(6)), _fill(col));
    _text(c, label, Offset(x, top + hh + 14), 13, col, bold: true);
  }

  @override
  void paint(Canvas c, Size size) {
    final beat = anim.value * tech.beats;
    final evs = tech.hits;
    c.save();
    c.scale(size.width / 600, size.height / 360);
    c.clipRect(const Rect.fromLTWH(0, 0, 600, 360));
    c.drawRect(const Rect.fromLTWH(0, 0, 600, 360), _fill(_woodDark));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 14, 560, 196), const Radius.circular(10)),
        _fill(const Color(0xFFB67F50)));
    c.drawRect(const Rect.fromLTWH(20, 14, 230, 196), _fill(const Color(0x33000000)));
    c.drawRect(const Rect.fromLTWH(330, 14, 80, 196), _fill(const Color(0x33FFD27A)));
    for (var j = 0; j < 9; j++) {
      final y = 34.0 + j * 19;
      c.drawLine(Offset(30, y), Offset(570, y), _stroke(j % 2 == 0 ? const Color(0xFFCBC7D1) : const Color(0xFFD3A965), 2));
      c.drawCircle(Offset(250, y), 3.5, _fill(const Color(0xFFEDE6D8)));
      c.drawCircle(Offset(410, y), 3.5, _fill(const Color(0xFFEDE6D8)));
      _text(c, _fa(9 - j), Offset(8, y), 10, Colors.white60);
    }
    const lab = Color(0xCC2E1A0E);
    _text(c, 'پشت خرک', const Offset(150, 24), 11, lab);
    _text(c, 'سفید', const Offset(290, 24), 11, lab);
    _text(c, 'زرد', const Offset(370, 24), 11, lab);

    // نشانه‌های مخصوص تکنیک
    if (tech.style == 1) {
      for (var k = 0; k < evs.length - 1; k++) {
        final a = _at(evs[k]), b = _at(evs[k + 1]);
        final live = beat >= evs[k].beat && beat < evs[k + 1].beat;
        final m = _lerp(a, b, .5);
        c.drawPath(
            Path()
              ..moveTo(a.dx, a.dy)
              ..quadraticBezierTo(m.dx + 22, m.dy - 8, b.dx, b.dy),
            _stroke(Color.fromRGBO(255, 190, 51, live ? 1 : .35), live ? 3.5 : 2.2)..style = PaintingStyle.stroke);
      }
    }
    if (tech.style == 4) {
      for (var k = 0; k < evs.length - 1; k++) {
        if (evs[k + 1].beat - evs[k].beat > .5) continue;
        final live = beat >= evs[k].beat && beat < evs[k + 1].beat;
        c.drawLine(_at(evs[k]), _at(evs[k + 1]), _stroke(Color.fromRGBO(255, 190, 51, live ? 1 : .3), live ? 4 : 2));
      }
    }
    for (final h in evs) {
      final dt = (beat - h.beat) % tech.beats;
      final at = _at(h);
      if (dt < .45) {
        final k = 1 - dt / .45;
        c.drawLine(Offset(30, at.dy), Offset(570, at.dy), _stroke(Color.fromRGBO(255, 190, 51, .85 * k), 4));
        if (tech.style == 3 && h.v >= .9) _text(c, '>', at + const Offset(26, -16), 22, Color.fromRGBO(255, 190, 51, k), bold: true);
      }
      if (tech.style == 2 && dt > .12 && dt < .5) {
        final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at + const Offset(0, 0), width: 16, height: 16), const Radius.circular(3));
        c.drawRRect(r, _fill(const Color(0xDDFFFFFF)));
        _text(c, 'خفه', at + const Offset(0, -17), 11, Colors.white, bold: true);
      }
    }
    if (tech.style == 5) {
      for (final a in evs.where((e) => e.hand == 0)) {
        for (final b in evs.where((e) => e.hand == 1 && (e.beat - a.beat).abs() < .01)) {
          final dt = (beat - a.beat) % tech.beats;
          if (dt < .6) {
            final k = 1 - dt / .6;
            c.drawLine(_at(a), _at(b), _stroke(Color.fromRGBO(255, 190, 51, k), 3));
          }
        }
      }
    }

    final sl = _state(1, beat), sr = _state(0, beat);
    _hand(c, 1, sl);
    _hand(c, 0, sr);
    for (final pair in [[sr, _rc], [sl, _lc]]) {
      final s = pair[0] as _HS;
      if (s.p < .3) {
        final k = 1 - s.p / .3;
        c.drawCircle(s.from, (8 + s.p * 100) * (.5 + .5 * s.v), _stroke((pair[1] as Color).withAlpha((200 * k * s.v).round()), 3));
      }
    }
    _gauge(c, 550, sr.h, _rc, 'راست');
    _gauge(c, 50, sl.h, _lc, 'چپ');
    c.restore();
  }

  @override
  bool shouldRepaint(TechPainter old) => old.tech != tech || old.bpm != bpm || old.photos != photos;
}

/// خط زمانی با نشانه‌های هر تکنیک
class _TimelinePainter extends CustomPainter {
  _TimelinePainter(this.anim, this.tech) : super(repaint: anim);
  final Animation<double> anim;
  final Tech tech;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 600, size.height / 64);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 600, 64), const Radius.circular(10)),
        _fill(const Color(0xFF1D1823)));
    double x(double b) => 40 + b / tech.beats * 540;
    final cur = (anim.value * tech.beats).floor();
    for (var hand = 0; hand < 2; hand++) {
      final y = 22.0 + hand * 22;
      final col = hand == 0 ? _rc : _lc;
      c.drawLine(Offset(40, y), Offset(580, y), _stroke(Colors.white24, 1.5));
      _text(c, hand == 0 ? 'راست' : 'چپ', Offset(20, y), 11, col, bold: true);
      for (final h in tech.hits.where((e) => e.hand == hand)) {
        c.drawCircle(Offset(x(h.beat), y), 2.5 + 5 * h.v, _fill(col));
        if (tech.style == 3 && h.v >= .9) _text(c, '>', Offset(x(h.beat), y - 11), 14, _gold, bold: true);
        if (tech.style == 2) c.drawCircle(Offset(x(h.beat), y - 10), 1.8, _fill(Colors.white));
      }
    }
    if (tech.style == 1) {
      for (var k = 0; k < tech.hits.length - 1; k++) {
        final x1 = x(tech.hits[k].beat), x2 = x(tech.hits[k + 1].beat);
        c.drawPath(
            Path()
              ..moveTo(x1, 12)
              ..quadraticBezierTo((x1 + x2) / 2, 2, x2, 12),
            _stroke(_gold, 1.4));
      }
    }
    for (var b = 0; b < tech.beats; b++) {
      _text(c, _fa(b + 1), Offset(x(b.toDouble()), 58), 9, b == cur ? _gold : Colors.white38, bold: b == cur);
    }
    final px = 40 + anim.value * 540;
    c.drawLine(Offset(px, 4), Offset(px, 52), _stroke(_gold, 2));
    c.restore();
  }

  @override
  bool shouldRepaint(_TimelinePainter old) => old.tech != tech;
}

// ---------------------------------------------------------------------------
// صفحه تکنیک‌ها
// ---------------------------------------------------------------------------

class TechniquePage extends StatefulWidget {
  const TechniquePage({super.key, required this.onPluck});

  /// row: 0 سیم زرد، 1 سیم سفید، 2 پشت خرک — note: ۰ تا ۶ — volume: ۰ تا ۱
  final void Function(int row, int note, [double volume]) onPluck;

  @override
  State<TechniquePage> createState() => _TechniquePageState();
}

class _TechniquePageState extends State<TechniquePage> with SingleTickerProviderStateMixin {
  static const _tabs = ['درس', 'نمونه و صدا', 'تمرین'];
  static const _speeds = [.25, .5, 1.0, 2.0];
  static const _speedNames = ['۰٫۲۵×', '۰٫۵×', '۱×', '۲×'];

  late final AnimationController ctl;
  int idx = 0, tab = 0;
  double speed = 1, bpm = 80, last = 0;
  bool playing = true, sound = true, loop = true;

  // تمرین تعاملی
  bool practice = false;
  final matched = <int>{};
  int taps = 0, hits = 0, lastRound = -1, bestRound = 0, roundTotal = 0;
  double sumMs = 0;
  String fb = '';
  Color fbCol = Colors.white70;

  bool handsReady = false;

  Tech get _t => _techs[idx];

  @override
  void initState() {
    super.initState();
    _HandPics.load().then((_) {
      if (mounted) setState(() => handsReady = _HandPics.right != null && _HandPics.left != null);
    });
    bpm = _t.bpm;
    ctl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..addListener(_tick)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && !loop && mounted) setState(() => playing = false);
      });
    _apply();
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  void _apply() {
    ctl.duration = Duration(milliseconds: (_t.beats * 60000 / bpm / speed).round());
    if (playing) {
      if (loop || practice) {
        ctl.repeat();
      } else {
        ctl.forward(from: ctl.value >= 1 ? 0 : ctl.value);
      }
    } else {
      ctl.stop();
    }
  }

  double _vol(TEv e) => (0.25 + 0.75 * e.v).clamp(0.0, 1.0).toDouble();

  void _tick() {
    final v = ctl.value;
    if (playing && sound && !practice) {
      final pb = last * _t.beats, nb = v * _t.beats;
      for (final h in _t.hits) {
        final hit = v >= last ? (pb < h.beat && h.beat <= nb) : (h.beat > pb || h.beat <= nb);
        if (hit) widget.onPluck(h.r, (h.i + 2) % 7, _vol(h));
      }
    }
    if (practice && v < last) {
      // پایان یک دور
      if (mounted) {
        setState(() {
          lastRound = matched.length;
          roundTotal = _t.hits.length;
          if (lastRound > bestRound) bestRound = lastRound;
          matched.clear();
        });
      }
    }
    last = v;
  }

  void _restart() {
    ctl.value = 0;
    last = 0;
    matched.clear();
    setState(() => playing = true);
    _apply();
  }

  void _toggle() {
    setState(() => playing = !playing);
    if (playing && ctl.value >= 1) {
      ctl.value = 0;
      last = 0;
    }
    _apply();
  }

  void _pick(int i) {
    setState(() {
      idx = i;
      bpm = _t.bpm;
      practice = false;
      _resetScore();
    });
    ctl.value = 0;
    last = 0;
    _apply();
  }

  void _resetScore() {
    matched.clear();
    taps = 0;
    hits = 0;
    lastRound = -1;
    bestRound = 0;
    sumMs = 0;
    fb = '';
  }

  void _setPractice(bool on) {
    setState(() {
      practice = on;
      _resetScore();
      if (on) playing = true;
    });
    ctl.value = 0;
    last = 0;
    _apply();
  }

  double _tol(int hand) {
    final xs = _t.hits.where((e) => e.hand == hand).map((e) => e.beat).toList()..sort();
    var gap = _t.beats;
    for (var k = 0; k < xs.length; k++) {
      final nx = k + 1 < xs.length ? xs[k + 1] : xs[0] + _t.beats;
      final g = nx - xs[k];
      if (g > .02 && g < gap) gap = g;
    }
    return min(.3, gap * .45);
  }

  void _tap(int hand) {
    if (!practice) {
      widget.onPluck(1, 6);
      return;
    }
    final beat = ctl.value * _t.beats;
    var best = -1;
    var bd = 1e9, bsd = 0.0;
    for (var k = 0; k < _t.hits.length; k++) {
      final e = _t.hits[k];
      if (e.hand != hand || matched.contains(k)) continue;
      var d = beat - e.beat;
      if (d > _t.beats / 2) d -= _t.beats;
      if (d < -_t.beats / 2) d += _t.beats;
      if (d.abs() < bd) {
        bd = d.abs();
        best = k;
        bsd = d;
      }
    }
    taps++;
    if (best >= 0 && bd <= _tol(hand)) {
      matched.add(best);
      hits++;
      final ms = bsd * 60000 / (bpm * speed);
      sumMs += ms.abs();
      if (ms.abs() < 45) {
        fb = 'دقیق ✓';
        fbCol = _ok;
      } else if (ms > 0) {
        fb = 'کمی دیر (${_fa(ms.abs().round())} میلی‌ثانیه)';
        fbCol = _gold;
      } else {
        fb = 'کمی زود (${_fa(ms.abs().round())} میلی‌ثانیه)';
        fbCol = _gold;
      }
      final e = _t.hits[best];
      widget.onPluck(e.r, (e.i + 2) % 7, _vol(e));
    } else {
      fb = 'خارج از ضرب';
      fbCol = _bad;
      widget.onPluck(1, 6, .3);
    }
    setState(() {});
  }

  // ----- ظاهر -----

  Widget _h(String s, {Color color = _gold}) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 6),
        child: Text(s, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      );

  Widget _b(String s, {String mark = '•', Color color = Colors.white}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$mark ', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          Expanded(child: Text(s, style: const TextStyle(fontSize: 14, height: 1.5))),
        ]),
      );

  List<Widget> _lesson() => [
        Text(_t.short, style: const TextStyle(fontSize: 14, height: 1.6)),
        if (_t.notation.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0x22FFBE33), borderRadius: BorderRadius.circular(8)),
            child: Text(_t.notation, style: const TextStyle(fontSize: 13, color: _gold)),
          ),
        _h('روش اجرا'),
        for (final s in _t.how) _b(s),
        _h('اشتباهات رایج', color: _bad),
        for (final s in _t.mistakes) _b(s, mark: '✗', color: _bad),
        const SizedBox(height: 4),
        const Text('تعریف‌ها و اصطلاحات ممکن است نزد استادان مختلف کمی متفاوت باشد.',
            style: TextStyle(fontSize: 11, color: Colors.white54)),
      ];

  List<Widget> _sample() => [
        const Text('نمونه با دو دست (آبی راست، نارنجی چپ) و صدا اجرا می‌شود.',
            style: TextStyle(fontSize: 13, color: Colors.white70)),
        if (_t.soundNote.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0x22FFBE33), borderRadius: BorderRadius.circular(8)),
            child: Text(_t.soundNote, style: const TextStyle(fontSize: 12, height: 1.5, color: _gold)),
          ),
        const SizedBox(height: 6),
        Text('سرعت: ${_fa(bpm.round())} ضرب در دقیقه'),
        Slider(
            value: bpm,
            min: 40,
            max: 160,
            onChanged: (v) {
              setState(() => bpm = v);
              _apply();
            }),
        const Text('سرعت پخش', style: TextStyle(color: Colors.white70)),
        Wrap(spacing: 4, children: [
          for (var i = 0; i < _speeds.length; i++)
            ChoiceChip(
              label: Text(_speedNames[i]),
              selected: speed == _speeds[i],
              visualDensity: VisualDensity.compact,
              onSelected: (_) {
                setState(() => speed = _speeds[i]);
                _apply();
              },
            ),
        ]),
        SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('صدا'),
            value: sound,
            onChanged: (v) => setState(() => sound = v)),
        SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('تکرار پیوسته'),
            value: loop,
            onChanged: (v) {
              setState(() => loop = v);
              _apply();
            }),
      ];

  Widget _pad(int hand) => Expanded(
        child: Listener(
          onPointerDown: (_) => _tap(hand),
          child: Container(
            height: 70,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: (hand == 0 ? _rc : _lc).withAlpha(practice ? 220 : 90),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(hand == 0 ? 'دست راست' : 'دست چپ',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
          ),
        ),
      );

  List<Widget> _practice() => [
        _h('تمرین‌ها'),
        for (var i = 0; i < _t.exercises.length; i++) _b(_t.exercises[i], mark: _fa(i + 1)),
        const Divider(),
        _h('تمرین تعاملی'),
        const Text('الگو را روی صفحه ببینید و ضربه‌ها را با دو دکمه‌ی زیر و روی ضرب بزنید. هر ضربه‌ی درست صدای همان سیم را می‌دهد.',
            style: TextStyle(fontSize: 13, height: 1.5, color: Colors.white70)),
        const SizedBox(height: 6),
        Row(children: [
          FilledButton.icon(
            onPressed: () => _setPractice(!practice),
            icon: Icon(practice ? Icons.stop : Icons.play_arrow),
            label: Text(practice ? 'پایان تمرین' : 'شروع تمرین'),
          ),
          const SizedBox(width: 8),
          Text('سرعت ${_fa(bpm.round())}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ]),
        Slider(
            value: bpm,
            min: 40,
            max: 160,
            onChanged: (v) {
              setState(() => bpm = v);
              _apply();
            }),
        Row(children: [_pad(1), _pad(0)]),
        const SizedBox(height: 8),
        if (practice) ...[
          Text(fb.isEmpty ? 'منتظر ضربه‌ی شما...' : fb, style: TextStyle(fontSize: 15, color: fbCol, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('ضربه‌های درست: ${_fa(hits)} از ${_fa(taps)} ضربه', style: const TextStyle(fontSize: 13)),
          if (hits > 0) Text('میانگین انحراف: ${_fa((sumMs / hits).round())} میلی‌ثانیه', style: const TextStyle(fontSize: 13)),
          if (lastRound >= 0)
            Text('دور قبل: ${_fa(lastRound)} از ${_fa(roundTotal)} • بهترین: ${_fa(bestRound)}',
                style: const TextStyle(fontSize: 13, color: _gold)),
          const Text('اگر سخت است، از تب «نمونه و صدا» سرعت را کم کنید.', style: TextStyle(fontSize: 11, color: Colors.white54)),
        ],
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF131017),
        body: SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(tooltip: 'بازگشت', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_forward)),
              const Text('تکنیک‌ها', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (var i = 0; i < _techs.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(_techs[i].name, style: const TextStyle(fontSize: 13)),
                          selected: idx == i,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => _pick(i),
                        ),
                      ),
                  ]),
                ),
              ),
            ]),
            Expanded(
              child: Row(children: [
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                    child: Column(children: [
                      Expanded(
                        child: Center(
                          child: Container(
                            decoration: BoxDecoration(
                                border: Border.all(color: practice ? _gold : Colors.white24, width: 2),
                                borderRadius: BorderRadius.circular(12)),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: AspectRatio(
                                aspectRatio: 600 / 360,
                                child: CustomPaint(painter: TechPainter(anim: ctl, tech: _t, bpm: bpm, photos: handsReady)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SizedBox(
                            height: 48, width: double.infinity, child: CustomPaint(painter: _TimelinePainter(ctl, _t))),
                      ),
                      Row(children: [
                        IconButton(tooltip: 'از اول', onPressed: _restart, icon: const Icon(Icons.replay)),
                        IconButton(
                            tooltip: playing ? 'توقف' : 'پخش',
                            onPressed: _toggle,
                            icon: Icon(playing ? Icons.pause_circle : Icons.play_circle, color: _gold, size: 32)),
                        Expanded(
                          child: AnimatedBuilder(
                            animation: ctl,
                            builder: (_, __) => Slider(
                              value: ctl.value.clamp(0.0, 1.0).toDouble(),
                              onChanged: (v) {
                                playing = false;
                                ctl.value = v;
                                last = v;
                                setState(() {});
                              },
                            ),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      Row(children: [
                        Text(_t.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _gold)),
                        const Spacer(),
                        for (var i = 0; i < _tabs.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: ChoiceChip(
                              label: Text(_tabs[i], style: const TextStyle(fontSize: 12)),
                              selected: tab == i,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) {
                                setState(() => tab = i);
                                if (i != 2 && practice) _setPractice(false);
                              },
                            ),
                          ),
                      ]),
                      const Divider(height: 10),
                      Expanded(child: ListView(children: tab == 0 ? _lesson() : (tab == 1 ? _sample() : _practice()))),
                    ]),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      );
}
