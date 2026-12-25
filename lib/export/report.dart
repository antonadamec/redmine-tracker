import '../domain/format.dart';
import '../domain/models.dart';
import '../services/app_controller.dart';

/// Čo sa má exportovať. Žije, kým beží appka, aby výber prežil prechod na inú
/// obrazovku.
class ExportFilter {
  /// null = aktuálny mesiac
  DateTime? month;

  /// true = všetky úlohy okrem [excluded], false = len [selected]
  bool all = true;
  Set<IssueRef> selected = {}, excluded = {};

  bool includes(IssueRef issue) =>
      all ? !excluded.contains(issue) : selected.contains(issue);

  String get label {
    String names(Set<IssueRef> s) => s.map((i) => i.label).join(', ');
    return !all
        ? 'Vybrané úlohy: ${names(selected)}'
        : excluded.isEmpty
        ? 'Všetky úlohy'
        : 'Všetky úlohy okrem: ${names(excluded)}';
  }
}

/// Jeden záznam výkazu.
class ReportRow {
  const ReportRow({
    required this.day,
    required this.minutes,
    required this.hours,
    required this.issue,
    required this.activity,
    required this.comment,
    required this.state,
    required this.sent,
    this.from,
    this.to,
  });

  factory ReportRow.of(DayRow r) {
    final e = r.entry, t = r.tracked;
    var from = e == null ? t?.from : minuteOfDay(e.startAt, r.day);
    var to = e?.endAt == null ? t?.to : minuteOfDay(e!.endAt!, r.day);
    // Komu v Redmine zmenili dĺžku alebo deň, tomu už pôvodný čas nesedí.
    // Minúta navyše je zaokrúhlenie hodín na stotiny.
    if (from != null && to != null && (to - from - r.minutes).abs() > 1) {
      from = to = null;
    }
    return ReportRow(
      day: r.day,
      from: from,
      to: to,
      minutes: r.minutes,
      hours: r.remote?.hours ?? redmineHours(r.minutes),
      issue: r.issue,
      activity: r.activity,
      comment: r.comment.trim(),
      sent: r.locked,
      state: switch (r.state) {
        RowState.sent => 'Odoslané',
        RowState.external => 'Z Redmine',
        RowState.failed => 'Neodoslané',
        RowState.verifying => 'Overuje sa',
        _ => 'Na odoslanie',
      },
    );
  }

  final DateTime day;

  /// Minúty od polnoci, null = Redmine pozná len trvanie. Koniec po polnoci je
  /// viac ako 1440.
  final int? from, to;
  final int minutes;

  /// Hodiny tak, ako sú alebo budú v Redmine.
  final double hours;
  final IssueRef issue;
  final String activity, comment, state;

  /// Už je v Redmine.
  final bool sent;
}

/// Koniec ako čas dňa: polnoc na konci dňa je 24:00, po nej sa ráta od nuly.
int endOfDayMinute(int to) => to > 1440 ? to - 1440 : to;

typedef IssueTotal = ({IssueRef issue, int minutes, double hours});

/// Výkaz za jeden mesiac. Každý čas je v ňom raz, aj keď ho pozná appka aj
/// Redmine.
class MonthReport {
  MonthReport._(this.month, this.filterLabel, this.person, this._source)
    : rows = [for (final r in _source) ReportRow.of(r)];

  factory MonthReport.of(
    AppController app,
    DateTime month,
    ExportFilter filter,
  ) {
    final rows = <DayRow>[];
    var running = 0, duplicates = 0, missing = 0;
    for (var i = 0; i < daysInMonth(month); i++) {
      for (final r in app.rowsFor(addDays(month, i))) {
        if (!filter.includes(r.issue)) continue;
        if (r.state == RowState.running) {
          running = 1;
        } else if (r.state == RowState.duplicate) {
          duplicates++;
        } else if (r.missing) {
          missing++;
        } else {
          rows.add(r);
        }
      }
    }
    return MonthReport._(month, filter.label, app.me?.name ?? '', rows)
      ..running = running > 0
      ..duplicates = duplicates
      ..missing = missing;
  }

  final DateTime month;
  final String filterLabel, person;
  final List<DayRow> _source;
  final List<ReportRow> rows;

  /// Vynechané: bežiaci časovač, možné duplicity a zmazané v Redmine.
  bool running = false;
  int duplicates = 0, missing = 0;

  Iterable<DayRow> get source => _source;

  String get title => '${months[month.month - 1]} ${month.year}';
  int get minutes => rows.fold(0, (s, r) => s + r.minutes);
  double get hours => rows.fold(0, (s, r) => s + r.hours);
  int get unsentMinutes =>
      rows.where((r) => !r.sent).fold(0, (s, r) => s + r.minutes);

  /// Súčty podľa úloh, najviac času hore.
  late final List<IssueTotal> byIssue = () {
    final groups = <IssueRef, List<ReportRow>>{};
    for (final r in rows) {
      (groups[r.issue] ??= []).add(r);
    }
    return [
      for (final MapEntry(key: issue, value: rows) in groups.entries)
        (
          issue: issue,
          minutes: rows.fold(0, (s, r) => s + r.minutes),
          hours: rows.fold(0.0, (s, r) => s + r.hours),
        ),
    ]..sort((a, b) {
      final c = b.minutes.compareTo(a.minutes);
      return c != 0 ? c : a.issue.id.compareTo(b.issue.id);
    });
  }();

  Map<DateTime, List<ReportRow>> get byDay {
    final days = <DateTime, List<ReportRow>>{};
    for (final r in rows) {
      (days[r.day] ??= []).add(r);
    }
    return days;
  }
}
