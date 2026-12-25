// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $IssuesTable extends Issues with TableInfo<$IssuesTable, CachedIssue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IssuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectMeta = const VerificationMeta(
    'project',
  );
  @override
  late final GeneratedColumn<String> project = GeneratedColumn<String>(
    'project',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta(
    'favorite',
  );
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastUsedAtMeta = const VerificationMeta(
    'lastUsedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastUsedAt = GeneratedColumn<DateTime>(
    'last_used_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    subject,
    project,
    favorite,
    lastUsedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'issues';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedIssue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('project')) {
      context.handle(
        _projectMeta,
        project.isAcceptableOrUnknown(data['project']!, _projectMeta),
      );
    }
    if (data.containsKey('favorite')) {
      context.handle(
        _favoriteMeta,
        favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta),
      );
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
        _lastUsedAtMeta,
        lastUsedAt.isAcceptableOrUnknown(
          data['last_used_at']!,
          _lastUsedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedIssue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedIssue(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      project: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project'],
      )!,
      favorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favorite'],
      )!,
      lastUsedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_used_at'],
      ),
    );
  }

  @override
  $IssuesTable createAlias(String alias) {
    return $IssuesTable(attachedDatabase, alias);
  }
}

class CachedIssue extends DataClass implements Insertable<CachedIssue> {
  final int id;
  final String subject;
  final String project;
  final bool favorite;
  final DateTime? lastUsedAt;
  const CachedIssue({
    required this.id,
    required this.subject,
    required this.project,
    required this.favorite,
    this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['subject'] = Variable<String>(subject);
    map['project'] = Variable<String>(project);
    map['favorite'] = Variable<bool>(favorite);
    if (!nullToAbsent || lastUsedAt != null) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt);
    }
    return map;
  }

  IssuesCompanion toCompanion(bool nullToAbsent) {
    return IssuesCompanion(
      id: Value(id),
      subject: Value(subject),
      project: Value(project),
      favorite: Value(favorite),
      lastUsedAt: lastUsedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastUsedAt),
    );
  }

  factory CachedIssue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedIssue(
      id: serializer.fromJson<int>(json['id']),
      subject: serializer.fromJson<String>(json['subject']),
      project: serializer.fromJson<String>(json['project']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      lastUsedAt: serializer.fromJson<DateTime?>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'subject': serializer.toJson<String>(subject),
      'project': serializer.toJson<String>(project),
      'favorite': serializer.toJson<bool>(favorite),
      'lastUsedAt': serializer.toJson<DateTime?>(lastUsedAt),
    };
  }

  CachedIssue copyWith({
    int? id,
    String? subject,
    String? project,
    bool? favorite,
    Value<DateTime?> lastUsedAt = const Value.absent(),
  }) => CachedIssue(
    id: id ?? this.id,
    subject: subject ?? this.subject,
    project: project ?? this.project,
    favorite: favorite ?? this.favorite,
    lastUsedAt: lastUsedAt.present ? lastUsedAt.value : this.lastUsedAt,
  );
  CachedIssue copyWithCompanion(IssuesCompanion data) {
    return CachedIssue(
      id: data.id.present ? data.id.value : this.id,
      subject: data.subject.present ? data.subject.value : this.subject,
      project: data.project.present ? data.project.value : this.project,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedIssue(')
          ..write('id: $id, ')
          ..write('subject: $subject, ')
          ..write('project: $project, ')
          ..write('favorite: $favorite, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, subject, project, favorite, lastUsedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedIssue &&
          other.id == this.id &&
          other.subject == this.subject &&
          other.project == this.project &&
          other.favorite == this.favorite &&
          other.lastUsedAt == this.lastUsedAt);
}

class IssuesCompanion extends UpdateCompanion<CachedIssue> {
  final Value<int> id;
  final Value<String> subject;
  final Value<String> project;
  final Value<bool> favorite;
  final Value<DateTime?> lastUsedAt;
  const IssuesCompanion({
    this.id = const Value.absent(),
    this.subject = const Value.absent(),
    this.project = const Value.absent(),
    this.favorite = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
  });
  IssuesCompanion.insert({
    this.id = const Value.absent(),
    required String subject,
    this.project = const Value.absent(),
    this.favorite = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
  }) : subject = Value(subject);
  static Insertable<CachedIssue> custom({
    Expression<int>? id,
    Expression<String>? subject,
    Expression<String>? project,
    Expression<bool>? favorite,
    Expression<DateTime>? lastUsedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (subject != null) 'subject': subject,
      if (project != null) 'project': project,
      if (favorite != null) 'favorite': favorite,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
    });
  }

  IssuesCompanion copyWith({
    Value<int>? id,
    Value<String>? subject,
    Value<String>? project,
    Value<bool>? favorite,
    Value<DateTime?>? lastUsedAt,
  }) {
    return IssuesCompanion(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      project: project ?? this.project,
      favorite: favorite ?? this.favorite,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (project.present) {
      map['project'] = Variable<String>(project.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IssuesCompanion(')
          ..write('id: $id, ')
          ..write('subject: $subject, ')
          ..write('project: $project, ')
          ..write('favorite: $favorite, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }
}

class $TimeEntriesTable extends TimeEntries
    with TableInfo<$TimeEntriesTable, Entry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TimeEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
    clientDefault: newUid,
  );
  static const VerificationMeta _issueIdMeta = const VerificationMeta(
    'issueId',
  );
  @override
  late final GeneratedColumn<int> issueId = GeneratedColumn<int>(
    'issue_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activityIdMeta = const VerificationMeta(
    'activityId',
  );
  @override
  late final GeneratedColumn<int> activityId = GeneratedColumn<int>(
    'activity_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activityNameMeta = const VerificationMeta(
    'activityName',
  );
  @override
  late final GeneratedColumn<String> activityName = GeneratedColumn<String>(
    'activity_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _startAtMeta = const VerificationMeta(
    'startAt',
  );
  @override
  late final GeneratedColumn<DateTime> startAt = GeneratedColumn<DateTime>(
    'start_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endAtMeta = const VerificationMeta('endAt');
  @override
  late final GeneratedColumn<DateTime> endAt = GeneratedColumn<DateTime>(
    'end_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('draft'),
      ).withConverter<EntryStatus>($TimeEntriesTable.$converterstatus);
  static const VerificationMeta _redmineIdMeta = const VerificationMeta(
    'redmineId',
  );
  @override
  late final GeneratedColumn<int> redmineId = GeneratedColumn<int>(
    'redmine_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _submitAfterIdMeta = const VerificationMeta(
    'submitAfterId',
  );
  @override
  late final GeneratedColumn<int> submitAfterId = GeneratedColumn<int>(
    'submit_after_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sentAtMeta = const VerificationMeta('sentAt');
  @override
  late final GeneratedColumn<DateTime> sentAt = GeneratedColumn<DateTime>(
    'sent_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceMeta = const VerificationMeta('device');
  @override
  late final GeneratedColumn<String> device = GeneratedColumn<String>(
    'device',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    uid,
    issueId,
    activityId,
    activityName,
    comment,
    startAt,
    endAt,
    status,
    redmineId,
    error,
    submitAfterId,
    sentAt,
    device,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'time_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<Entry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    }
    if (data.containsKey('issue_id')) {
      context.handle(
        _issueIdMeta,
        issueId.isAcceptableOrUnknown(data['issue_id']!, _issueIdMeta),
      );
    } else if (isInserting) {
      context.missing(_issueIdMeta);
    }
    if (data.containsKey('activity_id')) {
      context.handle(
        _activityIdMeta,
        activityId.isAcceptableOrUnknown(data['activity_id']!, _activityIdMeta),
      );
    }
    if (data.containsKey('activity_name')) {
      context.handle(
        _activityNameMeta,
        activityName.isAcceptableOrUnknown(
          data['activity_name']!,
          _activityNameMeta,
        ),
      );
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('start_at')) {
      context.handle(
        _startAtMeta,
        startAt.isAcceptableOrUnknown(data['start_at']!, _startAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startAtMeta);
    }
    if (data.containsKey('end_at')) {
      context.handle(
        _endAtMeta,
        endAt.isAcceptableOrUnknown(data['end_at']!, _endAtMeta),
      );
    }
    if (data.containsKey('redmine_id')) {
      context.handle(
        _redmineIdMeta,
        redmineId.isAcceptableOrUnknown(data['redmine_id']!, _redmineIdMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('submit_after_id')) {
      context.handle(
        _submitAfterIdMeta,
        submitAfterId.isAcceptableOrUnknown(
          data['submit_after_id']!,
          _submitAfterIdMeta,
        ),
      );
    }
    if (data.containsKey('sent_at')) {
      context.handle(
        _sentAtMeta,
        sentAt.isAcceptableOrUnknown(data['sent_at']!, _sentAtMeta),
      );
    }
    if (data.containsKey('device')) {
      context.handle(
        _deviceMeta,
        device.isAcceptableOrUnknown(data['device']!, _deviceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Entry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Entry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      )!,
      issueId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}issue_id'],
      )!,
      activityId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}activity_id'],
      ),
      activityName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_name'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      )!,
      startAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_at'],
      )!,
      endAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_at'],
      ),
      status: $TimeEntriesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      redmineId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}redmine_id'],
      ),
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      submitAfterId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}submit_after_id'],
      ),
      sentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sent_at'],
      ),
      device: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device'],
      ),
    );
  }

  @override
  $TimeEntriesTable createAlias(String alias) {
    return $TimeEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryStatus, String, String> $converterstatus =
      const EnumNameConverter<EntryStatus>(EntryStatus.values);
}

class Entry extends DataClass implements Insertable<Entry> {
  final int id;
  final String uid;

  /// 0 = zatiaľ bez úlohy, taký záznam sa nedá odoslať
  final int issueId;
  final int? activityId;
  final String activityName;
  final String comment;
  final DateTime startAt;

  /// null = časovač práve beží
  final DateTime? endAt;
  final EntryStatus status;
  final int? redmineId;
  final String? error;

  /// Najvyššie známe ID v Redmine tesne pred odoslaním. Pri timeoute sa hľadá
  /// len medzi novšími záznamami.
  final int? submitAfterId;
  final DateTime? sentAt;

  /// Názov iného zariadenia, na ktorom záznam beží alebo sa odosiela.
  final String? device;
  const Entry({
    required this.id,
    required this.uid,
    required this.issueId,
    this.activityId,
    required this.activityName,
    required this.comment,
    required this.startAt,
    this.endAt,
    required this.status,
    this.redmineId,
    this.error,
    this.submitAfterId,
    this.sentAt,
    this.device,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['uid'] = Variable<String>(uid);
    map['issue_id'] = Variable<int>(issueId);
    if (!nullToAbsent || activityId != null) {
      map['activity_id'] = Variable<int>(activityId);
    }
    map['activity_name'] = Variable<String>(activityName);
    map['comment'] = Variable<String>(comment);
    map['start_at'] = Variable<DateTime>(startAt);
    if (!nullToAbsent || endAt != null) {
      map['end_at'] = Variable<DateTime>(endAt);
    }
    {
      map['status'] = Variable<String>(
        $TimeEntriesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || redmineId != null) {
      map['redmine_id'] = Variable<int>(redmineId);
    }
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    if (!nullToAbsent || submitAfterId != null) {
      map['submit_after_id'] = Variable<int>(submitAfterId);
    }
    if (!nullToAbsent || sentAt != null) {
      map['sent_at'] = Variable<DateTime>(sentAt);
    }
    if (!nullToAbsent || device != null) {
      map['device'] = Variable<String>(device);
    }
    return map;
  }

  TimeEntriesCompanion toCompanion(bool nullToAbsent) {
    return TimeEntriesCompanion(
      id: Value(id),
      uid: Value(uid),
      issueId: Value(issueId),
      activityId: activityId == null && nullToAbsent
          ? const Value.absent()
          : Value(activityId),
      activityName: Value(activityName),
      comment: Value(comment),
      startAt: Value(startAt),
      endAt: endAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endAt),
      status: Value(status),
      redmineId: redmineId == null && nullToAbsent
          ? const Value.absent()
          : Value(redmineId),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      submitAfterId: submitAfterId == null && nullToAbsent
          ? const Value.absent()
          : Value(submitAfterId),
      sentAt: sentAt == null && nullToAbsent
          ? const Value.absent()
          : Value(sentAt),
      device: device == null && nullToAbsent
          ? const Value.absent()
          : Value(device),
    );
  }

  factory Entry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Entry(
      id: serializer.fromJson<int>(json['id']),
      uid: serializer.fromJson<String>(json['uid']),
      issueId: serializer.fromJson<int>(json['issueId']),
      activityId: serializer.fromJson<int?>(json['activityId']),
      activityName: serializer.fromJson<String>(json['activityName']),
      comment: serializer.fromJson<String>(json['comment']),
      startAt: serializer.fromJson<DateTime>(json['startAt']),
      endAt: serializer.fromJson<DateTime?>(json['endAt']),
      status: $TimeEntriesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      redmineId: serializer.fromJson<int?>(json['redmineId']),
      error: serializer.fromJson<String?>(json['error']),
      submitAfterId: serializer.fromJson<int?>(json['submitAfterId']),
      sentAt: serializer.fromJson<DateTime?>(json['sentAt']),
      device: serializer.fromJson<String?>(json['device']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'uid': serializer.toJson<String>(uid),
      'issueId': serializer.toJson<int>(issueId),
      'activityId': serializer.toJson<int?>(activityId),
      'activityName': serializer.toJson<String>(activityName),
      'comment': serializer.toJson<String>(comment),
      'startAt': serializer.toJson<DateTime>(startAt),
      'endAt': serializer.toJson<DateTime?>(endAt),
      'status': serializer.toJson<String>(
        $TimeEntriesTable.$converterstatus.toJson(status),
      ),
      'redmineId': serializer.toJson<int?>(redmineId),
      'error': serializer.toJson<String?>(error),
      'submitAfterId': serializer.toJson<int?>(submitAfterId),
      'sentAt': serializer.toJson<DateTime?>(sentAt),
      'device': serializer.toJson<String?>(device),
    };
  }

  Entry copyWith({
    int? id,
    String? uid,
    int? issueId,
    Value<int?> activityId = const Value.absent(),
    String? activityName,
    String? comment,
    DateTime? startAt,
    Value<DateTime?> endAt = const Value.absent(),
    EntryStatus? status,
    Value<int?> redmineId = const Value.absent(),
    Value<String?> error = const Value.absent(),
    Value<int?> submitAfterId = const Value.absent(),
    Value<DateTime?> sentAt = const Value.absent(),
    Value<String?> device = const Value.absent(),
  }) => Entry(
    id: id ?? this.id,
    uid: uid ?? this.uid,
    issueId: issueId ?? this.issueId,
    activityId: activityId.present ? activityId.value : this.activityId,
    activityName: activityName ?? this.activityName,
    comment: comment ?? this.comment,
    startAt: startAt ?? this.startAt,
    endAt: endAt.present ? endAt.value : this.endAt,
    status: status ?? this.status,
    redmineId: redmineId.present ? redmineId.value : this.redmineId,
    error: error.present ? error.value : this.error,
    submitAfterId: submitAfterId.present
        ? submitAfterId.value
        : this.submitAfterId,
    sentAt: sentAt.present ? sentAt.value : this.sentAt,
    device: device.present ? device.value : this.device,
  );
  Entry copyWithCompanion(TimeEntriesCompanion data) {
    return Entry(
      id: data.id.present ? data.id.value : this.id,
      uid: data.uid.present ? data.uid.value : this.uid,
      issueId: data.issueId.present ? data.issueId.value : this.issueId,
      activityId: data.activityId.present
          ? data.activityId.value
          : this.activityId,
      activityName: data.activityName.present
          ? data.activityName.value
          : this.activityName,
      comment: data.comment.present ? data.comment.value : this.comment,
      startAt: data.startAt.present ? data.startAt.value : this.startAt,
      endAt: data.endAt.present ? data.endAt.value : this.endAt,
      status: data.status.present ? data.status.value : this.status,
      redmineId: data.redmineId.present ? data.redmineId.value : this.redmineId,
      error: data.error.present ? data.error.value : this.error,
      submitAfterId: data.submitAfterId.present
          ? data.submitAfterId.value
          : this.submitAfterId,
      sentAt: data.sentAt.present ? data.sentAt.value : this.sentAt,
      device: data.device.present ? data.device.value : this.device,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Entry(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('issueId: $issueId, ')
          ..write('activityId: $activityId, ')
          ..write('activityName: $activityName, ')
          ..write('comment: $comment, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('status: $status, ')
          ..write('redmineId: $redmineId, ')
          ..write('error: $error, ')
          ..write('submitAfterId: $submitAfterId, ')
          ..write('sentAt: $sentAt, ')
          ..write('device: $device')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    uid,
    issueId,
    activityId,
    activityName,
    comment,
    startAt,
    endAt,
    status,
    redmineId,
    error,
    submitAfterId,
    sentAt,
    device,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Entry &&
          other.id == this.id &&
          other.uid == this.uid &&
          other.issueId == this.issueId &&
          other.activityId == this.activityId &&
          other.activityName == this.activityName &&
          other.comment == this.comment &&
          other.startAt == this.startAt &&
          other.endAt == this.endAt &&
          other.status == this.status &&
          other.redmineId == this.redmineId &&
          other.error == this.error &&
          other.submitAfterId == this.submitAfterId &&
          other.sentAt == this.sentAt &&
          other.device == this.device);
}

class TimeEntriesCompanion extends UpdateCompanion<Entry> {
  final Value<int> id;
  final Value<String> uid;
  final Value<int> issueId;
  final Value<int?> activityId;
  final Value<String> activityName;
  final Value<String> comment;
  final Value<DateTime> startAt;
  final Value<DateTime?> endAt;
  final Value<EntryStatus> status;
  final Value<int?> redmineId;
  final Value<String?> error;
  final Value<int?> submitAfterId;
  final Value<DateTime?> sentAt;
  final Value<String?> device;
  const TimeEntriesCompanion({
    this.id = const Value.absent(),
    this.uid = const Value.absent(),
    this.issueId = const Value.absent(),
    this.activityId = const Value.absent(),
    this.activityName = const Value.absent(),
    this.comment = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.status = const Value.absent(),
    this.redmineId = const Value.absent(),
    this.error = const Value.absent(),
    this.submitAfterId = const Value.absent(),
    this.sentAt = const Value.absent(),
    this.device = const Value.absent(),
  });
  TimeEntriesCompanion.insert({
    this.id = const Value.absent(),
    this.uid = const Value.absent(),
    required int issueId,
    this.activityId = const Value.absent(),
    this.activityName = const Value.absent(),
    this.comment = const Value.absent(),
    required DateTime startAt,
    this.endAt = const Value.absent(),
    this.status = const Value.absent(),
    this.redmineId = const Value.absent(),
    this.error = const Value.absent(),
    this.submitAfterId = const Value.absent(),
    this.sentAt = const Value.absent(),
    this.device = const Value.absent(),
  }) : issueId = Value(issueId),
       startAt = Value(startAt);
  static Insertable<Entry> custom({
    Expression<int>? id,
    Expression<String>? uid,
    Expression<int>? issueId,
    Expression<int>? activityId,
    Expression<String>? activityName,
    Expression<String>? comment,
    Expression<DateTime>? startAt,
    Expression<DateTime>? endAt,
    Expression<String>? status,
    Expression<int>? redmineId,
    Expression<String>? error,
    Expression<int>? submitAfterId,
    Expression<DateTime>? sentAt,
    Expression<String>? device,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (uid != null) 'uid': uid,
      if (issueId != null) 'issue_id': issueId,
      if (activityId != null) 'activity_id': activityId,
      if (activityName != null) 'activity_name': activityName,
      if (comment != null) 'comment': comment,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (status != null) 'status': status,
      if (redmineId != null) 'redmine_id': redmineId,
      if (error != null) 'error': error,
      if (submitAfterId != null) 'submit_after_id': submitAfterId,
      if (sentAt != null) 'sent_at': sentAt,
      if (device != null) 'device': device,
    });
  }

  TimeEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? uid,
    Value<int>? issueId,
    Value<int?>? activityId,
    Value<String>? activityName,
    Value<String>? comment,
    Value<DateTime>? startAt,
    Value<DateTime?>? endAt,
    Value<EntryStatus>? status,
    Value<int?>? redmineId,
    Value<String?>? error,
    Value<int?>? submitAfterId,
    Value<DateTime?>? sentAt,
    Value<String?>? device,
  }) {
    return TimeEntriesCompanion(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      issueId: issueId ?? this.issueId,
      activityId: activityId ?? this.activityId,
      activityName: activityName ?? this.activityName,
      comment: comment ?? this.comment,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      status: status ?? this.status,
      redmineId: redmineId ?? this.redmineId,
      error: error ?? this.error,
      submitAfterId: submitAfterId ?? this.submitAfterId,
      sentAt: sentAt ?? this.sentAt,
      device: device ?? this.device,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (issueId.present) {
      map['issue_id'] = Variable<int>(issueId.value);
    }
    if (activityId.present) {
      map['activity_id'] = Variable<int>(activityId.value);
    }
    if (activityName.present) {
      map['activity_name'] = Variable<String>(activityName.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<DateTime>(startAt.value);
    }
    if (endAt.present) {
      map['end_at'] = Variable<DateTime>(endAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $TimeEntriesTable.$converterstatus.toSql(status.value),
      );
    }
    if (redmineId.present) {
      map['redmine_id'] = Variable<int>(redmineId.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (submitAfterId.present) {
      map['submit_after_id'] = Variable<int>(submitAfterId.value);
    }
    if (sentAt.present) {
      map['sent_at'] = Variable<DateTime>(sentAt.value);
    }
    if (device.present) {
      map['device'] = Variable<String>(device.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TimeEntriesCompanion(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('issueId: $issueId, ')
          ..write('activityId: $activityId, ')
          ..write('activityName: $activityName, ')
          ..write('comment: $comment, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('status: $status, ')
          ..write('redmineId: $redmineId, ')
          ..write('error: $error, ')
          ..write('submitAfterId: $submitAfterId, ')
          ..write('sentAt: $sentAt, ')
          ..write('device: $device')
          ..write(')'))
        .toString();
  }
}

class $EntryChangesTable extends EntryChanges
    with TableInfo<$EntryChangesTable, EntryChange> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntryChangesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _changedAtMeta = const VerificationMeta(
    'changedAt',
  );
  @override
  late final GeneratedColumn<int> changedAt = GeneratedColumn<int>(
    'changed_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [uid, changedAt, deleted];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry_changes';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryChange> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    } else if (isInserting) {
      context.missing(_uidMeta);
    }
    if (data.containsKey('changed_at')) {
      context.handle(
        _changedAtMeta,
        changedAt.isAcceptableOrUnknown(data['changed_at']!, _changedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_changedAtMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {uid};
  @override
  EntryChange map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryChange(
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      )!,
      changedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}changed_at'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $EntryChangesTable createAlias(String alias) {
    return $EntryChangesTable(attachedDatabase, alias);
  }
}

class EntryChange extends DataClass implements Insertable<EntryChange> {
  final String uid;

  /// Milisekundy od roku 1970, UTC.
  final int changedAt;
  final bool deleted;
  const EntryChange({
    required this.uid,
    required this.changedAt,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['uid'] = Variable<String>(uid);
    map['changed_at'] = Variable<int>(changedAt);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  EntryChangesCompanion toCompanion(bool nullToAbsent) {
    return EntryChangesCompanion(
      uid: Value(uid),
      changedAt: Value(changedAt),
      deleted: Value(deleted),
    );
  }

  factory EntryChange.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryChange(
      uid: serializer.fromJson<String>(json['uid']),
      changedAt: serializer.fromJson<int>(json['changedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'uid': serializer.toJson<String>(uid),
      'changedAt': serializer.toJson<int>(changedAt),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  EntryChange copyWith({String? uid, int? changedAt, bool? deleted}) =>
      EntryChange(
        uid: uid ?? this.uid,
        changedAt: changedAt ?? this.changedAt,
        deleted: deleted ?? this.deleted,
      );
  EntryChange copyWithCompanion(EntryChangesCompanion data) {
    return EntryChange(
      uid: data.uid.present ? data.uid.value : this.uid,
      changedAt: data.changedAt.present ? data.changedAt.value : this.changedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryChange(')
          ..write('uid: $uid, ')
          ..write('changedAt: $changedAt, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(uid, changedAt, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryChange &&
          other.uid == this.uid &&
          other.changedAt == this.changedAt &&
          other.deleted == this.deleted);
}

class EntryChangesCompanion extends UpdateCompanion<EntryChange> {
  final Value<String> uid;
  final Value<int> changedAt;
  final Value<bool> deleted;
  final Value<int> rowid;
  const EntryChangesCompanion({
    this.uid = const Value.absent(),
    this.changedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntryChangesCompanion.insert({
    required String uid,
    required int changedAt,
    required bool deleted,
    this.rowid = const Value.absent(),
  }) : uid = Value(uid),
       changedAt = Value(changedAt),
       deleted = Value(deleted);
  static Insertable<EntryChange> custom({
    Expression<String>? uid,
    Expression<int>? changedAt,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (uid != null) 'uid': uid,
      if (changedAt != null) 'changed_at': changedAt,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntryChangesCompanion copyWith({
    Value<String>? uid,
    Value<int>? changedAt,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return EntryChangesCompanion(
      uid: uid ?? this.uid,
      changedAt: changedAt ?? this.changedAt,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (changedAt.present) {
      map['changed_at'] = Variable<int>(changedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntryChangesCompanion(')
          ..write('uid: $uid, ')
          ..write('changedAt: $changedAt, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncBasesTable extends SyncBases
    with TableInfo<$SyncBasesTable, SyncBase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncBasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [uid, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_bases';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncBase> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    } else if (isInserting) {
      context.missing(_uidMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {uid};
  @override
  SyncBase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncBase(
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $SyncBasesTable createAlias(String alias) {
    return $SyncBasesTable(attachedDatabase, alias);
  }
}

class SyncBase extends DataClass implements Insertable<SyncBase> {
  final String uid;

  /// Čas zápisu na serveri, milisekundy od roku 1970.
  final int at;
  const SyncBase({required this.uid, required this.at});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['uid'] = Variable<String>(uid);
    map['at'] = Variable<int>(at);
    return map;
  }

  SyncBasesCompanion toCompanion(bool nullToAbsent) {
    return SyncBasesCompanion(uid: Value(uid), at: Value(at));
  }

  factory SyncBase.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncBase(
      uid: serializer.fromJson<String>(json['uid']),
      at: serializer.fromJson<int>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'uid': serializer.toJson<String>(uid),
      'at': serializer.toJson<int>(at),
    };
  }

  SyncBase copyWith({String? uid, int? at}) =>
      SyncBase(uid: uid ?? this.uid, at: at ?? this.at);
  SyncBase copyWithCompanion(SyncBasesCompanion data) {
    return SyncBase(
      uid: data.uid.present ? data.uid.value : this.uid,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncBase(')
          ..write('uid: $uid, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(uid, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncBase && other.uid == this.uid && other.at == this.at);
}

class SyncBasesCompanion extends UpdateCompanion<SyncBase> {
  final Value<String> uid;
  final Value<int> at;
  final Value<int> rowid;
  const SyncBasesCompanion({
    this.uid = const Value.absent(),
    this.at = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncBasesCompanion.insert({
    required String uid,
    required int at,
    this.rowid = const Value.absent(),
  }) : uid = Value(uid),
       at = Value(at);
  static Insertable<SyncBase> custom({
    Expression<String>? uid,
    Expression<int>? at,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (uid != null) 'uid': uid,
      if (at != null) 'at': at,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncBasesCompanion copyWith({
    Value<String>? uid,
    Value<int>? at,
    Value<int>? rowid,
  }) {
    return SyncBasesCompanion(
      uid: uid ?? this.uid,
      at: at ?? this.at,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncBasesCompanion(')
          ..write('uid: $uid, ')
          ..write('at: $at, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RemoteEntriesTable extends RemoteEntries
    with TableInfo<$RemoteEntriesTable, RemoteEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemoteEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _issueIdMeta = const VerificationMeta(
    'issueId',
  );
  @override
  late final GeneratedColumn<int> issueId = GeneratedColumn<int>(
    'issue_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _projectMeta = const VerificationMeta(
    'project',
  );
  @override
  late final GeneratedColumn<String> project = GeneratedColumn<String>(
    'project',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _activityIdMeta = const VerificationMeta(
    'activityId',
  );
  @override
  late final GeneratedColumn<int> activityId = GeneratedColumn<int>(
    'activity_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activityNameMeta = const VerificationMeta(
    'activityName',
  );
  @override
  late final GeneratedColumn<String> activityName = GeneratedColumn<String>(
    'activity_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> day =
      GeneratedColumn<String>(
        'day',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RemoteEntriesTable.$converterday);
  static const VerificationMeta _hoursMeta = const VerificationMeta('hours');
  @override
  late final GeneratedColumn<double> hours = GeneratedColumn<double>(
    'hours',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    issueId,
    project,
    activityId,
    activityName,
    comment,
    day,
    hours,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'remote_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<RemoteEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('issue_id')) {
      context.handle(
        _issueIdMeta,
        issueId.isAcceptableOrUnknown(data['issue_id']!, _issueIdMeta),
      );
    }
    if (data.containsKey('project')) {
      context.handle(
        _projectMeta,
        project.isAcceptableOrUnknown(data['project']!, _projectMeta),
      );
    }
    if (data.containsKey('activity_id')) {
      context.handle(
        _activityIdMeta,
        activityId.isAcceptableOrUnknown(data['activity_id']!, _activityIdMeta),
      );
    }
    if (data.containsKey('activity_name')) {
      context.handle(
        _activityNameMeta,
        activityName.isAcceptableOrUnknown(
          data['activity_name']!,
          _activityNameMeta,
        ),
      );
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('hours')) {
      context.handle(
        _hoursMeta,
        hours.isAcceptableOrUnknown(data['hours']!, _hoursMeta),
      );
    } else if (isInserting) {
      context.missing(_hoursMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RemoteEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RemoteEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      issueId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}issue_id'],
      ),
      project: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project'],
      )!,
      activityId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}activity_id'],
      ),
      activityName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_name'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      )!,
      day: $RemoteEntriesTable.$converterday.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}day'],
        )!,
      ),
      hours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}hours'],
      )!,
    );
  }

  @override
  $RemoteEntriesTable createAlias(String alias) {
    return $RemoteEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterday = const DayConverter();
}

class RemoteEntry extends DataClass implements Insertable<RemoteEntry> {
  final int id;
  final int? issueId;
  final String project;
  final int? activityId;
  final String activityName;
  final String comment;
  final DateTime day;
  final double hours;
  const RemoteEntry({
    required this.id,
    this.issueId,
    required this.project,
    this.activityId,
    required this.activityName,
    required this.comment,
    required this.day,
    required this.hours,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || issueId != null) {
      map['issue_id'] = Variable<int>(issueId);
    }
    map['project'] = Variable<String>(project);
    if (!nullToAbsent || activityId != null) {
      map['activity_id'] = Variable<int>(activityId);
    }
    map['activity_name'] = Variable<String>(activityName);
    map['comment'] = Variable<String>(comment);
    {
      map['day'] = Variable<String>(
        $RemoteEntriesTable.$converterday.toSql(day),
      );
    }
    map['hours'] = Variable<double>(hours);
    return map;
  }

  RemoteEntriesCompanion toCompanion(bool nullToAbsent) {
    return RemoteEntriesCompanion(
      id: Value(id),
      issueId: issueId == null && nullToAbsent
          ? const Value.absent()
          : Value(issueId),
      project: Value(project),
      activityId: activityId == null && nullToAbsent
          ? const Value.absent()
          : Value(activityId),
      activityName: Value(activityName),
      comment: Value(comment),
      day: Value(day),
      hours: Value(hours),
    );
  }

  factory RemoteEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RemoteEntry(
      id: serializer.fromJson<int>(json['id']),
      issueId: serializer.fromJson<int?>(json['issueId']),
      project: serializer.fromJson<String>(json['project']),
      activityId: serializer.fromJson<int?>(json['activityId']),
      activityName: serializer.fromJson<String>(json['activityName']),
      comment: serializer.fromJson<String>(json['comment']),
      day: serializer.fromJson<DateTime>(json['day']),
      hours: serializer.fromJson<double>(json['hours']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'issueId': serializer.toJson<int?>(issueId),
      'project': serializer.toJson<String>(project),
      'activityId': serializer.toJson<int?>(activityId),
      'activityName': serializer.toJson<String>(activityName),
      'comment': serializer.toJson<String>(comment),
      'day': serializer.toJson<DateTime>(day),
      'hours': serializer.toJson<double>(hours),
    };
  }

  RemoteEntry copyWith({
    int? id,
    Value<int?> issueId = const Value.absent(),
    String? project,
    Value<int?> activityId = const Value.absent(),
    String? activityName,
    String? comment,
    DateTime? day,
    double? hours,
  }) => RemoteEntry(
    id: id ?? this.id,
    issueId: issueId.present ? issueId.value : this.issueId,
    project: project ?? this.project,
    activityId: activityId.present ? activityId.value : this.activityId,
    activityName: activityName ?? this.activityName,
    comment: comment ?? this.comment,
    day: day ?? this.day,
    hours: hours ?? this.hours,
  );
  RemoteEntry copyWithCompanion(RemoteEntriesCompanion data) {
    return RemoteEntry(
      id: data.id.present ? data.id.value : this.id,
      issueId: data.issueId.present ? data.issueId.value : this.issueId,
      project: data.project.present ? data.project.value : this.project,
      activityId: data.activityId.present
          ? data.activityId.value
          : this.activityId,
      activityName: data.activityName.present
          ? data.activityName.value
          : this.activityName,
      comment: data.comment.present ? data.comment.value : this.comment,
      day: data.day.present ? data.day.value : this.day,
      hours: data.hours.present ? data.hours.value : this.hours,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RemoteEntry(')
          ..write('id: $id, ')
          ..write('issueId: $issueId, ')
          ..write('project: $project, ')
          ..write('activityId: $activityId, ')
          ..write('activityName: $activityName, ')
          ..write('comment: $comment, ')
          ..write('day: $day, ')
          ..write('hours: $hours')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issueId,
    project,
    activityId,
    activityName,
    comment,
    day,
    hours,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RemoteEntry &&
          other.id == this.id &&
          other.issueId == this.issueId &&
          other.project == this.project &&
          other.activityId == this.activityId &&
          other.activityName == this.activityName &&
          other.comment == this.comment &&
          other.day == this.day &&
          other.hours == this.hours);
}

class RemoteEntriesCompanion extends UpdateCompanion<RemoteEntry> {
  final Value<int> id;
  final Value<int?> issueId;
  final Value<String> project;
  final Value<int?> activityId;
  final Value<String> activityName;
  final Value<String> comment;
  final Value<DateTime> day;
  final Value<double> hours;
  const RemoteEntriesCompanion({
    this.id = const Value.absent(),
    this.issueId = const Value.absent(),
    this.project = const Value.absent(),
    this.activityId = const Value.absent(),
    this.activityName = const Value.absent(),
    this.comment = const Value.absent(),
    this.day = const Value.absent(),
    this.hours = const Value.absent(),
  });
  RemoteEntriesCompanion.insert({
    this.id = const Value.absent(),
    this.issueId = const Value.absent(),
    this.project = const Value.absent(),
    this.activityId = const Value.absent(),
    this.activityName = const Value.absent(),
    this.comment = const Value.absent(),
    required DateTime day,
    required double hours,
  }) : day = Value(day),
       hours = Value(hours);
  static Insertable<RemoteEntry> custom({
    Expression<int>? id,
    Expression<int>? issueId,
    Expression<String>? project,
    Expression<int>? activityId,
    Expression<String>? activityName,
    Expression<String>? comment,
    Expression<String>? day,
    Expression<double>? hours,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issueId != null) 'issue_id': issueId,
      if (project != null) 'project': project,
      if (activityId != null) 'activity_id': activityId,
      if (activityName != null) 'activity_name': activityName,
      if (comment != null) 'comment': comment,
      if (day != null) 'day': day,
      if (hours != null) 'hours': hours,
    });
  }

  RemoteEntriesCompanion copyWith({
    Value<int>? id,
    Value<int?>? issueId,
    Value<String>? project,
    Value<int?>? activityId,
    Value<String>? activityName,
    Value<String>? comment,
    Value<DateTime>? day,
    Value<double>? hours,
  }) {
    return RemoteEntriesCompanion(
      id: id ?? this.id,
      issueId: issueId ?? this.issueId,
      project: project ?? this.project,
      activityId: activityId ?? this.activityId,
      activityName: activityName ?? this.activityName,
      comment: comment ?? this.comment,
      day: day ?? this.day,
      hours: hours ?? this.hours,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (issueId.present) {
      map['issue_id'] = Variable<int>(issueId.value);
    }
    if (project.present) {
      map['project'] = Variable<String>(project.value);
    }
    if (activityId.present) {
      map['activity_id'] = Variable<int>(activityId.value);
    }
    if (activityName.present) {
      map['activity_name'] = Variable<String>(activityName.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(
        $RemoteEntriesTable.$converterday.toSql(day.value),
      );
    }
    if (hours.present) {
      map['hours'] = Variable<double>(hours.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemoteEntriesCompanion(')
          ..write('id: $id, ')
          ..write('issueId: $issueId, ')
          ..write('project: $project, ')
          ..write('activityId: $activityId, ')
          ..write('activityName: $activityName, ')
          ..write('comment: $comment, ')
          ..write('day: $day, ')
          ..write('hours: $hours')
          ..write(')'))
        .toString();
  }
}

class $SyncedMonthsTable extends SyncedMonths
    with TableInfo<$SyncedMonthsTable, SyncedMonth> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncedMonthsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> month =
      GeneratedColumn<String>(
        'month',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SyncedMonthsTable.$convertermonth);
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [month, syncedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'synced_months';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncedMonth> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {month};
  @override
  SyncedMonth map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncedMonth(
      month: $SyncedMonthsTable.$convertermonth.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}month'],
        )!,
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $SyncedMonthsTable createAlias(String alias) {
    return $SyncedMonthsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $convertermonth = const DayConverter();
}

class SyncedMonth extends DataClass implements Insertable<SyncedMonth> {
  final DateTime month;
  final DateTime syncedAt;
  const SyncedMonth({required this.month, required this.syncedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['month'] = Variable<String>(
        $SyncedMonthsTable.$convertermonth.toSql(month),
      );
    }
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  SyncedMonthsCompanion toCompanion(bool nullToAbsent) {
    return SyncedMonthsCompanion(
      month: Value(month),
      syncedAt: Value(syncedAt),
    );
  }

  factory SyncedMonth.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncedMonth(
      month: serializer.fromJson<DateTime>(json['month']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'month': serializer.toJson<DateTime>(month),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  SyncedMonth copyWith({DateTime? month, DateTime? syncedAt}) => SyncedMonth(
    month: month ?? this.month,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  SyncedMonth copyWithCompanion(SyncedMonthsCompanion data) {
    return SyncedMonth(
      month: data.month.present ? data.month.value : this.month,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncedMonth(')
          ..write('month: $month, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(month, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncedMonth &&
          other.month == this.month &&
          other.syncedAt == this.syncedAt);
}

class SyncedMonthsCompanion extends UpdateCompanion<SyncedMonth> {
  final Value<DateTime> month;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const SyncedMonthsCompanion({
    this.month = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncedMonthsCompanion.insert({
    required DateTime month,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : month = Value(month),
       syncedAt = Value(syncedAt);
  static Insertable<SyncedMonth> custom({
    Expression<String>? month,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (month != null) 'month': month,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncedMonthsCompanion copyWith({
    Value<DateTime>? month,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return SyncedMonthsCompanion(
      month: month ?? this.month,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (month.present) {
      map['month'] = Variable<String>(
        $SyncedMonthsTable.$convertermonth.toSql(month.value),
      );
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncedMonthsCompanion(')
          ..write('month: $month, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeparatedPairsTable extends SeparatedPairs
    with TableInfo<$SeparatedPairsTable, SeparatedPair> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeparatedPairsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES time_entries (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<int> remoteId = GeneratedColumn<int>(
    'remote_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [entryId, remoteId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'separated_pairs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeparatedPair> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId, remoteId};
  @override
  SeparatedPair map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeparatedPair(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entry_id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_id'],
      )!,
    );
  }

  @override
  $SeparatedPairsTable createAlias(String alias) {
    return $SeparatedPairsTable(attachedDatabase, alias);
  }
}

class SeparatedPair extends DataClass implements Insertable<SeparatedPair> {
  final int entryId;
  final int remoteId;
  const SeparatedPair({required this.entryId, required this.remoteId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<int>(entryId);
    map['remote_id'] = Variable<int>(remoteId);
    return map;
  }

  SeparatedPairsCompanion toCompanion(bool nullToAbsent) {
    return SeparatedPairsCompanion(
      entryId: Value(entryId),
      remoteId: Value(remoteId),
    );
  }

  factory SeparatedPair.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeparatedPair(
      entryId: serializer.fromJson<int>(json['entryId']),
      remoteId: serializer.fromJson<int>(json['remoteId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<int>(entryId),
      'remoteId': serializer.toJson<int>(remoteId),
    };
  }

  SeparatedPair copyWith({int? entryId, int? remoteId}) => SeparatedPair(
    entryId: entryId ?? this.entryId,
    remoteId: remoteId ?? this.remoteId,
  );
  SeparatedPair copyWithCompanion(SeparatedPairsCompanion data) {
    return SeparatedPair(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeparatedPair(')
          ..write('entryId: $entryId, ')
          ..write('remoteId: $remoteId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entryId, remoteId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeparatedPair &&
          other.entryId == this.entryId &&
          other.remoteId == this.remoteId);
}

class SeparatedPairsCompanion extends UpdateCompanion<SeparatedPair> {
  final Value<int> entryId;
  final Value<int> remoteId;
  final Value<int> rowid;
  const SeparatedPairsCompanion({
    this.entryId = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeparatedPairsCompanion.insert({
    required int entryId,
    required int remoteId,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       remoteId = Value(remoteId);
  static Insertable<SeparatedPair> custom({
    Expression<int>? entryId,
    Expression<int>? remoteId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (remoteId != null) 'remote_id': remoteId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeparatedPairsCompanion copyWith({
    Value<int>? entryId,
    Value<int>? remoteId,
    Value<int>? rowid,
  }) {
    return SeparatedPairsCompanion(
      entryId: entryId ?? this.entryId,
      remoteId: remoteId ?? this.remoteId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<int>(remoteId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeparatedPairsCompanion(')
          ..write('entryId: $entryId, ')
          ..write('remoteId: $remoteId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AbsenceTypesTable extends AbsenceTypes
    with TableInfo<$AbsenceTypesTable, AbsenceType> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AbsenceTypesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AbsenceEffect, String> effect =
      GeneratedColumn<String>(
        'effect',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AbsenceEffect>($AbsenceTypesTable.$convertereffect);
  static const VerificationMeta _issueIdMeta = const VerificationMeta(
    'issueId',
  );
  @override
  late final GeneratedColumn<int> issueId = GeneratedColumn<int>(
    'issue_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, uid, name, effect, issueId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'absence_types';
  @override
  VerificationContext validateIntegrity(
    Insertable<AbsenceType> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('issue_id')) {
      context.handle(
        _issueIdMeta,
        issueId.isAcceptableOrUnknown(data['issue_id']!, _issueIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AbsenceType map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AbsenceType(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      effect: $AbsenceTypesTable.$convertereffect.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effect'],
        )!,
      ),
      issueId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}issue_id'],
      ),
    );
  }

  @override
  $AbsenceTypesTable createAlias(String alias) {
    return $AbsenceTypesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AbsenceEffect, String, String> $convertereffect =
      const EnumNameConverter<AbsenceEffect>(AbsenceEffect.values);
}

class AbsenceType extends DataClass implements Insertable<AbsenceType> {
  final int id;

  /// Rovnaké vo všetkých inštaláciách, predvolené typy majú `1` až `6`.
  final String uid;
  final String name;
  final AbsenceEffect effect;

  /// Úloha v Redmine, do ktorej sa neprítomnosť zapisuje. null = len lokálne.
  final int? issueId;
  const AbsenceType({
    required this.id,
    required this.uid,
    required this.name,
    required this.effect,
    this.issueId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['uid'] = Variable<String>(uid);
    map['name'] = Variable<String>(name);
    {
      map['effect'] = Variable<String>(
        $AbsenceTypesTable.$convertereffect.toSql(effect),
      );
    }
    if (!nullToAbsent || issueId != null) {
      map['issue_id'] = Variable<int>(issueId);
    }
    return map;
  }

  AbsenceTypesCompanion toCompanion(bool nullToAbsent) {
    return AbsenceTypesCompanion(
      id: Value(id),
      uid: Value(uid),
      name: Value(name),
      effect: Value(effect),
      issueId: issueId == null && nullToAbsent
          ? const Value.absent()
          : Value(issueId),
    );
  }

  factory AbsenceType.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AbsenceType(
      id: serializer.fromJson<int>(json['id']),
      uid: serializer.fromJson<String>(json['uid']),
      name: serializer.fromJson<String>(json['name']),
      effect: $AbsenceTypesTable.$convertereffect.fromJson(
        serializer.fromJson<String>(json['effect']),
      ),
      issueId: serializer.fromJson<int?>(json['issueId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'uid': serializer.toJson<String>(uid),
      'name': serializer.toJson<String>(name),
      'effect': serializer.toJson<String>(
        $AbsenceTypesTable.$convertereffect.toJson(effect),
      ),
      'issueId': serializer.toJson<int?>(issueId),
    };
  }

  AbsenceType copyWith({
    int? id,
    String? uid,
    String? name,
    AbsenceEffect? effect,
    Value<int?> issueId = const Value.absent(),
  }) => AbsenceType(
    id: id ?? this.id,
    uid: uid ?? this.uid,
    name: name ?? this.name,
    effect: effect ?? this.effect,
    issueId: issueId.present ? issueId.value : this.issueId,
  );
  AbsenceType copyWithCompanion(AbsenceTypesCompanion data) {
    return AbsenceType(
      id: data.id.present ? data.id.value : this.id,
      uid: data.uid.present ? data.uid.value : this.uid,
      name: data.name.present ? data.name.value : this.name,
      effect: data.effect.present ? data.effect.value : this.effect,
      issueId: data.issueId.present ? data.issueId.value : this.issueId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AbsenceType(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('name: $name, ')
          ..write('effect: $effect, ')
          ..write('issueId: $issueId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, uid, name, effect, issueId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AbsenceType &&
          other.id == this.id &&
          other.uid == this.uid &&
          other.name == this.name &&
          other.effect == this.effect &&
          other.issueId == this.issueId);
}

class AbsenceTypesCompanion extends UpdateCompanion<AbsenceType> {
  final Value<int> id;
  final Value<String> uid;
  final Value<String> name;
  final Value<AbsenceEffect> effect;
  final Value<int?> issueId;
  const AbsenceTypesCompanion({
    this.id = const Value.absent(),
    this.uid = const Value.absent(),
    this.name = const Value.absent(),
    this.effect = const Value.absent(),
    this.issueId = const Value.absent(),
  });
  AbsenceTypesCompanion.insert({
    this.id = const Value.absent(),
    this.uid = const Value.absent(),
    required String name,
    required AbsenceEffect effect,
    this.issueId = const Value.absent(),
  }) : name = Value(name),
       effect = Value(effect);
  static Insertable<AbsenceType> custom({
    Expression<int>? id,
    Expression<String>? uid,
    Expression<String>? name,
    Expression<String>? effect,
    Expression<int>? issueId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (uid != null) 'uid': uid,
      if (name != null) 'name': name,
      if (effect != null) 'effect': effect,
      if (issueId != null) 'issue_id': issueId,
    });
  }

  AbsenceTypesCompanion copyWith({
    Value<int>? id,
    Value<String>? uid,
    Value<String>? name,
    Value<AbsenceEffect>? effect,
    Value<int?>? issueId,
  }) {
    return AbsenceTypesCompanion(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      name: name ?? this.name,
      effect: effect ?? this.effect,
      issueId: issueId ?? this.issueId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (effect.present) {
      map['effect'] = Variable<String>(
        $AbsenceTypesTable.$convertereffect.toSql(effect.value),
      );
    }
    if (issueId.present) {
      map['issue_id'] = Variable<int>(issueId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AbsenceTypesCompanion(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('name: $name, ')
          ..write('effect: $effect, ')
          ..write('issueId: $issueId')
          ..write(')'))
        .toString();
  }
}

class $AbsencesTable extends Absences with TableInfo<$AbsencesTable, Absence> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AbsencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newUid,
  );
  static const VerificationMeta _typeIdMeta = const VerificationMeta('typeId');
  @override
  late final GeneratedColumn<int> typeId = GeneratedColumn<int>(
    'type_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES absence_types (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> day =
      GeneratedColumn<String>(
        'day',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($AbsencesTable.$converterday);
  static const VerificationMeta _minutesMeta = const VerificationMeta(
    'minutes',
  );
  @override
  late final GeneratedColumn<int> minutes = GeneratedColumn<int>(
    'minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fromMinuteMeta = const VerificationMeta(
    'fromMinute',
  );
  @override
  late final GeneratedColumn<int> fromMinute = GeneratedColumn<int>(
    'from_minute',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AbsenceEffect?, String> effect =
      GeneratedColumn<String>(
        'effect',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<AbsenceEffect?>($AbsencesTable.$convertereffectn);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    uid,
    typeId,
    day,
    minutes,
    fromMinute,
    effect,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'absences';
  @override
  VerificationContext validateIntegrity(
    Insertable<Absence> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    }
    if (data.containsKey('type_id')) {
      context.handle(
        _typeIdMeta,
        typeId.isAcceptableOrUnknown(data['type_id']!, _typeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_typeIdMeta);
    }
    if (data.containsKey('minutes')) {
      context.handle(
        _minutesMeta,
        minutes.isAcceptableOrUnknown(data['minutes']!, _minutesMeta),
      );
    }
    if (data.containsKey('from_minute')) {
      context.handle(
        _fromMinuteMeta,
        fromMinute.isAcceptableOrUnknown(data['from_minute']!, _fromMinuteMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Absence map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Absence(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      )!,
      typeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}type_id'],
      )!,
      day: $AbsencesTable.$converterday.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}day'],
        )!,
      ),
      minutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes'],
      ),
      fromMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}from_minute'],
      ),
      effect: $AbsencesTable.$convertereffectn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effect'],
        ),
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
    );
  }

  @override
  $AbsencesTable createAlias(String alias) {
    return $AbsencesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterday = const DayConverter();
  static JsonTypeConverter2<AbsenceEffect, String, String> $convertereffect =
      const EnumNameConverter<AbsenceEffect>(AbsenceEffect.values);
  static JsonTypeConverter2<AbsenceEffect?, String?, String?>
  $convertereffectn = JsonTypeConverter2.asNullable($convertereffect);
}

class Absence extends DataClass implements Insertable<Absence> {
  final int id;
  final String uid;
  final int typeId;
  final DateTime day;

  /// null = celý deň
  final int? minutes;

  /// Minúty od polnoci, len informatívne.
  final int? fromMinute;

  /// null = podľa typu
  final AbsenceEffect? effect;
  final String note;
  const Absence({
    required this.id,
    required this.uid,
    required this.typeId,
    required this.day,
    this.minutes,
    this.fromMinute,
    this.effect,
    required this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['uid'] = Variable<String>(uid);
    map['type_id'] = Variable<int>(typeId);
    {
      map['day'] = Variable<String>($AbsencesTable.$converterday.toSql(day));
    }
    if (!nullToAbsent || minutes != null) {
      map['minutes'] = Variable<int>(minutes);
    }
    if (!nullToAbsent || fromMinute != null) {
      map['from_minute'] = Variable<int>(fromMinute);
    }
    if (!nullToAbsent || effect != null) {
      map['effect'] = Variable<String>(
        $AbsencesTable.$convertereffectn.toSql(effect),
      );
    }
    map['note'] = Variable<String>(note);
    return map;
  }

  AbsencesCompanion toCompanion(bool nullToAbsent) {
    return AbsencesCompanion(
      id: Value(id),
      uid: Value(uid),
      typeId: Value(typeId),
      day: Value(day),
      minutes: minutes == null && nullToAbsent
          ? const Value.absent()
          : Value(minutes),
      fromMinute: fromMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(fromMinute),
      effect: effect == null && nullToAbsent
          ? const Value.absent()
          : Value(effect),
      note: Value(note),
    );
  }

  factory Absence.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Absence(
      id: serializer.fromJson<int>(json['id']),
      uid: serializer.fromJson<String>(json['uid']),
      typeId: serializer.fromJson<int>(json['typeId']),
      day: serializer.fromJson<DateTime>(json['day']),
      minutes: serializer.fromJson<int?>(json['minutes']),
      fromMinute: serializer.fromJson<int?>(json['fromMinute']),
      effect: $AbsencesTable.$convertereffectn.fromJson(
        serializer.fromJson<String?>(json['effect']),
      ),
      note: serializer.fromJson<String>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'uid': serializer.toJson<String>(uid),
      'typeId': serializer.toJson<int>(typeId),
      'day': serializer.toJson<DateTime>(day),
      'minutes': serializer.toJson<int?>(minutes),
      'fromMinute': serializer.toJson<int?>(fromMinute),
      'effect': serializer.toJson<String?>(
        $AbsencesTable.$convertereffectn.toJson(effect),
      ),
      'note': serializer.toJson<String>(note),
    };
  }

  Absence copyWith({
    int? id,
    String? uid,
    int? typeId,
    DateTime? day,
    Value<int?> minutes = const Value.absent(),
    Value<int?> fromMinute = const Value.absent(),
    Value<AbsenceEffect?> effect = const Value.absent(),
    String? note,
  }) => Absence(
    id: id ?? this.id,
    uid: uid ?? this.uid,
    typeId: typeId ?? this.typeId,
    day: day ?? this.day,
    minutes: minutes.present ? minutes.value : this.minutes,
    fromMinute: fromMinute.present ? fromMinute.value : this.fromMinute,
    effect: effect.present ? effect.value : this.effect,
    note: note ?? this.note,
  );
  Absence copyWithCompanion(AbsencesCompanion data) {
    return Absence(
      id: data.id.present ? data.id.value : this.id,
      uid: data.uid.present ? data.uid.value : this.uid,
      typeId: data.typeId.present ? data.typeId.value : this.typeId,
      day: data.day.present ? data.day.value : this.day,
      minutes: data.minutes.present ? data.minutes.value : this.minutes,
      fromMinute: data.fromMinute.present
          ? data.fromMinute.value
          : this.fromMinute,
      effect: data.effect.present ? data.effect.value : this.effect,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Absence(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('typeId: $typeId, ')
          ..write('day: $day, ')
          ..write('minutes: $minutes, ')
          ..write('fromMinute: $fromMinute, ')
          ..write('effect: $effect, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, uid, typeId, day, minutes, fromMinute, effect, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Absence &&
          other.id == this.id &&
          other.uid == this.uid &&
          other.typeId == this.typeId &&
          other.day == this.day &&
          other.minutes == this.minutes &&
          other.fromMinute == this.fromMinute &&
          other.effect == this.effect &&
          other.note == this.note);
}

class AbsencesCompanion extends UpdateCompanion<Absence> {
  final Value<int> id;
  final Value<String> uid;
  final Value<int> typeId;
  final Value<DateTime> day;
  final Value<int?> minutes;
  final Value<int?> fromMinute;
  final Value<AbsenceEffect?> effect;
  final Value<String> note;
  const AbsencesCompanion({
    this.id = const Value.absent(),
    this.uid = const Value.absent(),
    this.typeId = const Value.absent(),
    this.day = const Value.absent(),
    this.minutes = const Value.absent(),
    this.fromMinute = const Value.absent(),
    this.effect = const Value.absent(),
    this.note = const Value.absent(),
  });
  AbsencesCompanion.insert({
    this.id = const Value.absent(),
    this.uid = const Value.absent(),
    required int typeId,
    required DateTime day,
    this.minutes = const Value.absent(),
    this.fromMinute = const Value.absent(),
    this.effect = const Value.absent(),
    this.note = const Value.absent(),
  }) : typeId = Value(typeId),
       day = Value(day);
  static Insertable<Absence> custom({
    Expression<int>? id,
    Expression<String>? uid,
    Expression<int>? typeId,
    Expression<String>? day,
    Expression<int>? minutes,
    Expression<int>? fromMinute,
    Expression<String>? effect,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (uid != null) 'uid': uid,
      if (typeId != null) 'type_id': typeId,
      if (day != null) 'day': day,
      if (minutes != null) 'minutes': minutes,
      if (fromMinute != null) 'from_minute': fromMinute,
      if (effect != null) 'effect': effect,
      if (note != null) 'note': note,
    });
  }

  AbsencesCompanion copyWith({
    Value<int>? id,
    Value<String>? uid,
    Value<int>? typeId,
    Value<DateTime>? day,
    Value<int?>? minutes,
    Value<int?>? fromMinute,
    Value<AbsenceEffect?>? effect,
    Value<String>? note,
  }) {
    return AbsencesCompanion(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      typeId: typeId ?? this.typeId,
      day: day ?? this.day,
      minutes: minutes ?? this.minutes,
      fromMinute: fromMinute ?? this.fromMinute,
      effect: effect ?? this.effect,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (typeId.present) {
      map['type_id'] = Variable<int>(typeId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(
        $AbsencesTable.$converterday.toSql(day.value),
      );
    }
    if (minutes.present) {
      map['minutes'] = Variable<int>(minutes.value);
    }
    if (fromMinute.present) {
      map['from_minute'] = Variable<int>(fromMinute.value);
    }
    if (effect.present) {
      map['effect'] = Variable<String>(
        $AbsencesTable.$convertereffectn.toSql(effect.value),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AbsencesCompanion(')
          ..write('id: $id, ')
          ..write('uid: $uid, ')
          ..write('typeId: $typeId, ')
          ..write('day: $day, ')
          ..write('minutes: $minutes, ')
          ..write('fromMinute: $fromMinute, ')
          ..write('effect: $effect, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $FundVersionsTable extends FundVersions
    with TableInfo<$FundVersionsTable, FundVersion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FundVersionsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> validFrom =
      GeneratedColumn<String>(
        'valid_from',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($FundVersionsTable.$convertervalidFrom);
  static const VerificationMeta _monMeta = const VerificationMeta('mon');
  @override
  late final GeneratedColumn<int> mon = GeneratedColumn<int>(
    'mon',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tueMeta = const VerificationMeta('tue');
  @override
  late final GeneratedColumn<int> tue = GeneratedColumn<int>(
    'tue',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wedMeta = const VerificationMeta('wed');
  @override
  late final GeneratedColumn<int> wed = GeneratedColumn<int>(
    'wed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thuMeta = const VerificationMeta('thu');
  @override
  late final GeneratedColumn<int> thu = GeneratedColumn<int>(
    'thu',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _friMeta = const VerificationMeta('fri');
  @override
  late final GeneratedColumn<int> fri = GeneratedColumn<int>(
    'fri',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _satMeta = const VerificationMeta('sat');
  @override
  late final GeneratedColumn<int> sat = GeneratedColumn<int>(
    'sat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sunMeta = const VerificationMeta('sun');
  @override
  late final GeneratedColumn<int> sun = GeneratedColumn<int>(
    'sun',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    validFrom,
    mon,
    tue,
    wed,
    thu,
    fri,
    sat,
    sun,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fund_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<FundVersion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('mon')) {
      context.handle(
        _monMeta,
        mon.isAcceptableOrUnknown(data['mon']!, _monMeta),
      );
    } else if (isInserting) {
      context.missing(_monMeta);
    }
    if (data.containsKey('tue')) {
      context.handle(
        _tueMeta,
        tue.isAcceptableOrUnknown(data['tue']!, _tueMeta),
      );
    } else if (isInserting) {
      context.missing(_tueMeta);
    }
    if (data.containsKey('wed')) {
      context.handle(
        _wedMeta,
        wed.isAcceptableOrUnknown(data['wed']!, _wedMeta),
      );
    } else if (isInserting) {
      context.missing(_wedMeta);
    }
    if (data.containsKey('thu')) {
      context.handle(
        _thuMeta,
        thu.isAcceptableOrUnknown(data['thu']!, _thuMeta),
      );
    } else if (isInserting) {
      context.missing(_thuMeta);
    }
    if (data.containsKey('fri')) {
      context.handle(
        _friMeta,
        fri.isAcceptableOrUnknown(data['fri']!, _friMeta),
      );
    } else if (isInserting) {
      context.missing(_friMeta);
    }
    if (data.containsKey('sat')) {
      context.handle(
        _satMeta,
        sat.isAcceptableOrUnknown(data['sat']!, _satMeta),
      );
    } else if (isInserting) {
      context.missing(_satMeta);
    }
    if (data.containsKey('sun')) {
      context.handle(
        _sunMeta,
        sun.isAcceptableOrUnknown(data['sun']!, _sunMeta),
      );
    } else if (isInserting) {
      context.missing(_sunMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {validFrom};
  @override
  FundVersion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FundVersion(
      validFrom: $FundVersionsTable.$convertervalidFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}valid_from'],
        )!,
      ),
      mon: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mon'],
      )!,
      tue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tue'],
      )!,
      wed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wed'],
      )!,
      thu: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}thu'],
      )!,
      fri: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fri'],
      )!,
      sat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sat'],
      )!,
      sun: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sun'],
      )!,
    );
  }

  @override
  $FundVersionsTable createAlias(String alias) {
    return $FundVersionsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $convertervalidFrom =
      const DayConverter();
}

class FundVersion extends DataClass implements Insertable<FundVersion> {
  final DateTime validFrom;
  final int mon;
  final int tue;
  final int wed;
  final int thu;
  final int fri;
  final int sat;
  final int sun;
  const FundVersion({
    required this.validFrom,
    required this.mon,
    required this.tue,
    required this.wed,
    required this.thu,
    required this.fri,
    required this.sat,
    required this.sun,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['valid_from'] = Variable<String>(
        $FundVersionsTable.$convertervalidFrom.toSql(validFrom),
      );
    }
    map['mon'] = Variable<int>(mon);
    map['tue'] = Variable<int>(tue);
    map['wed'] = Variable<int>(wed);
    map['thu'] = Variable<int>(thu);
    map['fri'] = Variable<int>(fri);
    map['sat'] = Variable<int>(sat);
    map['sun'] = Variable<int>(sun);
    return map;
  }

  FundVersionsCompanion toCompanion(bool nullToAbsent) {
    return FundVersionsCompanion(
      validFrom: Value(validFrom),
      mon: Value(mon),
      tue: Value(tue),
      wed: Value(wed),
      thu: Value(thu),
      fri: Value(fri),
      sat: Value(sat),
      sun: Value(sun),
    );
  }

  factory FundVersion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FundVersion(
      validFrom: serializer.fromJson<DateTime>(json['validFrom']),
      mon: serializer.fromJson<int>(json['mon']),
      tue: serializer.fromJson<int>(json['tue']),
      wed: serializer.fromJson<int>(json['wed']),
      thu: serializer.fromJson<int>(json['thu']),
      fri: serializer.fromJson<int>(json['fri']),
      sat: serializer.fromJson<int>(json['sat']),
      sun: serializer.fromJson<int>(json['sun']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'validFrom': serializer.toJson<DateTime>(validFrom),
      'mon': serializer.toJson<int>(mon),
      'tue': serializer.toJson<int>(tue),
      'wed': serializer.toJson<int>(wed),
      'thu': serializer.toJson<int>(thu),
      'fri': serializer.toJson<int>(fri),
      'sat': serializer.toJson<int>(sat),
      'sun': serializer.toJson<int>(sun),
    };
  }

  FundVersion copyWith({
    DateTime? validFrom,
    int? mon,
    int? tue,
    int? wed,
    int? thu,
    int? fri,
    int? sat,
    int? sun,
  }) => FundVersion(
    validFrom: validFrom ?? this.validFrom,
    mon: mon ?? this.mon,
    tue: tue ?? this.tue,
    wed: wed ?? this.wed,
    thu: thu ?? this.thu,
    fri: fri ?? this.fri,
    sat: sat ?? this.sat,
    sun: sun ?? this.sun,
  );
  FundVersion copyWithCompanion(FundVersionsCompanion data) {
    return FundVersion(
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      mon: data.mon.present ? data.mon.value : this.mon,
      tue: data.tue.present ? data.tue.value : this.tue,
      wed: data.wed.present ? data.wed.value : this.wed,
      thu: data.thu.present ? data.thu.value : this.thu,
      fri: data.fri.present ? data.fri.value : this.fri,
      sat: data.sat.present ? data.sat.value : this.sat,
      sun: data.sun.present ? data.sun.value : this.sun,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FundVersion(')
          ..write('validFrom: $validFrom, ')
          ..write('mon: $mon, ')
          ..write('tue: $tue, ')
          ..write('wed: $wed, ')
          ..write('thu: $thu, ')
          ..write('fri: $fri, ')
          ..write('sat: $sat, ')
          ..write('sun: $sun')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(validFrom, mon, tue, wed, thu, fri, sat, sun);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FundVersion &&
          other.validFrom == this.validFrom &&
          other.mon == this.mon &&
          other.tue == this.tue &&
          other.wed == this.wed &&
          other.thu == this.thu &&
          other.fri == this.fri &&
          other.sat == this.sat &&
          other.sun == this.sun);
}

class FundVersionsCompanion extends UpdateCompanion<FundVersion> {
  final Value<DateTime> validFrom;
  final Value<int> mon;
  final Value<int> tue;
  final Value<int> wed;
  final Value<int> thu;
  final Value<int> fri;
  final Value<int> sat;
  final Value<int> sun;
  final Value<int> rowid;
  const FundVersionsCompanion({
    this.validFrom = const Value.absent(),
    this.mon = const Value.absent(),
    this.tue = const Value.absent(),
    this.wed = const Value.absent(),
    this.thu = const Value.absent(),
    this.fri = const Value.absent(),
    this.sat = const Value.absent(),
    this.sun = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FundVersionsCompanion.insert({
    required DateTime validFrom,
    required int mon,
    required int tue,
    required int wed,
    required int thu,
    required int fri,
    required int sat,
    required int sun,
    this.rowid = const Value.absent(),
  }) : validFrom = Value(validFrom),
       mon = Value(mon),
       tue = Value(tue),
       wed = Value(wed),
       thu = Value(thu),
       fri = Value(fri),
       sat = Value(sat),
       sun = Value(sun);
  static Insertable<FundVersion> custom({
    Expression<String>? validFrom,
    Expression<int>? mon,
    Expression<int>? tue,
    Expression<int>? wed,
    Expression<int>? thu,
    Expression<int>? fri,
    Expression<int>? sat,
    Expression<int>? sun,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (validFrom != null) 'valid_from': validFrom,
      if (mon != null) 'mon': mon,
      if (tue != null) 'tue': tue,
      if (wed != null) 'wed': wed,
      if (thu != null) 'thu': thu,
      if (fri != null) 'fri': fri,
      if (sat != null) 'sat': sat,
      if (sun != null) 'sun': sun,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FundVersionsCompanion copyWith({
    Value<DateTime>? validFrom,
    Value<int>? mon,
    Value<int>? tue,
    Value<int>? wed,
    Value<int>? thu,
    Value<int>? fri,
    Value<int>? sat,
    Value<int>? sun,
    Value<int>? rowid,
  }) {
    return FundVersionsCompanion(
      validFrom: validFrom ?? this.validFrom,
      mon: mon ?? this.mon,
      tue: tue ?? this.tue,
      wed: wed ?? this.wed,
      thu: thu ?? this.thu,
      fri: fri ?? this.fri,
      sat: sat ?? this.sat,
      sun: sun ?? this.sun,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (validFrom.present) {
      map['valid_from'] = Variable<String>(
        $FundVersionsTable.$convertervalidFrom.toSql(validFrom.value),
      );
    }
    if (mon.present) {
      map['mon'] = Variable<int>(mon.value);
    }
    if (tue.present) {
      map['tue'] = Variable<int>(tue.value);
    }
    if (wed.present) {
      map['wed'] = Variable<int>(wed.value);
    }
    if (thu.present) {
      map['thu'] = Variable<int>(thu.value);
    }
    if (fri.present) {
      map['fri'] = Variable<int>(fri.value);
    }
    if (sat.present) {
      map['sat'] = Variable<int>(sat.value);
    }
    if (sun.present) {
      map['sun'] = Variable<int>(sun.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FundVersionsCompanion(')
          ..write('validFrom: $validFrom, ')
          ..write('mon: $mon, ')
          ..write('tue: $tue, ')
          ..write('wed: $wed, ')
          ..write('thu: $thu, ')
          ..write('fri: $fri, ')
          ..write('sat: $sat, ')
          ..write('sun: $sun, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomHolidaysTable extends CustomHolidays
    with TableInfo<$CustomHolidaysTable, CustomHoliday> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomHolidaysTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> day =
      GeneratedColumn<String>(
        'day',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CustomHolidaysTable.$converterday);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [day, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_holidays';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomHoliday> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  CustomHoliday map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomHoliday(
      day: $CustomHolidaysTable.$converterday.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}day'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $CustomHolidaysTable createAlias(String alias) {
    return $CustomHolidaysTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterday = const DayConverter();
}

class CustomHoliday extends DataClass implements Insertable<CustomHoliday> {
  final DateTime day;
  final String name;
  const CustomHoliday({required this.day, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['day'] = Variable<String>(
        $CustomHolidaysTable.$converterday.toSql(day),
      );
    }
    map['name'] = Variable<String>(name);
    return map;
  }

  CustomHolidaysCompanion toCompanion(bool nullToAbsent) {
    return CustomHolidaysCompanion(day: Value(day), name: Value(name));
  }

  factory CustomHoliday.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomHoliday(
      day: serializer.fromJson<DateTime>(json['day']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<DateTime>(day),
      'name': serializer.toJson<String>(name),
    };
  }

  CustomHoliday copyWith({DateTime? day, String? name}) =>
      CustomHoliday(day: day ?? this.day, name: name ?? this.name);
  CustomHoliday copyWithCompanion(CustomHolidaysCompanion data) {
    return CustomHoliday(
      day: data.day.present ? data.day.value : this.day,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomHoliday(')
          ..write('day: $day, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomHoliday &&
          other.day == this.day &&
          other.name == this.name);
}

class CustomHolidaysCompanion extends UpdateCompanion<CustomHoliday> {
  final Value<DateTime> day;
  final Value<String> name;
  final Value<int> rowid;
  const CustomHolidaysCompanion({
    this.day = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomHolidaysCompanion.insert({
    required DateTime day,
    required String name,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       name = Value(name);
  static Insertable<CustomHoliday> custom({
    Expression<String>? day,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomHolidaysCompanion copyWith({
    Value<DateTime>? day,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return CustomHolidaysCompanion(
      day: day ?? this.day,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(
        $CustomHolidaysTable.$converterday.toSql(day.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomHolidaysCompanion(')
          ..write('day: $day, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrefsTable extends Prefs with TableInfo<$PrefsTable, Pref> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prefs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Pref> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Pref map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Pref(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $PrefsTable createAlias(String alias) {
    return $PrefsTable(attachedDatabase, alias);
  }
}

class Pref extends DataClass implements Insertable<Pref> {
  final String key;
  final String value;
  const Pref({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  PrefsCompanion toCompanion(bool nullToAbsent) {
    return PrefsCompanion(key: Value(key), value: Value(value));
  }

  factory Pref.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Pref(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  Pref copyWith({String? key, String? value}) =>
      Pref(key: key ?? this.key, value: value ?? this.value);
  Pref copyWithCompanion(PrefsCompanion data) {
    return Pref(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Pref(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Pref && other.key == this.key && other.value == this.value);
}

class PrefsCompanion extends UpdateCompanion<Pref> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const PrefsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrefsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<Pref> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrefsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return PrefsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrefsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SharedValuesTable extends SharedValues
    with TableInfo<$SharedValuesTable, SharedValue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SharedValuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shared_values';
  @override
  VerificationContext validateIntegrity(
    Insertable<SharedValue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SharedValue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SharedValue(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $SharedValuesTable createAlias(String alias) {
    return $SharedValuesTable(attachedDatabase, alias);
  }
}

class SharedValue extends DataClass implements Insertable<SharedValue> {
  final String key;

  /// JSON, null = zmazané.
  final String? value;
  const SharedValue({required this.key, this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    return map;
  }

  SharedValuesCompanion toCompanion(bool nullToAbsent) {
    return SharedValuesCompanion(
      key: Value(key),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
    );
  }

  factory SharedValue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SharedValue(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String?>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String?>(value),
    };
  }

  SharedValue copyWith({
    String? key,
    Value<String?> value = const Value.absent(),
  }) => SharedValue(
    key: key ?? this.key,
    value: value.present ? value.value : this.value,
  );
  SharedValue copyWithCompanion(SharedValuesCompanion data) {
    return SharedValue(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SharedValue(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SharedValue &&
          other.key == this.key &&
          other.value == this.value);
}

class SharedValuesCompanion extends UpdateCompanion<SharedValue> {
  final Value<String> key;
  final Value<String?> value;
  final Value<int> rowid;
  const SharedValuesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SharedValuesCompanion.insert({
    required String key,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<SharedValue> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SharedValuesCompanion copyWith({
    Value<String>? key,
    Value<String?>? value,
    Value<int>? rowid,
  }) {
    return SharedValuesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SharedValuesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $IssuesTable issues = $IssuesTable(this);
  late final $TimeEntriesTable timeEntries = $TimeEntriesTable(this);
  late final $EntryChangesTable entryChanges = $EntryChangesTable(this);
  late final $SyncBasesTable syncBases = $SyncBasesTable(this);
  late final $RemoteEntriesTable remoteEntries = $RemoteEntriesTable(this);
  late final $SyncedMonthsTable syncedMonths = $SyncedMonthsTable(this);
  late final $SeparatedPairsTable separatedPairs = $SeparatedPairsTable(this);
  late final $AbsenceTypesTable absenceTypes = $AbsenceTypesTable(this);
  late final $AbsencesTable absences = $AbsencesTable(this);
  late final $FundVersionsTable fundVersions = $FundVersionsTable(this);
  late final $CustomHolidaysTable customHolidays = $CustomHolidaysTable(this);
  late final $PrefsTable prefs = $PrefsTable(this);
  late final $SharedValuesTable sharedValues = $SharedValuesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    issues,
    timeEntries,
    entryChanges,
    syncBases,
    remoteEntries,
    syncedMonths,
    separatedPairs,
    absenceTypes,
    absences,
    fundVersions,
    customHolidays,
    prefs,
    sharedValues,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'time_entries',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('separated_pairs', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$IssuesTableCreateCompanionBuilder = IssuesCompanion Function({
  Value<int> id,
  required String subject,
  Value<String> project,
  Value<bool> favorite,
  Value<DateTime?> lastUsedAt,
});
typedef $$IssuesTableUpdateCompanionBuilder = IssuesCompanion Function({
  Value<int> id,
  Value<String> subject,
  Value<String> project,
  Value<bool> favorite,
  Value<DateTime?> lastUsedAt,
});

class $$IssuesTableFilterComposer
    extends Composer<_$AppDatabase, $IssuesTable> {
  $$IssuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get project => $composableBuilder(
    column: $table.project,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IssuesTableOrderingComposer
    extends Composer<_$AppDatabase, $IssuesTable> {
  $$IssuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get project => $composableBuilder(
    column: $table.project,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IssuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $IssuesTable> {
  $$IssuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get project =>
      $composableBuilder(column: $table.project, builder: (column) => column);

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => column,
  );
}

class $$IssuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IssuesTable,
          CachedIssue,
          $$IssuesTableFilterComposer,
          $$IssuesTableOrderingComposer,
          $$IssuesTableAnnotationComposer,
          $$IssuesTableCreateCompanionBuilder,
          $$IssuesTableUpdateCompanionBuilder,
          (
            CachedIssue,
            BaseReferences<_$AppDatabase, $IssuesTable, CachedIssue>,
          ),
          CachedIssue,
          PrefetchHooks Function()
        > {
  $$IssuesTableTableManager(_$AppDatabase db, $IssuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IssuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IssuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IssuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String> project = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<DateTime?> lastUsedAt = const Value.absent(),
              }) => IssuesCompanion(
                id: id,
                subject: subject,
                project: project,
                favorite: favorite,
                lastUsedAt: lastUsedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String subject,
                Value<String> project = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<DateTime?> lastUsedAt = const Value.absent(),
              }) => IssuesCompanion.insert(
                id: id,
                subject: subject,
                project: project,
                favorite: favorite,
                lastUsedAt: lastUsedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IssuesTable, CachedIssue>(table),
                  BaseReferences<_$AppDatabase, $IssuesTable, CachedIssue>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IssuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IssuesTable,
      CachedIssue,
      $$IssuesTableFilterComposer,
      $$IssuesTableOrderingComposer,
      $$IssuesTableAnnotationComposer,
      $$IssuesTableCreateCompanionBuilder,
      $$IssuesTableUpdateCompanionBuilder,
      (CachedIssue, BaseReferences<_$AppDatabase, $IssuesTable, CachedIssue>),
      CachedIssue,
      PrefetchHooks Function()
    >;
typedef $$TimeEntriesTableCreateCompanionBuilder =
    TimeEntriesCompanion Function({
      Value<int> id,
      Value<String> uid,
      required int issueId,
      Value<int?> activityId,
      Value<String> activityName,
      Value<String> comment,
      required DateTime startAt,
      Value<DateTime?> endAt,
      Value<EntryStatus> status,
      Value<int?> redmineId,
      Value<String?> error,
      Value<int?> submitAfterId,
      Value<DateTime?> sentAt,
      Value<String?> device,
    });
typedef $$TimeEntriesTableUpdateCompanionBuilder =
    TimeEntriesCompanion Function({
      Value<int> id,
      Value<String> uid,
      Value<int> issueId,
      Value<int?> activityId,
      Value<String> activityName,
      Value<String> comment,
      Value<DateTime> startAt,
      Value<DateTime?> endAt,
      Value<EntryStatus> status,
      Value<int?> redmineId,
      Value<String?> error,
      Value<int?> submitAfterId,
      Value<DateTime?> sentAt,
      Value<String?> device,
    });

final class $$TimeEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $TimeEntriesTable, Entry> {
  $$TimeEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SeparatedPairsTable, List<SeparatedPair>>
  _separatedPairsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.separatedPairs,
    aliasName: 'time_entries__id__separated_pairs__entry_id',
  );

  $$SeparatedPairsTableProcessedTableManager get separatedPairsRefs {
    final manager = $$SeparatedPairsTableTableManager(
      $_db,
      $_db.separatedPairs,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_separatedPairsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TimeEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $TimeEntriesTable> {
  $$TimeEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get issueId => $composableBuilder(
    column: $table.issueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get activityId => $composableBuilder(
    column: $table.activityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryStatus, EntryStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get redmineId => $composableBuilder(
    column: $table.redmineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get submitAfterId => $composableBuilder(
    column: $table.submitAfterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> separatedPairsRefs(
    Expression<bool> Function($$SeparatedPairsTableFilterComposer f) f,
  ) {
    final $$SeparatedPairsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.separatedPairs,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeparatedPairsTableFilterComposer(
            $db: $db,
            $table: $db.separatedPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TimeEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $TimeEntriesTable> {
  $$TimeEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get issueId => $composableBuilder(
    column: $table.issueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activityId => $composableBuilder(
    column: $table.activityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get redmineId => $composableBuilder(
    column: $table.redmineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get submitAfterId => $composableBuilder(
    column: $table.submitAfterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get device => $composableBuilder(
    column: $table.device,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TimeEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TimeEntriesTable> {
  $$TimeEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<int> get issueId =>
      $composableBuilder(column: $table.issueId, builder: (column) => column);

  GeneratedColumn<int> get activityId => $composableBuilder(
    column: $table.activityId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<DateTime> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntryStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get redmineId =>
      $composableBuilder(column: $table.redmineId, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<int> get submitAfterId => $composableBuilder(
    column: $table.submitAfterId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get sentAt =>
      $composableBuilder(column: $table.sentAt, builder: (column) => column);

  GeneratedColumn<String> get device =>
      $composableBuilder(column: $table.device, builder: (column) => column);

  Expression<T> separatedPairsRefs<T extends Object>(
    Expression<T> Function($$SeparatedPairsTableAnnotationComposer a) f,
  ) {
    final $$SeparatedPairsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.separatedPairs,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeparatedPairsTableAnnotationComposer(
            $db: $db,
            $table: $db.separatedPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TimeEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TimeEntriesTable,
          Entry,
          $$TimeEntriesTableFilterComposer,
          $$TimeEntriesTableOrderingComposer,
          $$TimeEntriesTableAnnotationComposer,
          $$TimeEntriesTableCreateCompanionBuilder,
          $$TimeEntriesTableUpdateCompanionBuilder,
          (Entry, $$TimeEntriesTableReferences),
          Entry,
          PrefetchHooks Function({bool separatedPairsRefs})
        > {
  $$TimeEntriesTableTableManager(_$AppDatabase db, $TimeEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TimeEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TimeEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TimeEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uid = const Value.absent(),
                Value<int> issueId = const Value.absent(),
                Value<int?> activityId = const Value.absent(),
                Value<String> activityName = const Value.absent(),
                Value<String> comment = const Value.absent(),
                Value<DateTime> startAt = const Value.absent(),
                Value<DateTime?> endAt = const Value.absent(),
                Value<EntryStatus> status = const Value.absent(),
                Value<int?> redmineId = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int?> submitAfterId = const Value.absent(),
                Value<DateTime?> sentAt = const Value.absent(),
                Value<String?> device = const Value.absent(),
              }) => TimeEntriesCompanion(
                id: id,
                uid: uid,
                issueId: issueId,
                activityId: activityId,
                activityName: activityName,
                comment: comment,
                startAt: startAt,
                endAt: endAt,
                status: status,
                redmineId: redmineId,
                error: error,
                submitAfterId: submitAfterId,
                sentAt: sentAt,
                device: device,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uid = const Value.absent(),
                required int issueId,
                Value<int?> activityId = const Value.absent(),
                Value<String> activityName = const Value.absent(),
                Value<String> comment = const Value.absent(),
                required DateTime startAt,
                Value<DateTime?> endAt = const Value.absent(),
                Value<EntryStatus> status = const Value.absent(),
                Value<int?> redmineId = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int?> submitAfterId = const Value.absent(),
                Value<DateTime?> sentAt = const Value.absent(),
                Value<String?> device = const Value.absent(),
              }) => TimeEntriesCompanion.insert(
                id: id,
                uid: uid,
                issueId: issueId,
                activityId: activityId,
                activityName: activityName,
                comment: comment,
                startAt: startAt,
                endAt: endAt,
                status: status,
                redmineId: redmineId,
                error: error,
                submitAfterId: submitAfterId,
                sentAt: sentAt,
                device: device,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TimeEntriesTable, Entry>(table),
                  $$TimeEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({separatedPairsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (separatedPairsRefs) db.separatedPairs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (separatedPairsRefs)
                    await $_getPrefetchedDataByColumns<
                      Entry,
                      $TimeEntriesTable,
                      SeparatedPair,
                      $SeparatedPairsTable
                    >(
                      currentTable: table,
                      referencedTable: $$TimeEntriesTableReferences
                          ._separatedPairsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TimeEntriesTableReferences(
                            db,
                            table,
                            p0,
                          ).separatedPairsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'entry_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TimeEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TimeEntriesTable,
      Entry,
      $$TimeEntriesTableFilterComposer,
      $$TimeEntriesTableOrderingComposer,
      $$TimeEntriesTableAnnotationComposer,
      $$TimeEntriesTableCreateCompanionBuilder,
      $$TimeEntriesTableUpdateCompanionBuilder,
      (Entry, $$TimeEntriesTableReferences),
      Entry,
      PrefetchHooks Function({bool separatedPairsRefs})
    >;
typedef $$EntryChangesTableCreateCompanionBuilder =
    EntryChangesCompanion Function({
      required String uid,
      required int changedAt,
      required bool deleted,
      Value<int> rowid,
    });
typedef $$EntryChangesTableUpdateCompanionBuilder =
    EntryChangesCompanion Function({
      Value<String> uid,
      Value<int> changedAt,
      Value<bool> deleted,
      Value<int> rowid,
    });

class $$EntryChangesTableFilterComposer
    extends Composer<_$AppDatabase, $EntryChangesTable> {
  $$EntryChangesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get changedAt => $composableBuilder(
    column: $table.changedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EntryChangesTableOrderingComposer
    extends Composer<_$AppDatabase, $EntryChangesTable> {
  $$EntryChangesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get changedAt => $composableBuilder(
    column: $table.changedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EntryChangesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntryChangesTable> {
  $$EntryChangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<int> get changedAt =>
      $composableBuilder(column: $table.changedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$EntryChangesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntryChangesTable,
          EntryChange,
          $$EntryChangesTableFilterComposer,
          $$EntryChangesTableOrderingComposer,
          $$EntryChangesTableAnnotationComposer,
          $$EntryChangesTableCreateCompanionBuilder,
          $$EntryChangesTableUpdateCompanionBuilder,
          (
            EntryChange,
            BaseReferences<_$AppDatabase, $EntryChangesTable, EntryChange>,
          ),
          EntryChange,
          PrefetchHooks Function()
        > {
  $$EntryChangesTableTableManager(_$AppDatabase db, $EntryChangesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntryChangesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntryChangesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntryChangesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> uid = const Value.absent(),
                Value<int> changedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntryChangesCompanion(
                uid: uid,
                changedAt: changedAt,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String uid,
                required int changedAt,
                required bool deleted,
                Value<int> rowid = const Value.absent(),
              }) => EntryChangesCompanion.insert(
                uid: uid,
                changedAt: changedAt,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntryChangesTable, EntryChange>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $EntryChangesTable,
                    EntryChange
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EntryChangesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntryChangesTable,
      EntryChange,
      $$EntryChangesTableFilterComposer,
      $$EntryChangesTableOrderingComposer,
      $$EntryChangesTableAnnotationComposer,
      $$EntryChangesTableCreateCompanionBuilder,
      $$EntryChangesTableUpdateCompanionBuilder,
      (
        EntryChange,
        BaseReferences<_$AppDatabase, $EntryChangesTable, EntryChange>,
      ),
      EntryChange,
      PrefetchHooks Function()
    >;
typedef $$SyncBasesTableCreateCompanionBuilder = SyncBasesCompanion Function({
  required String uid,
  required int at,
  Value<int> rowid,
});
typedef $$SyncBasesTableUpdateCompanionBuilder = SyncBasesCompanion Function({
  Value<String> uid,
  Value<int> at,
  Value<int> rowid,
});

class $$SyncBasesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncBasesTable> {
  $$SyncBasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncBasesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncBasesTable> {
  $$SyncBasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncBasesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncBasesTable> {
  $$SyncBasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$SyncBasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncBasesTable,
          SyncBase,
          $$SyncBasesTableFilterComposer,
          $$SyncBasesTableOrderingComposer,
          $$SyncBasesTableAnnotationComposer,
          $$SyncBasesTableCreateCompanionBuilder,
          $$SyncBasesTableUpdateCompanionBuilder,
          (SyncBase, BaseReferences<_$AppDatabase, $SyncBasesTable, SyncBase>),
          SyncBase,
          PrefetchHooks Function()
        > {
  $$SyncBasesTableTableManager(_$AppDatabase db, $SyncBasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncBasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncBasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncBasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> uid = const Value.absent(),
            Value<int> at = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncBasesCompanion(uid: uid, at: at, rowid: rowid),
          createCompanionCallback: ({
            required String uid,
            required int at,
            Value<int> rowid = const Value.absent(),
          }) => SyncBasesCompanion.insert(uid: uid, at: at, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncBasesTable, SyncBase>(table),
                  BaseReferences<_$AppDatabase, $SyncBasesTable, SyncBase>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncBasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncBasesTable,
      SyncBase,
      $$SyncBasesTableFilterComposer,
      $$SyncBasesTableOrderingComposer,
      $$SyncBasesTableAnnotationComposer,
      $$SyncBasesTableCreateCompanionBuilder,
      $$SyncBasesTableUpdateCompanionBuilder,
      (SyncBase, BaseReferences<_$AppDatabase, $SyncBasesTable, SyncBase>),
      SyncBase,
      PrefetchHooks Function()
    >;
typedef $$RemoteEntriesTableCreateCompanionBuilder =
    RemoteEntriesCompanion Function({
      Value<int> id,
      Value<int?> issueId,
      Value<String> project,
      Value<int?> activityId,
      Value<String> activityName,
      Value<String> comment,
      required DateTime day,
      required double hours,
    });
typedef $$RemoteEntriesTableUpdateCompanionBuilder =
    RemoteEntriesCompanion Function({
      Value<int> id,
      Value<int?> issueId,
      Value<String> project,
      Value<int?> activityId,
      Value<String> activityName,
      Value<String> comment,
      Value<DateTime> day,
      Value<double> hours,
    });

class $$RemoteEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $RemoteEntriesTable> {
  $$RemoteEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get issueId => $composableBuilder(
    column: $table.issueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get project => $composableBuilder(
    column: $table.project,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get activityId => $composableBuilder(
    column: $table.activityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get day =>
      $composableBuilder(
        column: $table.day,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get hours => $composableBuilder(
    column: $table.hours,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RemoteEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $RemoteEntriesTable> {
  $$RemoteEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get issueId => $composableBuilder(
    column: $table.issueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get project => $composableBuilder(
    column: $table.project,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activityId => $composableBuilder(
    column: $table.activityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get hours => $composableBuilder(
    column: $table.hours,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RemoteEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemoteEntriesTable> {
  $$RemoteEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get issueId =>
      $composableBuilder(column: $table.issueId, builder: (column) => column);

  GeneratedColumn<String> get project =>
      $composableBuilder(column: $table.project, builder: (column) => column);

  GeneratedColumn<int> get activityId => $composableBuilder(
    column: $table.activityId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activityName => $composableBuilder(
    column: $table.activityName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<double> get hours =>
      $composableBuilder(column: $table.hours, builder: (column) => column);
}

class $$RemoteEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemoteEntriesTable,
          RemoteEntry,
          $$RemoteEntriesTableFilterComposer,
          $$RemoteEntriesTableOrderingComposer,
          $$RemoteEntriesTableAnnotationComposer,
          $$RemoteEntriesTableCreateCompanionBuilder,
          $$RemoteEntriesTableUpdateCompanionBuilder,
          (
            RemoteEntry,
            BaseReferences<_$AppDatabase, $RemoteEntriesTable, RemoteEntry>,
          ),
          RemoteEntry,
          PrefetchHooks Function()
        > {
  $$RemoteEntriesTableTableManager(_$AppDatabase db, $RemoteEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemoteEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemoteEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemoteEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> issueId = const Value.absent(),
                Value<String> project = const Value.absent(),
                Value<int?> activityId = const Value.absent(),
                Value<String> activityName = const Value.absent(),
                Value<String> comment = const Value.absent(),
                Value<DateTime> day = const Value.absent(),
                Value<double> hours = const Value.absent(),
              }) => RemoteEntriesCompanion(
                id: id,
                issueId: issueId,
                project: project,
                activityId: activityId,
                activityName: activityName,
                comment: comment,
                day: day,
                hours: hours,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> issueId = const Value.absent(),
                Value<String> project = const Value.absent(),
                Value<int?> activityId = const Value.absent(),
                Value<String> activityName = const Value.absent(),
                Value<String> comment = const Value.absent(),
                required DateTime day,
                required double hours,
              }) => RemoteEntriesCompanion.insert(
                id: id,
                issueId: issueId,
                project: project,
                activityId: activityId,
                activityName: activityName,
                comment: comment,
                day: day,
                hours: hours,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RemoteEntriesTable, RemoteEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $RemoteEntriesTable,
                    RemoteEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RemoteEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemoteEntriesTable,
      RemoteEntry,
      $$RemoteEntriesTableFilterComposer,
      $$RemoteEntriesTableOrderingComposer,
      $$RemoteEntriesTableAnnotationComposer,
      $$RemoteEntriesTableCreateCompanionBuilder,
      $$RemoteEntriesTableUpdateCompanionBuilder,
      (
        RemoteEntry,
        BaseReferences<_$AppDatabase, $RemoteEntriesTable, RemoteEntry>,
      ),
      RemoteEntry,
      PrefetchHooks Function()
    >;
typedef $$SyncedMonthsTableCreateCompanionBuilder =
    SyncedMonthsCompanion Function({
      required DateTime month,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$SyncedMonthsTableUpdateCompanionBuilder =
    SyncedMonthsCompanion Function({
      Value<DateTime> month,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$SyncedMonthsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncedMonthsTable> {
  $$SyncedMonthsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get month =>
      $composableBuilder(
        column: $table.month,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncedMonthsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncedMonthsTable> {
  $$SyncedMonthsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncedMonthsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncedMonthsTable> {
  $$SyncedMonthsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<DateTime, String> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$SyncedMonthsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncedMonthsTable,
          SyncedMonth,
          $$SyncedMonthsTableFilterComposer,
          $$SyncedMonthsTableOrderingComposer,
          $$SyncedMonthsTableAnnotationComposer,
          $$SyncedMonthsTableCreateCompanionBuilder,
          $$SyncedMonthsTableUpdateCompanionBuilder,
          (
            SyncedMonth,
            BaseReferences<_$AppDatabase, $SyncedMonthsTable, SyncedMonth>,
          ),
          SyncedMonth,
          PrefetchHooks Function()
        > {
  $$SyncedMonthsTableTableManager(_$AppDatabase db, $SyncedMonthsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncedMonthsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncedMonthsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncedMonthsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> month = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncedMonthsCompanion(
                month: month,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime month,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncedMonthsCompanion.insert(
                month: month,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncedMonthsTable, SyncedMonth>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncedMonthsTable,
                    SyncedMonth
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncedMonthsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncedMonthsTable,
      SyncedMonth,
      $$SyncedMonthsTableFilterComposer,
      $$SyncedMonthsTableOrderingComposer,
      $$SyncedMonthsTableAnnotationComposer,
      $$SyncedMonthsTableCreateCompanionBuilder,
      $$SyncedMonthsTableUpdateCompanionBuilder,
      (
        SyncedMonth,
        BaseReferences<_$AppDatabase, $SyncedMonthsTable, SyncedMonth>,
      ),
      SyncedMonth,
      PrefetchHooks Function()
    >;
typedef $$SeparatedPairsTableCreateCompanionBuilder =
    SeparatedPairsCompanion Function({
      required int entryId,
      required int remoteId,
      Value<int> rowid,
    });
typedef $$SeparatedPairsTableUpdateCompanionBuilder =
    SeparatedPairsCompanion Function({
      Value<int> entryId,
      Value<int> remoteId,
      Value<int> rowid,
    });

final class $$SeparatedPairsTableReferences
    extends BaseReferences<_$AppDatabase, $SeparatedPairsTable, SeparatedPair> {
  $$SeparatedPairsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TimeEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.timeEntries.createAlias('separated_pairs__entry_id__time_entries__id');

  $$TimeEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$TimeEntriesTableTableManager(
      $_db,
      $_db.timeEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SeparatedPairsTableFilterComposer
    extends Composer<_$AppDatabase, $SeparatedPairsTable> {
  $$SeparatedPairsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  $$TimeEntriesTableFilterComposer get entryId {
    final $$TimeEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.timeEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TimeEntriesTableFilterComposer(
            $db: $db,
            $table: $db.timeEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SeparatedPairsTableOrderingComposer
    extends Composer<_$AppDatabase, $SeparatedPairsTable> {
  $$SeparatedPairsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  $$TimeEntriesTableOrderingComposer get entryId {
    final $$TimeEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.timeEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TimeEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.timeEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SeparatedPairsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SeparatedPairsTable> {
  $$SeparatedPairsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  $$TimeEntriesTableAnnotationComposer get entryId {
    final $$TimeEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.timeEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TimeEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.timeEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SeparatedPairsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SeparatedPairsTable,
          SeparatedPair,
          $$SeparatedPairsTableFilterComposer,
          $$SeparatedPairsTableOrderingComposer,
          $$SeparatedPairsTableAnnotationComposer,
          $$SeparatedPairsTableCreateCompanionBuilder,
          $$SeparatedPairsTableUpdateCompanionBuilder,
          (SeparatedPair, $$SeparatedPairsTableReferences),
          SeparatedPair,
          PrefetchHooks Function({bool entryId})
        > {
  $$SeparatedPairsTableTableManager(
    _$AppDatabase db,
    $SeparatedPairsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SeparatedPairsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SeparatedPairsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SeparatedPairsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> entryId = const Value.absent(),
                Value<int> remoteId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SeparatedPairsCompanion(
                entryId: entryId,
                remoteId: remoteId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int entryId,
                required int remoteId,
                Value<int> rowid = const Value.absent(),
              }) => SeparatedPairsCompanion.insert(
                entryId: entryId,
                remoteId: remoteId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SeparatedPairsTable, SeparatedPair>(table),
                  $$SeparatedPairsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$SeparatedPairsTableReferences
                            ._entryIdTable(db),
                        referencedColumn: $$SeparatedPairsTableReferences
                            ._entryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SeparatedPairsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SeparatedPairsTable,
      SeparatedPair,
      $$SeparatedPairsTableFilterComposer,
      $$SeparatedPairsTableOrderingComposer,
      $$SeparatedPairsTableAnnotationComposer,
      $$SeparatedPairsTableCreateCompanionBuilder,
      $$SeparatedPairsTableUpdateCompanionBuilder,
      (SeparatedPair, $$SeparatedPairsTableReferences),
      SeparatedPair,
      PrefetchHooks Function({bool entryId})
    >;
typedef $$AbsenceTypesTableCreateCompanionBuilder =
    AbsenceTypesCompanion Function({
      Value<int> id,
      Value<String> uid,
      required String name,
      required AbsenceEffect effect,
      Value<int?> issueId,
    });
typedef $$AbsenceTypesTableUpdateCompanionBuilder =
    AbsenceTypesCompanion Function({
      Value<int> id,
      Value<String> uid,
      Value<String> name,
      Value<AbsenceEffect> effect,
      Value<int?> issueId,
    });

final class $$AbsenceTypesTableReferences
    extends BaseReferences<_$AppDatabase, $AbsenceTypesTable, AbsenceType> {
  $$AbsenceTypesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AbsencesTable, List<Absence>> _absencesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.absences,
    aliasName: 'absence_types__id__absences__type_id',
  );

  $$AbsencesTableProcessedTableManager get absencesRefs {
    final manager = $$AbsencesTableTableManager(
      $_db,
      $_db.absences,
    ).filter((f) => f.typeId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_absencesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AbsenceTypesTableFilterComposer
    extends Composer<_$AppDatabase, $AbsenceTypesTable> {
  $$AbsenceTypesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AbsenceEffect, AbsenceEffect, String>
  get effect => $composableBuilder(
    column: $table.effect,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get issueId => $composableBuilder(
    column: $table.issueId,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> absencesRefs(
    Expression<bool> Function($$AbsencesTableFilterComposer f) f,
  ) {
    final $$AbsencesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.absences,
      getReferencedColumn: (t) => t.typeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsencesTableFilterComposer(
            $db: $db,
            $table: $db.absences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AbsenceTypesTableOrderingComposer
    extends Composer<_$AppDatabase, $AbsenceTypesTable> {
  $$AbsenceTypesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effect => $composableBuilder(
    column: $table.effect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get issueId => $composableBuilder(
    column: $table.issueId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AbsenceTypesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AbsenceTypesTable> {
  $$AbsenceTypesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AbsenceEffect, String> get effect =>
      $composableBuilder(column: $table.effect, builder: (column) => column);

  GeneratedColumn<int> get issueId =>
      $composableBuilder(column: $table.issueId, builder: (column) => column);

  Expression<T> absencesRefs<T extends Object>(
    Expression<T> Function($$AbsencesTableAnnotationComposer a) f,
  ) {
    final $$AbsencesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.absences,
      getReferencedColumn: (t) => t.typeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsencesTableAnnotationComposer(
            $db: $db,
            $table: $db.absences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AbsenceTypesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AbsenceTypesTable,
          AbsenceType,
          $$AbsenceTypesTableFilterComposer,
          $$AbsenceTypesTableOrderingComposer,
          $$AbsenceTypesTableAnnotationComposer,
          $$AbsenceTypesTableCreateCompanionBuilder,
          $$AbsenceTypesTableUpdateCompanionBuilder,
          (AbsenceType, $$AbsenceTypesTableReferences),
          AbsenceType,
          PrefetchHooks Function({bool absencesRefs})
        > {
  $$AbsenceTypesTableTableManager(_$AppDatabase db, $AbsenceTypesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AbsenceTypesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AbsenceTypesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AbsenceTypesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uid = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<AbsenceEffect> effect = const Value.absent(),
                Value<int?> issueId = const Value.absent(),
              }) => AbsenceTypesCompanion(
                id: id,
                uid: uid,
                name: name,
                effect: effect,
                issueId: issueId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uid = const Value.absent(),
                required String name,
                required AbsenceEffect effect,
                Value<int?> issueId = const Value.absent(),
              }) => AbsenceTypesCompanion.insert(
                id: id,
                uid: uid,
                name: name,
                effect: effect,
                issueId: issueId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AbsenceTypesTable, AbsenceType>(table),
                  $$AbsenceTypesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({absencesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (absencesRefs) db.absences],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (absencesRefs)
                    await $_getPrefetchedDataByColumns<
                      AbsenceType,
                      $AbsenceTypesTable,
                      Absence,
                      $AbsencesTable
                    >(
                      currentTable: table,
                      referencedTable: $$AbsenceTypesTableReferences
                          ._absencesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$AbsenceTypesTableReferences(
                            db,
                            table,
                            p0,
                          ).absencesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'type_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AbsenceTypesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AbsenceTypesTable,
      AbsenceType,
      $$AbsenceTypesTableFilterComposer,
      $$AbsenceTypesTableOrderingComposer,
      $$AbsenceTypesTableAnnotationComposer,
      $$AbsenceTypesTableCreateCompanionBuilder,
      $$AbsenceTypesTableUpdateCompanionBuilder,
      (AbsenceType, $$AbsenceTypesTableReferences),
      AbsenceType,
      PrefetchHooks Function({bool absencesRefs})
    >;
typedef $$AbsencesTableCreateCompanionBuilder = AbsencesCompanion Function({
  Value<int> id,
  Value<String> uid,
  required int typeId,
  required DateTime day,
  Value<int?> minutes,
  Value<int?> fromMinute,
  Value<AbsenceEffect?> effect,
  Value<String> note,
});
typedef $$AbsencesTableUpdateCompanionBuilder = AbsencesCompanion Function({
  Value<int> id,
  Value<String> uid,
  Value<int> typeId,
  Value<DateTime> day,
  Value<int?> minutes,
  Value<int?> fromMinute,
  Value<AbsenceEffect?> effect,
  Value<String> note,
});

final class $$AbsencesTableReferences
    extends BaseReferences<_$AppDatabase, $AbsencesTable, Absence> {
  $$AbsencesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AbsenceTypesTable _typeIdTable(_$AppDatabase db) =>
      db.absenceTypes.createAlias('absences__type_id__absence_types__id');

  $$AbsenceTypesTableProcessedTableManager get typeId {
    final $_column = $_itemColumn<int>('type_id')!;

    final manager = $$AbsenceTypesTableTableManager(
      $_db,
      $_db.absenceTypes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_typeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AbsencesTableFilterComposer
    extends Composer<_$AppDatabase, $AbsencesTable> {
  $$AbsencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get day =>
      $composableBuilder(
        column: $table.day,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fromMinute => $composableBuilder(
    column: $table.fromMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AbsenceEffect?, AbsenceEffect, String>
  get effect => $composableBuilder(
    column: $table.effect,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$AbsenceTypesTableFilterComposer get typeId {
    final $$AbsenceTypesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.typeId,
      referencedTable: $db.absenceTypes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsenceTypesTableFilterComposer(
            $db: $db,
            $table: $db.absenceTypes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AbsencesTableOrderingComposer
    extends Composer<_$AppDatabase, $AbsencesTable> {
  $$AbsencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fromMinute => $composableBuilder(
    column: $table.fromMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effect => $composableBuilder(
    column: $table.effect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$AbsenceTypesTableOrderingComposer get typeId {
    final $$AbsenceTypesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.typeId,
      referencedTable: $db.absenceTypes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsenceTypesTableOrderingComposer(
            $db: $db,
            $table: $db.absenceTypes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AbsencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AbsencesTable> {
  $$AbsencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get minutes =>
      $composableBuilder(column: $table.minutes, builder: (column) => column);

  GeneratedColumn<int> get fromMinute => $composableBuilder(
    column: $table.fromMinute,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<AbsenceEffect?, String> get effect =>
      $composableBuilder(column: $table.effect, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$AbsenceTypesTableAnnotationComposer get typeId {
    final $$AbsenceTypesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.typeId,
      referencedTable: $db.absenceTypes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsenceTypesTableAnnotationComposer(
            $db: $db,
            $table: $db.absenceTypes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AbsencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AbsencesTable,
          Absence,
          $$AbsencesTableFilterComposer,
          $$AbsencesTableOrderingComposer,
          $$AbsencesTableAnnotationComposer,
          $$AbsencesTableCreateCompanionBuilder,
          $$AbsencesTableUpdateCompanionBuilder,
          (Absence, $$AbsencesTableReferences),
          Absence,
          PrefetchHooks Function({bool typeId})
        > {
  $$AbsencesTableTableManager(_$AppDatabase db, $AbsencesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AbsencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AbsencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AbsencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uid = const Value.absent(),
                Value<int> typeId = const Value.absent(),
                Value<DateTime> day = const Value.absent(),
                Value<int?> minutes = const Value.absent(),
                Value<int?> fromMinute = const Value.absent(),
                Value<AbsenceEffect?> effect = const Value.absent(),
                Value<String> note = const Value.absent(),
              }) => AbsencesCompanion(
                id: id,
                uid: uid,
                typeId: typeId,
                day: day,
                minutes: minutes,
                fromMinute: fromMinute,
                effect: effect,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uid = const Value.absent(),
                required int typeId,
                required DateTime day,
                Value<int?> minutes = const Value.absent(),
                Value<int?> fromMinute = const Value.absent(),
                Value<AbsenceEffect?> effect = const Value.absent(),
                Value<String> note = const Value.absent(),
              }) => AbsencesCompanion.insert(
                id: id,
                uid: uid,
                typeId: typeId,
                day: day,
                minutes: minutes,
                fromMinute: fromMinute,
                effect: effect,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AbsencesTable, Absence>(table),
                  $$AbsencesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({typeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (typeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.typeId,
                        referencedTable: $$AbsencesTableReferences._typeIdTable(
                          db,
                        ),
                        referencedColumn: $$AbsencesTableReferences
                            ._typeIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$AbsencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AbsencesTable,
      Absence,
      $$AbsencesTableFilterComposer,
      $$AbsencesTableOrderingComposer,
      $$AbsencesTableAnnotationComposer,
      $$AbsencesTableCreateCompanionBuilder,
      $$AbsencesTableUpdateCompanionBuilder,
      (Absence, $$AbsencesTableReferences),
      Absence,
      PrefetchHooks Function({bool typeId})
    >;
typedef $$FundVersionsTableCreateCompanionBuilder =
    FundVersionsCompanion Function({
      required DateTime validFrom,
      required int mon,
      required int tue,
      required int wed,
      required int thu,
      required int fri,
      required int sat,
      required int sun,
      Value<int> rowid,
    });
typedef $$FundVersionsTableUpdateCompanionBuilder =
    FundVersionsCompanion Function({
      Value<DateTime> validFrom,
      Value<int> mon,
      Value<int> tue,
      Value<int> wed,
      Value<int> thu,
      Value<int> fri,
      Value<int> sat,
      Value<int> sun,
      Value<int> rowid,
    });

class $$FundVersionsTableFilterComposer
    extends Composer<_$AppDatabase, $FundVersionsTable> {
  $$FundVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get validFrom =>
      $composableBuilder(
        column: $table.validFrom,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get mon => $composableBuilder(
    column: $table.mon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tue => $composableBuilder(
    column: $table.tue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wed => $composableBuilder(
    column: $table.wed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get thu => $composableBuilder(
    column: $table.thu,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fri => $composableBuilder(
    column: $table.fri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sat => $composableBuilder(
    column: $table.sat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sun => $composableBuilder(
    column: $table.sun,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FundVersionsTableOrderingComposer
    extends Composer<_$AppDatabase, $FundVersionsTable> {
  $$FundVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mon => $composableBuilder(
    column: $table.mon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tue => $composableBuilder(
    column: $table.tue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wed => $composableBuilder(
    column: $table.wed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get thu => $composableBuilder(
    column: $table.thu,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fri => $composableBuilder(
    column: $table.fri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sat => $composableBuilder(
    column: $table.sat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sun => $composableBuilder(
    column: $table.sun,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FundVersionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FundVersionsTable> {
  $$FundVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<DateTime, String> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get mon =>
      $composableBuilder(column: $table.mon, builder: (column) => column);

  GeneratedColumn<int> get tue =>
      $composableBuilder(column: $table.tue, builder: (column) => column);

  GeneratedColumn<int> get wed =>
      $composableBuilder(column: $table.wed, builder: (column) => column);

  GeneratedColumn<int> get thu =>
      $composableBuilder(column: $table.thu, builder: (column) => column);

  GeneratedColumn<int> get fri =>
      $composableBuilder(column: $table.fri, builder: (column) => column);

  GeneratedColumn<int> get sat =>
      $composableBuilder(column: $table.sat, builder: (column) => column);

  GeneratedColumn<int> get sun =>
      $composableBuilder(column: $table.sun, builder: (column) => column);
}

class $$FundVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FundVersionsTable,
          FundVersion,
          $$FundVersionsTableFilterComposer,
          $$FundVersionsTableOrderingComposer,
          $$FundVersionsTableAnnotationComposer,
          $$FundVersionsTableCreateCompanionBuilder,
          $$FundVersionsTableUpdateCompanionBuilder,
          (
            FundVersion,
            BaseReferences<_$AppDatabase, $FundVersionsTable, FundVersion>,
          ),
          FundVersion,
          PrefetchHooks Function()
        > {
  $$FundVersionsTableTableManager(_$AppDatabase db, $FundVersionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FundVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FundVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FundVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> validFrom = const Value.absent(),
                Value<int> mon = const Value.absent(),
                Value<int> tue = const Value.absent(),
                Value<int> wed = const Value.absent(),
                Value<int> thu = const Value.absent(),
                Value<int> fri = const Value.absent(),
                Value<int> sat = const Value.absent(),
                Value<int> sun = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FundVersionsCompanion(
                validFrom: validFrom,
                mon: mon,
                tue: tue,
                wed: wed,
                thu: thu,
                fri: fri,
                sat: sat,
                sun: sun,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime validFrom,
                required int mon,
                required int tue,
                required int wed,
                required int thu,
                required int fri,
                required int sat,
                required int sun,
                Value<int> rowid = const Value.absent(),
              }) => FundVersionsCompanion.insert(
                validFrom: validFrom,
                mon: mon,
                tue: tue,
                wed: wed,
                thu: thu,
                fri: fri,
                sat: sat,
                sun: sun,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FundVersionsTable, FundVersion>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FundVersionsTable,
                    FundVersion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FundVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FundVersionsTable,
      FundVersion,
      $$FundVersionsTableFilterComposer,
      $$FundVersionsTableOrderingComposer,
      $$FundVersionsTableAnnotationComposer,
      $$FundVersionsTableCreateCompanionBuilder,
      $$FundVersionsTableUpdateCompanionBuilder,
      (
        FundVersion,
        BaseReferences<_$AppDatabase, $FundVersionsTable, FundVersion>,
      ),
      FundVersion,
      PrefetchHooks Function()
    >;
typedef $$CustomHolidaysTableCreateCompanionBuilder =
    CustomHolidaysCompanion Function({
      required DateTime day,
      required String name,
      Value<int> rowid,
    });
typedef $$CustomHolidaysTableUpdateCompanionBuilder =
    CustomHolidaysCompanion Function({
      Value<DateTime> day,
      Value<String> name,
      Value<int> rowid,
    });

class $$CustomHolidaysTableFilterComposer
    extends Composer<_$AppDatabase, $CustomHolidaysTable> {
  $$CustomHolidaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get day =>
      $composableBuilder(
        column: $table.day,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomHolidaysTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomHolidaysTable> {
  $$CustomHolidaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomHolidaysTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomHolidaysTable> {
  $$CustomHolidaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<DateTime, String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$CustomHolidaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomHolidaysTable,
          CustomHoliday,
          $$CustomHolidaysTableFilterComposer,
          $$CustomHolidaysTableOrderingComposer,
          $$CustomHolidaysTableAnnotationComposer,
          $$CustomHolidaysTableCreateCompanionBuilder,
          $$CustomHolidaysTableUpdateCompanionBuilder,
          (
            CustomHoliday,
            BaseReferences<_$AppDatabase, $CustomHolidaysTable, CustomHoliday>,
          ),
          CustomHoliday,
          PrefetchHooks Function()
        > {
  $$CustomHolidaysTableTableManager(
    _$AppDatabase db,
    $CustomHolidaysTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomHolidaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomHolidaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomHolidaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<DateTime> day = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => CustomHolidaysCompanion(day: day, name: name, rowid: rowid),
          createCompanionCallback:
              ({
                required DateTime day,
                required String name,
                Value<int> rowid = const Value.absent(),
              }) => CustomHolidaysCompanion.insert(
                day: day,
                name: name,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomHolidaysTable, CustomHoliday>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CustomHolidaysTable,
                    CustomHoliday
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomHolidaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomHolidaysTable,
      CustomHoliday,
      $$CustomHolidaysTableFilterComposer,
      $$CustomHolidaysTableOrderingComposer,
      $$CustomHolidaysTableAnnotationComposer,
      $$CustomHolidaysTableCreateCompanionBuilder,
      $$CustomHolidaysTableUpdateCompanionBuilder,
      (
        CustomHoliday,
        BaseReferences<_$AppDatabase, $CustomHolidaysTable, CustomHoliday>,
      ),
      CustomHoliday,
      PrefetchHooks Function()
    >;
typedef $$PrefsTableCreateCompanionBuilder = PrefsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$PrefsTableUpdateCompanionBuilder = PrefsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$PrefsTableFilterComposer extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrefsTableOrderingComposer
    extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrefsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$PrefsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PrefsTable,
          Pref,
          $$PrefsTableFilterComposer,
          $$PrefsTableOrderingComposer,
          $$PrefsTableAnnotationComposer,
          $$PrefsTableCreateCompanionBuilder,
          $$PrefsTableUpdateCompanionBuilder,
          (Pref, BaseReferences<_$AppDatabase, $PrefsTable, Pref>),
          Pref,
          PrefetchHooks Function()
        > {
  $$PrefsTableTableManager(_$AppDatabase db, $PrefsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => PrefsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => PrefsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PrefsTable, Pref>(table),
                  BaseReferences<_$AppDatabase, $PrefsTable, Pref>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PrefsTable,
      Pref,
      $$PrefsTableFilterComposer,
      $$PrefsTableOrderingComposer,
      $$PrefsTableAnnotationComposer,
      $$PrefsTableCreateCompanionBuilder,
      $$PrefsTableUpdateCompanionBuilder,
      (Pref, BaseReferences<_$AppDatabase, $PrefsTable, Pref>),
      Pref,
      PrefetchHooks Function()
    >;
typedef $$SharedValuesTableCreateCompanionBuilder =
    SharedValuesCompanion Function({
      required String key,
      Value<String?> value,
      Value<int> rowid,
    });
typedef $$SharedValuesTableUpdateCompanionBuilder =
    SharedValuesCompanion Function({
      Value<String> key,
      Value<String?> value,
      Value<int> rowid,
    });

class $$SharedValuesTableFilterComposer
    extends Composer<_$AppDatabase, $SharedValuesTable> {
  $$SharedValuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SharedValuesTableOrderingComposer
    extends Composer<_$AppDatabase, $SharedValuesTable> {
  $$SharedValuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SharedValuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SharedValuesTable> {
  $$SharedValuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SharedValuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SharedValuesTable,
          SharedValue,
          $$SharedValuesTableFilterComposer,
          $$SharedValuesTableOrderingComposer,
          $$SharedValuesTableAnnotationComposer,
          $$SharedValuesTableCreateCompanionBuilder,
          $$SharedValuesTableUpdateCompanionBuilder,
          (
            SharedValue,
            BaseReferences<_$AppDatabase, $SharedValuesTable, SharedValue>,
          ),
          SharedValue,
          PrefetchHooks Function()
        > {
  $$SharedValuesTableTableManager(_$AppDatabase db, $SharedValuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SharedValuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SharedValuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SharedValuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String?> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SharedValuesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                Value<String?> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SharedValuesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SharedValuesTable, SharedValue>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SharedValuesTable,
                    SharedValue
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SharedValuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SharedValuesTable,
      SharedValue,
      $$SharedValuesTableFilterComposer,
      $$SharedValuesTableOrderingComposer,
      $$SharedValuesTableAnnotationComposer,
      $$SharedValuesTableCreateCompanionBuilder,
      $$SharedValuesTableUpdateCompanionBuilder,
      (
        SharedValue,
        BaseReferences<_$AppDatabase, $SharedValuesTable, SharedValue>,
      ),
      SharedValue,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$IssuesTableTableManager get issues =>
      $$IssuesTableTableManager(_db, _db.issues);
  $$TimeEntriesTableTableManager get timeEntries =>
      $$TimeEntriesTableTableManager(_db, _db.timeEntries);
  $$EntryChangesTableTableManager get entryChanges =>
      $$EntryChangesTableTableManager(_db, _db.entryChanges);
  $$SyncBasesTableTableManager get syncBases =>
      $$SyncBasesTableTableManager(_db, _db.syncBases);
  $$RemoteEntriesTableTableManager get remoteEntries =>
      $$RemoteEntriesTableTableManager(_db, _db.remoteEntries);
  $$SyncedMonthsTableTableManager get syncedMonths =>
      $$SyncedMonthsTableTableManager(_db, _db.syncedMonths);
  $$SeparatedPairsTableTableManager get separatedPairs =>
      $$SeparatedPairsTableTableManager(_db, _db.separatedPairs);
  $$AbsenceTypesTableTableManager get absenceTypes =>
      $$AbsenceTypesTableTableManager(_db, _db.absenceTypes);
  $$AbsencesTableTableManager get absences =>
      $$AbsencesTableTableManager(_db, _db.absences);
  $$FundVersionsTableTableManager get fundVersions =>
      $$FundVersionsTableTableManager(_db, _db.fundVersions);
  $$CustomHolidaysTableTableManager get customHolidays =>
      $$CustomHolidaysTableTableManager(_db, _db.customHolidays);
  $$PrefsTableTableManager get prefs =>
      $$PrefsTableTableManager(_db, _db.prefs);
  $$SharedValuesTableTableManager get sharedValues =>
      $$SharedValuesTableTableManager(_db, _db.sharedValues);
}
