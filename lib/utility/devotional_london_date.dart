/// Europe/London calendar dates for the church reading plan.
///
/// Stored plan days use `yyyy-MM-dd` in this named timezone. The late-log
/// window is today plus the previous 7 London dates. Journal and progress
/// writes use the same window in `firestore.rules`.
class DevotionalLondonDate {
  DevotionalLondonDate._();

  static const String timezoneName = 'Europe/London';
  static const int lateWindowDays = 7;

  /// Collapsed **Recent days** preview on the writing page.
  static const int recentPreviewCount = 3;

  static final RegExp isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// London calendar date of [instant] as `yyyy-MM-dd`.
  static String todayIso([DateTime? instant]) {
    final wall = londonWall(instant ?? DateTime.now());
    return format(wall.year, wall.month, wall.day);
  }

  /// Naive London wall-clock fields of [instant].
  static DateTime londonWall(final DateTime instant) {
    final utc = instant.toUtc();
    final shifted = utc.add(Duration(hours: isLondonBst(utc) ? 1 : 0));
    return DateTime(shifted.year, shifted.month, shifted.day, shifted.hour,
        shifted.minute, shifted.second);
  }

  static bool isLondonBst(final DateTime utcInstant) {
    final utc = utcInstant.toUtc();
    final start = _lastSundayUtc(utc.year, 3);
    final end = _lastSundayUtc(utc.year, 10);
    return !utc.isBefore(start) && utc.isBefore(end);
  }

  static DateTime _lastSundayUtc(final int year, final int month) {
    final lastDay = DateTime.utc(year, month + 1, 0);
    final sunday = lastDay.subtract(Duration(days: lastDay.weekday % 7));
    return DateTime.utc(sunday.year, sunday.month, sunday.day, 1);
  }

  static String format(final int year, final int month, final int day) {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseIso(final String raw) {
    final value = raw.trim();
    if (!isoDatePattern.hasMatch(value)) return null;
    final year = int.parse(value.substring(0, 4));
    final month = int.parse(value.substring(5, 7));
    final day = int.parse(value.substring(8, 10));
    final parsed = DateTime.utc(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  static String addDays(final String iso, final int days) {
    final parsed = parseIso(iso);
    if (parsed == null) return iso;
    final next = parsed.add(Duration(days: days));
    return format(next.year, next.month, next.day);
  }

  static int daysBetween(final String fromIso, final String toIso) {
    final from = parseIso(fromIso);
    final to = parseIso(toIso);
    if (from == null || to == null) return 0;
    return to.difference(from).inDays;
  }

  /// Today and the previous [lateWindowDays] London dates, newest first.
  static List<String> recentWindow({String? today}) {
    final end = today ?? todayIso();
    return [
      for (var i = 0; i <= lateWindowDays; i++) addDays(end, -i),
    ];
  }

  /// Writing-page **Recent days**. Collapsed shows [recentPreviewCount] dates;
  /// expanded shows the full late-log window.
  static List<String> recentPreview({
    String? today,
    required bool expanded,
  }) {
    final window = recentWindow(today: today);
    if (expanded || window.length <= recentPreviewCount) return window;
    return window.take(recentPreviewCount).toList();
  }

  /// True when [date] is in the late-log window but hidden by the collapsed preview.
  static bool recentPreviewHides(String date, {String? today}) {
    if (!inLateWindow(date, today: today)) return false;
    return !recentPreview(today: today, expanded: false).contains(date);
  }

  static bool inLateWindow(final String date, {String? today}) {
    final end = today ?? todayIso();
    if (parseIso(date) == null) return false;
    final delta = daysBetween(date, end);
    return delta >= 0 && delta <= lateWindowDays;
  }
}
