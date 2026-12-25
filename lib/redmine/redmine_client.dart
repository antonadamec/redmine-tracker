import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/format.dart';
import '../domain/models.dart';
import '../server/server_client.dart' show ServerClient;

enum RedmineErrorKind {
  /// Zlá adresa, žiadne pripojenie, zlý kľúč, zakázaný prístup a podobne.
  rejected,

  /// Redmine odmietol údaje (422).
  validation,

  /// Nevieme, či sa požiadavka vykonala (timeout, prerušenie, chyba 5xx).
  uncertain,
}

class RedmineException implements Exception {
  const RedmineException(this.kind, this.message, {this.errors = const []});
  final RedmineErrorKind kind;
  final String message;

  /// Jednotlivé chyby z odpovede 422.
  final List<String> errors;
  @override
  String toString() => message;
}

class Named {
  const Named(this.id, this.name);
  factory Named.fromJson(Map<String, dynamic> j) =>
      Named(j['id'] as int, (j['name'] ?? '') as String);
  final int id;
  final String name;

  @override
  bool operator ==(Object other) => other is Named && other.id == id;
  @override
  int get hashCode => id;
}

class RedmineIssue {
  RedmineIssue.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      subject = (j['subject'] ?? '') as String,
      project = _name(j['project']),
      tracker = _name(j['tracker']),
      status = _name(j['status']),
      priority = _name(j['priority']),
      assignee = _name(j['assigned_to']);
  final int id;
  final String subject, project, tracker, status, priority, assignee;
  IssueRef get ref => IssueRef(id, subject, project);
}

String _name(Object? j) => j is Map ? (j['name'] ?? '') as String : '';

class RedmineTime {
  RedmineTime.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      issueId = j['issue'] is Map ? (j['issue'] as Map)['id'] as int? : null,
      project = _name(j['project']),
      activityId = j['activity'] is Map
          ? (j['activity'] as Map)['id'] as int?
          : null,
      activityName = _name(j['activity']),
      hours = (j['hours'] as num).toDouble(),
      comment = (j['comments'] ?? '') as String,
      day = parseIsoDay(j['spent_on'] as String);
  final int id;
  final int? issueId, activityId;
  final String project, activityName, comment;
  final double hours;
  final DateTime day;
}

class ProjectDetail {
  const ProjectDetail({
    this.trackers = const [],
    this.customFields = const [],
    this.versions = const [],
    this.members = const [],
  });
  final List<Named> trackers, customFields, versions, members;
}

class IssueFilter {
  const IssueFilter({
    this.projectId,
    this.trackerId,
    this.status = 'open',
    this.priorityId,
    this.assignee = 'me',
  });

  factory IssueFilter.fromJson(Map<String, dynamic> j) => IssueFilter(
    projectId: j['project'] as int?,
    trackerId: j['tracker'] as int?,
    status: (j['status'] ?? 'open') as String,
    priorityId: j['priority'] as int?,
    assignee: j['assignee'] as String?,
  );

  final int? projectId, trackerId, priorityId;

  /// `open`, `closed`, `*` alebo ID stavov oddelené `|`, napríklad `1|3`.
  final String status;

  static const statusGroups = {'open', 'closed', '*'};

  /// Skupina sa vyberá sama, jednotlivé stavy sa dajú kombinovať.
  String toggleStatus(String value) {
    if (statusGroups.contains(value)) return value;
    final ids = {
      for (final s in status.split('|'))
        if (!statusGroups.contains(s)) s,
    };
    if (!ids.remove(value)) ids.add(value);
    return ids.isEmpty ? 'open' : ids.join('|');
  }

  /// `me`, `!*` (nepriradené), ID používateľa alebo null (všetci).
  final String? assignee;

  Map<String, dynamic> toJson() => {
    'project': projectId,
    'tracker': trackerId,
    'status': status,
    'priority': priorityId,
    'assignee': assignee,
  };

  Map<String, String> get query => {
    'status_id': status,
    if (projectId != null) 'project_id': '$projectId',
    if (trackerId != null) 'tracker_id': '$trackerId',
    if (priorityId != null) 'priority_id': '$priorityId',
    'assigned_to_id': ?assignee,
  };
}

class IssuePage {
  const IssuePage(this.issues, {this.nextOffset});
  final List<RedmineIssue> issues;

  /// null = ďalšie už nie sú
  final int? nextOffset;
}

/// Tenká vrstva nad REST API. Kľúč ide len v hlavičke a nikdy nie do textu
/// chýb ani do logov.
class RedmineClient {
  RedmineClient({
    required String baseUrl,
    String apiKey = '',
    this.server,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
    this.explain,
  }) : base = normalizeUrl(baseUrl),
       _key = apiKey.trim(),
       _http = httpClient ?? http.Client();

  static const pageSize = 100;

  final Uri base;
  final String _key;

  /// Redmine sa volá cez firemný server, ktorý má kľúč u seba.
  final ServerClient? server;
  final http.Client _http;
  final Duration timeout;

  /// Presnejší dôvod, prečo sa server nedá zavolať.
  final Future<String?> Function(Uri base)? explain;

  static Uri normalizeUrl(String input) {
    var s = input.trim();
    if (!s.contains('://')) s = 'https://$s';
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    final uri = Uri.tryParse(s);
    if (uri == null || uri.host.isEmpty || !uri.scheme.startsWith('http')) {
      throw const RedmineException(
        RedmineErrorKind.rejected,
        'Adresa Redmine nie je platná.',
      );
    }
    return uri.replace(query: null, fragment: null);
  }

  void close() => _http.close();

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final url = Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '${base.path}$path',
      queryParameters: query,
    );
    final request = http.Request(method, url)
      // Presmerovanie by mohlo poslať kľúč na iný server.
      ..followRedirects = false
      ..headers.addAll(server?.headers ?? {'X-Redmine-API-Key': _key})
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json; charset=utf-8'
        ..body = jsonEncode(body);
    }
    final http.Response r;
    try {
      r = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException {
      throw const RedmineException(
        RedmineErrorKind.uncertain,
        'Redmine neodpovedal včas.',
      );
    } catch (_) {
      throw RedmineException(
        RedmineErrorKind.uncertain,
        await explain?.call(base) ??
            'Redmine nie je dostupný. Skontrolujte adresu a pripojenie.',
      );
    }
    final code = r.statusCode;
    if (server != null &&
        code >= 300 &&
        !r.headers.containsKey('x-redmine-response')) {
      throw _serverError(r);
    }
    if (code >= 200 && code < 300) {
      if (r.bodyBytes.isEmpty) return const {};
      try {
        return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {
        throw const RedmineException(
          RedmineErrorKind.uncertain,
          'Odpoveď nie je z Redmine. Skontrolujte adresu.',
        );
      }
    }
    if (code == 422) {
      final errors = _errors(r);
      throw RedmineException(
        RedmineErrorKind.validation,
        errors.isEmpty ? 'Redmine údaje odmietol.' : errors.join(' '),
        errors: errors,
      );
    }
    if (code >= 500) {
      throw RedmineException(
        RedmineErrorKind.uncertain,
        'Redmine hlási vnútornú chybu ($code).',
      );
    }
    throw RedmineException(RedmineErrorKind.rejected, switch (code) {
      401 => 'API kľúč nie je platný.',
      403 => 'Na toto v Redmine nemáte oprávnenie.',
      404 => 'V Redmine sa to nenašlo.',
      >= 300 && < 400 =>
        'Adresa presmerúva inam. Zadajte konečnú adresu Redmine.',
      _ => 'Redmine požiadavku odmietol ($code).',
    });
  }

  /// Odpovedal firemný server, k Redmine sa volanie nedostalo alebo sa
  /// nevie, ako dopadlo (504).
  RedmineException _serverError(http.Response r) {
    Object? json;
    try {
      json = jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      // Napríklad stránka proxy, stačí číslo chyby.
    }
    final code = r.statusCode;
    final message = json is Map && json['message'] is String
        ? json['message'] as String
        : null;
    return RedmineException(
      // 502 bez vysvetlenia je z proxy pred serverom, vtedy sa nevie nič.
      code < 500 || code == 502 && message != null
          ? RedmineErrorKind.rejected
          : RedmineErrorKind.uncertain,
      (code == 502 || code == 504 ? message : null) ??
          ServerClient.error(code, json).message,
    );
  }

  List<String> _errors(http.Response r) {
    try {
      final list =
          (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['errors'] as List;
      return [
        for (final e in list)
          if ('$e'.trim().isNotEmpty)
            RegExp(r'[.!?]$').hasMatch('$e'.trim())
                ? '$e'.trim()
                : '${'$e'.trim()}.',
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Prejde všetky stránky. [cap] je poistka proti nekonečnému zoznamu.
  Future<List<Map<String, dynamic>>> _all(
    String path,
    String key,
    Map<String, String> query, {
    int cap = 5000,
  }) async {
    final out = <Map<String, dynamic>>[];
    while (true) {
      final j = await _send(
        'GET',
        path,
        query: {...query, 'limit': '$pageSize', 'offset': '${out.length}'},
      );
      final page = (j[key] as List? ?? const []).cast<Map<String, dynamic>>();
      out.addAll(page);
      final total = j['total_count'] as int? ?? out.length;
      if (page.isEmpty || out.length >= total || out.length >= cap) return out;
    }
  }

  Future<List<Named>> _list(String path, String key) async =>
      ((await _send('GET', path))[key] as List? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(Named.fromJson)
          .toList();

  Future<Named> currentUser() async {
    final j = await _send('GET', '/users/current.json');
    final u = j['user'];
    if (u is! Map) {
      throw const RedmineException(
        RedmineErrorKind.rejected,
        'Odpoveď nie je z Redmine. Skontrolujte adresu.',
      );
    }
    final name = '${u['firstname'] ?? ''} ${u['lastname'] ?? ''}'.trim();
    return Named(u['id'] as int, name.isEmpty ? '${u['login'] ?? ''}' : name);
  }

  Future<List<Named>> projects() async => [
    for (final p in await _all('/projects.json', 'projects', const {}))
      Named.fromJson(p),
  ];
  Future<List<Named>> trackers() => _list('/trackers.json', 'trackers');
  Future<List<Named>> statuses() =>
      _list('/issue_statuses.json', 'issue_statuses');
  Future<List<Named>> priorities() =>
      _list('/enumerations/issue_priorities.json', 'issue_priorities');

  Future<List<Named>> activities() async => [
    for (final a
        in ((await _send(
                  'GET',
                  '/enumerations/time_entry_activities.json',
                ))['time_entry_activities']
                as List? ??
            const []))
      if ((a as Map)['active'] != false)
        Named.fromJson(a.cast<String, dynamic>()),
  ];

  /// Podklady na vytvorenie úlohy. Na niektoré nemusí mať bežný používateľ
  /// právo, vtedy ostanú prázdne.
  Future<ProjectDetail> projectDetail(int id) async {
    Future<List<Named>> optional(Future<List<Named>> Function() f) async {
      try {
        return await f();
      } on RedmineException catch (e) {
        if (e.kind == RedmineErrorKind.rejected) return const [];
        rethrow;
      }
    }

    final j =
        (await _send(
              'GET',
              '/projects/$id.json',
              query: {'include': 'trackers,issue_custom_fields'},
            ))['project']
            as Map<String, dynamic>;
    List<Named> named(String key) => (j[key] as List? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(Named.fromJson)
        .toList();
    final versions = await optional(
      () async => [
        for (final v in await _all(
          '/projects/$id/versions.json',
          'versions',
          const {},
        ))
          if (v['status'] == null || v['status'] == 'open') Named.fromJson(v),
      ],
    );
    final members = await optional(
      () async => [
        for (final m in await _all(
          '/projects/$id/memberships.json',
          'memberships',
          const {},
        ))
          if (m['user'] is Map)
            Named.fromJson((m['user'] as Map).cast<String, dynamic>()),
      ],
    );
    return ProjectDetail(
      trackers: named('trackers'),
      customFields: named('issue_custom_fields'),
      versions: versions,
      members: members,
    );
  }

  Future<RedmineIssue?> issue(int id) async {
    try {
      final j = await _send('GET', '/issues/$id.json');
      return RedmineIssue.fromJson(j['issue'] as Map<String, dynamic>);
    } on RedmineException catch (e) {
      if (e.kind == RedmineErrorKind.rejected &&
          e.message.contains('nenašlo')) {
        return null;
      }
      rethrow;
    }
  }

  Future<List<RedmineIssue>> issuesByIds(
    Iterable<int> ids, {
    Map<String, String> filter = const {'status_id': '*'},
  }) async {
    final list = ids.toSet().toList();
    final out = <RedmineIssue>[];
    for (var i = 0; i < list.length; i += pageSize) {
      final part = list.skip(i).take(pageSize);
      final rows = await _all('/issues.json', 'issues', {
        ...filter,
        'issue_id': part.join(','),
      });
      out.addAll(rows.map(RedmineIssue.fromJson));
    }
    return out;
  }

  /// Hľadanie úloh. `#123` otvorí priamo úlohu, text ide cez /search.json
  /// a nájdené ID sa dofiltrujú cez /issues.json, lebo hľadanie samo
  /// projekt, tracker, stav, prioritu ani priradenie nefiltruje.
  Future<IssuePage> searchIssues(
    String text,
    IssueFilter filter, {
    int offset = 0,
  }) async {
    final q = text.trim();
    if (q.isEmpty) {
      final j = await _send(
        'GET',
        '/issues.json',
        query: {
          ...filter.query,
          'sort': 'updated_on:desc',
          'limit': '$pageSize',
          'offset': '$offset',
        },
      );
      final rows = [
        for (final i in j['issues'] as List? ?? const [])
          RedmineIssue.fromJson(i as Map<String, dynamic>),
      ];
      final seen = offset + rows.length;
      final more = rows.isNotEmpty && seen < (j['total_count'] as int? ?? 0);
      return IssuePage(rows, nextOffset: more ? seen : null);
    }

    final number = RegExp(r'^#?(\d{1,9})$').firstMatch(q);
    final exact = number == null ? null : await issue(int.parse(number[1]!));
    if (q.startsWith('#') && number != null) {
      return IssuePage([?exact]);
    }

    final j = await _send(
      'GET',
      '/search.json',
      query: {
        'q': q,
        'issues': '1',
        'all_words': '1',
        if (filter.status == 'open') 'open_issues': '1',
        'limit': '$pageSize',
        'offset': '$offset',
      },
    );
    final results = (j['results'] as List? ?? const []).cast<Map>();
    final ids = [
      for (final r in results)
        if ('${r['type']}'.startsWith('issue')) r['id'] as int,
    ];
    final byId = {
      if (ids.isNotEmpty)
        for (final i in await issuesByIds(ids, filter: filter.query)) i.id: i,
    };
    final seen = offset + results.length;
    final more = results.isNotEmpty && seen < (j['total_count'] as int? ?? 0);
    return IssuePage([
      if (offset == 0) ?exact,
      for (final id in ids)
        if (id != exact?.id) ?byId[id],
    ], nextOffset: more ? seen : null);
  }

  Future<RedmineIssue> createIssue(Map<String, dynamic> fields) async {
    final j = await _send('POST', '/issues.json', body: {'issue': fields});
    return RedmineIssue.fromJson(j['issue'] as Map<String, dynamic>);
  }

  /// Moje záznamy času v období, vrátane krajných dní.
  Future<List<RedmineTime>> myTimeEntries(DateTime from, DateTime to) async => [
    for (final t in await _all('/time_entries.json', 'time_entries', {
      'user_id': 'me',
      'from': isoDay(from),
      'to': isoDay(to),
    }))
      RedmineTime.fromJson(t),
  ];

  Future<RedmineTime> createTimeEntry({
    required int issueId,
    required DateTime day,
    required double hours,
    required int activityId,
    required String comment,
  }) async {
    final j = await _send(
      'POST',
      '/time_entries.json',
      body: {
        'time_entry': {
          'issue_id': issueId,
          'spent_on': isoDay(day),
          'hours': hours,
          'activity_id': activityId,
          'comments': comment,
        },
      },
    );
    try {
      return RedmineTime.fromJson(j['time_entry'] as Map<String, dynamic>);
    } catch (_) {
      throw const RedmineException(
        RedmineErrorKind.uncertain,
        'Redmine nepotvrdil ID záznamu.',
      );
    }
  }
}
