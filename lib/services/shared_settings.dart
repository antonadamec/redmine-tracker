import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/database.dart';
import '../domain/format.dart';
import '../domain/models.dart';

/// Nastavenia spoločné pre všetky zariadenia ako ploché dvojice kľúč a JSON.
///
/// Porovnáva sa so stavom z poslednej synchronizácie (`shared_values`), preto
/// zmeny netreba nikde zaznamenávať. Zariadenie, ktoré sa pripája prvýkrát,
/// preberie to, čo už vo Firebase je, a pridá len to, čo tam chýba. Keď sa
/// to isté zmení na dvoch miestach, platí zmena odoslaná neskôr a úprava
/// vyhrá nad zmazaním.
///
/// API kľúč, adresa Redmine, prihlásenie a veci jedného počítača (skratka,
/// lišta, spustenie po štarte) medzi ne nepatria.
class SharedSettings {
  SharedSettings(this._db);
  final AppDatabase _db;

  /// Predvoľby s hodnotou, ktorá platí, kým ju používateľ nezmení.
  static const _prefs = {
    'theme': 'system',
    'idleMinutes': '10',
    'awayIdle': 'true',
    'countDrafts': 'true',
    'activityId': '',
    'carryFrom': '',
  };

  /// Čo sa tu zmenilo od poslednej synchronizácie. null = zmazané.
  Future<Map<String, String?>> changes() => _db.transaction(() async {
    final local = await _local(), base = await _base();
    return {
      for (final MapEntry(:key, :value) in local.entries)
        if (base[key] != value) key: value,
      for (final MapEntry(:key, :value) in base.entries)
        if (value != null && !local.containsKey(key)) key: null,
    };
  });

  Future<void> sent(Map<String, String?> values) => _db.transaction(() async {
    for (final MapEntry(:key, :value) in values.entries) {
      await _setBase(key, value);
    }
  });

  /// Začne odznova, s inou databázou alebo používateľom.
  Future<void> forget() => _db.delete(_db.sharedValues).go();

  /// Uzly na zápis do Firebase. Názov úlohy ide mimo hodnoty: z Redmine sa
  /// obnovuje na každom zariadení sám a nemá sa kvôli nemu nič prepisovať.
  Future<Map<String, Object?>> nodes(Map<String, String?> values) async {
    final issues = {
      for (final i in await _db.select(_db.issues).get()) i.id: i,
    };
    Object? node(String key, String? value) {
      if (value == null) return {'deleted': true};
      final v = jsonDecode(value);
      final issue = issues[_issueOf(key, v)];
      return {
        'value': v,
        if (issue != null)
          'issue': {'subject': issue.subject, 'project': issue.project},
      };
    }

    return {
      for (final MapEntry(:key, :value) in values.entries)
        key: node(key, value),
    };
  }

  static int? _issueOf(String key, Object? value) => key.startsWith('favorite-')
      ? int.tryParse(key.substring(9))
      : value is Map && value['issue'] is int
      ? value['issue'] as int
      : null;

  /// Prevezme stav z Firebase. Vráti true, ak sa tu niečo zmenilo.
  Future<bool> merge(Object? json) => _db.transaction(() async {
    final remote = <String, String?>{
      if (json is Map)
        for (final MapEntry(:key, :value) in json.entries)
          if (value is Map)
            if (value['deleted'] == true)
              '$key': null
            else if (value.containsKey('value'))
              '$key': _canonical(value['value']),
    };
    await _adoptTwins(remote);
    final local = await _local(), base = await _base();
    for (final key in base.keys) {
      // V databáze už nie je, napríklad ju niekto vyprázdnil. Pošle sa znova.
      if (!remote.containsKey(key)) {
        await (_db.delete(
          _db.sharedValues,
        )..where((v) => v.key.equals(key))).go();
      }
    }
    final apply = <String, String?>{};
    for (final MapEntry(:key, value: theirs) in remote.entries) {
      final mine = local[key];
      if (theirs == mine) {
        await _setBase(key, theirs);
      } else if (!base.containsKey(key) || base[key] == mine) {
        apply[key] = theirs;
      } else if (base[key] != theirs && mine == null) {
        apply[key] = theirs;
      }
    }
    // Neprítomnosť potrebuje svoj typ, zmazanie ide v opačnom poradí.
    int order(MapEntry<String, String?> e) =>
        e.key.startsWith('type-') ? (e.value == null ? 2 : 0) : 1;
    final sorted = apply.entries.toList()
      ..sort((a, b) => order(a).compareTo(order(b)));
    var changed = false;
    for (final MapEntry(:key, :value) in sorted) {
      if (value != null) await _knowIssue(key, (json as Map)[key] as Map);
      if (await _apply(key, value)) {
        await _setBase(key, value);
        changed = true;
      }
    }
    return changed;
  });

  // ---- lokálny stav

  Future<Map<String, String?>> _base() async => {
    for (final v in await _db.select(_db.sharedValues).get()) v.key: v.value,
  };

  Future<void> _setBase(String key, String? value) => _db
      .into(_db.sharedValues)
      .insertOnConflictUpdate(
        SharedValuesCompanion.insert(key: key, value: Value(value)),
      );

  Future<Map<String, String>> _local() async {
    final types = await _db.select(_db.absenceTypes).get();
    final uids = {for (final t in types) t.id: t.uid};
    final favorites = await (_db.select(
      _db.issues,
    )..where((i) => i.favorite)).get();
    final values = <String, Object?>{
      for (final MapEntry(:key, value: standard) in _prefs.entries)
        'pref-$key': await _db.pref(key) ?? standard,
      for (final f in await _db.select(_db.fundVersions).get())
        'fund-${isoDay(f.validFrom)}': f.week.join(' '),
      for (final h in await _db.select(_db.customHolidays).get())
        'holiday-${isoDay(h.day)}': h.name,
      for (final t in types)
        'type-${t.uid}': {
          'name': t.name,
          'effect': t.effect.name,
          'issue': t.issueId,
        },
      for (final a in await _db.select(_db.absences).get())
        'absence-${a.uid}': {
          'type': uids[a.typeId],
          'day': isoDay(a.day),
          'minutes': a.minutes,
          'from': a.fromMinute,
          'effect': a.effect?.name,
          'note': a.note,
        },
      for (final i in favorites) 'favorite-${i.id}': true,
    };
    return {
      for (final MapEntry(:key, :value) in values.entries)
        key: _canonical(value),
    };
  }

  /// Rovnaká hodnota má mať rovnaký text. Firebase kľúče zoradí a null vynechá.
  static String _canonical(Object? value) {
    Object? tidy(Object? v) => v is! Map
        ? v
        : {
            for (final k in v.keys.map((k) => '$k').toList()..sort())
              if (v[k] != null) k: tidy(v[k]),
          };
    return jsonEncode(tidy(value));
  }

  /// To isté zadané na dvoch počítačoch pred prvou synchronizáciou sa spojí.
  Future<void> _adoptTwins(Map<String, String?> remote) async {
    for (final kind in ['type-', 'absence-']) {
      final local = await _local(), base = await _base();
      final free = {
        for (final MapEntry(:key, :value) in local.entries)
          if (key.startsWith(kind) &&
              !remote.containsKey(key) &&
              !base.containsKey(key))
            key: value,
      };
      for (final MapEntry(:key, :value) in remote.entries) {
        if (value == null || !key.startsWith(kind) || local.containsKey(key)) {
          continue;
        }
        String? same(String v) => kind == 'type-'
            ? (jsonDecode(v) as Map)['name']?.toString().toLowerCase()
            : v;
        final twin = free.entries
            .where((e) => same(e.value) == same(value))
            .firstOrNull
            ?.key;
        if (twin == null) continue;
        free.remove(twin);
        final from = twin.substring(kind.length);
        final to = Value(key.substring(kind.length));
        if (kind == 'type-') {
          await (_db.update(_db.absenceTypes)..where((t) => t.uid.equals(from)))
              .write(AbsenceTypesCompanion(uid: to));
        } else {
          await (_db.update(_db.absences)..where((a) => a.uid.equals(from)))
              .write(AbsencesCompanion(uid: to));
        }
      }
    }
  }

  // ---- zápis hodnoty z iného zariadenia

  /// Vráti false, ak hodnote nerozumie, napríklad z novšej verzie appky.
  Future<bool> _apply(String key, String? value) async {
    final dash = key.indexOf('-');
    if (dash < 0) return false;
    final kind = key.substring(0, dash), id = key.substring(dash + 1);
    try {
      final v = value == null ? null : jsonDecode(value);
      return switch (kind) {
        'pref' => await _applyPref(id, v),
        'fund' => await _applyFund(parseIsoDay(id), v as String?),
        'holiday' => await _applyHoliday(parseIsoDay(id), v as String?),
        'type' => await _applyType(id, v as Map?),
        'absence' => await _applyAbsence(id, v as Map?),
        'favorite' => await _applyFavorite(int.parse(id), v as bool?),
        _ => false,
      };
    } on FormatException {
      return false;
    } on TypeError {
      return false;
    } on ArgumentError {
      return false;
    }
  }

  Future<bool> _applyPref(String key, Object? value) async {
    if (!_prefs.containsKey(key) || value is! String) return false;
    final ok =
        value.isEmpty && _prefs[key]!.isEmpty ||
        switch (key) {
          'theme' => const {'system', 'light', 'dark'}.contains(value),
          'idleMinutes' => (int.tryParse(value) ?? 0) > 0,
          'activityId' => int.tryParse(value) != null,
          'carryFrom' => isoDay(parseIsoDay(value)) == value,
          _ => const {'true', 'false'}.contains(value),
        };
    if (ok) await _db.setPref(key, value.isEmpty ? null : value);
    return ok;
  }

  Future<bool> _applyFund(DateTime day, String? value) async {
    if (value == null) {
      await (_db.delete(
        _db.fundVersions,
      )..where((f) => f.validFrom.equalsValue(day))).go();
      return true;
    }
    final week = value.split(' ').map(int.parse).toList();
    if (week.length != 7 || week.any((m) => m < 0 || m > 1440)) return false;
    await _db
        .into(_db.fundVersions)
        .insertOnConflictUpdate(
          FundVersionsCompanion.insert(
            validFrom: day,
            mon: week[0],
            tue: week[1],
            wed: week[2],
            thu: week[3],
            fri: week[4],
            sat: week[5],
            sun: week[6],
          ),
        );
    return true;
  }

  Future<bool> _applyHoliday(DateTime day, String? name) async {
    if (name == null) {
      await (_db.delete(
        _db.customHolidays,
      )..where((h) => h.day.equalsValue(day))).go();
    } else {
      await _db
          .into(_db.customHolidays)
          .insertOnConflictUpdate(
            CustomHolidaysCompanion.insert(day: day, name: name),
          );
    }
    return true;
  }

  Future<bool> _applyType(String uid, Map<dynamic, dynamic>? v) async {
    final mine = await (_db.select(
      _db.absenceTypes,
    )..where((t) => t.uid.equals(uid))).getSingleOrNull();
    if (v == null) {
      if (mine == null) return true;
      final used = await (_db.select(
        _db.absences,
      )..where((a) => a.typeId.equals(mine.id))).get();
      if (used.isNotEmpty) return false;
      await _db.delete(_db.absenceTypes).delete(mine);
      return true;
    }
    final issue = v['issue'] as int?;
    final name = v['name'] as String;
    final effect = AbsenceEffect.values.byName(v['effect'] as String);
    if (mine == null) {
      await _db
          .into(_db.absenceTypes)
          .insert(
            AbsenceTypesCompanion.insert(
              uid: Value(uid),
              name: name,
              effect: effect,
              issueId: Value(issue),
            ),
          );
    } else {
      await (_db.update(
        _db.absenceTypes,
      )..where((t) => t.id.equals(mine.id))).write(
        AbsenceTypesCompanion(
          name: Value(name),
          effect: Value(effect),
          issueId: Value(issue),
        ),
      );
    }
    return true;
  }

  Future<bool> _applyAbsence(String uid, Map<dynamic, dynamic>? v) async {
    if (v == null) {
      await (_db.delete(_db.absences)..where((a) => a.uid.equals(uid))).go();
      return true;
    }
    final type = await (_db.select(
      _db.absenceTypes,
    )..where((t) => t.uid.equals(v['type'] as String))).getSingleOrNull();
    if (type == null) return false;
    final effect = v['effect'] as String?;
    final row = AbsencesCompanion(
      uid: Value(uid),
      typeId: Value(type.id),
      day: Value(parseIsoDay(v['day'] as String)),
      minutes: Value(v['minutes'] as int?),
      fromMinute: Value(v['from'] as int?),
      effect: Value(
        effect == null ? null : AbsenceEffect.values.byName(effect),
      ),
      note: Value(v['note'] as String? ?? ''),
    );
    final updated = await (_db.update(
      _db.absences,
    )..where((a) => a.uid.equals(uid))).write(row);
    if (updated == 0) await _db.into(_db.absences).insert(row);
    return true;
  }

  Future<bool> _applyFavorite(int id, bool? on) async {
    await (_db.update(_db.issues)..where((i) => i.id.equals(id))).write(
      IssuesCompanion(favorite: Value(on ?? false)),
    );
    return true;
  }

  /// Uloží názov úlohy, ktorú toto zariadenie ešte nevidelo.
  Future<void> _knowIssue(String key, Map<dynamic, dynamic> node) async {
    final id = _issueOf(key, node['value']);
    if (id == null) return;
    final known = await (_db.select(
      _db.issues,
    )..where((i) => i.id.equals(id))).getSingleOrNull();
    if (known != null) return;
    final issue = node['issue'];
    String text(String field) =>
        issue is Map && issue[field] is String ? issue[field] as String : '';
    await _db.rememberIssue(IssueRef(id, text('subject'), text('project')));
  }
}
