import 'dart:convert';

import 'package:drift/drift.dart';

import '../playback/queue/queue_builder.dart';
import 'database.dart';

class ClipDraft {
  const ClipDraft({
    required this.key,
    required this.relPath,
    required this.parentPath,
    required this.name,
    required this.locator,
    this.sizeBytes = 0,
    this.mtimeMs = 0,
    this.durationMs = 0,
    this.width,
    this.height,
    this.videoCodec,
    this.bitDepth,
    this.transfer,
    this.primaries,
    this.frameRate,
    this.isHdr,
  });

  final String key;
  final String relPath;
  final String parentPath;
  final String name;
  final String locator;
  final int sizeBytes;
  final int mtimeMs;
  final int durationMs;
  final int? width;
  final int? height;
  final String? videoCodec;
  final int? bitDepth;
  final String? transfer;
  final String? primaries;
  final double? frameRate;
  final bool? isHdr;

  ClipEntriesCompanion toCompanion({
    required int sourceId,
    required int scanToken,
  }) {
    return ClipEntriesCompanion.insert(
      sourceId: sourceId,
      key: key,
      relPath: relPath,
      parentPath: parentPath,
      name: name,
      locator: locator,
      sizeBytes: Value(sizeBytes),
      mtimeMs: Value(mtimeMs),
      durationMs: Value(durationMs),
      width: width == null ? const Value.absent() : Value(width!),
      height: height == null ? const Value.absent() : Value(height!),
      videoCodec: videoCodec == null ? const Value.absent() : Value(videoCodec),
      bitDepth: bitDepth == null ? const Value.absent() : Value(bitDepth),
      transfer: transfer == null ? const Value.absent() : Value(transfer),
      primaries: primaries == null ? const Value.absent() : Value(primaries),
      frameRate: frameRate == null ? const Value.absent() : Value(frameRate),
      isHdr: isHdr == null ? const Value.absent() : Value(isHdr!),
      lastSeenScan: Value(scanToken),
    );
  }
}

class LibraryRepository {
  LibraryRepository(this._db);

  final LoopdriftDatabase _db;

  Future<int> addSource({
    required String kind,
    required String name,
    String configJson = '{}',
  }) {
    return _db
        .into(_db.sourceEntries)
        .insert(
          SourceEntriesCompanion.insert(
            kind: kind,
            name: name,
            configJson: Value(configJson),
          ),
        );
  }

  Future<List<SourceEntry>> sources() {
    return (_db.select(
      _db.sourceEntries,
    )..orderBy([(table) => OrderingTerm.asc(table.name)])).get();
  }

  Future<SourceEntry?> sourceByKind(String kind) {
    return (_db.select(_db.sourceEntries)
          ..where((table) => table.kind.equals(kind))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<SourceEntry?> sourceById(int id) {
    return (_db.select(
      _db.sourceEntries,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
  }

  Future<List<SourceEntry>> sourcesByKind(String kind) {
    return (_db.select(_db.sourceEntries)
          ..where((table) => table.kind.equals(kind))
          ..orderBy([(table) => OrderingTerm.asc(table.name)]))
        .get();
  }

  Future<void> setSourceStatus(int id, String status) {
    return (_db.update(_db.sourceEntries)
          ..where((table) => table.id.equals(id)))
        .write(SourceEntriesCompanion(status: Value(status)));
  }

  Future<void> updateSourceConfig(int id, String configJson) {
    return (_db.update(_db.sourceEntries)
          ..where((table) => table.id.equals(id)))
        .write(SourceEntriesCompanion(configJson: Value(configJson)));
  }

  Future<void> upsertClips({
    required int sourceId,
    required List<ClipDraft> clips,
    required int scanToken,
  }) async {
    if (clips.isEmpty) return;
    await _db.transaction(() async {
      for (final clip in clips) {
        final companion = clip.toCompanion(
          sourceId: sourceId,
          scanToken: scanToken,
        );
        await _db
            .into(_db.clipEntries)
            .insert(
              companion,
              onConflict: DoUpdate(
                (_) => companion,
                target: [_db.clipEntries.key],
              ),
            );
      }
    });
  }

  Future<List<ClipEntry>> clipsForSource(int sourceId) {
    return (_db.select(_db.clipEntries)
          ..where((table) => table.sourceId.equals(sourceId))
          ..orderBy([(table) => OrderingTerm.asc(table.relPath)]))
        .get();
  }

  Future<int> deleteStaleClips({
    required int sourceId,
    required int scanToken,
  }) {
    return (_db.delete(_db.clipEntries)..where(
          (table) =>
              table.sourceId.equals(sourceId) &
              table.lastSeenScan.isSmallerThanValue(scanToken),
        ))
        .go();
  }

  Future<void> finishScan({
    required int sourceId,
    required int scanToken,
  }) async {
    final countExpression = _db.clipEntries.id.count();
    final query = _db.selectOnly(_db.clipEntries)
      ..addColumns([countExpression])
      ..where(_db.clipEntries.sourceId.equals(sourceId));
    final count = await query
        .map((row) => row.read(countExpression) ?? 0)
        .getSingle();

    await (_db.update(
      _db.sourceEntries,
    )..where((table) => table.id.equals(sourceId))).write(
      SourceEntriesCompanion(
        clipCount: Value(count),
        lastScanAt: Value(DateTime.now()),
        status: const Value('ready'),
      ),
    );
  }

  Future<int> removeSource(int sourceId) {
    return (_db.delete(
      _db.sourceEntries,
    )..where((table) => table.id.equals(sourceId))).go();
  }

  Future<void> savePosition({
    required String clipKey,
    required int positionMs,
    required int durationMs,
  }) {
    return _db
        .into(_db.positionEntries)
        .insertOnConflictUpdate(
          PositionEntriesCompanion.insert(
            clipKey: clipKey,
            positionMs: positionMs,
            durationMs: durationMs,
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<PositionEntry?> positionFor(String clipKey) {
    return (_db.select(
      _db.positionEntries,
    )..where((table) => table.clipKey.equals(clipKey))).getSingleOrNull();
  }

  Future<void> recordHistory(String clipKey) {
    return _db
        .into(_db.historyEntries)
        .insert(HistoryEntriesCompanion.insert(clipKey: clipKey));
  }

  Future<void> setSetting(String key, String value) {
    return _db
        .into(_db.settingEntries)
        .insertOnConflictUpdate(
          SettingEntriesCompanion.insert(key: key, value: value),
        );
  }

  Future<String?> setting(String key) async {
    final row = await (_db.select(
      _db.settingEntries,
    )..where((table) => table.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> saveQueueSnapshot({
    required List<String> clipKeys,
    required int currentIndex,
    required QueueMode mode,
    required int repeatCount,
  }) {
    return _db
        .into(_db.queueSnapshots)
        .insertOnConflictUpdate(
          QueueSnapshotsCompanion.insert(
            id: const Value(1),
            clipKeysJson: jsonEncode(clipKeys),
            currentIndex: Value(currentIndex),
            shuffleMode: Value(mode.name),
            repeatCount: Value(repeatCount),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<QueueSnapshot?> loadQueueSnapshot() {
    return (_db.select(
      _db.queueSnapshots,
    )..where((table) => table.id.equals(1))).getSingleOrNull();
  }

  Future<int> addLut({
    required String name,
    required String path,
    required String hash,
    bool bundled = false,
  }) {
    return _db
        .into(_db.lutEntries)
        .insert(
          LutEntriesCompanion.insert(
            name: name,
            path: path,
            hash: hash,
            bundled: Value(bundled),
          ),
        );
  }

  Future<List<LutEntry>> luts() {
    return (_db.select(
      _db.lutEntries,
    )..orderBy([(table) => OrderingTerm(expression: table.id)])).get();
  }

  Future<LutEntry?> lutByHash(String hash) {
    return (_db.select(
      _db.lutEntries,
    )..where((table) => table.hash.equals(hash))).getSingleOrNull();
  }

  Future<void> removeLut(int id) {
    return (_db.delete(
      _db.lutEntries,
    )..where((table) => table.id.equals(id))).go();
  }

  Future<int> sourceCount() {
    final count = _db.sourceEntries.id.count();
    final query = _db.selectOnly(_db.sourceEntries)..addColumns([count]);
    return query.map((row) => row.read(count) ?? 0).getSingle();
  }

  Future<int> clipCount() {
    final count = _db.clipEntries.id.count();
    final query = _db.selectOnly(_db.clipEntries)..addColumns([count]);
    return query.map((row) => row.read(count) ?? 0).getSingle();
  }

  Future<int> hdrClipCount() {
    final count = _db.clipEntries.id.count();
    final query = _db.selectOnly(_db.clipEntries)
      ..addColumns([count])
      ..where(_db.clipEntries.isHdr.equals(true));
    return query.map((row) => row.read(count) ?? 0).getSingle();
  }

  Future<int> positionCount() {
    final count = _db.positionEntries.clipKey.count();
    final query = _db.selectOnly(_db.positionEntries)..addColumns([count]);
    return query.map((row) => row.read(count) ?? 0).getSingle();
  }

  Future<int> lutCount() {
    final count = _db.lutEntries.id.count();
    final query = _db.selectOnly(_db.lutEntries)..addColumns([count]);
    return query.map((row) => row.read(count) ?? 0).getSingle();
  }

  Future<int> broadcastDestinationCount() {
    final count = _db.broadcastDestinationEntries.id.count();
    final query = _db.selectOnly(_db.broadcastDestinationEntries)
      ..addColumns([count]);
    return query.map((row) => row.read(count) ?? 0).getSingle();
  }

  Future<int> addBroadcastDestination({
    required String kind,
    required String name,
    required String url,
    String? keyRef,
    String presetJson = '{}',
  }) {
    return _db
        .into(_db.broadcastDestinationEntries)
        .insert(
          BroadcastDestinationEntriesCompanion.insert(
            kind: kind,
            name: name,
            url: url,
            keyRef: Value(keyRef),
            presetJson: Value(presetJson),
          ),
        );
  }
}
