import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show TableUpdateQuery, Value;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/database.dart';
import '../domain/balance.dart';
import '../domain/format.dart';
import '../domain/holidays.dart';
import '../domain/models.dart';
import '../domain/tracker_comment.dart';
import '../firebase/firebase_client.dart';
import '../firebase/firebase_store.dart';
import '../firebase/invitation.dart';
import '../platform/desktop.dart';
import '../redmine/redmine_client.dart';
import '../server/server_client.dart';
import '../server/server_store.dart';
import '../server/workplace.dart';
import 'company.dart';
import 'device_sync.dart';
import 'entry_service.dart';
import 'quiet_after_dispose.dart';
import 'submit_service.dart';
import 'sync_service.dart';
import 'sync_store.dart';
import 'timer_service.dart';

enum AppTheme { system, light, dark }

enum RowState { draft, running, failed, verifying, duplicate, sent, external }

/// Jeden riadok v prehľade: lokálny záznam, záznam z Redmine, alebo oboje.
class DayRow {
  DayRow({
    required this.state,
    required this.issue,
    required this.minutes,
    required this.day,
    this.entry,
    this.remote,
    this.missing = false,
  });
  final RowState state;
  final IssueRef issue;
  final int minutes;
  final DateTime day;
  final Entry? entry;

  /// Spárovaný záznam z Redmine, pri duplicite ten podozrivý.
  final RemoteEntry? remote;

  /// Odoslaný záznam, ktorý už v Redmine niekto zmazal.
  final bool missing;

  bool get locked => state == RowState.sent || state == RowState.external;
  bool get selectable => state == RowState.draft || state == RowState.failed;
  String get activity => entry?.activityName ?? remote?.activityName ?? '';
  String get comment => entry?.comment ?? remoteComment;

  /// Čas od–do a čistý text, ak záznam zapísal doterajší tracker.
  late final TrackerComment? tracked = remote == null
      ? null
      : TrackerComment.parse(remote!.comment);
  String get remoteComment => tracked?.text ?? remote?.comment ?? '';
  int? get redmineId => entry?.redmineId ?? remote?.id;
}

class Settings {
  String url = '';
  AppTheme theme = AppTheme.system;
  int idleMinutes = 10;
  bool awayCountsAsIdle = true;
  bool autostart = false;
  bool closeToTray = true;
  String hotkey = 'Ctrl+Alt+T';
  bool countDrafts = true;

  /// Aktivita nových záznamov. null = „Standard work“, ak ju Redmine má.
  int? activityId;

  /// Prvý mesiac, od ktorého sa zostatok prenáša. null = neprenáša sa.
  DateTime? carryFrom;
  IssueFilter filter = const IssueFilter();
}

/// Spája služby s obrazovkami a drží načítané dáta v pamäti.
class AppController extends ChangeNotifier with QuietAfterDispose {
  AppController({
    required this.db,
    required this.desktop,
    DateTime Function()? now,
    this.httpClient,
    this.firebaseHttp,
    this.workplace,
    AppDatabase? home,
    List<Duration>? verifyDelays,
  }) : now = now ?? DateTime.now,
       home = home ?? db {
    timer = TimerService(
      db,
      now: this.now,
      lastInput: () => desktop.lastInput(this.now()),
    )..addListener(_timerChanged);
    entries = EntryService(db, now: this.now);
    sync = SyncService(db, now: this.now);
    submitter = verifyDelays == null
        ? SubmitService(db, sync, now: this.now)
        : SubmitService(db, sync, now: this.now, verifyDelays: verifyDelays);
  }

  final AppDatabase db;

  /// Predvoľby zariadenia (skratka, lišta), spoločné pre všetky firmy.
  final AppDatabase home;

  /// Firma na serveri, null = súkromné použitie.
  final Workplace? workplace;
  final Desktop desktop;
  final DateTime Function() now;
  final http.Client Function()? httpClient;
  final http.Client Function()? firebaseHttp;

  late final TimerService timer;
  late final EntryService entries;
  late final SyncService sync;
  late final SubmitService submitter;

  final settings = Settings();
  RedmineClient? client;
  bool hasApiKey = false;

  /// Prihlásený používateľ po úspešnom teste pripojenia.
  Named? me;

  DateTime? lastSync;
  String? syncError;
  bool syncing = false;
  bool hotkeyFailed = false;

  /// Synchronizácia medzi zariadeniami, null = vypnutá.
  DeviceSync? devices;
  FirebaseClient? _firebase;
  DateTime? devicesSyncedAt;
  String? devicesError;
  String devicesUrl = '', devicesKey = '', devicesEmail = '';

  /// Celofiremné použitie: databázu určil správca.
  bool companyMode = false;

  /// Správca práve pripája databázu, ktorá firemná ešte len bude.
  bool founding = false;

  /// Nastavenia firmy z databázy, null = súkromná alebo ešte nenačítané.
  CompanyConfig? company;

  /// Či sa už podarilo zistiť, že databáza je alebo nie je firemná.
  bool companyChecked = false;
  bool isAdmin = false;
  Timer? _devicesTimer, _devicesSoon, _watchAgain;
  StreamSubscription<void>? _localChanges, _remoteChanges;
  String? _savedToken;
  int _watchFailures = 0;
  bool _timers = true;

  /// Kde časovač beží a odkedy to vieme. Pozri [_followUser].
  (String, String)? _foreignTimer;
  DateTime? _foreignSince;
  bool _takingOver = false;

  /// Krátka správa v spodnej časti okna.
  final notice = ValueNotifier<String?>(null);

  /// Úloha, ktorú správa ponúkne otvoriť.
  int? noticeIssue;

  /// Mení sa každú sekundu, kým časovač beží.
  final ticker = ValueNotifier<int>(0);

  List<Entry> _entries = const [];
  Map<int, RemoteEntry> _remote = const {};
  Map<int, CachedIssue> _issues = const {};
  Map<DateTime, DateTime> _synced = const {};
  Set<(int, int)> _separated = const {};
  Map<int, int> _duplicates = const {};
  List<AbsenceType> absenceTypes = const [];
  List<Absence> absences = const [];
  List<FundVersion> fundVersions = const [];
  List<CustomHoliday> customHolidays = const [];
  List<Named> activities = const [];
  final _holidayCache = <int, Map<DateTime, String>>{};

  Timer? _second, _quarter;
  StreamSubscription<void>? _updates;
  Future<void>? _loading;
  bool _dirty = false;
  bool get _disposed => disposed;

  /// Kde sú uložené dáta, do viet v šiestom páde.
  String get here => desktop.isBrowser ? 'prehliadači' : 'počítači';

  /// Používateľ pracuje v tejto karte prehliadača. Čo robí mimo nej, sa
  /// zistiť nedá.
  void usedInBrowser() {
    if (desktop.isBrowser) _followUser(now());
  }

  /// Nečinnosť má sledovať počítač, na ktorom sa pracuje, nie ten, kde sa
  /// časovač spustil. Minúta odstupu bráni tomu, aby si časovač dva počítače
  /// vedľa seba neustále preberali.
  void _followUser(DateTime input) {
    final sync = devices, running = timer.running;
    final owner = running?.device;
    if (sync == null || running == null || owner == null) {
      _foreignTimer = null;
      return;
    }
    final at = now();
    if (_foreignTimer != (running.uid, owner)) {
      _foreignTimer = (running.uid, owner);
      _foreignSince = at;
    }
    if (_takingOver ||
        at.difference(_foreignSince!) < const Duration(minutes: 1) ||
        at.difference(input) > const Duration(seconds: 5)) {
      return;
    }
    _takingOver = true;
    unawaited(
      sync
          .takeOver()
          .catchError((_) {
            // Bez spojenia ostáva časovač tomu zariadeniu, skúsi sa to znova.
          })
          .whenComplete(() {
            _takingOver = false;
            _foreignSince = now();
          }),
    );
  }

  DateTime get today => dayOf(now());
  bool get connected => client != null;

  Future<void> init({bool timers = true}) async {
    _timers = timers;
    await submitter.recoverInterrupted();
    await _loadSettings();
    await timer.restore();
    await reload();
    _updates = db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            db.issues,
            db.timeEntries,
            db.remoteEntries,
            db.syncedMonths,
            db.separatedPairs,
            db.absenceTypes,
            db.absences,
            db.fundVersions,
            db.customHolidays,
          ]),
        )
        .listen((_) => unawaited(reload()));
    desktop.onSession(timer.onSessionEvent);
    _registerHotkey();
    if (timers) {
      _second = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      _quarter = Timer.periodic(const Duration(minutes: 15), (_) {
        unawaited(refresh());
        unawaited(loadCompany());
      });
    }
    _updateTray();
    await _restoreDevices();
    if (timers) {
      _devicesTimer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => unawaited(syncDevices()),
      );
    }
    _localChanges = db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            db.timeEntries,
            db.issues,
            db.absenceTypes,
            db.absences,
            db.fundVersions,
            db.customHolidays,
            db.prefs,
          ]),
        )
        .listen((_) {
          if (devices == null) return;
          _devicesSoon?.cancel();
          _devicesSoon = Timer(const Duration(milliseconds: 100), () async {
            if (!_disposed && (await devices?.hasChanges ?? false)) {
              await syncDevices();
            }
          });
        });
    if (connected) unawaited(_afterConnect());
    unawaited(syncDevices());
    unawaited(loadCompany());
    _watchDevices();
  }

  @override
  void dispose() {
    _second?.cancel();
    _quarter?.cancel();
    unawaited(_updates?.cancel());
    _devicesTimer?.cancel();
    _devicesSoon?.cancel();
    unawaited(_localChanges?.cancel());
    _watchAgain?.cancel();
    _stopWatching();
    devices?.close();
    _firebase?.close();
    timer.dispose();
    client?.close();
    super.dispose();
  }

  Future<void> _tick() async {
    await timer.tick();
    if (!desktop.isBrowser) _followUser(desktop.lastInput(now()));
    ticker.value++;
    _updateTray();
  }

  void _timerChanged() {
    if (timer.idle?.returnedAt != null) desktop.showWindow();
    _updateTray();
    notifyListeners();
  }

  // ---- načítanie dát

  /// Načíta dáta z databázy. Súbežné volania sa spoja do jedného.
  Future<void> reload() {
    _dirty = true;
    return _loading ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (_dirty && !_disposed) {
        _dirty = false;
        await _reload();
      }
    } finally {
      _loading = null;
    }
  }

  Future<void> _reload() async {
    _entries = await db.select(db.timeEntries).get();
    _remote = {
      for (final r in await db.select(db.remoteEntries).get()) r.id: r,
    };
    _issues = {for (final i in await db.select(db.issues).get()) i.id: i};
    _synced = {
      for (final m in await db.select(db.syncedMonths).get())
        m.month: m.syncedAt,
    };
    _separated = {
      for (final p in await db.select(db.separatedPairs).get())
        (p.entryId, p.remoteId),
    };
    absenceTypes = await db.select(db.absenceTypes).get();
    absences = await db.select(db.absences).get();
    fundVersions = await db.select(db.fundVersions).get()
      ..sort((a, b) => a.validFrom.compareTo(b.validFrom));
    customHolidays = await db.select(db.customHolidays).get()
      ..sort((a, b) => a.day.compareTo(b.day));
    final linked = {for (final e in _entries) ?e.redmineId};
    _duplicates = duplicatesOf(
      _entries,
      _remote.values.where((r) => !linked.contains(r.id)),
      _separated,
      now(),
    );
    _linked = linked;
    if (!_disposed) notifyListeners();
  }

  Set<int> _linked = const {};

  IssueRef issueRef(int? id, [String project = '']) {
    if (id == 0) return IssueRef.none;
    final i = _issues[id];
    return i == null
        ? IssueRef(id ?? 0, id == null ? 'Bez úlohy' : 'Úloha #$id', project)
        : IssueRef(i.id, i.subject, i.project);
  }

  List<IssueRef> get favorites => [
    for (final i in _issues.values)
      if (i.favorite) IssueRef(i.id, i.subject, i.project),
  ];

  bool isFavorite(int id) => _issues[id]?.favorite ?? false;

  List<IssueRef> recent([int limit = 5]) {
    // Na dovolenke sa časovač nespúšťa.
    final absent = {for (final t in absenceTypes) ?t.issueId};
    final used =
        _issues.values
            .where((i) => i.lastUsedAt != null && !absent.contains(i.id))
            .toList()
          ..sort((a, b) => b.lastUsedAt!.compareTo(a.lastUsedAt!));
    return [
      for (final i in used.take(limit)) IssueRef(i.id, i.subject, i.project),
    ];
  }

  String? issueUrl(int id) => settings.url.isEmpty || id <= 0
      ? null
      : '${settings.url.replaceFirst(RegExp(r'/+$'), '')}/issues/$id';

  void openIssue(int id) {
    final url = issueUrl(id);
    if (url != null) desktop.openUrl(url);
  }

  Future<void> toggleFavorite(IssueRef issue) async {
    final on = !isFavorite(issue.id);
    await db.rememberIssue(issue);
    await (db.update(db.issues)..where((i) => i.id.equals(issue.id))).write(
      IssuesCompanion(favorite: Value(on)),
    );
  }

  // ---- prehľady

  int _minutesOn(Entry e, DateTime day) {
    if (!e.running) return e.day == day ? e.minutesAt(now()) : 0;
    // Bežiaci záznam sa rozdelí cez polnoc až po zastavení.
    final from = startOfDay(day), to = startOfDay(addDays(day, 1));
    final a = e.startAt.isAfter(from) ? e.startAt : from;
    final n = now(), b = n.isBefore(to) ? n : to;
    return max(0, b.difference(a).inMinutes);
  }

  bool _onDay(Entry e, DateTime day) =>
      e.running ? !e.day.isAfter(day) && !day.isAfter(today) : e.day == day;

  List<DayRow> rowsFor(DateTime day) {
    final rows = <DayRow>[];
    for (final e in _entries.where((e) => _onDay(e, day))) {
      final remote = e.redmineId == null ? null : _remote[e.redmineId];
      if (remote != null && remote.day != day) continue;
      final dup = _duplicates[e.id];
      final synced = _synced[monthOf(day)];
      rows.add(
        DayRow(
          entry: e,
          issue: issueRef(e.issueId),
          day: day,
          remote: dup != null ? _remote[dup] : remote,
          minutes: remote?.minutes ?? _minutesOn(e, day),
          missing:
              e.status == EntryStatus.sent &&
              remote == null &&
              synced != null &&
              e.sentAt != null &&
              synced.isAfter(e.sentAt!),
          state: e.running
              ? RowState.running
              : dup != null
              ? RowState.duplicate
              : switch (e.status) {
                  EntryStatus.draft => RowState.draft,
                  EntryStatus.failed => RowState.failed,
                  EntryStatus.sent => RowState.sent,
                  _ => RowState.verifying,
                },
        ),
      );
    }
    rows.sort((a, b) => a.entry!.startAt.compareTo(b.entry!.startAt));
    final external =
        [
          for (final r in _remote.values)
            if (r.day == day && (!_linked.contains(r.id) || _movedHere(r)))
              DayRow(
                remote: r,
                issue: issueRef(r.issueId, r.project),
                day: day,
                minutes: r.minutes,
                state: RowState.external,
              ),
        ]..sort((a, b) {
          // Bez času idú na koniec.
          final byTime = (a.tracked?.from ?? 1440).compareTo(
            b.tracked?.from ?? 1440,
          );
          return byTime != 0 ? byTime : a.remote!.id.compareTo(b.remote!.id);
        });
    return [...rows, ...external];
  }

  /// Odoslaný záznam, ktorému v Redmine zmenili dátum, patrí k novému dňu.
  bool _movedHere(RemoteEntry r) =>
      _entries.any((e) => e.redmineId == r.id && e.day != r.day);

  /// Či sa riadok ráta do súčtu. Možná duplicita sa ráta raz (cez Redmine).
  static bool counted(DayRow r) => r.state != RowState.duplicate && !r.missing;

  static int total(Iterable<DayRow> rows, [RowState? state]) => rows
      .where((r) => counted(r) && (state == null || r.state == state))
      .fold(0, (s, r) => s + r.minutes);

  /// Minúty z Redmine, pri ktorých sa nevie, kedy počas dňa boli.
  static int untimed(Iterable<DayRow> rows) =>
      total(rows.where((r) => r.tracked == null), RowState.external);

  Iterable<DayRow> _balanceRows(DateTime day) =>
      rowsFor(day)
          .where((r) => counted(r) && (settings.countDrafts || r.locked));

  int workedOn(DateTime day) =>
      _balanceRows(day)
          .where((r) => absenceTypeOf(r) == null)
          .fold(0, (s, r) => s + r.minutes);

  /// Typ neprítomnosti, ak je čas zapísaný v jeho úlohe. Keď má jednu úlohu
  /// viac typov, rozhodne názov typu na začiatku komentára.
  AbsenceType? absenceTypeOf(DayRow r) {
    final types = absenceTypes.where(
      (t) => t.issueId != null && t.issueId == r.issue.id,
    );
    final text = r.comment.toLowerCase();
    return types
            .where((t) => text.startsWith(t.name.toLowerCase()))
            .firstOrNull ??
        types.firstOrNull;
  }

  Future<void> setAbsenceIssue(AbsenceType type, IssueRef? issue) async {
    if (issue != null) await db.rememberIssue(issue);
    await (db.update(db.absenceTypes)..where((t) => t.id.equals(type.id)))
        .write(AbsenceTypesCompanion(issueId: Value(issue?.id)));
  }

  /// Dĺžka celého dňa neprítomnosti, vo voľný deň podľa pondelka.
  int fullDay(DateTime day) {
    final fund = dayBalance(day).baseFund;
    if (fund > 0) return fund;
    final monday = _versionFor(day)?.mon ?? 0;
    return monday > 0 ? monday : 480;
  }

  String? holidayOn(DateTime day) =>
      customHolidays.where((h) => h.day == day).firstOrNull?.name ??
      (_holidayCache[day.year] ??= slovakHolidays(day.year))[day];

  FundVersion? _versionFor(DateTime day) =>
      fundVersions.where((v) => !v.validFrom.isAfter(day)).lastOrNull ??
      fundVersions.firstOrNull;

  FundVersion? get currentFund => _versionFor(today);

  DayBalance dayBalance(DateTime day) {
    return evaluateDay(
      day: day,
      scheduledFund: _versionFor(day)?.week[day.weekday - 1] ?? 0,
      worked: workedOn(day),
      holiday: holidayOn(day),
      absences: [
        for (final a in absences)
          if (a.day == day) absencePart(a),
        for (final r in _balanceRows(day))
          if (absenceTypeOf(r) case final t?)
            AbsencePart(t.name, r.minutes, t.effect),
      ],
    );
  }

  AbsencePart absencePart(Absence a) {
    final type = absenceTypes.where((t) => t.id == a.typeId).firstOrNull;
    return AbsencePart(
      type?.name ?? '',
      a.minutes,
      a.effect ?? type?.effect ?? AbsenceEffect.worked,
    );
  }

  /// Uloží neprítomnosť. Pri viacerých dňoch preskočí voľné dni.
  Future<void> saveAbsence({
    int? replaces,
    required int typeId,
    required DateTime first,
    required DateTime last,
    int? minutes,
    int? fromMinute,
    AbsenceEffect? effect,
    String note = '',
  }) async {
    final single = first == last;
    final days = [
      for (var d = first; !d.isAfter(last); d = addDays(d, 1))
        if (single || dayBalance(d).baseFund > 0) d,
    ];
    if (days.isEmpty) {
      throw const UserError('V tomto období nie je žiadny pracovný deň.');
    }
    await db.transaction(() async {
      if (replaces != null) await deleteAbsence(replaces);
      for (final d in days) {
        await db
            .into(db.absences)
            .insert(
              AbsencesCompanion.insert(
                typeId: typeId,
                day: d,
                minutes: Value(minutes),
                fromMinute: Value(fromMinute),
                effect: Value(effect),
                note: Value(note),
              ),
            );
      }
    });
    await reload();
  }

  /// Zapíše neprítomnosť ako záznamy na odoslanie do úlohy jej typu.
  Future<void> logAbsence({
    required AbsenceType type,
    required DateTime first,
    required DateTime last,
    int? minutes,
    int? fromMinute,
    String note = '',
  }) async {
    final days = [
      for (var d = first; !d.isAfter(last); d = addDays(d, 1))
        if (dayBalance(d).baseFund > 0) d,
    ];
    if (days.isEmpty) {
      throw const UserError('V tomto období nie je žiadny pracovný deň.');
    }
    final activity = defaultActivity;
    await db.transaction(() async {
      for (final d in days) {
        final length = minutes ?? dayBalance(d).baseFund;
        final start = min(fromMinute ?? 480, 1440 - length);
        await entries.add(
          issue: issueRef(type.issueId),
          start: atMinute(d, start),
          end: atMinute(d, start + length),
          activityId: activity?.id,
          activityName: activity?.name ?? '',
          comment: absenceComment(type, note),
        );
      }
    });
    await reload();
  }

  static String absenceComment(AbsenceType type, [String note = '']) =>
      note.trim().isEmpty ? type.name : '${type.name}: ${note.trim()}';

  Future<void> deleteAbsence(int id) =>
      (db.delete(db.absences)..where((a) => a.id.equals(id))).go();

  MonthBalance monthBalance(DateTime month) {
    var carried = 0;
    final from = settings.carryFrom;
    if (from != null) {
      for (var m = from; m.isBefore(month); m = addMonths(m, 1)) {
        carried += _month(m, 0).closed;
      }
    }
    return _month(month, carried);
  }

  MonthBalance _month(DateTime month, int carried) => MonthBalance(
    [
      for (var i = 0; i < daysInMonth(month); i++)
        dayBalance(addDays(month, i)),
    ],
    today,
    carried: carried,
  );

  // ---- časovač

  Named? get defaultActivity =>
      activities.where((a) => a.id == settings.activityId).firstOrNull ??
      activities
          .where((a) => a.name.trim().toLowerCase() == 'standard work')
          .firstOrNull;

  /// S [like] prevezme aktivitu a komentár z existujúceho záznamu.
  Future<void> startIssue(IssueRef issue, {DayRow? like}) async {
    // Bez predvolenej aktivity sa preberie z posledného záznamu úlohy, inak
    // z posledného záznamu vôbec.
    final past = _entries.where((e) => e.activityId != null).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final last =
        past.where((e) => e.issueId == issue.id).lastOrNull ?? past.lastOrNull;
    final same = like?.entry?.activityId ?? like?.remote?.activityId;
    final activity = same != null
        ? Named(same, like!.activity)
        : defaultActivity ??
              (last == null
                  ? null
                  : Named(last.activityId!, last.activityName));
    await timer.start(
      issue,
      activityId: activity?.id,
      activityName: activity?.name ?? '',
      comment: like?.comment ?? '',
    );
  }

  Future<void> stop() async {
    if (!await timer.stop()) {
      notice.value = 'Záznam kratší ako pol minúty sa neuložil.';
    }
  }

  /// Skratka a ikona v lište: zastaví, alebo spustí naposledy použitú úlohu.
  Future<void> toggle() async {
    if (timer.running != null) return stop();
    final last = recent(1).firstOrNull;
    if (last == null) {
      notice.value = 'Najprv spustite časovač na niektorej úlohe.';
      desktop.showWindow();
      return;
    }
    await startIssue(last);
  }

  void _updateTray() {
    final running = timer.running;
    final issue = running == null
        ? recent(1).firstOrNull
        : issueRef(running.issueId);
    final time = running == null ? '' : hm(running.minutesAt(now()));
    String label(IssueRef i) {
      final s = i.label;
      return s.length > 60 ? '${s.substring(0, 59)}…' : s;
    }

    desktop.updateTray(
      TrayState(
        running: running != null,
        tooltip: running == null
            ? 'Redmine Tracker, časovač nebeží'
            : 'Beží $time, ${label(issue!)}',
        title: issue == null ? 'Časovač nebeží' : label(issue),
        toggleLabel: running == null ? 'Spustiť' : 'Zastaviť',
        canToggle: issue != null,
        recent: [
          for (final i in recent(6))
            if (i.id != issue?.id) (i.id, label(i)),
        ],
      ),
    );
  }

  // ---- Redmine

  /// Nastavenia, ktoré sa synchronizujú medzi zariadeniami.
  Future<void> _loadShared() async {
    final p = {for (final r in await db.select(db.prefs).get()) r.key: r.value};
    settings
      ..theme = AppTheme.values.asNameMap()[p['theme']] ?? AppTheme.system
      ..idleMinutes = int.tryParse(p['idleMinutes'] ?? '') ?? 10
      ..awayCountsAsIdle = p['awayIdle'] != 'false'
      ..countDrafts = p['countDrafts'] != 'false'
      ..activityId = int.tryParse(p['activityId'] ?? '')
      ..carryFrom = p['carryFrom'] == null
          ? null
          : parseIsoDay(p['carryFrom']!);
    timer.idleLimit = Duration(minutes: settings.idleMinutes);
    timer.awayCountsAsIdle = settings.awayCountsAsIdle;
  }

  Future<void> _loadSettings() async {
    final s = settings;
    final p = {for (final r in await db.select(db.prefs).get()) r.key: r.value};
    s
      ..url = p['url'] ?? ''
      ..autostart = await home.pref('autostart') == 'true'
      ..closeToTray = await home.pref('closeToTray') != 'false'
      ..hotkey = await home.pref('hotkey') ?? 'Ctrl+Alt+T';
    await _loadShared();
    try {
      if (p['filter'] != null) {
        s.filter = IssueFilter.fromJson(
          jsonDecode(p['filter']!) as Map<String, dynamic>,
        );
      }
      activities = [
        for (final a in jsonDecode(p['activities'] ?? '[]') as List)
          Named.fromJson(a as Map<String, dynamic>),
      ];
    } catch (_) {
      // Poškodená vyrovnávacia pamäť, použijú sa predvolené hodnoty.
    }
    if (workplace != null) return _useCompany();
    try {
      final key = await desktop.readSecret(Secret.redmineKey);
      hasApiKey = key != null && key.isNotEmpty;
      if (hasApiKey && s.url.isNotEmpty) client = _newClient(s.url, key!);
    } catch (_) {
      syncError = 'Uložený API kľúč sa nedá prečítať, zadajte ho znova.';
    }
  }

  /// Adresu Redmine určuje firma a API kľúč má server.
  Future<void> _useCompany() async {
    final c = workplace!.company;
    final url = c.redmineUrl ?? '';
    if (settings.url.isNotEmpty && settings.url != url) await _forgetRemote();
    settings.url = url;
    await db.setPref('url', url);
    hasApiKey = c.redmineKey;
    final ready = url.isNotEmpty && hasApiKey;
    if (ready == connected) return;
    client?.close();
    me = null;
    client = ready
        ? RedmineClient(
            baseUrl: '${workplace!.server.api('companies/${c.id}/redmine')}',
            server: workplace!.server,
            httpClient: httpClient?.call(),
          )
        : null;
  }

  /// Správca firmy medzitým zmenil jej nastavenia.
  Future<void> updateCompany(ServerCompany company) async {
    final before = connected;
    workplace!.company = company;
    await _useCompany();
    notifyListeners();
    if (connected && !before) unawaited(_afterConnect());
  }

  /// Údaje patria k jednému Redmine a jednému človeku v ňom.
  Future<void> _forgetRemote() => db.transaction(() async {
    await db.delete(db.remoteEntries).go();
    await db.delete(db.syncedMonths).go();
  });

  /// Pošle API kľúč firemnému serveru, ten ho overí a uloží zašifrovaný.
  Future<Named> connectCompany(String key) async {
    if (key.trim().isEmpty) throw const UserError('Zadajte API kľúč.');
    final before = me, w = workplace!;
    try {
      await w.server.call(
        'PUT',
        'companies/${w.company.id}/redmine-key',
        body: {'key': key.trim()},
      );
    } on ServerException catch (e) {
      throw UserError(e.message);
    }
    w.company = w.company.withKey();
    await _useCompany();
    final user = await client!.currentUser();
    if (before != null && before.id != user.id) await _forgetRemote();
    me = user;
    notifyListeners();
    unawaited(_afterConnect());
    return user;
  }

  RedmineClient _newClient(String url, String key) => RedmineClient(
    baseUrl: url,
    apiKey: key,
    httpClient: httpClient?.call(),
    explain: desktop.explainUnreachable,
  );

  /// Uloží nastavenie a hneď ho použije.
  Future<void> saveSettings(void Function(Settings s) change) async {
    final s = settings;
    final hotkey = s.hotkey, autostart = s.autostart;
    change(s);
    if (s.autostart != autostart && !desktop.setAutostart(s.autostart)) {
      s.autostart = autostart;
      notice.value = 'Spustenie po štarte Windows sa nepodarilo nastaviť.';
    }
    timer.idleLimit = Duration(minutes: s.idleMinutes);
    timer.awayCountsAsIdle = s.awayCountsAsIdle;
    if (s.hotkey != hotkey) _registerHotkey();
    for (final (k, v) in [
      ('autostart', '${s.autostart}'),
      ('closeToTray', '${s.closeToTray}'),
      ('hotkey', s.hotkey),
    ]) {
      await home.setPref(k, v);
    }
    for (final (k, v) in [
      ('theme', s.theme.name),
      ('idleMinutes', '${s.idleMinutes}'),
      ('awayIdle', '${s.awayCountsAsIdle}'),
      ('countDrafts', '${s.countDrafts}'),
      ('activityId', s.activityId?.toString()),
      ('carryFrom', s.carryFrom == null ? null : isoDay(s.carryFrom!)),
      ('filter', jsonEncode(s.filter)),
    ]) {
      await db.setPref(k, v);
    }
    notifyListeners();
  }

  void _registerHotkey() {
    final key = settings.hotkey;
    hotkeyFailed = !desktop.setHotkey(
      key.isEmpty ? null : key,
      () => unawaited(toggle()),
    );
  }

  /// Otestuje pripojenie a pri úspechu ho uloží. Prázdny [key] = ten uložený.
  Future<Named> connect(String url, String key) async {
    final useKey = key.trim().isEmpty
        ? await desktop.readSecret(Secret.redmineKey) ?? ''
        : key.trim();
    if (useKey.isEmpty) throw const UserError('Zadajte API kľúč.');
    final next = _newClient(url, useKey);
    final Named user;
    try {
      user = await next.currentUser();
    } catch (_) {
      next.close();
      rethrow;
    }
    final changed =
        '${next.base}' != settings.url || (me != null && me!.id != user.id);
    if (changed && settings.url.isNotEmpty) {
      await _forgetRemote();
    }
    if (key.trim().isNotEmpty) {
      await desktop.writeSecret(Secret.redmineKey, useKey);
    }
    client?.close();
    client = next;
    me = user;
    hasApiKey = true;
    settings.url = '${next.base}';
    await db.setPref('url', settings.url);
    notifyListeners();
    unawaited(_afterConnect());
    return user;
  }

  Future<void> _afterConnect() async {
    try {
      activities = await client!.activities();
      await db.setPref(
        'activities',
        jsonEncode([
          for (final a in activities) {'id': a.id, 'name': a.name},
        ]),
      );
      me ??= await client!.currentUser();
      notifyListeners();
    } on RedmineException {
      // Chybu ukáže načítanie nižšie, zatiaľ platia naposledy známe aktivity.
    }
    await refresh();
    await verifyPending();
  }

  /// Načíta záznamy z Redmine za aktuálny a predošlý mesiac.
  Future<void> refresh([DateTime? month]) async {
    final c = client;
    if (c == null || syncing) return;
    syncing = true;
    notifyListeners();
    try {
      final current = monthOf(today);
      await sync.syncMonths(c, {
        if (month != null)
          monthOf(month)
        else ...{
          addMonths(current, -1),
          current,
          if (settings.carryFrom != null)
            for (
              var m = settings.carryFrom!;
              m.isBefore(current);
              m = addMonths(m, 1)
            )
              if (!_synced.containsKey(m)) m,
        },
      });
      lastSync = now();
      syncError = null;
    } on RedmineException catch (e) {
      syncError = e.message;
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  /// Kedy sa mesiac naposledy načítal z Redmine, null = ešte nikdy.
  DateTime? syncedAt(DateTime month) => _synced[month];

  /// Pri listovaní do minulosti dotiahne mesiac, ktorý ešte nie je načítaný.
  void ensureMonth(DateTime day) {
    final m = monthOf(day);
    if (connected && !syncing && !_synced.containsKey(m)) {
      unawaited(refresh(m));
    }
  }

  Future<SubmitResult> submit(Iterable<int> ids) async {
    final c = client;
    if (c == null) {
      throw const UserError('Najprv nastavte pripojenie na Redmine.');
    }
    // Čo je už odoslané z iného zariadenia, sa nemá poslať znova.
    await syncDevices();
    return submitter.submit(c, ids);
  }

  Future<void> verifyPending() async {
    final c = client;
    if (c != null) await submitter.verifyAll(c);
  }

  // ---- synchronizácia medzi zariadeniami

  /// Spojenie skončí až zavretím úložiska, chybu z neho už nikto nečaká.
  void _stopWatching() =>
      unawaited(_remoteChanges?.cancel().catchError((_) {}));

  /// Počúva zmeny z iných zariadení. Pravidelná synchronizácia ostáva ako
  /// poistka, keby spojenie nešlo udržať.
  void _watchDevices() {
    _watchAgain?.cancel();
    _stopWatching();
    _remoteChanges = null;
    final sync = devices;
    if (sync == null || _disposed || !_timers) return;
    void again() {
      if (_disposed || devices != sync) return;
      _watchAgain?.cancel();
      _watchAgain = Timer(
        Duration(seconds: min(60, 1 << min(6, _watchFailures++))),
        _watchDevices,
      );
    }

    _remoteChanges = sync.remoteChanges.listen(
      (_) {
        _watchFailures = 0;
        unawaited(syncDevices());
      },
      onError: (_) => again(),
      onDone: again,
      cancelOnError: true,
    );
  }

  /// Použije nastavenia, ktoré prišli z iného zariadenia.
  Future<void> _useSharedSettings() async {
    await _loadShared();
    await reload();
  }

  Future<DeviceSync> _deviceSync(SyncStore store) async {
    var id = await db.pref('device.id');
    if (id == null) await db.setPref('device.id', id = newUid());
    return DeviceSync(
      db,
      timer,
      store,
      deviceId: id,
      deviceName: desktop.deviceName,
    )..onSettings = _useSharedSettings;
  }

  FirebaseClient _newFirebase(String url, String key) => FirebaseClient(
    databaseUrl: url,
    apiKey: key,
    httpClient: firebaseHttp?.call(),
  );

  Future<void> _restoreDevices() async {
    if (workplace case final w?) {
      devices = await _deviceSync(
        ServerStore(
          w.server,
          w.company.id,
          w.userId,
          serverHttp: httpClient,
          firebaseHttp: firebaseHttp,
        ),
      );
      return devices!.check();
    }
    devicesUrl = await db.pref('devices.url') ?? '';
    devicesKey = await db.pref('devices.key') ?? '';
    devicesEmail = await db.pref('devices.email') ?? '';
    companyMode = await db.pref('devices.company') == 'true';
    final uid = await db.pref('devices.uid');
    final link = desktop.invitation;
    if (link != null) {
      if (uid == null) {
        await useInvitation(link);
      } else if (Invitation.parse(link)?.databaseUrl != devicesUrl) {
        notice.value =
            'Odkaz patrí inej databáze. Ak ju chcete použiť, najprv sa '
            'v Nastaveniach odhláste.';
      }
    }
    if (uid == null) return;
    try {
      final token = await desktop.readSecret(Secret.firebaseToken);
      if (token == null) throw const FormatException();
      _savedToken = token;
      _useFirebase(
        _newFirebase(devicesUrl, devicesKey)
          ..uid = uid
          ..refreshToken = token,
      );
      devices = await _deviceSync(FirebaseStore(_firebase!));
    } catch (_) {
      devicesError = 'Synchronizácia je odhlásená, prihláste sa znova.';
    }
  }

  void _useFirebase(FirebaseClient? next) {
    _firebase?.close();
    _firebase = next;
  }

  Future<void> setCompanyMode(bool value) async {
    companyMode = value;
    founding = false;
    await db.setPref('devices.company', '$value');
    notifyListeners();
  }

  void setFounding(bool value) {
    founding = value;
    notifyListeners();
  }

  /// Otvoril sa firemný odkaz a treba sa už len prihlásiť.
  bool get invited =>
      desktop.invitation != null && companyMode && devices == null;

  /// Prevezme firemnú databázu z odkazu od správcu.
  Future<bool> useInvitation(String link) async {
    final invitation = Invitation.parse(link);
    if (invitation == null) return false;
    devicesUrl = invitation.databaseUrl;
    devicesKey = invitation.apiKey;
    await db.setPref('devices.url', devicesUrl);
    await db.setPref('devices.key', devicesKey);
    await setCompanyMode(true);
    return true;
  }

  Future<void> forgetInvitation() async {
    devicesUrl = devicesKey = '';
    await db.setPref('devices.url', null);
    await db.setPref('devices.key', null);
    notifyListeners();
  }

  Future<void> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) throw const UserError('Zadajte e-mail.');
    final client = _newFirebase(devicesUrl, devicesKey);
    try {
      await client.sendPasswordReset(email.trim());
    } finally {
      client.close();
    }
  }

  /// Prístup k firemnej časti databázy, null bez prihlásenia.
  Company? get companyAdmin => _firebase == null ? null : Company(_firebase!);

  /// Zistí, či je databáza firemná a či ju spravuje prihlásený používateľ.
  Future<void> loadCompany() async {
    final firebase = _firebase;
    if (firebase == null) return;
    try {
      final c = Company(firebase);
      final admin = await c.isAdmin();
      final config = await c.config();
      if (_disposed || firebase != _firebase) return;
      isAdmin = admin;
      company = config;
      companyChecked = true;
      notifyListeners();
    } on FirebaseException {
      // Dôvod ukáže synchronizácia záznamov.
    }
  }

  String _firebaseMessage(SyncException e) => e.denied && companyMode
      ? 'Firemná databáza vám nepovolila prístup. Správca vás musí pridať '
            'medzi používateľov.'
      : e.message;

  /// Prihlási sa, overí pravidlá databázy a zapne synchronizáciu.
  /// Heslo sa nikam neukladá.
  Future<void> connectDevices({
    required String url,
    required String key,
    required String email,
    required String password,
  }) async {
    if (key.trim().isEmpty) throw const UserError('Zadajte Web API kľúč.');
    if (email.trim().isEmpty || password.isEmpty) {
      throw const UserError('Zadajte e-mail a heslo.');
    }
    final next = _newFirebase(url, key.trim());
    final DeviceSync sync;
    try {
      await next.signIn(email.trim(), password);
      sync = await _deviceSync(FirebaseStore(next));
      await sync.check();
      await desktop.writeSecret(Secret.firebaseToken, next.refreshToken);
    } catch (e) {
      next.close();
      if (e is FirebaseException && e.denied) {
        throw FirebaseException(_firebaseMessage(e), denied: true);
      }
      rethrow;
    }
    _useFirebase(next);
    devices = sync;
    devicesUrl = '${next.database}';
    devicesKey = key.trim();
    devicesEmail = email.trim();
    await db.setPref('devices.url', devicesUrl);
    await db.setPref('devices.key', devicesKey);
    await db.setPref('devices.email', devicesEmail);
    await db.setPref('devices.uid', next.uid);
    await syncDevices();
    await loadCompany();
    _watchFailures = 0;
    _watchDevices();
  }

  /// Vypne synchronizáciu na tomto zariadení. Záznamy ostanú tu aj vo Firebase.
  Future<void> disconnectDevices() async {
    devices = null;
    timer.beforeIdle = null;
    _watchDevices();
    devicesError = null;
    devicesSyncedAt = null;
    company = null;
    isAdmin = companyChecked = false;
    _useFirebase(null);
    submitter.claim = null;
    await db.setPref('devices.uid', null);
    await desktop.writeSecret(Secret.firebaseToken, null);
    notifyListeners();
  }

  Future<void> syncDevices() async {
    final sync = devices;
    if (sync == null || _disposed) return;
    submitter.claim = sync.claim;
    timer.beforeIdle = () =>
        syncDevices().timeout(const Duration(seconds: 10), onTimeout: () {});
    String? error;
    try {
      await sync.sync();
      if (devices != sync) return;
      final token = _firebase?.refreshToken;
      if (token != null && token != _savedToken) {
        await desktop.writeSecret(Secret.firebaseToken, token);
        _savedToken = token;
      }
      devicesSyncedAt = now();
    } on SyncException catch (e) {
      error = _firebaseMessage(e);
      if (workplace != null && (e.signedOut || e.denied)) {
        workplace!.onAccessLost?.call();
      }
    } catch (_) {
      error = 'Synchronizácia sa nepodarila, skúsi sa znova.';
    }
    if (_disposed || devices != sync) return;
    devicesError = error;
    notifyListeners();
  }
}
