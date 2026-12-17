// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SourceEntriesTable extends SourceEntries
    with TableInfo<$SourceEntriesTable, SourceEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SourceEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _configJsonMeta = const VerificationMeta(
    'configJson',
  );
  @override
  late final GeneratedColumn<String> configJson = GeneratedColumn<String>(
    'config_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ready'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _lastScanAtMeta = const VerificationMeta(
    'lastScanAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastScanAt = GeneratedColumn<DateTime>(
    'last_scan_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clipCountMeta = const VerificationMeta(
    'clipCount',
  );
  @override
  late final GeneratedColumn<int> clipCount = GeneratedColumn<int>(
    'clip_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    name,
    configJson,
    status,
    createdAt,
    lastScanAt,
    clipCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'source_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SourceEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('config_json')) {
      context.handle(
        _configJsonMeta,
        configJson.isAcceptableOrUnknown(data['config_json']!, _configJsonMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('last_scan_at')) {
      context.handle(
        _lastScanAtMeta,
        lastScanAt.isAcceptableOrUnknown(
          data['last_scan_at']!,
          _lastScanAtMeta,
        ),
      );
    }
    if (data.containsKey('clip_count')) {
      context.handle(
        _clipCountMeta,
        clipCount.isAcceptableOrUnknown(data['clip_count']!, _clipCountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SourceEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SourceEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      configJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}config_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      lastScanAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_scan_at'],
      ),
      clipCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}clip_count'],
      )!,
    );
  }

  @override
  $SourceEntriesTable createAlias(String alias) {
    return $SourceEntriesTable(attachedDatabase, alias);
  }
}

class SourceEntry extends DataClass implements Insertable<SourceEntry> {
  final int id;
  final String kind;
  final String name;
  final String configJson;
  final String status;
  final DateTime createdAt;
  final DateTime? lastScanAt;
  final int clipCount;
  const SourceEntry({
    required this.id,
    required this.kind,
    required this.name,
    required this.configJson,
    required this.status,
    required this.createdAt,
    this.lastScanAt,
    required this.clipCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    map['config_json'] = Variable<String>(configJson);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || lastScanAt != null) {
      map['last_scan_at'] = Variable<DateTime>(lastScanAt);
    }
    map['clip_count'] = Variable<int>(clipCount);
    return map;
  }

  SourceEntriesCompanion toCompanion(bool nullToAbsent) {
    return SourceEntriesCompanion(
      id: Value(id),
      kind: Value(kind),
      name: Value(name),
      configJson: Value(configJson),
      status: Value(status),
      createdAt: Value(createdAt),
      lastScanAt: lastScanAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastScanAt),
      clipCount: Value(clipCount),
    );
  }

  factory SourceEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SourceEntry(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      configJson: serializer.fromJson<String>(json['configJson']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      lastScanAt: serializer.fromJson<DateTime?>(json['lastScanAt']),
      clipCount: serializer.fromJson<int>(json['clipCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'configJson': serializer.toJson<String>(configJson),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'lastScanAt': serializer.toJson<DateTime?>(lastScanAt),
      'clipCount': serializer.toJson<int>(clipCount),
    };
  }

  SourceEntry copyWith({
    int? id,
    String? kind,
    String? name,
    String? configJson,
    String? status,
    DateTime? createdAt,
    Value<DateTime?> lastScanAt = const Value.absent(),
    int? clipCount,
  }) => SourceEntry(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    configJson: configJson ?? this.configJson,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    lastScanAt: lastScanAt.present ? lastScanAt.value : this.lastScanAt,
    clipCount: clipCount ?? this.clipCount,
  );
  SourceEntry copyWithCompanion(SourceEntriesCompanion data) {
    return SourceEntry(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      configJson: data.configJson.present
          ? data.configJson.value
          : this.configJson,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastScanAt: data.lastScanAt.present
          ? data.lastScanAt.value
          : this.lastScanAt,
      clipCount: data.clipCount.present ? data.clipCount.value : this.clipCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SourceEntry(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('configJson: $configJson, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastScanAt: $lastScanAt, ')
          ..write('clipCount: $clipCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    name,
    configJson,
    status,
    createdAt,
    lastScanAt,
    clipCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SourceEntry &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.configJson == this.configJson &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.lastScanAt == this.lastScanAt &&
          other.clipCount == this.clipCount);
}

class SourceEntriesCompanion extends UpdateCompanion<SourceEntry> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> name;
  final Value<String> configJson;
  final Value<String> status;
  final Value<DateTime> createdAt;
  final Value<DateTime?> lastScanAt;
  final Value<int> clipCount;
  const SourceEntriesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.configJson = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastScanAt = const Value.absent(),
    this.clipCount = const Value.absent(),
  });
  SourceEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String name,
    this.configJson = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastScanAt = const Value.absent(),
    this.clipCount = const Value.absent(),
  }) : kind = Value(kind),
       name = Value(name);
  static Insertable<SourceEntry> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? configJson,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastScanAt,
    Expression<int>? clipCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (configJson != null) 'config_json': configJson,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (lastScanAt != null) 'last_scan_at': lastScanAt,
      if (clipCount != null) 'clip_count': clipCount,
    });
  }

  SourceEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? name,
    Value<String>? configJson,
    Value<String>? status,
    Value<DateTime>? createdAt,
    Value<DateTime?>? lastScanAt,
    Value<int>? clipCount,
  }) {
    return SourceEntriesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      configJson: configJson ?? this.configJson,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      lastScanAt: lastScanAt ?? this.lastScanAt,
      clipCount: clipCount ?? this.clipCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (configJson.present) {
      map['config_json'] = Variable<String>(configJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastScanAt.present) {
      map['last_scan_at'] = Variable<DateTime>(lastScanAt.value);
    }
    if (clipCount.present) {
      map['clip_count'] = Variable<int>(clipCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SourceEntriesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('configJson: $configJson, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastScanAt: $lastScanAt, ')
          ..write('clipCount: $clipCount')
          ..write(')'))
        .toString();
  }
}

class $ClipEntriesTable extends ClipEntries
    with TableInfo<$ClipEntriesTable, ClipEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClipEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<int> sourceId = GeneratedColumn<int>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES source_entries (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relPathMeta = const VerificationMeta(
    'relPath',
  );
  @override
  late final GeneratedColumn<String> relPath = GeneratedColumn<String>(
    'rel_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentPathMeta = const VerificationMeta(
    'parentPath',
  );
  @override
  late final GeneratedColumn<String> parentPath = GeneratedColumn<String>(
    'parent_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _locatorMeta = const VerificationMeta(
    'locator',
  );
  @override
  late final GeneratedColumn<String> locator = GeneratedColumn<String>(
    'locator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _mtimeMsMeta = const VerificationMeta(
    'mtimeMs',
  );
  @override
  late final GeneratedColumn<int> mtimeMs = GeneratedColumn<int>(
    'mtime_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _videoCodecMeta = const VerificationMeta(
    'videoCodec',
  );
  @override
  late final GeneratedColumn<String> videoCodec = GeneratedColumn<String>(
    'video_codec',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bitDepthMeta = const VerificationMeta(
    'bitDepth',
  );
  @override
  late final GeneratedColumn<int> bitDepth = GeneratedColumn<int>(
    'bit_depth',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _transferMeta = const VerificationMeta(
    'transfer',
  );
  @override
  late final GeneratedColumn<String> transfer = GeneratedColumn<String>(
    'transfer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _primariesMeta = const VerificationMeta(
    'primaries',
  );
  @override
  late final GeneratedColumn<String> primaries = GeneratedColumn<String>(
    'primaries',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _frameRateMeta = const VerificationMeta(
    'frameRate',
  );
  @override
  late final GeneratedColumn<double> frameRate = GeneratedColumn<double>(
    'frame_rate',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isHdrMeta = const VerificationMeta('isHdr');
  @override
  late final GeneratedColumn<bool> isHdr = GeneratedColumn<bool>(
    'is_hdr',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hdr" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastSeenScanMeta = const VerificationMeta(
    'lastSeenScan',
  );
  @override
  late final GeneratedColumn<int> lastSeenScan = GeneratedColumn<int>(
    'last_seen_scan',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorCountMeta = const VerificationMeta(
    'errorCount',
  );
  @override
  late final GeneratedColumn<int> errorCount = GeneratedColumn<int>(
    'error_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceId,
    key,
    relPath,
    parentPath,
    name,
    locator,
    sizeBytes,
    mtimeMs,
    durationMs,
    width,
    height,
    videoCodec,
    bitDepth,
    transfer,
    primaries,
    frameRate,
    isHdr,
    lastSeenScan,
    errorCount,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clip_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClipEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('rel_path')) {
      context.handle(
        _relPathMeta,
        relPath.isAcceptableOrUnknown(data['rel_path']!, _relPathMeta),
      );
    } else if (isInserting) {
      context.missing(_relPathMeta);
    }
    if (data.containsKey('parent_path')) {
      context.handle(
        _parentPathMeta,
        parentPath.isAcceptableOrUnknown(data['parent_path']!, _parentPathMeta),
      );
    } else if (isInserting) {
      context.missing(_parentPathMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('locator')) {
      context.handle(
        _locatorMeta,
        locator.isAcceptableOrUnknown(data['locator']!, _locatorMeta),
      );
    } else if (isInserting) {
      context.missing(_locatorMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('mtime_ms')) {
      context.handle(
        _mtimeMsMeta,
        mtimeMs.isAcceptableOrUnknown(data['mtime_ms']!, _mtimeMsMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('video_codec')) {
      context.handle(
        _videoCodecMeta,
        videoCodec.isAcceptableOrUnknown(data['video_codec']!, _videoCodecMeta),
      );
    }
    if (data.containsKey('bit_depth')) {
      context.handle(
        _bitDepthMeta,
        bitDepth.isAcceptableOrUnknown(data['bit_depth']!, _bitDepthMeta),
      );
    }
    if (data.containsKey('transfer')) {
      context.handle(
        _transferMeta,
        transfer.isAcceptableOrUnknown(data['transfer']!, _transferMeta),
      );
    }
    if (data.containsKey('primaries')) {
      context.handle(
        _primariesMeta,
        primaries.isAcceptableOrUnknown(data['primaries']!, _primariesMeta),
      );
    }
    if (data.containsKey('frame_rate')) {
      context.handle(
        _frameRateMeta,
        frameRate.isAcceptableOrUnknown(data['frame_rate']!, _frameRateMeta),
      );
    }
    if (data.containsKey('is_hdr')) {
      context.handle(
        _isHdrMeta,
        isHdr.isAcceptableOrUnknown(data['is_hdr']!, _isHdrMeta),
      );
    }
    if (data.containsKey('last_seen_scan')) {
      context.handle(
        _lastSeenScanMeta,
        lastSeenScan.isAcceptableOrUnknown(
          data['last_seen_scan']!,
          _lastSeenScanMeta,
        ),
      );
    }
    if (data.containsKey('error_count')) {
      context.handle(
        _errorCountMeta,
        errorCount.isAcceptableOrUnknown(data['error_count']!, _errorCountMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {key},
  ];
  @override
  ClipEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClipEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      relPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rel_path'],
      )!,
      parentPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_path'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      locator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locator'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      mtimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mtime_ms'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      videoCodec: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}video_codec'],
      ),
      bitDepth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bit_depth'],
      ),
      transfer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer'],
      ),
      primaries: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primaries'],
      ),
      frameRate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}frame_rate'],
      ),
      isHdr: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hdr'],
      )!,
      lastSeenScan: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_scan'],
      )!,
      errorCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}error_count'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $ClipEntriesTable createAlias(String alias) {
    return $ClipEntriesTable(attachedDatabase, alias);
  }
}

class ClipEntry extends DataClass implements Insertable<ClipEntry> {
  final int id;
  final int sourceId;
  final String key;
  final String relPath;
  final String parentPath;
  final String name;
  final String locator;
  final int sizeBytes;
  final int mtimeMs;
  final int durationMs;
  final int width;
  final int height;
  final String? videoCodec;
  final int? bitDepth;
  final String? transfer;
  final String? primaries;
  final double? frameRate;
  final bool isHdr;
  final int lastSeenScan;
  final int errorCount;
  final String? lastError;
  const ClipEntry({
    required this.id,
    required this.sourceId,
    required this.key,
    required this.relPath,
    required this.parentPath,
    required this.name,
    required this.locator,
    required this.sizeBytes,
    required this.mtimeMs,
    required this.durationMs,
    required this.width,
    required this.height,
    this.videoCodec,
    this.bitDepth,
    this.transfer,
    this.primaries,
    this.frameRate,
    required this.isHdr,
    required this.lastSeenScan,
    required this.errorCount,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source_id'] = Variable<int>(sourceId);
    map['key'] = Variable<String>(key);
    map['rel_path'] = Variable<String>(relPath);
    map['parent_path'] = Variable<String>(parentPath);
    map['name'] = Variable<String>(name);
    map['locator'] = Variable<String>(locator);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['mtime_ms'] = Variable<int>(mtimeMs);
    map['duration_ms'] = Variable<int>(durationMs);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    if (!nullToAbsent || videoCodec != null) {
      map['video_codec'] = Variable<String>(videoCodec);
    }
    if (!nullToAbsent || bitDepth != null) {
      map['bit_depth'] = Variable<int>(bitDepth);
    }
    if (!nullToAbsent || transfer != null) {
      map['transfer'] = Variable<String>(transfer);
    }
    if (!nullToAbsent || primaries != null) {
      map['primaries'] = Variable<String>(primaries);
    }
    if (!nullToAbsent || frameRate != null) {
      map['frame_rate'] = Variable<double>(frameRate);
    }
    map['is_hdr'] = Variable<bool>(isHdr);
    map['last_seen_scan'] = Variable<int>(lastSeenScan);
    map['error_count'] = Variable<int>(errorCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  ClipEntriesCompanion toCompanion(bool nullToAbsent) {
    return ClipEntriesCompanion(
      id: Value(id),
      sourceId: Value(sourceId),
      key: Value(key),
      relPath: Value(relPath),
      parentPath: Value(parentPath),
      name: Value(name),
      locator: Value(locator),
      sizeBytes: Value(sizeBytes),
      mtimeMs: Value(mtimeMs),
      durationMs: Value(durationMs),
      width: Value(width),
      height: Value(height),
      videoCodec: videoCodec == null && nullToAbsent
          ? const Value.absent()
          : Value(videoCodec),
      bitDepth: bitDepth == null && nullToAbsent
          ? const Value.absent()
          : Value(bitDepth),
      transfer: transfer == null && nullToAbsent
          ? const Value.absent()
          : Value(transfer),
      primaries: primaries == null && nullToAbsent
          ? const Value.absent()
          : Value(primaries),
      frameRate: frameRate == null && nullToAbsent
          ? const Value.absent()
          : Value(frameRate),
      isHdr: Value(isHdr),
      lastSeenScan: Value(lastSeenScan),
      errorCount: Value(errorCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory ClipEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClipEntry(
      id: serializer.fromJson<int>(json['id']),
      sourceId: serializer.fromJson<int>(json['sourceId']),
      key: serializer.fromJson<String>(json['key']),
      relPath: serializer.fromJson<String>(json['relPath']),
      parentPath: serializer.fromJson<String>(json['parentPath']),
      name: serializer.fromJson<String>(json['name']),
      locator: serializer.fromJson<String>(json['locator']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      mtimeMs: serializer.fromJson<int>(json['mtimeMs']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      videoCodec: serializer.fromJson<String?>(json['videoCodec']),
      bitDepth: serializer.fromJson<int?>(json['bitDepth']),
      transfer: serializer.fromJson<String?>(json['transfer']),
      primaries: serializer.fromJson<String?>(json['primaries']),
      frameRate: serializer.fromJson<double?>(json['frameRate']),
      isHdr: serializer.fromJson<bool>(json['isHdr']),
      lastSeenScan: serializer.fromJson<int>(json['lastSeenScan']),
      errorCount: serializer.fromJson<int>(json['errorCount']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sourceId': serializer.toJson<int>(sourceId),
      'key': serializer.toJson<String>(key),
      'relPath': serializer.toJson<String>(relPath),
      'parentPath': serializer.toJson<String>(parentPath),
      'name': serializer.toJson<String>(name),
      'locator': serializer.toJson<String>(locator),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'mtimeMs': serializer.toJson<int>(mtimeMs),
      'durationMs': serializer.toJson<int>(durationMs),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'videoCodec': serializer.toJson<String?>(videoCodec),
      'bitDepth': serializer.toJson<int?>(bitDepth),
      'transfer': serializer.toJson<String?>(transfer),
      'primaries': serializer.toJson<String?>(primaries),
      'frameRate': serializer.toJson<double?>(frameRate),
      'isHdr': serializer.toJson<bool>(isHdr),
      'lastSeenScan': serializer.toJson<int>(lastSeenScan),
      'errorCount': serializer.toJson<int>(errorCount),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  ClipEntry copyWith({
    int? id,
    int? sourceId,
    String? key,
    String? relPath,
    String? parentPath,
    String? name,
    String? locator,
    int? sizeBytes,
    int? mtimeMs,
    int? durationMs,
    int? width,
    int? height,
    Value<String?> videoCodec = const Value.absent(),
    Value<int?> bitDepth = const Value.absent(),
    Value<String?> transfer = const Value.absent(),
    Value<String?> primaries = const Value.absent(),
    Value<double?> frameRate = const Value.absent(),
    bool? isHdr,
    int? lastSeenScan,
    int? errorCount,
    Value<String?> lastError = const Value.absent(),
  }) => ClipEntry(
    id: id ?? this.id,
    sourceId: sourceId ?? this.sourceId,
    key: key ?? this.key,
    relPath: relPath ?? this.relPath,
    parentPath: parentPath ?? this.parentPath,
    name: name ?? this.name,
    locator: locator ?? this.locator,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    mtimeMs: mtimeMs ?? this.mtimeMs,
    durationMs: durationMs ?? this.durationMs,
    width: width ?? this.width,
    height: height ?? this.height,
    videoCodec: videoCodec.present ? videoCodec.value : this.videoCodec,
    bitDepth: bitDepth.present ? bitDepth.value : this.bitDepth,
    transfer: transfer.present ? transfer.value : this.transfer,
    primaries: primaries.present ? primaries.value : this.primaries,
    frameRate: frameRate.present ? frameRate.value : this.frameRate,
    isHdr: isHdr ?? this.isHdr,
    lastSeenScan: lastSeenScan ?? this.lastSeenScan,
    errorCount: errorCount ?? this.errorCount,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  ClipEntry copyWithCompanion(ClipEntriesCompanion data) {
    return ClipEntry(
      id: data.id.present ? data.id.value : this.id,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      key: data.key.present ? data.key.value : this.key,
      relPath: data.relPath.present ? data.relPath.value : this.relPath,
      parentPath: data.parentPath.present
          ? data.parentPath.value
          : this.parentPath,
      name: data.name.present ? data.name.value : this.name,
      locator: data.locator.present ? data.locator.value : this.locator,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      mtimeMs: data.mtimeMs.present ? data.mtimeMs.value : this.mtimeMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      videoCodec: data.videoCodec.present
          ? data.videoCodec.value
          : this.videoCodec,
      bitDepth: data.bitDepth.present ? data.bitDepth.value : this.bitDepth,
      transfer: data.transfer.present ? data.transfer.value : this.transfer,
      primaries: data.primaries.present ? data.primaries.value : this.primaries,
      frameRate: data.frameRate.present ? data.frameRate.value : this.frameRate,
      isHdr: data.isHdr.present ? data.isHdr.value : this.isHdr,
      lastSeenScan: data.lastSeenScan.present
          ? data.lastSeenScan.value
          : this.lastSeenScan,
      errorCount: data.errorCount.present
          ? data.errorCount.value
          : this.errorCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClipEntry(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('key: $key, ')
          ..write('relPath: $relPath, ')
          ..write('parentPath: $parentPath, ')
          ..write('name: $name, ')
          ..write('locator: $locator, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mtimeMs: $mtimeMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('videoCodec: $videoCodec, ')
          ..write('bitDepth: $bitDepth, ')
          ..write('transfer: $transfer, ')
          ..write('primaries: $primaries, ')
          ..write('frameRate: $frameRate, ')
          ..write('isHdr: $isHdr, ')
          ..write('lastSeenScan: $lastSeenScan, ')
          ..write('errorCount: $errorCount, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    sourceId,
    key,
    relPath,
    parentPath,
    name,
    locator,
    sizeBytes,
    mtimeMs,
    durationMs,
    width,
    height,
    videoCodec,
    bitDepth,
    transfer,
    primaries,
    frameRate,
    isHdr,
    lastSeenScan,
    errorCount,
    lastError,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClipEntry &&
          other.id == this.id &&
          other.sourceId == this.sourceId &&
          other.key == this.key &&
          other.relPath == this.relPath &&
          other.parentPath == this.parentPath &&
          other.name == this.name &&
          other.locator == this.locator &&
          other.sizeBytes == this.sizeBytes &&
          other.mtimeMs == this.mtimeMs &&
          other.durationMs == this.durationMs &&
          other.width == this.width &&
          other.height == this.height &&
          other.videoCodec == this.videoCodec &&
          other.bitDepth == this.bitDepth &&
          other.transfer == this.transfer &&
          other.primaries == this.primaries &&
          other.frameRate == this.frameRate &&
          other.isHdr == this.isHdr &&
          other.lastSeenScan == this.lastSeenScan &&
          other.errorCount == this.errorCount &&
          other.lastError == this.lastError);
}

class ClipEntriesCompanion extends UpdateCompanion<ClipEntry> {
  final Value<int> id;
  final Value<int> sourceId;
  final Value<String> key;
  final Value<String> relPath;
  final Value<String> parentPath;
  final Value<String> name;
  final Value<String> locator;
  final Value<int> sizeBytes;
  final Value<int> mtimeMs;
  final Value<int> durationMs;
  final Value<int> width;
  final Value<int> height;
  final Value<String?> videoCodec;
  final Value<int?> bitDepth;
  final Value<String?> transfer;
  final Value<String?> primaries;
  final Value<double?> frameRate;
  final Value<bool> isHdr;
  final Value<int> lastSeenScan;
  final Value<int> errorCount;
  final Value<String?> lastError;
  const ClipEntriesCompanion({
    this.id = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.key = const Value.absent(),
    this.relPath = const Value.absent(),
    this.parentPath = const Value.absent(),
    this.name = const Value.absent(),
    this.locator = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.mtimeMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.videoCodec = const Value.absent(),
    this.bitDepth = const Value.absent(),
    this.transfer = const Value.absent(),
    this.primaries = const Value.absent(),
    this.frameRate = const Value.absent(),
    this.isHdr = const Value.absent(),
    this.lastSeenScan = const Value.absent(),
    this.errorCount = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  ClipEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int sourceId,
    required String key,
    required String relPath,
    required String parentPath,
    required String name,
    required String locator,
    this.sizeBytes = const Value.absent(),
    this.mtimeMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.videoCodec = const Value.absent(),
    this.bitDepth = const Value.absent(),
    this.transfer = const Value.absent(),
    this.primaries = const Value.absent(),
    this.frameRate = const Value.absent(),
    this.isHdr = const Value.absent(),
    this.lastSeenScan = const Value.absent(),
    this.errorCount = const Value.absent(),
    this.lastError = const Value.absent(),
  }) : sourceId = Value(sourceId),
       key = Value(key),
       relPath = Value(relPath),
       parentPath = Value(parentPath),
       name = Value(name),
       locator = Value(locator);
  static Insertable<ClipEntry> custom({
    Expression<int>? id,
    Expression<int>? sourceId,
    Expression<String>? key,
    Expression<String>? relPath,
    Expression<String>? parentPath,
    Expression<String>? name,
    Expression<String>? locator,
    Expression<int>? sizeBytes,
    Expression<int>? mtimeMs,
    Expression<int>? durationMs,
    Expression<int>? width,
    Expression<int>? height,
    Expression<String>? videoCodec,
    Expression<int>? bitDepth,
    Expression<String>? transfer,
    Expression<String>? primaries,
    Expression<double>? frameRate,
    Expression<bool>? isHdr,
    Expression<int>? lastSeenScan,
    Expression<int>? errorCount,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceId != null) 'source_id': sourceId,
      if (key != null) 'key': key,
      if (relPath != null) 'rel_path': relPath,
      if (parentPath != null) 'parent_path': parentPath,
      if (name != null) 'name': name,
      if (locator != null) 'locator': locator,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (mtimeMs != null) 'mtime_ms': mtimeMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (videoCodec != null) 'video_codec': videoCodec,
      if (bitDepth != null) 'bit_depth': bitDepth,
      if (transfer != null) 'transfer': transfer,
      if (primaries != null) 'primaries': primaries,
      if (frameRate != null) 'frame_rate': frameRate,
      if (isHdr != null) 'is_hdr': isHdr,
      if (lastSeenScan != null) 'last_seen_scan': lastSeenScan,
      if (errorCount != null) 'error_count': errorCount,
      if (lastError != null) 'last_error': lastError,
    });
  }

  ClipEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? sourceId,
    Value<String>? key,
    Value<String>? relPath,
    Value<String>? parentPath,
    Value<String>? name,
    Value<String>? locator,
    Value<int>? sizeBytes,
    Value<int>? mtimeMs,
    Value<int>? durationMs,
    Value<int>? width,
    Value<int>? height,
    Value<String?>? videoCodec,
    Value<int?>? bitDepth,
    Value<String?>? transfer,
    Value<String?>? primaries,
    Value<double?>? frameRate,
    Value<bool>? isHdr,
    Value<int>? lastSeenScan,
    Value<int>? errorCount,
    Value<String?>? lastError,
  }) {
    return ClipEntriesCompanion(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      key: key ?? this.key,
      relPath: relPath ?? this.relPath,
      parentPath: parentPath ?? this.parentPath,
      name: name ?? this.name,
      locator: locator ?? this.locator,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      mtimeMs: mtimeMs ?? this.mtimeMs,
      durationMs: durationMs ?? this.durationMs,
      width: width ?? this.width,
      height: height ?? this.height,
      videoCodec: videoCodec ?? this.videoCodec,
      bitDepth: bitDepth ?? this.bitDepth,
      transfer: transfer ?? this.transfer,
      primaries: primaries ?? this.primaries,
      frameRate: frameRate ?? this.frameRate,
      isHdr: isHdr ?? this.isHdr,
      lastSeenScan: lastSeenScan ?? this.lastSeenScan,
      errorCount: errorCount ?? this.errorCount,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<int>(sourceId.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (relPath.present) {
      map['rel_path'] = Variable<String>(relPath.value);
    }
    if (parentPath.present) {
      map['parent_path'] = Variable<String>(parentPath.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (locator.present) {
      map['locator'] = Variable<String>(locator.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (mtimeMs.present) {
      map['mtime_ms'] = Variable<int>(mtimeMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (videoCodec.present) {
      map['video_codec'] = Variable<String>(videoCodec.value);
    }
    if (bitDepth.present) {
      map['bit_depth'] = Variable<int>(bitDepth.value);
    }
    if (transfer.present) {
      map['transfer'] = Variable<String>(transfer.value);
    }
    if (primaries.present) {
      map['primaries'] = Variable<String>(primaries.value);
    }
    if (frameRate.present) {
      map['frame_rate'] = Variable<double>(frameRate.value);
    }
    if (isHdr.present) {
      map['is_hdr'] = Variable<bool>(isHdr.value);
    }
    if (lastSeenScan.present) {
      map['last_seen_scan'] = Variable<int>(lastSeenScan.value);
    }
    if (errorCount.present) {
      map['error_count'] = Variable<int>(errorCount.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClipEntriesCompanion(')
          ..write('id: $id, ')
          ..write('sourceId: $sourceId, ')
          ..write('key: $key, ')
          ..write('relPath: $relPath, ')
          ..write('parentPath: $parentPath, ')
          ..write('name: $name, ')
          ..write('locator: $locator, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mtimeMs: $mtimeMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('videoCodec: $videoCodec, ')
          ..write('bitDepth: $bitDepth, ')
          ..write('transfer: $transfer, ')
          ..write('primaries: $primaries, ')
          ..write('frameRate: $frameRate, ')
          ..write('isHdr: $isHdr, ')
          ..write('lastSeenScan: $lastSeenScan, ')
          ..write('errorCount: $errorCount, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

class $PositionEntriesTable extends PositionEntries
    with TableInfo<$PositionEntriesTable, PositionEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PositionEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clipKeyMeta = const VerificationMeta(
    'clipKey',
  );
  @override
  late final GeneratedColumn<String> clipKey = GeneratedColumn<String>(
    'clip_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES clip_entries ("key") ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    clipKey,
    positionMs,
    durationMs,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'position_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<PositionEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('clip_key')) {
      context.handle(
        _clipKeyMeta,
        clipKey.isAcceptableOrUnknown(data['clip_key']!, _clipKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_clipKeyMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMsMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clipKey};
  @override
  PositionEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PositionEntry(
      clipKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clip_key'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PositionEntriesTable createAlias(String alias) {
    return $PositionEntriesTable(attachedDatabase, alias);
  }
}

class PositionEntry extends DataClass implements Insertable<PositionEntry> {
  final String clipKey;
  final int positionMs;
  final int durationMs;
  final DateTime updatedAt;
  const PositionEntry({
    required this.clipKey,
    required this.positionMs,
    required this.durationMs,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['clip_key'] = Variable<String>(clipKey);
    map['position_ms'] = Variable<int>(positionMs);
    map['duration_ms'] = Variable<int>(durationMs);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PositionEntriesCompanion toCompanion(bool nullToAbsent) {
    return PositionEntriesCompanion(
      clipKey: Value(clipKey),
      positionMs: Value(positionMs),
      durationMs: Value(durationMs),
      updatedAt: Value(updatedAt),
    );
  }

  factory PositionEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PositionEntry(
      clipKey: serializer.fromJson<String>(json['clipKey']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clipKey': serializer.toJson<String>(clipKey),
      'positionMs': serializer.toJson<int>(positionMs),
      'durationMs': serializer.toJson<int>(durationMs),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PositionEntry copyWith({
    String? clipKey,
    int? positionMs,
    int? durationMs,
    DateTime? updatedAt,
  }) => PositionEntry(
    clipKey: clipKey ?? this.clipKey,
    positionMs: positionMs ?? this.positionMs,
    durationMs: durationMs ?? this.durationMs,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PositionEntry copyWithCompanion(PositionEntriesCompanion data) {
    return PositionEntry(
      clipKey: data.clipKey.present ? data.clipKey.value : this.clipKey,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PositionEntry(')
          ..write('clipKey: $clipKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(clipKey, positionMs, durationMs, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PositionEntry &&
          other.clipKey == this.clipKey &&
          other.positionMs == this.positionMs &&
          other.durationMs == this.durationMs &&
          other.updatedAt == this.updatedAt);
}

class PositionEntriesCompanion extends UpdateCompanion<PositionEntry> {
  final Value<String> clipKey;
  final Value<int> positionMs;
  final Value<int> durationMs;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PositionEntriesCompanion({
    this.clipKey = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PositionEntriesCompanion.insert({
    required String clipKey,
    required int positionMs,
    required int durationMs,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clipKey = Value(clipKey),
       positionMs = Value(positionMs),
       durationMs = Value(durationMs);
  static Insertable<PositionEntry> custom({
    Expression<String>? clipKey,
    Expression<int>? positionMs,
    Expression<int>? durationMs,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clipKey != null) 'clip_key': clipKey,
      if (positionMs != null) 'position_ms': positionMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PositionEntriesCompanion copyWith({
    Value<String>? clipKey,
    Value<int>? positionMs,
    Value<int>? durationMs,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PositionEntriesCompanion(
      clipKey: clipKey ?? this.clipKey,
      positionMs: positionMs ?? this.positionMs,
      durationMs: durationMs ?? this.durationMs,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clipKey.present) {
      map['clip_key'] = Variable<String>(clipKey.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PositionEntriesCompanion(')
          ..write('clipKey: $clipKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HistoryEntriesTable extends HistoryEntries
    with TableInfo<$HistoryEntriesTable, HistoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HistoryEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _clipKeyMeta = const VerificationMeta(
    'clipKey',
  );
  @override
  late final GeneratedColumn<String> clipKey = GeneratedColumn<String>(
    'clip_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta(
    'playedAt',
  );
  @override
  late final GeneratedColumn<DateTime> playedAt = GeneratedColumn<DateTime>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, clipKey, playedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'history_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<HistoryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('clip_key')) {
      context.handle(
        _clipKeyMeta,
        clipKey.isAcceptableOrUnknown(data['clip_key']!, _clipKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_clipKeyMeta);
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HistoryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HistoryEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      clipKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clip_key'],
      )!,
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}played_at'],
      )!,
    );
  }

  @override
  $HistoryEntriesTable createAlias(String alias) {
    return $HistoryEntriesTable(attachedDatabase, alias);
  }
}

class HistoryEntry extends DataClass implements Insertable<HistoryEntry> {
  final int id;
  final String clipKey;
  final DateTime playedAt;
  const HistoryEntry({
    required this.id,
    required this.clipKey,
    required this.playedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['clip_key'] = Variable<String>(clipKey);
    map['played_at'] = Variable<DateTime>(playedAt);
    return map;
  }

  HistoryEntriesCompanion toCompanion(bool nullToAbsent) {
    return HistoryEntriesCompanion(
      id: Value(id),
      clipKey: Value(clipKey),
      playedAt: Value(playedAt),
    );
  }

  factory HistoryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HistoryEntry(
      id: serializer.fromJson<int>(json['id']),
      clipKey: serializer.fromJson<String>(json['clipKey']),
      playedAt: serializer.fromJson<DateTime>(json['playedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'clipKey': serializer.toJson<String>(clipKey),
      'playedAt': serializer.toJson<DateTime>(playedAt),
    };
  }

  HistoryEntry copyWith({int? id, String? clipKey, DateTime? playedAt}) =>
      HistoryEntry(
        id: id ?? this.id,
        clipKey: clipKey ?? this.clipKey,
        playedAt: playedAt ?? this.playedAt,
      );
  HistoryEntry copyWithCompanion(HistoryEntriesCompanion data) {
    return HistoryEntry(
      id: data.id.present ? data.id.value : this.id,
      clipKey: data.clipKey.present ? data.clipKey.value : this.clipKey,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HistoryEntry(')
          ..write('id: $id, ')
          ..write('clipKey: $clipKey, ')
          ..write('playedAt: $playedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, clipKey, playedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HistoryEntry &&
          other.id == this.id &&
          other.clipKey == this.clipKey &&
          other.playedAt == this.playedAt);
}

class HistoryEntriesCompanion extends UpdateCompanion<HistoryEntry> {
  final Value<int> id;
  final Value<String> clipKey;
  final Value<DateTime> playedAt;
  const HistoryEntriesCompanion({
    this.id = const Value.absent(),
    this.clipKey = const Value.absent(),
    this.playedAt = const Value.absent(),
  });
  HistoryEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String clipKey,
    this.playedAt = const Value.absent(),
  }) : clipKey = Value(clipKey);
  static Insertable<HistoryEntry> custom({
    Expression<int>? id,
    Expression<String>? clipKey,
    Expression<DateTime>? playedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clipKey != null) 'clip_key': clipKey,
      if (playedAt != null) 'played_at': playedAt,
    });
  }

  HistoryEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? clipKey,
    Value<DateTime>? playedAt,
  }) {
    return HistoryEntriesCompanion(
      id: id ?? this.id,
      clipKey: clipKey ?? this.clipKey,
      playedAt: playedAt ?? this.playedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (clipKey.present) {
      map['clip_key'] = Variable<String>(clipKey.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<DateTime>(playedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HistoryEntriesCompanion(')
          ..write('id: $id, ')
          ..write('clipKey: $clipKey, ')
          ..write('playedAt: $playedAt')
          ..write(')'))
        .toString();
  }
}

class $SettingEntriesTable extends SettingEntries
    with TableInfo<$SettingEntriesTable, SettingEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'setting_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingEntry> instance, {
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
  SettingEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingEntry(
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
  $SettingEntriesTable createAlias(String alias) {
    return $SettingEntriesTable(attachedDatabase, alias);
  }
}

class SettingEntry extends DataClass implements Insertable<SettingEntry> {
  final String key;
  final String value;
  const SettingEntry({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingEntriesCompanion toCompanion(bool nullToAbsent) {
    return SettingEntriesCompanion(key: Value(key), value: Value(value));
  }

  factory SettingEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingEntry(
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

  SettingEntry copyWith({String? key, String? value}) =>
      SettingEntry(key: key ?? this.key, value: value ?? this.value);
  SettingEntry copyWithCompanion(SettingEntriesCompanion data) {
    return SettingEntry(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingEntry(')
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
      (other is SettingEntry &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingEntriesCompanion extends UpdateCompanion<SettingEntry> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingEntriesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingEntry> custom({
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

  SettingEntriesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingEntriesCompanion(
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
    return (StringBuffer('SettingEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QueueSnapshotsTable extends QueueSnapshots
    with TableInfo<$QueueSnapshotsTable, QueueSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QueueSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _clipKeysJsonMeta = const VerificationMeta(
    'clipKeysJson',
  );
  @override
  late final GeneratedColumn<String> clipKeysJson = GeneratedColumn<String>(
    'clip_keys_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentIndexMeta = const VerificationMeta(
    'currentIndex',
  );
  @override
  late final GeneratedColumn<int> currentIndex = GeneratedColumn<int>(
    'current_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _shuffleModeMeta = const VerificationMeta(
    'shuffleMode',
  );
  @override
  late final GeneratedColumn<String> shuffleMode = GeneratedColumn<String>(
    'shuffle_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('shuffle'),
  );
  static const VerificationMeta _repeatCountMeta = const VerificationMeta(
    'repeatCount',
  );
  @override
  late final GeneratedColumn<int> repeatCount = GeneratedColumn<int>(
    'repeat_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clipKeysJson,
    currentIndex,
    shuffleMode,
    repeatCount,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'queue_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<QueueSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('clip_keys_json')) {
      context.handle(
        _clipKeysJsonMeta,
        clipKeysJson.isAcceptableOrUnknown(
          data['clip_keys_json']!,
          _clipKeysJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clipKeysJsonMeta);
    }
    if (data.containsKey('current_index')) {
      context.handle(
        _currentIndexMeta,
        currentIndex.isAcceptableOrUnknown(
          data['current_index']!,
          _currentIndexMeta,
        ),
      );
    }
    if (data.containsKey('shuffle_mode')) {
      context.handle(
        _shuffleModeMeta,
        shuffleMode.isAcceptableOrUnknown(
          data['shuffle_mode']!,
          _shuffleModeMeta,
        ),
      );
    }
    if (data.containsKey('repeat_count')) {
      context.handle(
        _repeatCountMeta,
        repeatCount.isAcceptableOrUnknown(
          data['repeat_count']!,
          _repeatCountMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QueueSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QueueSnapshot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      clipKeysJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clip_keys_json'],
      )!,
      currentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_index'],
      )!,
      shuffleMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shuffle_mode'],
      )!,
      repeatCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repeat_count'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $QueueSnapshotsTable createAlias(String alias) {
    return $QueueSnapshotsTable(attachedDatabase, alias);
  }
}

class QueueSnapshot extends DataClass implements Insertable<QueueSnapshot> {
  final int id;
  final String clipKeysJson;
  final int currentIndex;
  final String shuffleMode;
  final int repeatCount;
  final DateTime updatedAt;
  const QueueSnapshot({
    required this.id,
    required this.clipKeysJson,
    required this.currentIndex,
    required this.shuffleMode,
    required this.repeatCount,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['clip_keys_json'] = Variable<String>(clipKeysJson);
    map['current_index'] = Variable<int>(currentIndex);
    map['shuffle_mode'] = Variable<String>(shuffleMode);
    map['repeat_count'] = Variable<int>(repeatCount);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  QueueSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return QueueSnapshotsCompanion(
      id: Value(id),
      clipKeysJson: Value(clipKeysJson),
      currentIndex: Value(currentIndex),
      shuffleMode: Value(shuffleMode),
      repeatCount: Value(repeatCount),
      updatedAt: Value(updatedAt),
    );
  }

  factory QueueSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QueueSnapshot(
      id: serializer.fromJson<int>(json['id']),
      clipKeysJson: serializer.fromJson<String>(json['clipKeysJson']),
      currentIndex: serializer.fromJson<int>(json['currentIndex']),
      shuffleMode: serializer.fromJson<String>(json['shuffleMode']),
      repeatCount: serializer.fromJson<int>(json['repeatCount']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'clipKeysJson': serializer.toJson<String>(clipKeysJson),
      'currentIndex': serializer.toJson<int>(currentIndex),
      'shuffleMode': serializer.toJson<String>(shuffleMode),
      'repeatCount': serializer.toJson<int>(repeatCount),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  QueueSnapshot copyWith({
    int? id,
    String? clipKeysJson,
    int? currentIndex,
    String? shuffleMode,
    int? repeatCount,
    DateTime? updatedAt,
  }) => QueueSnapshot(
    id: id ?? this.id,
    clipKeysJson: clipKeysJson ?? this.clipKeysJson,
    currentIndex: currentIndex ?? this.currentIndex,
    shuffleMode: shuffleMode ?? this.shuffleMode,
    repeatCount: repeatCount ?? this.repeatCount,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  QueueSnapshot copyWithCompanion(QueueSnapshotsCompanion data) {
    return QueueSnapshot(
      id: data.id.present ? data.id.value : this.id,
      clipKeysJson: data.clipKeysJson.present
          ? data.clipKeysJson.value
          : this.clipKeysJson,
      currentIndex: data.currentIndex.present
          ? data.currentIndex.value
          : this.currentIndex,
      shuffleMode: data.shuffleMode.present
          ? data.shuffleMode.value
          : this.shuffleMode,
      repeatCount: data.repeatCount.present
          ? data.repeatCount.value
          : this.repeatCount,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QueueSnapshot(')
          ..write('id: $id, ')
          ..write('clipKeysJson: $clipKeysJson, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('shuffleMode: $shuffleMode, ')
          ..write('repeatCount: $repeatCount, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    clipKeysJson,
    currentIndex,
    shuffleMode,
    repeatCount,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QueueSnapshot &&
          other.id == this.id &&
          other.clipKeysJson == this.clipKeysJson &&
          other.currentIndex == this.currentIndex &&
          other.shuffleMode == this.shuffleMode &&
          other.repeatCount == this.repeatCount &&
          other.updatedAt == this.updatedAt);
}

class QueueSnapshotsCompanion extends UpdateCompanion<QueueSnapshot> {
  final Value<int> id;
  final Value<String> clipKeysJson;
  final Value<int> currentIndex;
  final Value<String> shuffleMode;
  final Value<int> repeatCount;
  final Value<DateTime> updatedAt;
  const QueueSnapshotsCompanion({
    this.id = const Value.absent(),
    this.clipKeysJson = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.shuffleMode = const Value.absent(),
    this.repeatCount = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  QueueSnapshotsCompanion.insert({
    this.id = const Value.absent(),
    required String clipKeysJson,
    this.currentIndex = const Value.absent(),
    this.shuffleMode = const Value.absent(),
    this.repeatCount = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : clipKeysJson = Value(clipKeysJson);
  static Insertable<QueueSnapshot> custom({
    Expression<int>? id,
    Expression<String>? clipKeysJson,
    Expression<int>? currentIndex,
    Expression<String>? shuffleMode,
    Expression<int>? repeatCount,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clipKeysJson != null) 'clip_keys_json': clipKeysJson,
      if (currentIndex != null) 'current_index': currentIndex,
      if (shuffleMode != null) 'shuffle_mode': shuffleMode,
      if (repeatCount != null) 'repeat_count': repeatCount,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  QueueSnapshotsCompanion copyWith({
    Value<int>? id,
    Value<String>? clipKeysJson,
    Value<int>? currentIndex,
    Value<String>? shuffleMode,
    Value<int>? repeatCount,
    Value<DateTime>? updatedAt,
  }) {
    return QueueSnapshotsCompanion(
      id: id ?? this.id,
      clipKeysJson: clipKeysJson ?? this.clipKeysJson,
      currentIndex: currentIndex ?? this.currentIndex,
      shuffleMode: shuffleMode ?? this.shuffleMode,
      repeatCount: repeatCount ?? this.repeatCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (clipKeysJson.present) {
      map['clip_keys_json'] = Variable<String>(clipKeysJson.value);
    }
    if (currentIndex.present) {
      map['current_index'] = Variable<int>(currentIndex.value);
    }
    if (shuffleMode.present) {
      map['shuffle_mode'] = Variable<String>(shuffleMode.value);
    }
    if (repeatCount.present) {
      map['repeat_count'] = Variable<int>(repeatCount.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QueueSnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('clipKeysJson: $clipKeysJson, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('shuffleMode: $shuffleMode, ')
          ..write('repeatCount: $repeatCount, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $LutEntriesTable extends LutEntries
    with TableInfo<$LutEntriesTable, LutEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LutEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hashMeta = const VerificationMeta('hash');
  @override
  late final GeneratedColumn<String> hash = GeneratedColumn<String>(
    'hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bundledMeta = const VerificationMeta(
    'bundled',
  );
  @override
  late final GeneratedColumn<bool> bundled = GeneratedColumn<bool>(
    'bundled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("bundled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    path,
    hash,
    bundled,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lut_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LutEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('hash')) {
      context.handle(
        _hashMeta,
        hash.isAcceptableOrUnknown(data['hash']!, _hashMeta),
      );
    } else if (isInserting) {
      context.missing(_hashMeta);
    }
    if (data.containsKey('bundled')) {
      context.handle(
        _bundledMeta,
        bundled.isAcceptableOrUnknown(data['bundled']!, _bundledMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {hash},
  ];
  @override
  LutEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LutEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      hash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash'],
      )!,
      bundled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}bundled'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LutEntriesTable createAlias(String alias) {
    return $LutEntriesTable(attachedDatabase, alias);
  }
}

class LutEntry extends DataClass implements Insertable<LutEntry> {
  final int id;
  final String name;
  final String path;
  final String hash;
  final bool bundled;
  final DateTime createdAt;
  const LutEntry({
    required this.id,
    required this.name,
    required this.path,
    required this.hash,
    required this.bundled,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['path'] = Variable<String>(path);
    map['hash'] = Variable<String>(hash);
    map['bundled'] = Variable<bool>(bundled);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LutEntriesCompanion toCompanion(bool nullToAbsent) {
    return LutEntriesCompanion(
      id: Value(id),
      name: Value(name),
      path: Value(path),
      hash: Value(hash),
      bundled: Value(bundled),
      createdAt: Value(createdAt),
    );
  }

  factory LutEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LutEntry(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      path: serializer.fromJson<String>(json['path']),
      hash: serializer.fromJson<String>(json['hash']),
      bundled: serializer.fromJson<bool>(json['bundled']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'path': serializer.toJson<String>(path),
      'hash': serializer.toJson<String>(hash),
      'bundled': serializer.toJson<bool>(bundled),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LutEntry copyWith({
    int? id,
    String? name,
    String? path,
    String? hash,
    bool? bundled,
    DateTime? createdAt,
  }) => LutEntry(
    id: id ?? this.id,
    name: name ?? this.name,
    path: path ?? this.path,
    hash: hash ?? this.hash,
    bundled: bundled ?? this.bundled,
    createdAt: createdAt ?? this.createdAt,
  );
  LutEntry copyWithCompanion(LutEntriesCompanion data) {
    return LutEntry(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      path: data.path.present ? data.path.value : this.path,
      hash: data.hash.present ? data.hash.value : this.hash,
      bundled: data.bundled.present ? data.bundled.value : this.bundled,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LutEntry(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('path: $path, ')
          ..write('hash: $hash, ')
          ..write('bundled: $bundled, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, path, hash, bundled, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LutEntry &&
          other.id == this.id &&
          other.name == this.name &&
          other.path == this.path &&
          other.hash == this.hash &&
          other.bundled == this.bundled &&
          other.createdAt == this.createdAt);
}

class LutEntriesCompanion extends UpdateCompanion<LutEntry> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> path;
  final Value<String> hash;
  final Value<bool> bundled;
  final Value<DateTime> createdAt;
  const LutEntriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.path = const Value.absent(),
    this.hash = const Value.absent(),
    this.bundled = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LutEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String path,
    required String hash,
    this.bundled = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name),
       path = Value(path),
       hash = Value(hash);
  static Insertable<LutEntry> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? path,
    Expression<String>? hash,
    Expression<bool>? bundled,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (path != null) 'path': path,
      if (hash != null) 'hash': hash,
      if (bundled != null) 'bundled': bundled,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LutEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? path,
    Value<String>? hash,
    Value<bool>? bundled,
    Value<DateTime>? createdAt,
  }) {
    return LutEntriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      hash: hash ?? this.hash,
      bundled: bundled ?? this.bundled,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (hash.present) {
      map['hash'] = Variable<String>(hash.value);
    }
    if (bundled.present) {
      map['bundled'] = Variable<bool>(bundled.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LutEntriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('path: $path, ')
          ..write('hash: $hash, ')
          ..write('bundled: $bundled, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BroadcastDestinationEntriesTable extends BroadcastDestinationEntries
    with
        TableInfo<
          $BroadcastDestinationEntriesTable,
          BroadcastDestinationEntry
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BroadcastDestinationEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyRefMeta = const VerificationMeta('keyRef');
  @override
  late final GeneratedColumn<String> keyRef = GeneratedColumn<String>(
    'key_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _presetJsonMeta = const VerificationMeta(
    'presetJson',
  );
  @override
  late final GeneratedColumn<String> presetJson = GeneratedColumn<String>(
    'preset_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    name,
    url,
    keyRef,
    presetJson,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'broadcast_destination_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<BroadcastDestinationEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('key_ref')) {
      context.handle(
        _keyRefMeta,
        keyRef.isAcceptableOrUnknown(data['key_ref']!, _keyRefMeta),
      );
    }
    if (data.containsKey('preset_json')) {
      context.handle(
        _presetJsonMeta,
        presetJson.isAcceptableOrUnknown(data['preset_json']!, _presetJsonMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BroadcastDestinationEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BroadcastDestinationEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      keyRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_ref'],
      ),
      presetJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preset_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BroadcastDestinationEntriesTable createAlias(String alias) {
    return $BroadcastDestinationEntriesTable(attachedDatabase, alias);
  }
}

class BroadcastDestinationEntry extends DataClass
    implements Insertable<BroadcastDestinationEntry> {
  final int id;
  final String kind;
  final String name;
  final String url;
  final String? keyRef;
  final String presetJson;
  final DateTime createdAt;
  const BroadcastDestinationEntry({
    required this.id,
    required this.kind,
    required this.name,
    required this.url,
    this.keyRef,
    required this.presetJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    map['url'] = Variable<String>(url);
    if (!nullToAbsent || keyRef != null) {
      map['key_ref'] = Variable<String>(keyRef);
    }
    map['preset_json'] = Variable<String>(presetJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BroadcastDestinationEntriesCompanion toCompanion(bool nullToAbsent) {
    return BroadcastDestinationEntriesCompanion(
      id: Value(id),
      kind: Value(kind),
      name: Value(name),
      url: Value(url),
      keyRef: keyRef == null && nullToAbsent
          ? const Value.absent()
          : Value(keyRef),
      presetJson: Value(presetJson),
      createdAt: Value(createdAt),
    );
  }

  factory BroadcastDestinationEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BroadcastDestinationEntry(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      url: serializer.fromJson<String>(json['url']),
      keyRef: serializer.fromJson<String?>(json['keyRef']),
      presetJson: serializer.fromJson<String>(json['presetJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'url': serializer.toJson<String>(url),
      'keyRef': serializer.toJson<String?>(keyRef),
      'presetJson': serializer.toJson<String>(presetJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BroadcastDestinationEntry copyWith({
    int? id,
    String? kind,
    String? name,
    String? url,
    Value<String?> keyRef = const Value.absent(),
    String? presetJson,
    DateTime? createdAt,
  }) => BroadcastDestinationEntry(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    url: url ?? this.url,
    keyRef: keyRef.present ? keyRef.value : this.keyRef,
    presetJson: presetJson ?? this.presetJson,
    createdAt: createdAt ?? this.createdAt,
  );
  BroadcastDestinationEntry copyWithCompanion(
    BroadcastDestinationEntriesCompanion data,
  ) {
    return BroadcastDestinationEntry(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      url: data.url.present ? data.url.value : this.url,
      keyRef: data.keyRef.present ? data.keyRef.value : this.keyRef,
      presetJson: data.presetJson.present
          ? data.presetJson.value
          : this.presetJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BroadcastDestinationEntry(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('keyRef: $keyRef, ')
          ..write('presetJson: $presetJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kind, name, url, keyRef, presetJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BroadcastDestinationEntry &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.url == this.url &&
          other.keyRef == this.keyRef &&
          other.presetJson == this.presetJson &&
          other.createdAt == this.createdAt);
}

class BroadcastDestinationEntriesCompanion
    extends UpdateCompanion<BroadcastDestinationEntry> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> name;
  final Value<String> url;
  final Value<String?> keyRef;
  final Value<String> presetJson;
  final Value<DateTime> createdAt;
  const BroadcastDestinationEntriesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.url = const Value.absent(),
    this.keyRef = const Value.absent(),
    this.presetJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BroadcastDestinationEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String name,
    required String url,
    this.keyRef = const Value.absent(),
    this.presetJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : kind = Value(kind),
       name = Value(name),
       url = Value(url);
  static Insertable<BroadcastDestinationEntry> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? url,
    Expression<String>? keyRef,
    Expression<String>? presetJson,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (url != null) 'url': url,
      if (keyRef != null) 'key_ref': keyRef,
      if (presetJson != null) 'preset_json': presetJson,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BroadcastDestinationEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? name,
    Value<String>? url,
    Value<String?>? keyRef,
    Value<String>? presetJson,
    Value<DateTime>? createdAt,
  }) {
    return BroadcastDestinationEntriesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      url: url ?? this.url,
      keyRef: keyRef ?? this.keyRef,
      presetJson: presetJson ?? this.presetJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (keyRef.present) {
      map['key_ref'] = Variable<String>(keyRef.value);
    }
    if (presetJson.present) {
      map['preset_json'] = Variable<String>(presetJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BroadcastDestinationEntriesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('keyRef: $keyRef, ')
          ..write('presetJson: $presetJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$LoopdriftDatabase extends GeneratedDatabase {
  _$LoopdriftDatabase(QueryExecutor e) : super(e);
  $LoopdriftDatabaseManager get managers => $LoopdriftDatabaseManager(this);
  late final $SourceEntriesTable sourceEntries = $SourceEntriesTable(this);
  late final $ClipEntriesTable clipEntries = $ClipEntriesTable(this);
  late final $PositionEntriesTable positionEntries = $PositionEntriesTable(
    this,
  );
  late final $HistoryEntriesTable historyEntries = $HistoryEntriesTable(this);
  late final $SettingEntriesTable settingEntries = $SettingEntriesTable(this);
  late final $QueueSnapshotsTable queueSnapshots = $QueueSnapshotsTable(this);
  late final $LutEntriesTable lutEntries = $LutEntriesTable(this);
  late final $BroadcastDestinationEntriesTable broadcastDestinationEntries =
      $BroadcastDestinationEntriesTable(this);
  late final Index clipEntriesSourceRelPathIdx = Index(
    'clip_entries_source_rel_path_idx',
    'CREATE INDEX clip_entries_source_rel_path_idx ON clip_entries (source_id, rel_path)',
  );
  late final Index clipEntriesSourceLastSeenIdx = Index(
    'clip_entries_source_last_seen_idx',
    'CREATE INDEX clip_entries_source_last_seen_idx ON clip_entries (source_id, last_seen_scan)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sourceEntries,
    clipEntries,
    positionEntries,
    historyEntries,
    settingEntries,
    queueSnapshots,
    lutEntries,
    broadcastDestinationEntries,
    clipEntriesSourceRelPathIdx,
    clipEntriesSourceLastSeenIdx,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'source_entries',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('clip_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'clip_entries',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('position_entries', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SourceEntriesTableCreateCompanionBuilder =
    SourceEntriesCompanion Function({
      Value<int> id,
      required String kind,
      required String name,
      Value<String> configJson,
      Value<String> status,
      Value<DateTime> createdAt,
      Value<DateTime?> lastScanAt,
      Value<int> clipCount,
    });
typedef $$SourceEntriesTableUpdateCompanionBuilder =
    SourceEntriesCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> name,
      Value<String> configJson,
      Value<String> status,
      Value<DateTime> createdAt,
      Value<DateTime?> lastScanAt,
      Value<int> clipCount,
    });

final class $$SourceEntriesTableReferences
    extends
        BaseReferences<_$LoopdriftDatabase, $SourceEntriesTable, SourceEntry> {
  $$SourceEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ClipEntriesTable, List<ClipEntry>>
  _clipEntriesRefsTable(_$LoopdriftDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.clipEntries,
        aliasName: $_aliasNameGenerator(
          db.sourceEntries.id,
          db.clipEntries.sourceId,
        ),
      );

  $$ClipEntriesTableProcessedTableManager get clipEntriesRefs {
    final manager = $$ClipEntriesTableTableManager(
      $_db,
      $_db.clipEntries,
    ).filter((f) => f.sourceId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_clipEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SourceEntriesTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $SourceEntriesTable> {
  $$SourceEntriesTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get configJson => $composableBuilder(
    column: $table.configJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastScanAt => $composableBuilder(
    column: $table.lastScanAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get clipCount => $composableBuilder(
    column: $table.clipCount,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> clipEntriesRefs(
    Expression<bool> Function($$ClipEntriesTableFilterComposer f) f,
  ) {
    final $$ClipEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.clipEntries,
      getReferencedColumn: (t) => t.sourceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipEntriesTableFilterComposer(
            $db: $db,
            $table: $db.clipEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SourceEntriesTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $SourceEntriesTable> {
  $$SourceEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get configJson => $composableBuilder(
    column: $table.configJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastScanAt => $composableBuilder(
    column: $table.lastScanAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get clipCount => $composableBuilder(
    column: $table.clipCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SourceEntriesTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $SourceEntriesTable> {
  $$SourceEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get configJson => $composableBuilder(
    column: $table.configJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastScanAt => $composableBuilder(
    column: $table.lastScanAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get clipCount =>
      $composableBuilder(column: $table.clipCount, builder: (column) => column);

  Expression<T> clipEntriesRefs<T extends Object>(
    Expression<T> Function($$ClipEntriesTableAnnotationComposer a) f,
  ) {
    final $$ClipEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.clipEntries,
      getReferencedColumn: (t) => t.sourceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.clipEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SourceEntriesTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $SourceEntriesTable,
          SourceEntry,
          $$SourceEntriesTableFilterComposer,
          $$SourceEntriesTableOrderingComposer,
          $$SourceEntriesTableAnnotationComposer,
          $$SourceEntriesTableCreateCompanionBuilder,
          $$SourceEntriesTableUpdateCompanionBuilder,
          (SourceEntry, $$SourceEntriesTableReferences),
          SourceEntry,
          PrefetchHooks Function({bool clipEntriesRefs})
        > {
  $$SourceEntriesTableTableManager(
    _$LoopdriftDatabase db,
    $SourceEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SourceEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SourceEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SourceEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> configJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> lastScanAt = const Value.absent(),
                Value<int> clipCount = const Value.absent(),
              }) => SourceEntriesCompanion(
                id: id,
                kind: kind,
                name: name,
                configJson: configJson,
                status: status,
                createdAt: createdAt,
                lastScanAt: lastScanAt,
                clipCount: clipCount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String name,
                Value<String> configJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> lastScanAt = const Value.absent(),
                Value<int> clipCount = const Value.absent(),
              }) => SourceEntriesCompanion.insert(
                id: id,
                kind: kind,
                name: name,
                configJson: configJson,
                status: status,
                createdAt: createdAt,
                lastScanAt: lastScanAt,
                clipCount: clipCount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SourceEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({clipEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (clipEntriesRefs) db.clipEntries],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (clipEntriesRefs)
                    await $_getPrefetchedData<
                      SourceEntry,
                      $SourceEntriesTable,
                      ClipEntry
                    >(
                      currentTable: table,
                      referencedTable: $$SourceEntriesTableReferences
                          ._clipEntriesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SourceEntriesTableReferences(
                            db,
                            table,
                            p0,
                          ).clipEntriesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.sourceId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SourceEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $SourceEntriesTable,
      SourceEntry,
      $$SourceEntriesTableFilterComposer,
      $$SourceEntriesTableOrderingComposer,
      $$SourceEntriesTableAnnotationComposer,
      $$SourceEntriesTableCreateCompanionBuilder,
      $$SourceEntriesTableUpdateCompanionBuilder,
      (SourceEntry, $$SourceEntriesTableReferences),
      SourceEntry,
      PrefetchHooks Function({bool clipEntriesRefs})
    >;
typedef $$ClipEntriesTableCreateCompanionBuilder =
    ClipEntriesCompanion Function({
      Value<int> id,
      required int sourceId,
      required String key,
      required String relPath,
      required String parentPath,
      required String name,
      required String locator,
      Value<int> sizeBytes,
      Value<int> mtimeMs,
      Value<int> durationMs,
      Value<int> width,
      Value<int> height,
      Value<String?> videoCodec,
      Value<int?> bitDepth,
      Value<String?> transfer,
      Value<String?> primaries,
      Value<double?> frameRate,
      Value<bool> isHdr,
      Value<int> lastSeenScan,
      Value<int> errorCount,
      Value<String?> lastError,
    });
typedef $$ClipEntriesTableUpdateCompanionBuilder =
    ClipEntriesCompanion Function({
      Value<int> id,
      Value<int> sourceId,
      Value<String> key,
      Value<String> relPath,
      Value<String> parentPath,
      Value<String> name,
      Value<String> locator,
      Value<int> sizeBytes,
      Value<int> mtimeMs,
      Value<int> durationMs,
      Value<int> width,
      Value<int> height,
      Value<String?> videoCodec,
      Value<int?> bitDepth,
      Value<String?> transfer,
      Value<String?> primaries,
      Value<double?> frameRate,
      Value<bool> isHdr,
      Value<int> lastSeenScan,
      Value<int> errorCount,
      Value<String?> lastError,
    });

final class $$ClipEntriesTableReferences
    extends BaseReferences<_$LoopdriftDatabase, $ClipEntriesTable, ClipEntry> {
  $$ClipEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SourceEntriesTable _sourceIdTable(_$LoopdriftDatabase db) =>
      db.sourceEntries.createAlias(
        $_aliasNameGenerator(db.clipEntries.sourceId, db.sourceEntries.id),
      );

  $$SourceEntriesTableProcessedTableManager get sourceId {
    final $_column = $_itemColumn<int>('source_id')!;

    final manager = $$SourceEntriesTableTableManager(
      $_db,
      $_db.sourceEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$PositionEntriesTable, List<PositionEntry>>
  _positionEntriesRefsTable(_$LoopdriftDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.positionEntries,
        aliasName: $_aliasNameGenerator(
          db.clipEntries.key,
          db.positionEntries.clipKey,
        ),
      );

  $$PositionEntriesTableProcessedTableManager get positionEntriesRefs {
    final manager = $$PositionEntriesTableTableManager(
      $_db,
      $_db.positionEntries,
    ).filter((f) => f.clipKey.key.sqlEquals($_itemColumn<String>('key')!));

    final cache = $_typedResult.readTableOrNull(
      _positionEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ClipEntriesTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $ClipEntriesTable> {
  $$ClipEntriesTableFilterComposer({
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

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentPath => $composableBuilder(
    column: $table.parentPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locator => $composableBuilder(
    column: $table.locator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mtimeMs => $composableBuilder(
    column: $table.mtimeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get videoCodec => $composableBuilder(
    column: $table.videoCodec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bitDepth => $composableBuilder(
    column: $table.bitDepth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transfer => $composableBuilder(
    column: $table.transfer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaries => $composableBuilder(
    column: $table.primaries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get frameRate => $composableBuilder(
    column: $table.frameRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHdr => $composableBuilder(
    column: $table.isHdr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeenScan => $composableBuilder(
    column: $table.lastSeenScan,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get errorCount => $composableBuilder(
    column: $table.errorCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  $$SourceEntriesTableFilterComposer get sourceId {
    final $$SourceEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sourceEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SourceEntriesTableFilterComposer(
            $db: $db,
            $table: $db.sourceEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> positionEntriesRefs(
    Expression<bool> Function($$PositionEntriesTableFilterComposer f) f,
  ) {
    final $$PositionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.key,
      referencedTable: $db.positionEntries,
      getReferencedColumn: (t) => t.clipKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PositionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.positionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClipEntriesTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $ClipEntriesTable> {
  $$ClipEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentPath => $composableBuilder(
    column: $table.parentPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locator => $composableBuilder(
    column: $table.locator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mtimeMs => $composableBuilder(
    column: $table.mtimeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get videoCodec => $composableBuilder(
    column: $table.videoCodec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bitDepth => $composableBuilder(
    column: $table.bitDepth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transfer => $composableBuilder(
    column: $table.transfer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaries => $composableBuilder(
    column: $table.primaries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get frameRate => $composableBuilder(
    column: $table.frameRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHdr => $composableBuilder(
    column: $table.isHdr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeenScan => $composableBuilder(
    column: $table.lastSeenScan,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get errorCount => $composableBuilder(
    column: $table.errorCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  $$SourceEntriesTableOrderingComposer get sourceId {
    final $$SourceEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sourceEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SourceEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.sourceEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClipEntriesTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $ClipEntriesTable> {
  $$ClipEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get relPath =>
      $composableBuilder(column: $table.relPath, builder: (column) => column);

  GeneratedColumn<String> get parentPath => $composableBuilder(
    column: $table.parentPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get locator =>
      $composableBuilder(column: $table.locator, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get mtimeMs =>
      $composableBuilder(column: $table.mtimeMs, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<String> get videoCodec => $composableBuilder(
    column: $table.videoCodec,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bitDepth =>
      $composableBuilder(column: $table.bitDepth, builder: (column) => column);

  GeneratedColumn<String> get transfer =>
      $composableBuilder(column: $table.transfer, builder: (column) => column);

  GeneratedColumn<String> get primaries =>
      $composableBuilder(column: $table.primaries, builder: (column) => column);

  GeneratedColumn<double> get frameRate =>
      $composableBuilder(column: $table.frameRate, builder: (column) => column);

  GeneratedColumn<bool> get isHdr =>
      $composableBuilder(column: $table.isHdr, builder: (column) => column);

  GeneratedColumn<int> get lastSeenScan => $composableBuilder(
    column: $table.lastSeenScan,
    builder: (column) => column,
  );

  GeneratedColumn<int> get errorCount => $composableBuilder(
    column: $table.errorCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  $$SourceEntriesTableAnnotationComposer get sourceId {
    final $$SourceEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceId,
      referencedTable: $db.sourceEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SourceEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.sourceEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> positionEntriesRefs<T extends Object>(
    Expression<T> Function($$PositionEntriesTableAnnotationComposer a) f,
  ) {
    final $$PositionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.key,
      referencedTable: $db.positionEntries,
      getReferencedColumn: (t) => t.clipKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PositionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.positionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClipEntriesTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $ClipEntriesTable,
          ClipEntry,
          $$ClipEntriesTableFilterComposer,
          $$ClipEntriesTableOrderingComposer,
          $$ClipEntriesTableAnnotationComposer,
          $$ClipEntriesTableCreateCompanionBuilder,
          $$ClipEntriesTableUpdateCompanionBuilder,
          (ClipEntry, $$ClipEntriesTableReferences),
          ClipEntry,
          PrefetchHooks Function({bool sourceId, bool positionEntriesRefs})
        > {
  $$ClipEntriesTableTableManager(
    _$LoopdriftDatabase db,
    $ClipEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClipEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClipEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClipEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> sourceId = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> relPath = const Value.absent(),
                Value<String> parentPath = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> locator = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> mtimeMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<String?> videoCodec = const Value.absent(),
                Value<int?> bitDepth = const Value.absent(),
                Value<String?> transfer = const Value.absent(),
                Value<String?> primaries = const Value.absent(),
                Value<double?> frameRate = const Value.absent(),
                Value<bool> isHdr = const Value.absent(),
                Value<int> lastSeenScan = const Value.absent(),
                Value<int> errorCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => ClipEntriesCompanion(
                id: id,
                sourceId: sourceId,
                key: key,
                relPath: relPath,
                parentPath: parentPath,
                name: name,
                locator: locator,
                sizeBytes: sizeBytes,
                mtimeMs: mtimeMs,
                durationMs: durationMs,
                width: width,
                height: height,
                videoCodec: videoCodec,
                bitDepth: bitDepth,
                transfer: transfer,
                primaries: primaries,
                frameRate: frameRate,
                isHdr: isHdr,
                lastSeenScan: lastSeenScan,
                errorCount: errorCount,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int sourceId,
                required String key,
                required String relPath,
                required String parentPath,
                required String name,
                required String locator,
                Value<int> sizeBytes = const Value.absent(),
                Value<int> mtimeMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<String?> videoCodec = const Value.absent(),
                Value<int?> bitDepth = const Value.absent(),
                Value<String?> transfer = const Value.absent(),
                Value<String?> primaries = const Value.absent(),
                Value<double?> frameRate = const Value.absent(),
                Value<bool> isHdr = const Value.absent(),
                Value<int> lastSeenScan = const Value.absent(),
                Value<int> errorCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => ClipEntriesCompanion.insert(
                id: id,
                sourceId: sourceId,
                key: key,
                relPath: relPath,
                parentPath: parentPath,
                name: name,
                locator: locator,
                sizeBytes: sizeBytes,
                mtimeMs: mtimeMs,
                durationMs: durationMs,
                width: width,
                height: height,
                videoCodec: videoCodec,
                bitDepth: bitDepth,
                transfer: transfer,
                primaries: primaries,
                frameRate: frameRate,
                isHdr: isHdr,
                lastSeenScan: lastSeenScan,
                errorCount: errorCount,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ClipEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({sourceId = false, positionEntriesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (positionEntriesRefs) db.positionEntries,
                  ],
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
                        if (sourceId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.sourceId,
                                    referencedTable:
                                        $$ClipEntriesTableReferences
                                            ._sourceIdTable(db),
                                    referencedColumn:
                                        $$ClipEntriesTableReferences
                                            ._sourceIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (positionEntriesRefs)
                        await $_getPrefetchedData<
                          ClipEntry,
                          $ClipEntriesTable,
                          PositionEntry
                        >(
                          currentTable: table,
                          referencedTable: $$ClipEntriesTableReferences
                              ._positionEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ClipEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).positionEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.clipKey == item.key,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ClipEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $ClipEntriesTable,
      ClipEntry,
      $$ClipEntriesTableFilterComposer,
      $$ClipEntriesTableOrderingComposer,
      $$ClipEntriesTableAnnotationComposer,
      $$ClipEntriesTableCreateCompanionBuilder,
      $$ClipEntriesTableUpdateCompanionBuilder,
      (ClipEntry, $$ClipEntriesTableReferences),
      ClipEntry,
      PrefetchHooks Function({bool sourceId, bool positionEntriesRefs})
    >;
typedef $$PositionEntriesTableCreateCompanionBuilder =
    PositionEntriesCompanion Function({
      required String clipKey,
      required int positionMs,
      required int durationMs,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$PositionEntriesTableUpdateCompanionBuilder =
    PositionEntriesCompanion Function({
      Value<String> clipKey,
      Value<int> positionMs,
      Value<int> durationMs,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$PositionEntriesTableReferences
    extends
        BaseReferences<
          _$LoopdriftDatabase,
          $PositionEntriesTable,
          PositionEntry
        > {
  $$PositionEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ClipEntriesTable _clipKeyTable(_$LoopdriftDatabase db) =>
      db.clipEntries.createAlias(
        $_aliasNameGenerator(db.positionEntries.clipKey, db.clipEntries.key),
      );

  $$ClipEntriesTableProcessedTableManager get clipKey {
    final $_column = $_itemColumn<String>('clip_key')!;

    final manager = $$ClipEntriesTableTableManager(
      $_db,
      $_db.clipEntries,
    ).filter((f) => f.key.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_clipKeyTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PositionEntriesTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $PositionEntriesTable> {
  $$PositionEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ClipEntriesTableFilterComposer get clipKey {
    final $$ClipEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clipKey,
      referencedTable: $db.clipEntries,
      getReferencedColumn: (t) => t.key,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipEntriesTableFilterComposer(
            $db: $db,
            $table: $db.clipEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PositionEntriesTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $PositionEntriesTable> {
  $$PositionEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ClipEntriesTableOrderingComposer get clipKey {
    final $$ClipEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clipKey,
      referencedTable: $db.clipEntries,
      getReferencedColumn: (t) => t.key,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.clipEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PositionEntriesTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $PositionEntriesTable> {
  $$PositionEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ClipEntriesTableAnnotationComposer get clipKey {
    final $$ClipEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clipKey,
      referencedTable: $db.clipEntries,
      getReferencedColumn: (t) => t.key,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.clipEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PositionEntriesTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $PositionEntriesTable,
          PositionEntry,
          $$PositionEntriesTableFilterComposer,
          $$PositionEntriesTableOrderingComposer,
          $$PositionEntriesTableAnnotationComposer,
          $$PositionEntriesTableCreateCompanionBuilder,
          $$PositionEntriesTableUpdateCompanionBuilder,
          (PositionEntry, $$PositionEntriesTableReferences),
          PositionEntry,
          PrefetchHooks Function({bool clipKey})
        > {
  $$PositionEntriesTableTableManager(
    _$LoopdriftDatabase db,
    $PositionEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PositionEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PositionEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PositionEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clipKey = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PositionEntriesCompanion(
                clipKey: clipKey,
                positionMs: positionMs,
                durationMs: durationMs,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clipKey,
                required int positionMs,
                required int durationMs,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PositionEntriesCompanion.insert(
                clipKey: clipKey,
                positionMs: positionMs,
                durationMs: durationMs,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PositionEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({clipKey = false}) {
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
                    if (clipKey) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.clipKey,
                                referencedTable:
                                    $$PositionEntriesTableReferences
                                        ._clipKeyTable(db),
                                referencedColumn:
                                    $$PositionEntriesTableReferences
                                        ._clipKeyTable(db)
                                        .key,
                              )
                              as T;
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

typedef $$PositionEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $PositionEntriesTable,
      PositionEntry,
      $$PositionEntriesTableFilterComposer,
      $$PositionEntriesTableOrderingComposer,
      $$PositionEntriesTableAnnotationComposer,
      $$PositionEntriesTableCreateCompanionBuilder,
      $$PositionEntriesTableUpdateCompanionBuilder,
      (PositionEntry, $$PositionEntriesTableReferences),
      PositionEntry,
      PrefetchHooks Function({bool clipKey})
    >;
typedef $$HistoryEntriesTableCreateCompanionBuilder =
    HistoryEntriesCompanion Function({
      Value<int> id,
      required String clipKey,
      Value<DateTime> playedAt,
    });
typedef $$HistoryEntriesTableUpdateCompanionBuilder =
    HistoryEntriesCompanion Function({
      Value<int> id,
      Value<String> clipKey,
      Value<DateTime> playedAt,
    });

class $$HistoryEntriesTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $HistoryEntriesTable> {
  $$HistoryEntriesTableFilterComposer({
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

  ColumnFilters<String> get clipKey => $composableBuilder(
    column: $table.clipKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HistoryEntriesTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $HistoryEntriesTable> {
  $$HistoryEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get clipKey => $composableBuilder(
    column: $table.clipKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HistoryEntriesTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $HistoryEntriesTable> {
  $$HistoryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clipKey =>
      $composableBuilder(column: $table.clipKey, builder: (column) => column);

  GeneratedColumn<DateTime> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);
}

class $$HistoryEntriesTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $HistoryEntriesTable,
          HistoryEntry,
          $$HistoryEntriesTableFilterComposer,
          $$HistoryEntriesTableOrderingComposer,
          $$HistoryEntriesTableAnnotationComposer,
          $$HistoryEntriesTableCreateCompanionBuilder,
          $$HistoryEntriesTableUpdateCompanionBuilder,
          (
            HistoryEntry,
            BaseReferences<
              _$LoopdriftDatabase,
              $HistoryEntriesTable,
              HistoryEntry
            >,
          ),
          HistoryEntry,
          PrefetchHooks Function()
        > {
  $$HistoryEntriesTableTableManager(
    _$LoopdriftDatabase db,
    $HistoryEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HistoryEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HistoryEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HistoryEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> clipKey = const Value.absent(),
                Value<DateTime> playedAt = const Value.absent(),
              }) => HistoryEntriesCompanion(
                id: id,
                clipKey: clipKey,
                playedAt: playedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String clipKey,
                Value<DateTime> playedAt = const Value.absent(),
              }) => HistoryEntriesCompanion.insert(
                id: id,
                clipKey: clipKey,
                playedAt: playedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HistoryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $HistoryEntriesTable,
      HistoryEntry,
      $$HistoryEntriesTableFilterComposer,
      $$HistoryEntriesTableOrderingComposer,
      $$HistoryEntriesTableAnnotationComposer,
      $$HistoryEntriesTableCreateCompanionBuilder,
      $$HistoryEntriesTableUpdateCompanionBuilder,
      (
        HistoryEntry,
        BaseReferences<_$LoopdriftDatabase, $HistoryEntriesTable, HistoryEntry>,
      ),
      HistoryEntry,
      PrefetchHooks Function()
    >;
typedef $$SettingEntriesTableCreateCompanionBuilder =
    SettingEntriesCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingEntriesTableUpdateCompanionBuilder =
    SettingEntriesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingEntriesTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $SettingEntriesTable> {
  $$SettingEntriesTableFilterComposer({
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

class $$SettingEntriesTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $SettingEntriesTable> {
  $$SettingEntriesTableOrderingComposer({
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

class $$SettingEntriesTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $SettingEntriesTable> {
  $$SettingEntriesTableAnnotationComposer({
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

class $$SettingEntriesTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $SettingEntriesTable,
          SettingEntry,
          $$SettingEntriesTableFilterComposer,
          $$SettingEntriesTableOrderingComposer,
          $$SettingEntriesTableAnnotationComposer,
          $$SettingEntriesTableCreateCompanionBuilder,
          $$SettingEntriesTableUpdateCompanionBuilder,
          (
            SettingEntry,
            BaseReferences<
              _$LoopdriftDatabase,
              $SettingEntriesTable,
              SettingEntry
            >,
          ),
          SettingEntry,
          PrefetchHooks Function()
        > {
  $$SettingEntriesTableTableManager(
    _$LoopdriftDatabase db,
    $SettingEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) =>
                  SettingEntriesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingEntriesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $SettingEntriesTable,
      SettingEntry,
      $$SettingEntriesTableFilterComposer,
      $$SettingEntriesTableOrderingComposer,
      $$SettingEntriesTableAnnotationComposer,
      $$SettingEntriesTableCreateCompanionBuilder,
      $$SettingEntriesTableUpdateCompanionBuilder,
      (
        SettingEntry,
        BaseReferences<_$LoopdriftDatabase, $SettingEntriesTable, SettingEntry>,
      ),
      SettingEntry,
      PrefetchHooks Function()
    >;
typedef $$QueueSnapshotsTableCreateCompanionBuilder =
    QueueSnapshotsCompanion Function({
      Value<int> id,
      required String clipKeysJson,
      Value<int> currentIndex,
      Value<String> shuffleMode,
      Value<int> repeatCount,
      Value<DateTime> updatedAt,
    });
typedef $$QueueSnapshotsTableUpdateCompanionBuilder =
    QueueSnapshotsCompanion Function({
      Value<int> id,
      Value<String> clipKeysJson,
      Value<int> currentIndex,
      Value<String> shuffleMode,
      Value<int> repeatCount,
      Value<DateTime> updatedAt,
    });

class $$QueueSnapshotsTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $QueueSnapshotsTable> {
  $$QueueSnapshotsTableFilterComposer({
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

  ColumnFilters<String> get clipKeysJson => $composableBuilder(
    column: $table.clipKeysJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shuffleMode => $composableBuilder(
    column: $table.shuffleMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get repeatCount => $composableBuilder(
    column: $table.repeatCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QueueSnapshotsTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $QueueSnapshotsTable> {
  $$QueueSnapshotsTableOrderingComposer({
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

  ColumnOrderings<String> get clipKeysJson => $composableBuilder(
    column: $table.clipKeysJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shuffleMode => $composableBuilder(
    column: $table.shuffleMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get repeatCount => $composableBuilder(
    column: $table.repeatCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QueueSnapshotsTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $QueueSnapshotsTable> {
  $$QueueSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clipKeysJson => $composableBuilder(
    column: $table.clipKeysJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get shuffleMode => $composableBuilder(
    column: $table.shuffleMode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get repeatCount => $composableBuilder(
    column: $table.repeatCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$QueueSnapshotsTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $QueueSnapshotsTable,
          QueueSnapshot,
          $$QueueSnapshotsTableFilterComposer,
          $$QueueSnapshotsTableOrderingComposer,
          $$QueueSnapshotsTableAnnotationComposer,
          $$QueueSnapshotsTableCreateCompanionBuilder,
          $$QueueSnapshotsTableUpdateCompanionBuilder,
          (
            QueueSnapshot,
            BaseReferences<
              _$LoopdriftDatabase,
              $QueueSnapshotsTable,
              QueueSnapshot
            >,
          ),
          QueueSnapshot,
          PrefetchHooks Function()
        > {
  $$QueueSnapshotsTableTableManager(
    _$LoopdriftDatabase db,
    $QueueSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QueueSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QueueSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QueueSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> clipKeysJson = const Value.absent(),
                Value<int> currentIndex = const Value.absent(),
                Value<String> shuffleMode = const Value.absent(),
                Value<int> repeatCount = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => QueueSnapshotsCompanion(
                id: id,
                clipKeysJson: clipKeysJson,
                currentIndex: currentIndex,
                shuffleMode: shuffleMode,
                repeatCount: repeatCount,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String clipKeysJson,
                Value<int> currentIndex = const Value.absent(),
                Value<String> shuffleMode = const Value.absent(),
                Value<int> repeatCount = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => QueueSnapshotsCompanion.insert(
                id: id,
                clipKeysJson: clipKeysJson,
                currentIndex: currentIndex,
                shuffleMode: shuffleMode,
                repeatCount: repeatCount,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QueueSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $QueueSnapshotsTable,
      QueueSnapshot,
      $$QueueSnapshotsTableFilterComposer,
      $$QueueSnapshotsTableOrderingComposer,
      $$QueueSnapshotsTableAnnotationComposer,
      $$QueueSnapshotsTableCreateCompanionBuilder,
      $$QueueSnapshotsTableUpdateCompanionBuilder,
      (
        QueueSnapshot,
        BaseReferences<
          _$LoopdriftDatabase,
          $QueueSnapshotsTable,
          QueueSnapshot
        >,
      ),
      QueueSnapshot,
      PrefetchHooks Function()
    >;
typedef $$LutEntriesTableCreateCompanionBuilder =
    LutEntriesCompanion Function({
      Value<int> id,
      required String name,
      required String path,
      required String hash,
      Value<bool> bundled,
      Value<DateTime> createdAt,
    });
typedef $$LutEntriesTableUpdateCompanionBuilder =
    LutEntriesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> path,
      Value<String> hash,
      Value<bool> bundled,
      Value<DateTime> createdAt,
    });

class $$LutEntriesTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $LutEntriesTable> {
  $$LutEntriesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get bundled => $composableBuilder(
    column: $table.bundled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LutEntriesTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $LutEntriesTable> {
  $$LutEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get bundled => $composableBuilder(
    column: $table.bundled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LutEntriesTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $LutEntriesTable> {
  $$LutEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get hash =>
      $composableBuilder(column: $table.hash, builder: (column) => column);

  GeneratedColumn<bool> get bundled =>
      $composableBuilder(column: $table.bundled, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LutEntriesTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $LutEntriesTable,
          LutEntry,
          $$LutEntriesTableFilterComposer,
          $$LutEntriesTableOrderingComposer,
          $$LutEntriesTableAnnotationComposer,
          $$LutEntriesTableCreateCompanionBuilder,
          $$LutEntriesTableUpdateCompanionBuilder,
          (
            LutEntry,
            BaseReferences<_$LoopdriftDatabase, $LutEntriesTable, LutEntry>,
          ),
          LutEntry,
          PrefetchHooks Function()
        > {
  $$LutEntriesTableTableManager(_$LoopdriftDatabase db, $LutEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LutEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LutEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LutEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> hash = const Value.absent(),
                Value<bool> bundled = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LutEntriesCompanion(
                id: id,
                name: name,
                path: path,
                hash: hash,
                bundled: bundled,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String path,
                required String hash,
                Value<bool> bundled = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LutEntriesCompanion.insert(
                id: id,
                name: name,
                path: path,
                hash: hash,
                bundled: bundled,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LutEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $LutEntriesTable,
      LutEntry,
      $$LutEntriesTableFilterComposer,
      $$LutEntriesTableOrderingComposer,
      $$LutEntriesTableAnnotationComposer,
      $$LutEntriesTableCreateCompanionBuilder,
      $$LutEntriesTableUpdateCompanionBuilder,
      (
        LutEntry,
        BaseReferences<_$LoopdriftDatabase, $LutEntriesTable, LutEntry>,
      ),
      LutEntry,
      PrefetchHooks Function()
    >;
typedef $$BroadcastDestinationEntriesTableCreateCompanionBuilder =
    BroadcastDestinationEntriesCompanion Function({
      Value<int> id,
      required String kind,
      required String name,
      required String url,
      Value<String?> keyRef,
      Value<String> presetJson,
      Value<DateTime> createdAt,
    });
typedef $$BroadcastDestinationEntriesTableUpdateCompanionBuilder =
    BroadcastDestinationEntriesCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> name,
      Value<String> url,
      Value<String?> keyRef,
      Value<String> presetJson,
      Value<DateTime> createdAt,
    });

class $$BroadcastDestinationEntriesTableFilterComposer
    extends Composer<_$LoopdriftDatabase, $BroadcastDestinationEntriesTable> {
  $$BroadcastDestinationEntriesTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyRef => $composableBuilder(
    column: $table.keyRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get presetJson => $composableBuilder(
    column: $table.presetJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BroadcastDestinationEntriesTableOrderingComposer
    extends Composer<_$LoopdriftDatabase, $BroadcastDestinationEntriesTable> {
  $$BroadcastDestinationEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyRef => $composableBuilder(
    column: $table.keyRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get presetJson => $composableBuilder(
    column: $table.presetJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BroadcastDestinationEntriesTableAnnotationComposer
    extends Composer<_$LoopdriftDatabase, $BroadcastDestinationEntriesTable> {
  $$BroadcastDestinationEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get keyRef =>
      $composableBuilder(column: $table.keyRef, builder: (column) => column);

  GeneratedColumn<String> get presetJson => $composableBuilder(
    column: $table.presetJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BroadcastDestinationEntriesTableTableManager
    extends
        RootTableManager<
          _$LoopdriftDatabase,
          $BroadcastDestinationEntriesTable,
          BroadcastDestinationEntry,
          $$BroadcastDestinationEntriesTableFilterComposer,
          $$BroadcastDestinationEntriesTableOrderingComposer,
          $$BroadcastDestinationEntriesTableAnnotationComposer,
          $$BroadcastDestinationEntriesTableCreateCompanionBuilder,
          $$BroadcastDestinationEntriesTableUpdateCompanionBuilder,
          (
            BroadcastDestinationEntry,
            BaseReferences<
              _$LoopdriftDatabase,
              $BroadcastDestinationEntriesTable,
              BroadcastDestinationEntry
            >,
          ),
          BroadcastDestinationEntry,
          PrefetchHooks Function()
        > {
  $$BroadcastDestinationEntriesTableTableManager(
    _$LoopdriftDatabase db,
    $BroadcastDestinationEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BroadcastDestinationEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$BroadcastDestinationEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$BroadcastDestinationEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String?> keyRef = const Value.absent(),
                Value<String> presetJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BroadcastDestinationEntriesCompanion(
                id: id,
                kind: kind,
                name: name,
                url: url,
                keyRef: keyRef,
                presetJson: presetJson,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String name,
                required String url,
                Value<String?> keyRef = const Value.absent(),
                Value<String> presetJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BroadcastDestinationEntriesCompanion.insert(
                id: id,
                kind: kind,
                name: name,
                url: url,
                keyRef: keyRef,
                presetJson: presetJson,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BroadcastDestinationEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LoopdriftDatabase,
      $BroadcastDestinationEntriesTable,
      BroadcastDestinationEntry,
      $$BroadcastDestinationEntriesTableFilterComposer,
      $$BroadcastDestinationEntriesTableOrderingComposer,
      $$BroadcastDestinationEntriesTableAnnotationComposer,
      $$BroadcastDestinationEntriesTableCreateCompanionBuilder,
      $$BroadcastDestinationEntriesTableUpdateCompanionBuilder,
      (
        BroadcastDestinationEntry,
        BaseReferences<
          _$LoopdriftDatabase,
          $BroadcastDestinationEntriesTable,
          BroadcastDestinationEntry
        >,
      ),
      BroadcastDestinationEntry,
      PrefetchHooks Function()
    >;

class $LoopdriftDatabaseManager {
  final _$LoopdriftDatabase _db;
  $LoopdriftDatabaseManager(this._db);
  $$SourceEntriesTableTableManager get sourceEntries =>
      $$SourceEntriesTableTableManager(_db, _db.sourceEntries);
  $$ClipEntriesTableTableManager get clipEntries =>
      $$ClipEntriesTableTableManager(_db, _db.clipEntries);
  $$PositionEntriesTableTableManager get positionEntries =>
      $$PositionEntriesTableTableManager(_db, _db.positionEntries);
  $$HistoryEntriesTableTableManager get historyEntries =>
      $$HistoryEntriesTableTableManager(_db, _db.historyEntries);
  $$SettingEntriesTableTableManager get settingEntries =>
      $$SettingEntriesTableTableManager(_db, _db.settingEntries);
  $$QueueSnapshotsTableTableManager get queueSnapshots =>
      $$QueueSnapshotsTableTableManager(_db, _db.queueSnapshots);
  $$LutEntriesTableTableManager get lutEntries =>
      $$LutEntriesTableTableManager(_db, _db.lutEntries);
  $$BroadcastDestinationEntriesTableTableManager
  get broadcastDestinationEntries =>
      $$BroadcastDestinationEntriesTableTableManager(
        _db,
        _db.broadcastDestinationEntries,
      );
}
