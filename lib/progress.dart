import 'package:shared_preferences/shared_preferences.dart';

/// Best practice score per lesson plus a short history.
class Progress {
  static Future<void> save(String id, int score) async {
    final p = await SharedPreferences.getInstance();
    if (score > (p.getInt('score_$id') ?? 0)) await p.setInt('score_$id', score);
    final h = p.getStringList('history') ?? [];
    h.insert(0, '${DateTime.now().toString().substring(0, 10)}|$id|$score');
    await p.setStringList('history', h.take(50).toList());
  }

  static String level(int passed, int average) {
    if (passed >= 8 && average >= 80) return 'پیشرفته';
    if (passed >= 6 && average >= 70) return 'متوسط';
    if (passed >= 3) return 'مقدماتی';
    return 'مبتدی';
  }
}
