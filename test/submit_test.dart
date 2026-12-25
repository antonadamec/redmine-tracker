import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/redmine/redmine_client.dart';
import 'package:redmine_tracker/services/entry_service.dart';
import 'package:redmine_tracker/services/submit_service.dart';
import 'package:redmine_tracker/services/sync_service.dart';

import 'helpers.dart';

void main() {
  late AppDatabase db;
  late FakeRedmine redmine;
  late RedmineClient client;
  late EntryService entries;
  late SyncService sync;
  late SubmitService submitter;
  final now = DateTime(2026, 12, 16, 15);

  Future<int> draft({
    IssueRef issue = issueA,
    int from = 9,
    int minutes = 95,
    int? activity = 9,
    String comment = 'práca',
  }) => entries.add(
    issue: issue,
    start: DateTime(2026, 12, 16, from),
    end: DateTime(2026, 12, 16, from, minutes),
    activityId: activity,
    activityName: 'Vývoj',
    comment: comment,
  );
  Future<EntryStatus> status(int id) async => (await db.entry(id))!.status;
  bool isPost(http.Request r) => r.method == 'POST';

  setUp(() {
    db = memoryDb();
    redmine = FakeRedmine();
    client = RedmineClient(
      baseUrl: 'https://redmine.example.com',
      apiKey: 'test-key',
      httpClient: redmine.client(),
      timeout: const Duration(milliseconds: 200),
    );
    entries = EntryService(db, now: () => now);
    sync = SyncService(db, now: () => now);
    submitter = SubmitService(
      db,
      sync,
      now: () => now,
      verifyDelays: const [Duration.zero, Duration(milliseconds: 1)],
    );
  });
  tearDown(() => db.close());

  group('zámok po odoslaní', () {
    late int id;
    setUp(() async {
      id = await draft();
      final r = await submitter.submit(client, [id]);
      expect(r.ok, isTrue);
    });

    test('uloží ID z Redmine a pošle správne údaje', () async {
      final e = (await db.entry(id))!;
      expect(e.status, EntryStatus.sent);
      expect(e.redmineId, 9000);
      final post = redmine.posts.single;
      expect(post.headers['X-Redmine-API-Key'], 'test-key');
      expect(jsonDecode(post.body)['time_entry'], {
        'issue_id': 101,
        'spent_on': '2026-12-16',
        'hours': 1.58,
        'activity_id': 9,
        'comments': 'práca',
      });
    });

    test('nedá sa upraviť, rozdeliť, zlúčiť ani zmazať', () async {
      final e = (await db.entry(id))!;
      final other = await draft(from: 12);
      final edits = <Future<void> Function()>[
        () => entries.update(id, issue: issueB, start: e.startAt, end: e.endAt),
        () => entries.split(
          id,
          DateTime(2026, 12, 16, 10),
          first: (issueA, ''),
          second: (issueA, ''),
        ),
        () => entries.merge([id, other]),
        () => entries.delete([id]),
      ];
      for (final edit in edits) {
        await expectLater(edit(), throwsA(isA<UserError>()));
      }
      expect(await db.entry(id), e);
      expect(await db.entry(other), isNotNull);
    });

    test('nedá sa odoslať znova', () async {
      await expectLater(
        submitter.submit(client, [id]),
        throwsA(isA<UserError>()),
      );
      expect(redmine.posts.length, 1);
    });

    test('zámok drží aj samotná databáza', () async {
      await expectLater(
        db.customStatement("UPDATE time_entries SET comment = 'x'"),
        throwsA(anything),
      );
      await expectLater(db.delete(db.timeEntries).go(), throwsA(anything));
    });
  });

  test('odmietnutý záznam ostane editovateľný s dôvodom', () async {
    final id = await draft();
    redmine.intercept = (r) => isPost(r)
        ? FakeRedmine.json({
            'errors': ['Aktivita nie je povolená'],
          }, 422)
        : null;
    final r = await submitter.submit(client, [id]);
    expect(r.rejected, 1);
    final e = (await db.entry(id))!;
    expect(e.status, EntryStatus.failed);
    expect(e.error, 'Aktivita nie je povolená.');
    await entries.update(
      id,
      issue: issueA,
      start: e.startAt,
      end: e.endAt,
      activityId: 10,
    );
    expect(await status(id), EntryStatus.draft);
    redmine.intercept = null;
    expect((await submitter.submit(client, [id])).ok, isTrue);
  });

  group('timeout', () {
    test('ak záznam vznikol, spáruje ho a POST nezopakuje', () async {
      final id = await draft();
      redmine.intercept = (r) {
        if (!isPost(r)) return null;
        redmine.handle(r);
        return Completer<http.Response>().future;
      };
      expect((await submitter.submit(client, [id])).ok, isTrue);
      expect(redmine.posts.length, 1);
      expect((await db.entry(id))!.redmineId, 9000);
    });

    test('ak nevznikol, vráti ho na úpravu a POST nezopakuje', () async {
      final id = await draft();
      redmine.intercept = (r) =>
          isPost(r) ? Completer<http.Response>().future : null;
      expect((await submitter.submit(client, [id])).rejected, 1);
      expect(redmine.posts.length, 1);
      expect(await status(id), EntryStatus.failed);
    });

    test('kým sa nedá overiť, je zamknutý a neodošle sa znova', () async {
      final id = await draft();
      var down = false;
      redmine.intercept = (r) {
        if (isPost(r)) {
          redmine.handle(r);
          down = true;
        }
        return down ? http.Response('', 503) : null;
      };
      expect((await submitter.submit(client, [id])).verifying, 1);
      expect(await status(id), EntryStatus.verifying);
      await expectLater(
        submitter.submit(client, [id]),
        throwsA(isA<UserError>()),
      );
      await expectLater(entries.delete([id]), throwsA(isA<UserError>()));

      redmine.intercept = null;
      await submitter.verifyAll(client);
      expect(await status(id), EntryStatus.sent);
      expect(redmine.posts.length, 1);
    });

    test('nespáruje rovnaký záznam, ktorý v Redmine už bol', () async {
      redmine.addTime(
        issue: 101,
        day: '2026-12-16',
        hours: 1.58,
        comment: 'práca',
      );
      final id = await draft();
      await sync.syncMonths(client, [now]);
      await entries.markSeparate(id, 9000);
      redmine.intercept = (r) =>
          isPost(r) ? Completer<http.Response>().future : null;
      await submitter.submit(client, [id]);
      expect(await status(id), EntryStatus.failed);
    });

    test('pád appky počas odosielania: po štarte sa najprv overí', () async {
      final id = await draft();
      await (db.update(
        db.timeEntries,
      )).write(const TimeEntriesCompanion(status: Value(EntryStatus.sending)));
      redmine.addTime(
        issue: 101,
        day: '2026-12-16',
        hours: 1.58,
        comment: 'práca',
      );
      await submitter.recoverInterrupted();
      await submitter.verifyAll(client);
      expect(await status(id), EntryStatus.sent);
      expect(redmine.posts, isEmpty);
    });
  });

  test('bez spojenia sa nič neodošle a drafty sa nezmenia', () async {
    final id = await draft();
    redmine.intercept = (_) => throw http.ClientException('offline');
    await expectLater(
      submitter.submit(client, [id]),
      throwsA(isA<RedmineException>()),
    );
    expect(redmine.posts, isEmpty);
    expect(await status(id), EntryStatus.draft);
  });

  test('bez aktivity alebo s bežiacim časovačom neodošle nič', () async {
    final ok = await draft();
    final bad = await draft(from: 12, activity: null);
    await expectLater(
      submitter.submit(client, [ok, bad]),
      throwsA(isA<UserError>()),
    );
    expect(redmine.requests, isEmpty);
  });

  group('duplicity', () {
    test('odoslaný záznam sa po načítaní neobjaví dvakrát', () async {
      final id = await draft();
      await submitter.submit(client, [id]);
      await sync.syncMonths(client, [now]);
      expect(await db.select(db.remoteEntries).get(), hasLength(1));
      expect(await unresolvedDuplicates(db, now), isEmpty);
    });

    test('ručný zápis zistí tesne pred odoslaním a draft neodošle', () async {
      final id = await draft();
      redmine.addTime(issue: 101, day: '2026-12-16', hours: 1.5);
      final r = await submitter.submit(client, [id]);
      expect(r.duplicates, 1);
      expect(redmine.posts, isEmpty);
      expect(await status(id), EntryStatus.draft);
    });

    test('„ten istý čas“ spáruje a uzamkne', () async {
      final id = await draft();
      redmine.addTime(issue: 101, day: '2026-12-16', hours: 1.5);
      await sync.syncMonths(client, [now]);
      expect(await unresolvedDuplicates(db, now), {id: 9000});
      await entries.linkToRemote(id, 9000);
      expect(await status(id), EntryStatus.sent);
      expect(await unresolvedDuplicates(db, now), isEmpty);
    });

    test('„dva záznamy“ dovolí draft odoslať', () async {
      final id = await draft();
      redmine.addTime(issue: 101, day: '2026-12-16', hours: 1.5);
      await sync.syncMonths(client, [now]);
      await entries.markSeparate(id, 9000);
      expect((await submitter.submit(client, [id])).ok, isTrue);
    });

    test('iná úloha, aktivita alebo trvanie duplicita nie je', () async {
      await draft();
      redmine
        ..addTime(issue: 102, day: '2026-12-16', hours: 1.58)
        ..addTime(issue: 101, day: '2026-12-15', hours: 1.58)
        ..addTime(issue: 101, day: '2026-12-16', hours: 1.58, activity: 10)
        ..addTime(issue: 101, day: '2026-12-16', hours: 1.2);
      await sync.syncMonths(client, [now]);
      expect(await unresolvedDuplicates(db, now), isEmpty);
    });
  });

  test('načítanie prejde všetky stránky a odstráni zmazané záznamy', () async {
    for (var i = 0; i < 230; i++) {
      redmine.addTime(issue: 101, day: '2026-12-01', hours: 0.1);
    }
    await sync.syncMonths(client, [now]);
    expect(await db.select(db.remoteEntries).get(), hasLength(230));
    redmine.times.removeLast();
    await sync.syncMonths(client, [now]);
    expect(await db.select(db.remoteEntries).get(), hasLength(229));
    expect((await db.select(db.issues).get()).single.subject, issueA.subject);
  });
}
