import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/domain/balance.dart';
import 'package:redmine_tracker/domain/format.dart';
import 'package:redmine_tracker/domain/holidays.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/domain/tracker_comment.dart';
import 'package:redmine_tracker/redmine/redmine_client.dart';

void main() {
  DateTime d(int m, int day, [int y = 2026]) => DateTime.utc(y, m, day);

  test('čas z komentára doterajšieho trackera', () {
    (String, int, int)? parse(String s) {
      final t = TrackerComment.parse(s);
      return t == null ? null : (t.text, t.from, t.to);
    }

    expect(parse('rmapp:Ukážka práce;12:28:00-15:40:00'), (
      'Ukážka práce',
      12 * 60 + 28,
      15 * 60 + 40,
    ));
    expect(parse('rmapp:prvé; druhé;08:07:00-11:12:00')?.$1, 'prvé; druhé');
    expect(parse('rmapp:;8:00-9:00'), ('', 480, 540));
    expect(parse('rmapp:cez polnoc;23:30:00-00:30:00')?.$3, 1470);
    for (final plain in ['', 'Porada 8:00-9:00', 'rmapp:bez času']) {
      expect(parse(plain), isNull);
    }
  });

  test('viac stavov vo filtri', () {
    String toggle(String from, String value) =>
        IssueFilter(status: from).toggleStatus(value);
    expect(toggle('open', '1'), '1');
    expect(toggle('1', '3'), '1|3');
    expect(toggle('1|3', '1'), '3');
    expect(toggle('3', '3'), 'open');
    expect(toggle('1|3', 'closed'), 'closed');
  });

  test('formáty', () {
    expect(hm(95), '1:35');
    expect(signedHm(-20), '−0:20');
    expect(signedHm(0), '0:00');
    expect(parseDuration('1:35'), 95);
    expect(parseDuration('1,5'), 90);
    expect(parseDuration('45m'), 45);
    expect(parseDuration('1:75'), isNull);
    expect(parseDuration('x'), isNull);
    expect(parseClock('9:05'), 545);
    expect(parseClock('9'), 540);
    expect(parseClock('24:00'), 1440);
    expect(parseClock('24:01'), isNull);
    expect(parseSkDate('16.12.2026'), d(12, 16));
    expect(parseSkDate('31. 2. 2026'), isNull);
    expect(entriesCount(1), '1 záznam');
    expect(entriesCount(3), '3 záznamy');
    expect(entriesCount(5), '5 záznamov');
  });

  test('hodiny pre Redmine sa vrátia späť na rovnaké minúty', () {
    for (var m = 1; m <= 24 * 60; m++) {
      expect((redmineHours(m) * 60).round(), m);
    }
  });

  group('sviatky', () {
    test('Veľká noc', () {
      expect(easterSunday(2024), d(3, 31, 2024));
      expect(easterSunday(2026), d(4, 5));
      expect(easterSunday(2027), d(3, 28, 2027));
    });
    test('pracovné sviatky podľa roka', () {
      final a = slovakHolidays(2026), b = slovakHolidays(2027);
      expect(a.containsKey(d(4, 3)), isTrue);
      expect(a.containsKey(d(4, 6)), isTrue);
      for (final x in [d(5, 8), d(9, 1), d(9, 15), d(11, 17)]) {
        expect(a.containsKey(x), isFalse, reason: isoDay(x));
      }
      expect(b.containsKey(d(5, 8, 2027)), isTrue);
      expect(b.containsKey(d(9, 15, 2027)), isTrue);
      expect(b.containsKey(d(11, 17, 2027)), isFalse);
    });
  });

  group('zostatok dňa', () {
    DayBalance day(
      int worked, {
      int fund = 480,
      String? holiday,
      List<AbsencePart> absences = const [],
    }) => evaluateDay(
      day: d(12, 10),
      scheduledFund: fund,
      worked: worked,
      holiday: holiday,
      absences: absences,
    );
    AbsencePart part(int? m, AbsenceEffect e) => AbsencePart('x', m, e);

    test('bez neprítomnosti', () {
      expect(day(500).balance, 20);
      expect(day(380).balance, -100);
      expect(day(380).remaining, 100);
    });
    test('sviatok a víkend: všetko je navyše', () {
      expect(day(60, holiday: 'Štedrý deň').balance, 60);
      expect(day(60, fund: 0).balance, 60);
    });
    test('lekár a dovolenka sa počítajú ako odpracované', () {
      expect(day(310, absences: [part(180, AbsenceEffect.worked)]).balance, 10);
      expect(day(0, absences: [part(null, AbsenceEffect.worked)]).balance, 0);
    });
    test('neplatené voľno zníži fond', () {
      final x = day(255, absences: [part(240, AbsenceEffect.reducesFund)]);
      expect((x.fund, x.balance), (240, 15));
    });
    test('náhradné voľno uberie zo zostatku', () {
      final x = day(0, absences: [part(null, AbsenceEffect.fromBalance)]);
      expect(x.balance, -480);
    });
    test('dovolenka cez sviatok nič nepridá a dve sa neprekryjú', () {
      final vacation = part(null, AbsenceEffect.worked);
      expect(day(0, holiday: 'x', absences: [vacation]).balance, 0);
      expect(day(0, absences: [vacation, vacation]).balance, 0);
    });
  });

  test('mesačný zostatok ráta len uzavreté dni', () {
    DayBalance x(int day, int worked, {bool vacation = false}) => evaluateDay(
      day: d(12, day),
      scheduledFund: 480,
      worked: worked,
      absences: [
        if (vacation) const AbsencePart('x', null, AbsenceEffect.worked),
      ],
    );
    final m = MonthBalance(
      [x(14, 485), x(15, 460), x(16, 200), x(17, 0, vacation: true), x(18, 0)],
      d(12, 16),
      carried: 30,
    );
    expect(m.closed, -15);
    expect(m.balance, 15);
    expect(m.fund, 2400);
    expect(m.plannedAbsence, 480);
    expect(m.remaining, 2400 - 1145 - 480);
    expect(m.balanceDay(d(12, 16)), d(12, 15));
  });
}
