import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'database.g.dart';

class SourceEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()();
  TextColumn get name => text()();
  TextColumn get configJson => text().withDefault(const Constant('{}'))();
  TextColumn get status => text().withDefault(const Constant('ready'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastScanAt => dateTime().nullable()();
  IntColumn get clipCount => integer().withDefault(const Constant(0))();
}

@TableIndex(
  name: 'clip_entries_source_rel_path_idx',
  columns: {#sourceId, #relPath},
)
@TableIndex(
  name: 'clip_entries_source_last_seen_idx',
  columns: {#sourceId, #lastSeenScan},
)
class ClipEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sourceId =>
      integer().references(SourceEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get key => text()();
  TextColumn get relPath => text()();
  TextColumn get parentPath => text()();
  TextColumn get name => text()();
  TextColumn get locator => text()();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get mtimeMs => integer().withDefault(const Constant(0))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  IntColumn get width => integer().withDefault(const Constant(0))();
  IntColumn get height => integer().withDefault(const Constant(0))();
  TextColumn get videoCodec => text().nullable()();
  IntColumn get bitDepth => integer().nullable()();
  TextColumn get transfer => text().nullable()();
  TextColumn get primaries => text().nullable()();
  RealColumn get frameRate => real().nullable()();
  BoolColumn get isHdr => boolean().withDefault(const Constant(false))();
  IntColumn get lastSeenScan => integer().withDefault(const Constant(0))();
  IntColumn get errorCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {key},
  ];
}

class PositionEntries extends Table {
  TextColumn get clipKey =>
      text().references(ClipEntries, #key, onDelete: KeyAction.cascade)();
  IntColumn get positionMs => integer()();
  IntColumn get durationMs => integer()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {clipKey};
}

class HistoryEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get clipKey => text()();
  DateTimeColumn get playedAt => dateTime().withDefault(currentDateAndTime)();
}

class SettingEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class QueueSnapshots extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get clipKeysJson => text()();
  IntColumn get currentIndex => integer().withDefault(const Constant(0))();
  TextColumn get shuffleMode => text().withDefault(const Constant('shuffle'))();
  IntColumn get repeatCount => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class LutEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get path => text()();
  TextColumn get hash => text()();
  BoolColumn get bundled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {hash},
  ];
}

class BroadcastDestinationEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()();
  TextColumn get name => text()();
  TextColumn get url => text()();
  TextColumn get keyRef => text().nullable()();
  TextColumn get presetJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(
  tables: [
    SourceEntries,
    ClipEntries,
    PositionEntries,
    HistoryEntries,
    SettingEntries,
    QueueSnapshots,
    LutEntries,
    BroadcastDestinationEntries,
  ],
)
class LoopdriftDatabase extends _$LoopdriftDatabase {
  LoopdriftDatabase(super.executor);

  LoopdriftDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await customStatement(
          'CREATE INDEX IF NOT EXISTS clip_entries_source_rel_path_idx '
          'ON clip_entries (source_id, rel_path)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS clip_entries_source_last_seen_idx '
          'ON clip_entries (source_id, last_seen_scan)',
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
