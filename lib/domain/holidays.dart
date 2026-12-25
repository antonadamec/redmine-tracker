import 'format.dart';

/// Veľkonočná nedeľa (gregoriánsky kalendár, Meeusov algoritmus).
DateTime easterSunday(int y) {
  final a = y % 19, b = y ~/ 100, c = y % 100;
  final d = b ~/ 4, e = b % 4, g = (8 * b + 13) ~/ 25;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final n = h + l - 7 * m + 114;
  return DateTime.utc(y, n ~/ 31, n % 31 + 1);
}

/// Slovenské dni pracovného pokoja. Sú tu len dni, keď sa naozaj nepracuje:
/// 1. september je pracovný od roku 2024, 17. november od roku 2025
/// a 8. máj s 15. septembrom boli pracovné iba v roku 2026.
Map<DateTime, String> slovakHolidays(int y) {
  final easter = easterSunday(y);
  return {
    DateTime.utc(y): 'Deň vzniku SR',
    DateTime.utc(y, 1, 6): 'Zjavenie Pána',
    addDays(easter, -2): 'Veľký piatok',
    addDays(easter, 1): 'Veľkonočný pondelok',
    DateTime.utc(y, 5): 'Sviatok práce',
    if (y != 2026) DateTime.utc(y, 5, 8): 'Deň víťazstva nad fašizmom',
    DateTime.utc(y, 7, 5): 'Sviatok sv. Cyrila a Metoda',
    DateTime.utc(y, 8, 29): 'Výročie SNP',
    if (y < 2024) DateTime.utc(y, 9): 'Deň Ústavy SR',
    if (y != 2026) DateTime.utc(y, 9, 15): 'Sedembolestná Panna Mária',
    DateTime.utc(y, 11): 'Sviatok všetkých svätých',
    if (y < 2025) DateTime.utc(y, 11, 17): 'Deň boja za slobodu',
    DateTime.utc(y, 12, 24): 'Štedrý deň',
    DateTime.utc(y, 12, 25): '1. sviatok vianočný',
    DateTime.utc(y, 12, 26): '2. sviatok vianočný',
  };
}
