/// Dni sú v celej appke `DateTime.utc(rok, mesiac, deň)`, aby ich neposúval
/// letný čas. Okamihy (začiatok a koniec záznamu) sú lokálne `DateTime`.
library;

DateTime dayOf(DateTime t) => DateTime.utc(t.year, t.month, t.day);
DateTime addDays(DateTime day, int n) =>
    DateTime.utc(day.year, day.month, day.day + n);
DateTime monthOf(DateTime d) => DateTime.utc(d.year, d.month);
DateTime addMonths(DateTime month, int n) =>
    DateTime.utc(month.year, month.month + n);
DateTime mondayOf(DateTime day) => addDays(day, 1 - day.weekday);
int daysInMonth(DateTime month) =>
    DateTime.utc(month.year, month.month + 1, 0).day;

String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

DateTime parseIsoDay(String s) {
  final p = s.substring(0, 10).split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

/// Lokálna polnoc, ktorou sa deň začína.
DateTime startOfDay(DateTime day) => DateTime(day.year, day.month, day.day);

/// Minúty na hodinách od začiatku dňa [day], cez polnoc orezané na 0 až 1440.
int minuteOfDay(DateTime t, DateTime day) => dayOf(t).isBefore(day)
    ? 0
    : dayOf(t).isAfter(day)
    ? 1440
    : t.hour * 60 + t.minute;

DateTime atMinute(DateTime day, int minute) =>
    DateTime(day.year, day.month, day.day, 0, minute);

DateTime truncateToMinute(DateTime t) =>
    DateTime(t.year, t.month, t.day, t.hour, t.minute);

String _two(int n) => n.toString().padLeft(2, '0');

/// 95 -> 1:35
String hm(int minutes) => '${minutes ~/ 60}:${_two(minutes.remainder(60))}';

/// 20 -> +0:20, -20 -> −0:20
String signedHm(int minutes) {
  final s = hm(minutes.abs());
  return minutes == 0 ? s : '${minutes < 0 ? '−' : '+'}$s';
}

String hms(Duration d) {
  final s = d.isNegative ? 0 : d.inSeconds;
  return '${s ~/ 3600}:${_two(s ~/ 60 % 60)}:${_two(s % 60)}';
}

String clock(DateTime t) => '${t.hour}:${_two(t.minute)}';
String skDate(DateTime d) => '${d.day}. ${d.month}. ${d.year}';

/// Hodiny tak, ako idú do Redmine (dve desatinné miesta).
double redmineHours(int minutes) => (minutes / 60 * 100).round() / 100;
String decimalHours(double hours) =>
    hours.toStringAsFixed(2).replaceAll('.', ',');

/// Trvanie: `1:35`, `1,5`, `1.5` aj `45m`. Vráti minúty alebo null.
int? parseDuration(String input) {
  final s = input.trim().toLowerCase().replaceAll(',', '.');
  final colon = RegExp(r'^(\d{1,3}):([0-5]?\d)$').firstMatch(s);
  if (colon != null) {
    return int.parse(colon[1]!) * 60 + int.parse(colon[2]!);
  }
  final min = RegExp(r'^(\d{1,4})\s*(m|min)$').firstMatch(s);
  if (min != null) return int.parse(min[1]!);
  final dec = RegExp(r'^(\d{1,3}(?:\.\d+)?)\s*h?$').firstMatch(s);
  return dec == null ? null : (double.parse(dec[1]!) * 60).round();
}

/// Čas dňa `9:05`, `9.05` alebo `9`. Vráti minúty od polnoci alebo null.
int? parseClock(String input) {
  final m = RegExp(r'^(\d{1,2})(?:[:.](\d{2})?)?$').firstMatch(input.trim());
  if (m == null) return null;
  final h = int.parse(m[1]!), min = int.parse(m[2] ?? '0');
  if (min > 59 || h > 24 || (h == 24 && min > 0)) return null;
  return h * 60 + min;
}

/// Koniec v minútach od polnoci dňa, keď záznam začal. Koniec pred začiatkom
/// je nasledujúci deň, `0:00` je polnoc na konci dňa.
int endAfter(int from, int to) => to < from ? to + 1440 : to;

/// Dátum `16. 12. 2026` (medzery nie sú povinné).
DateTime? parseSkDate(String input) {
  final m = RegExp(r'^(\d{1,2})\.\s*(\d{1,2})\.\s*(\d{4})$')
      .firstMatch(input.trim());
  if (m == null) return null;
  final d = DateTime.utc(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
  return d.day == int.parse(m[1]!) && d.month == int.parse(m[2]!) ? d : null;
}

const weekdays = [
  'Pondelok', 'Utorok', 'Streda', 'Štvrtok', 'Piatok', 'Sobota', 'Nedeľa', //
];
const weekdaysShort = ['Po', 'Ut', 'St', 'Št', 'Pi', 'So', 'Ne'];
const months = [
  'Január', 'Február', 'Marec', 'Apríl', 'Máj', 'Jún', 'Júl', 'August', //
  'September', 'Október', 'November', 'December',
];
const monthsGenitive = [
  'januára', 'februára', 'marca', 'apríla', 'mája', 'júna', 'júla', //
  'augusta', 'septembra', 'októbra', 'novembra', 'decembra',
];

String longDay(DateTime d) =>
    '${weekdays[d.weekday - 1]} ${d.day}. ${monthsGenitive[d.month - 1]}';

/// Skráti text na [length] znakov.
String cut(String s, int length) => s.length <= length
    ? s
    : '${String.fromCharCodes(s.runes.take(length - 1))}…';

/// Slovenské tvary: 1 záznam, 2 záznamy, 5 záznamov.
String plural(int n, String one, String few, String many) =>
    '$n ${n == 1
        ? one
        : n >= 2 && n <= 4
        ? few
        : many}';
String entriesCount(int n) => plural(n, 'záznam', 'záznamy', 'záznamov');
