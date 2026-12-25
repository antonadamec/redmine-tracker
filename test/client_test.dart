import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:redmine_tracker/redmine/redmine_client.dart';

import 'helpers.dart';

void main() {
  late FakeRedmine redmine;
  RedmineClient client([String url = 'https://redmine.example.com/']) =>
      RedmineClient(
        baseUrl: url,
        apiKey: ' tajny-kluc ',
        httpClient: redmine.client(),
      );
  setUp(() => redmine = FakeRedmine());

  test('adresa: doplní https, zachová podadresár', () async {
    redmine.intercept = (_) => FakeRedmine.json({'issues': <Object>[]});
    await client('example.com/redmine/').issuesByIds([1]);
    expect(
      '${redmine.requests.single.url}',
      startsWith('https://example.com/redmine/issues.json?'),
    );
    expect(() => client('ftp://x'), throwsA(isA<RedmineException>()));
  });

  test('chyby neobsahujú kľúč a presmerovanie sa nenasleduje', () async {
    for (final (code, text) in [
      (401, 'API kľúč'),
      (403, 'oprávnenie'),
      (302, 'presmerúva'),
      (500, '500'),
    ]) {
      redmine.intercept = (_) => http.Response(
        'x',
        code,
        headers: {'location': 'https://inde.example.com'},
      );
      await expectLater(
        client().currentUser(),
        throwsA(
          isA<RedmineException>()
              .having((e) => e.message, 'text', contains(text))
              .having((e) => '$e', 'kľúč', isNot(contains('tajny'))),
        ),
      );
    }
    expect(redmine.requests.every((r) => !r.followRedirects), isTrue);
    expect(redmine.requests.length, 4);
  });

  test('422 vráti jednotlivé chyby', () async {
    redmine.intercept = (_) => FakeRedmine.json({
      'errors': ['Zákazník je povinná položka', 'Predmet je povinná položka'],
    }, 422);
    await expectLater(
      client().createIssue({'project_id': 1}),
      throwsA(
        isA<RedmineException>().having((e) => e.errors, 'chyby', [
          'Zákazník je povinná položka.',
          'Predmet je povinná položka.',
        ]),
      ),
    );
  });

  test('#číslo otvorí úlohu priamo', () async {
    redmine.intercept = (r) => r.url.path == '/issues/101.json'
        ? FakeRedmine.json({'issue': redmine.issues.first})
        : null;
    final page = await client().searchIssues('#101', const IssueFilter());
    expect(page.issues.single.id, 101);
    expect(redmine.requests.length, 1);
    expect(
      (await client().searchIssues('#555', const IssueFilter())).issues,
      isEmpty,
    );
  });

  test('text sa hľadá cez search a dofiltruje cez issues', () async {
    redmine.intercept = (r) {
      if (r.url.path != '/search.json') return null;
      final offset = int.parse(r.url.queryParameters['offset']!);
      return FakeRedmine.json({
        'total_count': 250,
        'results': [
          for (var i = 0; i < 100 && offset + i < 250; i++)
            {'id': 5000 + offset + i, 'type': 'issue'},
          if (offset == 0) {'id': 102, 'type': 'issue-closed'},
          if (offset == 0) {'id': 101, 'type': 'issue'},
        ],
      });
    };
    final page = await client().searchIssues(
      'ukážka',
      const IssueFilter(projectId: 1, trackerId: 2, priorityId: 3),
    );
    expect(page.issues.map((i) => i.id), [102, 101]);
    expect(page.nextOffset, 102);
    final filters = redmine.requests
        .where((r) => r.url.path == '/issues.json')
        .map((r) => r.url.queryParameters);
    expect(filters.length, 2, reason: 'po najviac 100 ID');
    for (final q in filters) {
      expect(q, containsPair('project_id', '1'));
      expect(q, containsPair('tracker_id', '2'));
      expect(q, containsPair('priority_id', '3'));
      expect(q, containsPair('status_id', 'open'));
      expect(q, containsPair('assigned_to_id', 'me'));
    }
  });

  test('filtre sa dajú uložiť a obnoviť', () {
    const f = IssueFilter(projectId: 4, status: '7', assignee: null);
    expect(IssueFilter.fromJson(f.toJson()).query, f.query);
  });
}
