import 'package:drift/drift.dart';

import '../data/database.dart';
import '../domain/models.dart';
import '../firebase/firebase_client.dart';
import 'shared_settings.dart';
import 'timer_service.dart';

/// Synchronizuje záznamy medzi inštaláciami jedného používateľa.
///
/// Lokálna databáza ostáva základom, appka funguje aj bez Firebase. Každý
/// záznam je samostatný uzol `users/{uid}/entries/{uid záznamu}` s časom
/// zápisu na serveri (`at`). Zapisuje sa len vtedy, keď sa uzol od posledného
/// čítania nezmenil. Keď sa ten istý záznam zmenil na dvoch miestach:
/// odoslaný alebo práve odosielaný vyhrá vždy, úprava vyhrá nad zmazaním,
/// inak platí neskoršia zmena.
///
/// Spoločné nastavenia sú v `users/{uid}/settings`, pravidlá ich zlučovania
/// má [SharedSettings]. Po každom zápise sa zmení malý uzol
/// `users/{uid}/signal`, ktorý ostatné zariadenia počúvajú, takže sa o zmene
/// dozvedia hneď a nemusia sa pýtať.
class DeviceSync {
  DeviceSync(
    this._db,
    this._timer,
    this._client, {
    required this.deviceId,
    required this.deviceName,
  });

  final AppDatabase _db;
  final TimerService _timer;
  final FirebaseClient _client;
  final String deviceId, deviceName;

  static const _cursorKey = 'sync.cursor';
  static const _accountKey = 'sync.account';
  static const _settingsKey = 'sync.settings';
  static const _batch = 200;

  late final _settings = SharedSettings(_db);

  /// Zavolá sa, keď prídu iné spoločné nastavenia.
  Future<void> Function()? onSettings;

  Future<void>? _running;
  bool _again = false, _wrote = false;

  String get _user => 'users/${_client.uid}';
  String get _path => '$_user/entries';

  /// Overí pravidlá databázy a pripraví ju pre prihláseného používateľa.
  Future<void> check() async {
    if (await _client.isOpenToAnyone('users')) {
      throw const FirebaseException(
        'Databázu môže čítať ktokoľvek. Vložte do nej pravidlá z návodu '
        'a skúste to znova.',
      );
    }
    await _client.get(_path, {'orderBy': '"at"', 'limitToLast': '1'});
    final account = '${_client.database.host}|${_client.uid}';
    if (await _db.pref(_accountKey) == account) return;
    // Iná databáza alebo používateľ: začína sa odznova, pošle sa všetko.
    await _db.transaction(() async {
      await _db.delete(_db.syncBases).go();
      await _db.setPref(_cursorKey, null);
      await _settings.forget();
      await _db.setPref(_settingsKey, null);
      await _db.customInsert(
        'INSERT OR IGNORE INTO entry_changes (uid, changed_at, deleted) '
        'SELECT uid, CAST(start_at AS INTEGER) * 1000, 0 FROM time_entries',
        updates: {_db.entryChanges},
      );
      await _db.setPref(_accountKey, account);
    });
  }

  Future<bool> get hasChanges async =>
      (await (_db.select(_db.entryChanges)..limit(1)).get()).isNotEmpty ||
      (await _settings.changes()).isNotEmpty;

  /// Udalosť pri každej zmene z iného zariadenia a po pripojení. Skončí, keď
  /// sa spojenie preruší.
  Stream<void> get remoteChanges async* {
    await for (final data in _client.watch('$_user/signal')) {
      if (data is! Map || data['by'] != deviceId) yield null;
    }
  }

  /// Volanie počas behu pridá ešte jedno kolo, aby nič nečakalo na ďalšie.
  Future<void> sync() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _sync().whenComplete(() => _running = null);
  }

  Future<void> _sync() async {
    do {
      _again = false;
      try {
        for (var round = 0; round < 4; round++) {
          await _pull();
          if (await _push()) break;
        }
      } finally {
        await _announce();
      }
      await _syncSettings();
    } while (_again);
  }

  /// Oznámi ostatným zariadeniam, že majú čo načítať.
  Future<void> _announce() async {
    if (!_wrote) return;
    await _client.patch('$_user/signal', {
      'entries': {'.sv': 'timestamp'},
      'by': deviceId,
    });
    _wrote = false;
  }

  // ---- nastavenia

  Future<void> _syncSettings() async {
    final signal = await _client.get('$_user/signal/settings');
    final seen = await _db.pref(_settingsKey);
    if (seen == null || seen != '$signal') {
      final changed = await _settings.merge(
        await _client.get('$_user/settings'),
      );
      await _db.setPref(_settingsKey, '$signal');
      if (changed) await onSettings?.call();
    }
    final changes = await _settings.changes();
    if (changes.isEmpty) return;
    // Hodnoty aj oznam idú jedným zápisom, takže oznam nemôže chýbať.
    await _client.patch(_user, {
      for (final MapEntry(:key, :value) in (await _settings.nodes(
        changes,
      )).entries)
        'settings/$key': value,
      'signal/settings': {'.sv': 'timestamp'},
      'signal/by': deviceId,
    });
    await _settings.sent(changes);
  }

  // ---- z Firebase

  Future<void> _pull() async {
    final cursor = int.tryParse(await _db.pref(_cursorKey) ?? '');
    final data = await _client.get(_path, {
      'orderBy': '"at"',
      if (cursor != null) 'startAt': '$cursor',
    });
    if (data is! Map) return;
    final nodes = <RemoteNode>[
      for (final MapEntry(:key, :value) in data.entries)
        ?RemoteNode.parse(key as String, value),
    ];
    // Najprv ukončené záznamy, až potom bežiace, od najstaršieho.
    nodes.sort((a, b) {
      if (a.running != b.running) return a.running ? 1 : -1;
      return a.running ? a.start.compareTo(b.start) : a.at.compareTo(b.at);
    });
    var next = cursor ?? 0;
    int? skipped;
    for (final n in nodes) {
      if (await _merge(n)) {
        if (n.at > next) next = n.at;
      } else if (skipped == null || n.at < skipped) {
        skipped = n.at;
      }
    }
    // Vynechaný záznam sa má nabudúce načítať znova.
    if (skipped != null && skipped < next) next = skipped;
    if (next != cursor) await _db.setPref(_cursorKey, '$next');
  }

  /// Vráti false, ak sa záznam teraz nedá prevziať a treba ho skúsiť neskôr.
  Future<bool> _merge(RemoteNode n) async {
    final local = await _byUid(n.uid);
    final change = await _changeOf(n.uid);
    final base = await _baseOf(n.uid);
    if (base != null && n.at <= base) return true;
    if (change != null && _localWins(local, change, n)) {
      // Ostáva medzi zmenami a prepíše sa pri najbližšom zápise.
      await _setBase(n.uid, n.at);
      return true;
    }
    return _apply(n, local);
  }

  bool _localWins(Entry? local, EntryChange change, RemoteNode n) {
    if (local?.status == EntryStatus.sent) return n.status != 'sent';
    if (n.status != 'draft') return false;
    if (local != null && !local.status.editable) return true;
    if (local == null) return n.deleted;
    if (n.deleted) return true;
    return change.changedAt >= n.changed;
  }

  Future<bool> _apply(RemoteNode n, Entry? local) async {
    final other = n.deviceId != deviceId;
    if (n.running && !(local?.running ?? false)) {
      final mine = await _db.runningEntry();
      if (mine != null && mine.uid != n.uid) {
        // Beží len jeden časovač, ten neskôr spustený. Starší ukončí jeho
        // zariadenie, lebo len to vie, dokedy sa na ňom pracovalo.
        final order = n.start.compareTo(mine.startAt);
        if (order < 0 || order == 0 && n.uid.compareTo(mine.uid) < 0) {
          return false;
        }
        await _timer.stopAt(n.start);
        local = await _byUid(n.uid);
      }
    }
    await _db.transaction(() async {
      if (local?.status == EntryStatus.sent || await _linkedElsewhere(n)) {
        // Zamknutý záznam sa nemení a jeden záznam z Redmine patrí len raz.
      } else if (n.deleted) {
        await (_db.delete(
          _db.timeEntries,
        )..where((e) => e.uid.equals(n.uid))).go();
      } else {
        await _knowIssue(n.issue);
        final row = TimeEntriesCompanion(
          uid: Value(n.uid),
          issueId: Value(n.issue.id),
          activityId: Value(n.activityId),
          activityName: Value(n.activityName),
          comment: Value(n.comment),
          startAt: Value(n.start),
          endAt: Value(n.end),
          status: Value(switch (n.status) {
            'sent' => EntryStatus.sent,
            // Odosiela ho iné zariadenie. Keby to nedokončilo, neskôr sa dá
            // overiť v Redmine aj odtiaľto.
            'sending' => EntryStatus.verifying,
            _ => EntryStatus.draft,
          }),
          redmineId: Value(n.redmineId),
          submitAfterId: Value(n.after),
          sentAt: Value(n.sentAt),
          error: const Value(null),
          device: Value(
            other && (n.running || n.status == 'sending') ? n.deviceName : null,
          ),
        );
        if (local == null) {
          await _db.into(_db.timeEntries).insert(row);
        } else {
          await (_db.update(
            _db.timeEntries,
          )..where((e) => e.id.equals(local!.id))).write(row);
        }
      }
      await _forgetChange(n.uid);
      await _setBase(n.uid, n.at);
    });
    await _timer.refresh();
    return true;
  }

  Future<bool> _linkedElsewhere(RemoteNode n) async {
    final id = n.redmineId;
    if (id == null) return false;
    final other = await (_db.select(
      _db.timeEntries,
    )..where((e) => e.redmineId.equals(id))).getSingleOrNull();
    return other != null && other.uid != n.uid;
  }

  Future<void> _knowIssue(IssueRef issue) async {
    if (issue.isNone) return;
    final known = await (_db.select(
      _db.issues,
    )..where((i) => i.id.equals(issue.id))).getSingleOrNull();
    if (known == null) await _db.rememberIssue(issue);
  }

  // ---- do Firebase

  /// Vráti false, ak niektorý uzol medzitým zmenilo iné zariadenie.
  Future<bool> _push() async {
    var clean = true;
    final fresh = <(EntryChange, Map<String, Object?>)>[];
    final changes = await _db.select(_db.entryChanges).get();
    final running = (await _db.runningEntry())?.uid;
    // Bežiaci časovač ide posledný, aby bol predošlý už ukončený.
    changes.sort((a, b) => a.uid == running ? 1 : (b.uid == running ? -1 : 0));
    for (final c in changes) {
      final base = await _baseOf(c.uid);
      if (base == null) {
        if (c.deleted) {
          await _forgetChange(c.uid, c.changedAt);
        } else if (await _payload(c) case final body?) {
          fresh.add((c, body));
        }
      } else if (!await _put(c, base)) {
        clean = false;
      }
    }
    for (var i = 0; i < fresh.length; i += _batch) {
      final part = fresh.skip(i).take(_batch).toList();
      final written = await _client.patch(_path, {
        for (final (c, body) in part) c.uid: body,
      });
      for (final (c, _) in part) {
        await _written(c, written is Map ? written[c.uid] : null);
      }
    }
    return clean;
  }

  Future<bool> _put(EntryChange c, int base) async {
    final body = await _payload(c);
    if (body == null) return true;
    final (current, tag) = await _client.getWithTag('$_path/${c.uid}');
    if (current is Map && current['at'] != base) return false;
    try {
      final written = await _client.putIfMatch('$_path/${c.uid}', tag, body);
      await _written(c, written);
      return true;
    } on FirebaseConflict {
      return false;
    }
  }

  Future<void> _written(EntryChange c, Object? value) async {
    final at = value is Map ? value['at'] : null;
    if (at is! int) {
      throw const FirebaseException('Firebase poslal nečakanú odpoveď.');
    }
    _wrote = true;
    await _db.transaction(() async {
      await _setBase(c.uid, at);
      final newer = await _changeOf(c.uid);
      if (newer != null && newer.changedAt != c.changedAt) return;
      // Kto časovač upravil naposledy, ten sleduje aj jeho nečinnosť.
      await (_db.update(_db.timeEntries)..where(
            (e) =>
                e.uid.equals(c.uid) & e.endAt.isNull() & e.device.isNotNull(),
          ))
          .write(const TimeEntriesCompanion(device: Value(null)));
      await _forgetChange(c.uid);
    });
  }

  Future<Map<String, Object?>?> _payload(EntryChange c) async {
    final head = {
      'at': {'.sv': 'timestamp'},
      'changed': c.changedAt,
      'device': {'id': deviceId, 'name': deviceName},
    };
    if (c.deleted) return {...head, 'deleted': true};
    final e = await _byUid(c.uid);
    if (e == null) return null;
    final issue = await (_db.select(
      _db.issues,
    )..where((i) => i.id.equals(e.issueId))).getSingleOrNull();
    return {
      ...head,
      'status': switch (e.status) {
        EntryStatus.sent => 'sent',
        EntryStatus.sending || EntryStatus.verifying => 'sending',
        EntryStatus.draft || EntryStatus.failed => 'draft',
      },
      'issue': {
        'id': e.issueId,
        'subject': issue?.subject ?? '',
        'project': issue?.project ?? '',
      },
      'activity': ?(e.activityId == null
          ? null
          : {'id': e.activityId, 'name': e.activityName}),
      'comment': e.comment,
      'start': e.startAt.millisecondsSinceEpoch,
      'end': ?e.endAt?.millisecondsSinceEpoch,
      'redmineId': ?e.redmineId,
      'after': ?e.submitAfterId,
      'sentAt': ?e.sentAt?.millisecondsSinceEpoch,
    };
  }

  /// Prevezme časovač z iného zariadenia, lebo sa pracuje na tomto. Odvtedy
  /// jeho nečinnosť sleduje toto zariadenie. Neurobí nič, ak sa časovač
  /// medzitým zmenil alebo zastavil.
  Future<void> takeOver() async {
    await sync();
    final e = await _db.runningEntry();
    if (e == null || e.device == null || await _changeOf(e.uid) != null) return;
    final base = await _baseOf(e.uid);
    if (base == null) return;
    final (current, tag) = await _client.getWithTag('$_path/${e.uid}');
    if (current is! Map || current['at'] != base) return;
    final change = EntryChange(
      uid: e.uid,
      changedAt: DateTime.now().millisecondsSinceEpoch,
      deleted: false,
    );
    final body = await _payload(change);
    try {
      await _written(
        change,
        await _client.putIfMatch('$_path/${e.uid}', tag, body!),
      );
    } on FirebaseConflict {
      return;
    }
    await _timer.refresh();
    await _announce();
  }

  /// Obsadí záznam pred odoslaním do Redmine. Vráti false, ak ho medzitým
  /// zmenilo alebo odoslalo iné zariadenie; vtedy prevezme jeho stav.
  /// Keď Firebase nie je dostupný, odoslanie nebrzdí: pred dvojitým zápisom
  /// vtedy chráni kontrola duplicít v Redmine.
  Future<bool> claim(int id) async {
    try {
      final e = await _db.entry(id);
      final change = e == null ? null : await _changeOf(e.uid);
      if (e == null || change == null) return true;
      final base = await _baseOf(e.uid);
      if (base == null) {
        final written = await _client.patch(_path, {
          e.uid: await _payload(change),
        });
        await _written(change, written is Map ? written[e.uid] : null);
        await _announce();
        return true;
      }
      if (await _put(change, base)) {
        await _announce();
        return true;
      }
      final node = RemoteNode.parse(
        e.uid,
        await _client.get('$_path/${e.uid}'),
      );
      if (node == null) return true;
      await _apply(node, e);
      return false;
    } on FirebaseException {
      return true;
    }
  }

  // ---- pomocné

  Future<Entry?> _byUid(String uid) => (_db.select(
    _db.timeEntries,
  )..where((e) => e.uid.equals(uid))).getSingleOrNull();

  Future<EntryChange?> _changeOf(String uid) => (_db.select(
    _db.entryChanges,
  )..where((c) => c.uid.equals(uid))).getSingleOrNull();

  Future<int?> _baseOf(String uid) async => (await (_db.select(
    _db.syncBases,
  )..where((b) => b.uid.equals(uid))).getSingleOrNull())?.at;

  Future<void> _setBase(String uid, int at) => _db
      .into(_db.syncBases)
      .insertOnConflictUpdate(SyncBasesCompanion.insert(uid: uid, at: at));

  /// Zmena, ktorá pribudla počas zápisu, ostáva na ďalšie kolo.
  Future<void> _forgetChange(String uid, [int? changedAt]) =>
      (_db.delete(_db.entryChanges)..where(
            (c) =>
                c.uid.equals(uid) &
                (changedAt == null
                    ? const Constant(true)
                    : c.changedAt.equals(changedAt)),
          ))
          .go();
}

/// Jeden záznam tak, ako leží vo Firebase.
class RemoteNode {
  RemoteNode._(this.uid, this.at, this._j);
  final String uid;
  final int at;
  final Map<dynamic, dynamic> _j;

  /// null pri uzle, ktorému appka nerozumie, napríklad ručne vloženom.
  static RemoteNode? parse(String uid, Object? json) {
    if (json is! Map || json['at'] is! int) return null;
    final ok =
        json['deleted'] == true ||
        json['start'] is int &&
            json['issue'] is Map &&
            (json['issue'] as Map)['id'] is int &&
            const {'draft', 'sending', 'sent'}.contains(json['status']);
    return ok ? RemoteNode._(uid, json['at'] as int, json) : null;
  }

  static DateTime? _time(Object? ms) =>
      ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  static String _text(Object? v) => v is String ? v : '';
  static int? _int(Object? v) => v is int ? v : null;
  static Map<dynamic, dynamic> _map(Object? v) => v is Map ? v : const {};

  bool get deleted => _j['deleted'] == true;
  int get changed => _int(_j['changed']) ?? 0;
  String get deviceId => _text(_map(_j['device'])['id']);
  String get deviceName => switch (_text(_map(_j['device'])['name'])) {
    '' => 'iné zariadenie',
    final name => name,
  };
  String get status => deleted ? 'draft' : _j['status'] as String;
  DateTime get start => _time(_j['start']) ?? DateTime(1970);
  DateTime? get end => _time(_j['end']);
  bool get running => !deleted && end == null;
  IssueRef get issue {
    final i = _map(_j['issue']);
    return IssueRef(
      _int(i['id']) ?? 0,
      _text(i['subject']),
      _text(i['project']),
    );
  }

  int? get activityId => _int(_map(_j['activity'])['id']);
  String get activityName => _text(_map(_j['activity'])['name']);
  String get comment => _text(_j['comment']);
  int? get redmineId => _int(_j['redmineId']);
  int? get after => _int(_j['after']);
  DateTime? get sentAt => _time(_j['sentAt']);
}
