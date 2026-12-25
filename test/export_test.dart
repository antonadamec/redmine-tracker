import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/data/database.dart';
import 'package:redmine_tracker/domain/models.dart';
import 'package:redmine_tracker/export/csv.dart';
import 'package:redmine_tracker/export/pdf.dart';
import 'package:redmine_tracker/export/report.dart';
import 'package:redmine_tracker/export/xlsx.dart';
import 'package:redmine_tracker/services/app_controller.dart';

import 'helpers.dart';

/// S `SCREENSHOTS=<priečinok>` uloží aj vytvorené súbory s vymyslenými dátami.
void keep(String name, Uint8List bytes) {
  final dir = Platform.environment['SCREENSHOTS'];
  if (dir != null) File('$dir/$name').writeAsBytesSync(bytes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const slovak = 'Ľubozvučný kôň; „hŕba“ ťažkých vĺn';
  final month = DateTime.utc(2026, 12);
  late AppDatabase db;
  late FakeRedmine redmine;
  late AppController app;

  Future<int> add(
    int day,
    int hour,
    int minutes, {
    IssueRef issue = issueA,
    String comment = '',
  }) => app.entries.add(
    issue: issue,
    start: DateTime(2026, 12, day, hour),
    end: DateTime(2026, 12, day, hour, minutes),
    activityId: 9,
    activityName: 'Vývoj',
    comment: comment,
  );

  setUp(() async {
    db = memoryDb();
    redmine = FakeRedmine();
    app = AppController(
      db: db,
      desktop: FakeDesktop(),
      now: () => DateTime(2026, 12, 16, 14),
      httpClient: redmine.client,
      verifyDelays: const [Duration.zero],
    );
    await app.init(timers: false);
    await app.connect('redmine.example.com', 'test-key');
    await pumpEventQueue(times: 300);
  });

  tearDown(() async {
    await pumpEventQueue(times: 100);
    app.dispose();
    await db.close();
  });

  Future<MonthReport> report([ExportFilter? filter]) async {
    await app.refresh(month);
    await app.reload();
    return MonthReport.of(app, month, filter ?? ExportFilter());
  }

  test('odoslaný záznam je vo výkaze raz, duplicita a časovač nie', () async {
    redmine
      ..addTime(issue: 102, day: '2026-12-01', hours: 2)
      ..addTime(issue: 102, day: '2026-12-31', hours: 1.25)
      ..addTime(issue: 102, day: '2026-11-30', hours: 8)
      ..addTime(issue: 101, day: '2026-12-03', hours: 1);
    final sent = await add(2, 8, 95, comment: 'hotové');
    await app.submit([sent]);
    await add(2, 10, 30);
    // Ten istý čas je už v Redmine zapísaný ručne.
    await add(3, 8, 60);
    await db
        .into(db.timeEntries)
        .insert(
          TimeEntriesCompanion.insert(
            issueId: 101,
            startAt: DateTime(2026, 12, 16, 13),
          ),
        );
    final r = await report();
    expect(
      [for (final x in r.rows) (x.day.day, x.minutes, x.state)],
      [
        (1, 120, 'Z Redmine'),
        (2, 95, 'Odoslané'),
        (2, 30, 'Na odoslanie'),
        (3, 60, 'Z Redmine'),
        (31, 75, 'Z Redmine'),
      ],
    );
    expect(r.rows[1].hours, 1.58);
    expect((r.rows[1].from, r.rows[1].to), (480, 575));
    expect(r.minutes, 380);
    expect(r.unsentMinutes, 30);
    expect((r.running, r.duplicates, r.missing), (true, 1, 0));
    expect(
      [for (final t in r.byIssue) (t.issue.id, t.minutes)],
      [(102, 195), (101, 185)],
    );
  });

  test('pri čase zmenenom v Redmine sa pôvodné od–do neuvádza', () async {
    final sent = await add(2, 8, 60);
    await app.submit([sent]);
    redmine.times.single['hours'] = 3.0;
    final row = (await report()).rows.single;
    expect((row.minutes, row.from, row.to), (180, null, null));
  });

  test('výber úloh a okrem', () async {
    await add(2, 8, 60);
    await add(2, 10, 30, issue: issueB);
    await db
        .into(db.timeEntries)
        .insert(
          TimeEntriesCompanion.insert(
            issueId: 0,
            startAt: DateTime(2026, 12, 4, 8),
            endAt: Value(DateTime(2026, 12, 4, 9)),
          ),
        );
    Future<List<int>> ids(ExportFilter f) async => [
      for (final r in (await report(f)).rows) r.issue.id,
    ];
    expect(await ids(ExportFilter()), [101, 102, 0]);
    expect(await ids(ExportFilter()..excluded = {issueA}), [102, 0]);
    expect(await ids(ExportFilter()..excluded = {IssueRef.none}), [101, 102]);
    expect(await ids(ExportFilter()..all = false), isEmpty);
    expect(
      await ids(
        ExportFilter()
          ..all = false
          ..selected = {issueA, issueB},
      ),
      [101, 102],
    );
  });

  test('CSV pre slovenský Excel', () async {
    await add(2, 8, 95, comment: '$slovak\ndruhý riadok');
    await add(2, 10, 30, comment: '=1+1');
    await add(2, 11, 30, comment: '- oprava');
    redmine.addTime(issue: 102, day: '2026-12-05', hours: .5);
    final bytes = writeCsv(await report());
    keep('vykaz.csv', bytes);
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final text = utf8.decode(bytes.sublist(3));
    expect(
      text,
      contains(
        '02.12.2026;8:00;9:35;1:35;1,58;101;Ukážková úloha A;Projekt;Vývoj;'
        '"$slovak\ndruhý riadok";Na odoslanie\r\n',
      ),
    );
    expect(text, contains(";'=1+1;"));
    expect(text, contains(";'- oprava;"));
    expect(text, contains('05.12.2026;;;0:30;0,50;102;'));
  });

  test('Excel má skutočné dátumy, časy a súčty', () async {
    await add(2, 8, 90, comment: '$slovak <b> & \u0007 =1+1');
    await app.entries.add(
      issue: issueB,
      start: DateTime(2026, 12, 2, 22, 30),
      end: DateTime(2026, 12, 3),
      activityName: 'Vývoj',
    );
    final bytes = writeXlsx(await report());
    keep('vykaz.xlsx', bytes);
    final zip = ZipDecoder().decodeBytes(bytes);
    final sheet = utf8.decode(
      zip.findFile('xl/worksheets/sheet1.xml')!.readBytes()!,
    );
    expect(sheet, contains('<c r="A2" s="2"><v>46358</v></c>'));
    expect(sheet, contains('<c r="B2" s="3"><v>${8 / 24}</v></c>'));
    expect(sheet, contains('<c r="D2" s="3"><v>0.0625</v></c>'));
    expect(sheet, contains('<c r="E2" s="4"><v>1.5</v></c>'));
    expect(sheet, contains('$slovak &lt;b&gt; &amp;  =1+1'));
    // Polnoc na konci dňa je 24:00.
    expect(sheet, contains('<c r="C3" s="3"><v>1.0</v></c>'));
    expect(sheet, contains('<f>SUBTOTAL(109,D2:D3)</f><v>0.125</v>'));
  });

  test('PDF zvládne celý mesiac aj neobvyklé komentáre', () async {
    const long = IssueRef(
      103,
      'Vzorová úloha s veľmi dlhým názvom, ktorý sa určite nezmestí na jeden '
          'riadok výkazu a musí sa zalomiť',
      'Ukážkový projekt',
    );
    await db.rememberIssue(long);
    for (var d = 1; d <= 31; d++) {
      for (var i = 0; i < 4; i++) {
        await add(
          d,
          7 + 2 * i,
          45 + d + i,
          issue: [issueA, issueB, long][(d + i) % 3],
          comment: switch ((d, i)) {
            (2, 1) => 'Veľmi dlhý komentár. ' * 400,
            (3, 1) => 'https://example.com/${'bez-medzier' * 40}',
            (4, 1) => 'Šípka → emoji 🎉 azbuka Привет 漢字',
            (5, 1) => 'riadok\n' * 300,
            (_, 0) => slovak,
            _ => '',
          },
        );
      }
    }
    redmine.addTime(issue: 102, day: '2026-12-05', hours: .5);
    final bytes = await writePdf(
      await report(ExportFilter()..excluded = {const IssueRef(7, 'Iná', '')}),
    );
    keep('vykaz.pdf', bytes);
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });
}
