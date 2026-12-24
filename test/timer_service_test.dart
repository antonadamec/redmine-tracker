import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/services/timer_service.dart';

import 'helpers.dart';

void main() {
  late AppDatabase db;
  late DateTime now, input;
  late TimerService timer;

  TimerService create() =>
      TimerService(db, now: () => now, lastInput: () => input);
  DateTime at(int h, int m, [int s = 0]) => DateTime(2026, 12, 16, h, m, s);
  Future<List<Entry>> all() => (db.select(
    db.timeEntries,
  )..orderBy([(e) => OrderingTerm(expression: e.startAt)])).get();

  /// Čas skočí na [t] a používateľ je práve aktívny (počítač medzitým spal).
  Future<void> jump(DateTime t) async {
    now = input = t;
    await timer.tick();
  }

  /// Pracuje až do [t].
  Future<void> active(DateTime t) async {
    while (now.isBefore(t)) {
      final next = now.add(const Duration(minutes: 1));
      await jump(next.isBefore(t) ? next : t);
    }
  }

  /// Beží každú sekundu až do [t], bez aktivity používateľa.
  Future<void> away(DateTime t) async {
    while (now.isBefore(t)) {
      now = now.add(const Duration(seconds: 10));
      await timer.tick();
    }
  }

  setUp(() async {
    db = memoryDb();
    now = input = at(9, 0);
    timer = create();
    await timer.restore();
  });
  tearDown(() => db.close());

  group('štart a stop', () {
    test('uloží záznam len lokálne ako draft na celé minúty', () async {
      now = at(9, 0, 40);
      await timer.start(issueA, activityId: 9, activityName: 'Vývoj');
      expect(timer.running!.issueId, issueA.id);
      now = at(10, 35, 10);
      expect(await timer.stop(), isTrue);
      final e = (await all()).single;
      expect((e.startAt, e.endAt), (at(9, 0), at(10, 35)));
      expect(e.status.name, 'draft');
      expect(e.redmineId, isNull);
      expect(timer.running, isNull);
    });

    test('štart inej úlohy zastaví predošlú bez medzery', () async {
      await timer.start(issueA);
      now = at(9, 30, 20);
      await timer.start(issueB);
      final list = await all();
      expect(list.length, 2);
      expect(list[0].endAt, at(9, 30));
      expect(list[1].endAt, isNull);
      now = at(9, 50);
      await timer.stop();
      expect((await all())[1].startAt, at(9, 30));
    });

    test('štart tej istej úlohy nechá časovač bežať', () async {
      await timer.start(issueA);
      now = at(9, 30);
      await timer.start(issueA);
      expect((await all()).single.endAt, isNull);
    });

    test('databáza nedovolí dva bežiace časovače', () async {
      await timer.start(issueA);
      expect(
        db
            .into(db.timeEntries)
            .insert(TimeEntriesCompanion.insert(issueId: 1, startAt: now)),
        throwsA(anything),
      );
    });

    test('súbežné kliknutia nevytvoria dva časovače', () async {
      await Future.wait([timer.start(issueA), timer.start(issueB)]);
      expect((await all()).where((e) => e.running).length, 1);
    });

    test('omylom spustený časovač sa neuloží', () async {
      await timer.start(issueA);
      now = at(9, 0, 10);
      expect(await timer.stop(), isFalse);
      expect(await all(), isEmpty);
    });

    test('záznam cez polnoc sa rozdelí na dva dni', () async {
      now = input = at(23, 30);
      await timer.start(issueA, comment: 'x');
      now = DateTime(2026, 12, 17, 0, 45);
      await timer.stop();
      final list = await all();
      expect(list.map((e) => e.minutesAt(now)), [30, 45]);
      expect(list[1].startAt, DateTime(2026, 12, 17));
      expect(list[1].comment, 'x');
    });
  });

  group('zatvorenie a pád appky', () {
    test(
      'časovač po krátkom výpadku beží ďalej od pôvodného začiatku',
      () async {
        await timer.start(issueA);
        await active(at(9, 20));
        timer = create();
        now = input = at(9, 25);
        await timer.restore();
        expect(timer.running!.startAt, at(9, 0));
        expect(timer.idle, isNull);
      },
    );

    test('po dlhom výpadku sa opýta a čas sa dá ponechať', () async {
      await timer.start(issueA);
      await active(at(9, 20));
      timer = create();
      now = input = at(12, 0);
      await timer.restore();
      expect(timer.running, isNull);
      expect(timer.idle!.since, at(9, 20));
      expect(timer.idle!.returnedAt, at(12, 0));
      await timer.resolveIdle(IdleChoice.keep);
      expect(timer.running!.startAt, at(9, 0));
    });

    test('nerozhodnutá nečinnosť prežije reštart', () async {
      await timer.start(issueA);
      await active(at(9, 5));
      await away(at(9, 30));
      timer = create();
      await timer.restore();
      expect(timer.idle!.since, at(9, 5));
    });
  });

  group('nečinnosť', () {
    setUp(() async {
      await timer.start(issueA, activityId: 9, comment: 'práca');
      await active(at(9, 40));
    });

    test('pred limitom sa nič nedeje', () async {
      await away(at(9, 49, 50));
      expect(timer.running, isNotNull);
      expect(timer.idle, isNull);
    });

    test('po limite skončí v čase poslednej aktivity', () async {
      await away(at(9, 50));
      expect(timer.running, isNull);
      expect((await all()).single.endAt, at(9, 40));
      expect(timer.idle!.returnedAt, isNull);
    });

    test('vlastný limit', () async {
      timer.idleLimit = const Duration(minutes: 3);
      await away(at(9, 43));
      expect(timer.idle!.since, at(9, 40));
    });

    group('po návrate', () {
      setUp(() async {
        await away(at(10, 4));
        await active(at(10, 4, 30));
      });

      test('ukáže, kedy sa používateľ vrátil', () {
        expect(timer.idle!.returnedAt, at(10, 4, 30));
      });

      test('ponechať: záznam pokračuje bez prerušenia', () async {
        await timer.resolveIdle(IdleChoice.keep);
        final e = (await all()).single;
        expect((e.startAt, e.endAt), (at(9, 0), null));
        expect(timer.idle, isNull);
      });

      test('zahodiť: záznam ostane skončený a časovač stojí', () async {
        await timer.resolveIdle(IdleChoice.discard);
        expect((await all()).single.endAt, at(9, 40));
        expect(timer.running, isNull);
      });

      test('pokračovať: nový záznam od návratu', () async {
        now = at(10, 8);
        await timer.resolveIdle(IdleChoice.resume);
        final list = await all();
        expect(list[0].endAt, at(9, 40));
        expect(list[1].startAt, at(10, 4, 30));
        expect(list[1].endAt, isNull);
        expect((list[1].activityId, list[1].comment), (9, 'práca'));
      });

      test('štart inej úlohy nečinný čas zahodí', () async {
        await timer.start(issueB);
        final list = await all();
        expect(list[0].endAt, at(9, 40));
        expect(list[1].issueId, issueB.id);
        expect(timer.idle, isNull);
      });
    });

    test('zamknutie sa ráta od odchodu, aj keď niekto pohne myšou', () async {
      timer.onSessionEvent(SessionEvent.locked);
      for (var m = 41; m <= 51; m++) {
        now = input = at(9, m);
        await timer.tick();
      }
      expect(timer.idle!.since, at(9, 40));
      expect(timer.idle!.returnedAt, isNull);
      now = input = at(10, 0);
      timer.onSessionEvent(SessionEvent.unlocked);
      await pumpEventQueue();
      expect(timer.idle!.returnedAt, at(10, 0));
    });

    test('krátke zamknutie časovač nezastaví', () async {
      timer.onSessionEvent(SessionEvent.locked);
      now = input = at(9, 45);
      timer.onSessionEvent(SessionEvent.unlocked);
      await pumpEventQueue();
      expect(timer.running, isNotNull);
    });

    test('uspanie a hibernácia s udalosťou z Windows', () async {
      timer.onSessionEvent(SessionEvent.suspended);
      now = input = at(13, 0);
      timer.onSessionEvent(SessionEvent.resumed);
      await pumpEventQueue();
      expect((await all()).single.endAt, at(9, 40));
      expect(timer.idle!.returnedAt, at(13, 0));
    });

    test('uspanie bez udalosti spozná podľa medzery medzi tikmi', () async {
      await jump(at(13, 0));
      expect(timer.idle!.since, at(9, 40));
      expect(timer.idle!.returnedAt, at(13, 0));
    });

    test('vypnuté nastavenie zamknutie a uspanie ignoruje', () async {
      timer.awayCountsAsIdle = false;
      timer.onSessionEvent(SessionEvent.locked);
      await jump(at(13, 0));
      expect(timer.running, isNotNull);
    });
  });

  test('nečinnosť hneď po štarte nenechá prázdny záznam', () async {
    await timer.start(issueA);
    await away(at(9, 15));
    await active(at(9, 20));
    await timer.resolveIdle(IdleChoice.discard);
    expect(await all(), isEmpty);
  });
}
