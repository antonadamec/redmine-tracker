import 'dart:math';

import 'format.dart';
import 'models.dart';

class AbsencePart {
  const AbsencePart(this.name, this.minutes, this.effect);
  final String name;

  /// null = celý deň
  final int? minutes;
  final AbsenceEffect effect;
}

/// Vyhodnotený jeden deň.
class DayBalance {
  const DayBalance({
    required this.day,
    required this.baseFund,
    required this.fund,
    required this.worked,
    required this.credited,
    this.holiday,
    this.absences = const [],
  });

  final DateTime day;

  /// Fond podľa rozvrhu a sviatkov, ešte bez neprítomností.
  final int baseFund;

  /// Fond po odpočítaní neprítomností, ktoré ho znižujú.
  final int fund;
  final int worked;

  /// Neprítomnosť započítaná ako odpracovaná.
  final int credited;
  final String? holiday;

  /// Neprítomnosti s dopočítanými minútami.
  final List<AbsencePart> absences;

  int get balance => worked + credited - fund;
  int get remaining => max(0, -balance);
}

DayBalance evaluateDay({
  required DateTime day,
  required int scheduledFund,
  required int worked,
  String? holiday,
  List<AbsencePart> absences = const [],
}) {
  final base = holiday != null ? 0 : scheduledFund;
  // Neprítomnosti spolu nemôžu presiahnuť fond dňa. Dovolenka cez víkend
  // alebo sviatok preto nič nepridá.
  var left = base, credited = 0, reduced = 0;
  final parts = <AbsencePart>[];
  for (final a in absences) {
    final m = min(left, a.minutes ?? base);
    left -= m;
    if (a.effect == AbsenceEffect.worked) credited += m;
    if (a.effect == AbsenceEffect.reducesFund) reduced += m;
    parts.add(AbsencePart(a.name, m, a.effect));
  }
  return DayBalance(
    day: day,
    baseFund: base,
    fund: base - reduced,
    worked: worked,
    credited: credited,
    holiday: holiday,
    absences: parts,
  );
}

/// Súčty za mesiac. Zostatok je z uzavretých dní (do včera), dnešok sa ráta
/// zvlášť, aby sa ráno nezačínalo v mínuse.
class MonthBalance {
  MonthBalance(this.days, DateTime today, {this.carried = 0}) {
    for (final d in days) {
      fund += d.fund;
      worked += d.worked;
      final future = d.day.isAfter(today);
      if (future) {
        plannedAbsence += d.credited;
      } else {
        creditedAbsence += d.credited;
      }
      if (d.day.isBefore(today)) closed += d.balance;
    }
  }

  final List<DayBalance> days;

  /// Prenesené z predošlých mesiacov.
  final int carried;
  int closed = 0;
  int fund = 0;
  int worked = 0;
  int creditedAbsence = 0;
  int plannedAbsence = 0;

  int get balance => carried + closed;
  int get remaining => max(0, fund - worked - creditedAbsence - plannedAbsence);

  /// Deň, ku ktorému zostatok platí, alebo null, ak ešte žiaden neskončil.
  DateTime? balanceDay(DateTime today) {
    if (days.isEmpty || !days.first.day.isBefore(today)) return null;
    final last = days.last.day;
    return last.isBefore(today) ? last : addDays(today, -1);
  }
}
