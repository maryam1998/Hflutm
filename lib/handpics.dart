import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// عکس‌های واقعی دست (assets/media) برای جایگزینی دست‌های نقاشی‌شده.
///
/// • hand_r.png / hand_l.png : دست راست/چپ از بالا (مضراب رو به بالا، ساعد پایین)
/// • side_arm.png / side_hand.png : نمای کنار؛ ساعد و کف‌دست جدا از هم‌اند تا
///   کف‌دست بتواند حول مچ بچرخد و ساعد ثابت بماند.
///
/// تا وقتی عکس‌ها بارگذاری نشده‌اند (یا اگر نشدند) نقاش‌ها همان نقاشی قبلی را نشان می‌دهند.
class RealHands {
  RealHands._();

  static ui.Image? right, left, arm, hand;

  /// با هر بار بارگذاری عدد زیاد می‌شود تا نقاش‌ها دوباره بکشند
  static final ValueNotifier<int> ready = ValueNotifier<int>(0);
  static Future<void>? _loading;

  static bool get hasTop => right != null && left != null;
  static bool get hasSide => arm != null && hand != null;

  static Future<void> load() => _loading ??= _go();

  static Future<ui.Image?> _decode(String path) async {
    try {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _go() async {
    right = await _decode('assets/media/hand_r.png');
    left = await _decode('assets/media/hand_l.png');
    arm = await _decode('assets/media/side_arm.png');
    hand = await _decode('assets/media/side_hand.png');
    ready.value++;
  }

  static Offset _rot(Offset v, double a) => Offset(v.dx * cos(a) - v.dy * sin(a), v.dx * sin(a) + v.dy * cos(a));

  // ---------------------------------------------------------------------
  // نمای بالا: نقاط روی hand_r.png (پیکسل). دست چپ آینهٔ همین عکس است.
  // ---------------------------------------------------------------------
  static const topTip = Offset(10, 0); // نوک مضراب
  static const topShaft = Offset(16, 60); // وسط تیغهٔ مضراب
  static const topGrip = Offset(30, 135); // جای گرفتن مضراب
  static const topThumb = Offset(30, 158); // شست
  static const topWrist = Offset(95, 250); // مچ
  static const topFore = Offset(118, 290); // وسط ساعد
  static const topEnd = Offset(134.5, 325); // انتهای ساعد
  static const topMallet = 1.44; // زاویهٔ تیغهٔ مضراب در عکس (رادیان، از محور x)

  /// نقطهٔ [p] (مختصات دست راست) را برای دست راست یا چپ برمی‌گرداند
  static Offset topAt(bool leftHand, Offset p) => leftHand ? Offset(173 - p.dx, p.dy) : p;

  /// دست را طوری می‌کشد که نوک مضراب روی [tip] باشد؛ [rot] چرخش حول نوک و [k] مقیاس.
  /// تابعی برمی‌گرداند که نقطه‌های عکس (مختصات دست راست) را به بوم تبدیل می‌کند.
  static Offset Function(Offset) paintTop(Canvas c,
      {required bool leftHand,
      required Offset tip,
      required double rot,
      double k = .8,
      double lift = 0,
      bool shadow = true}) {
    final img = leftHand ? left! : right!;
    final tipN = topAt(leftHand, topTip);

    void draw(Paint paint) {
      c.save();
      c.translate(tip.dx, tip.dy);
      c.rotate(rot);
      c.scale(k);
      c.translate(-tipN.dx, -tipN.dy);
      c.drawImage(img, Offset.zero, paint);
      c.restore();
    }

    if (shadow) {
      c.save();
      c.translate(6 + 22 * lift, 8 + 26 * lift);
      draw(Paint()
        ..filterQuality = FilterQuality.high
        ..colorFilter = const ColorFilter.mode(Color(0x55000000), BlendMode.srcIn)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 + 5 * lift));
      c.restore();
    }
    draw(Paint()..filterQuality = FilterQuality.high);
    return (Offset n) => tip + _rot(topAt(leftHand, n) - tipN, rot) * k;
  }

  // ---------------------------------------------------------------------
  // نمای کنار: نقاط روی side_arm.png / side_hand.png (هر دو ۲۷۶×۱۸۰ و هم‌اندازه)
  // ---------------------------------------------------------------------
  static const sidePivot = Offset(102, 88); // مچ (محور چرخش)
  static const sideTip = Offset(254, 150); // سر مضراب
  static const sideTop = Offset(207, 68); // بالای مضراب (حلقه)
  static const sideGrip = Offset(212, 100); // جای انگشت‌ها روی مضراب
  static const sideArmEnd = Offset(14, 62); // انتهای ساعد (سمت آرنج)
  static const sideArmMid = Offset(55, 72); // وسط ساعد
  static const sideCuff = Offset(34, 66); // جای سر آستین
  static const sideMallet = 1.0508; // زاویهٔ مضراب با افق در عکس (رادیان)

  /// نقطهٔ [n] از عکس نمای کنار روی بوم، وقتی مچ روی [wrist] و تکه به اندازهٔ [rot] چرخیده است
  static Offset sideAt(Offset wrist, double rot, double k, Offset n) => wrist + _rot(n - sidePivot, rot) * k;

  /// ساعد با چرخش [armRot] و کف‌دست با چرخش [handRot]، هر دو حول مچ
  static void paintSide(Canvas c,
      {required Offset wrist,
      required double armRot,
      required double handRot,
      double k = 1.15,
      int alpha = 255,
      bool drawArm = true}) {
    final paint = Paint()
      ..filterQuality = FilterQuality.high
      ..color = Color.fromARGB(alpha, 255, 255, 255);

    void piece(ui.Image img, double rot) {
      c.save();
      c.translate(wrist.dx, wrist.dy);
      c.rotate(rot);
      c.scale(k);
      c.translate(-sidePivot.dx, -sidePivot.dy);
      c.drawImage(img, Offset.zero, paint);
      c.restore();
    }

    if (drawArm) piece(arm!, armRot);
    piece(hand!, handRot);
  }
}
