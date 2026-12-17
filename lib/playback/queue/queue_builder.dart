import 'dart:math';

import 'package:collection/collection.dart';

enum QueueMode { sequential, shuffle, folderShuffle }

class QueueClip {
  const QueueClip({required this.id, required this.relativePath});

  final String id;
  final String relativePath;

  String get normalizedPath => relativePath.replaceAll('\\', '/');

  String get parentPath {
    final path = normalizedPath;
    final index = path.lastIndexOf('/');
    return index < 0 ? '' : path.substring(0, index);
  }
}

class QueueBuilder {
  QueueBuilder({Random? random}) : _random = random ?? Random();

  final Random _random;

  List<String> build({
    required List<QueueClip> clips,
    QueueMode mode = QueueMode.shuffle,
    String? firstClipId,
    String? lastPlayedClipId,
    Set<String> recentClipIds = const {},
  }) {
    if (clips.isEmpty) return const [];

    final unique = <String, QueueClip>{};
    for (final clip in clips) {
      unique[clip.id] = clip;
    }
    final items = unique.values.toList(growable: false);

    return switch (mode) {
      QueueMode.sequential => _sequential(items, firstClipId),
      QueueMode.shuffle => _shuffle(
        items,
        firstClipId,
        lastPlayedClipId,
        recentClipIds,
      ),
      QueueMode.folderShuffle => _folderShuffle(
        items,
        firstClipId,
        lastPlayedClipId,
        recentClipIds,
      ),
    };
  }

  List<String> _sequential(List<QueueClip> clips, String? firstClipId) {
    final sorted = [...clips]
      ..sort((a, b) => a.normalizedPath.compareTo(b.normalizedPath));
    final first = firstClipId == null
        ? null
        : sorted.firstWhereOrNull((clip) => clip.id == firstClipId);
    if (first == null) return sorted.map((clip) => clip.id).toList();
    return [
      first.id,
      ...sorted.where((clip) => clip.id != first.id).map((clip) => clip.id),
    ];
  }

  List<String> _shuffle(
    List<QueueClip> clips,
    String? firstClipId,
    String? lastPlayedClipId,
    Set<String> recentClipIds,
  ) {
    final shuffled = [...clips]..shuffle(_random);
    _avoidFirst(shuffled, lastPlayedClipId, recentClipIds);
    if (firstClipId != null) {
      final index = shuffled.indexWhere((clip) => clip.id == firstClipId);
      if (index > 0) {
        final clip = shuffled.removeAt(index);
        shuffled.insert(0, clip);
      }
    }
    return shuffled.map((clip) => clip.id).toList();
  }

  List<String> _folderShuffle(
    List<QueueClip> clips,
    String? firstClipId,
    String? lastPlayedClipId,
    Set<String> recentClipIds,
  ) {
    final groups = <String, List<QueueClip>>{};
    for (final clip in clips) {
      groups.putIfAbsent(clip.parentPath, () => []).add(clip);
    }

    final folders = groups.keys.toList()..shuffle(_random);
    for (final folder in folders) {
      groups[folder]!.shuffle(_random);
    }

    if (folders.isNotEmpty) {
      _avoidFirst(groups[folders.first]!, lastPlayedClipId, recentClipIds);
    }

    if (firstClipId != null) {
      final firstClip = clips.firstWhereOrNull(
        (clip) => clip.id == firstClipId,
      );
      if (firstClip != null) {
        final folder = firstClip.parentPath;
        folders
          ..remove(folder)
          ..insert(0, folder);
        final group = groups[folder]!;
        final index = group.indexWhere((clip) => clip.id == firstClipId);
        if (index > 0) {
          final clip = group.removeAt(index);
          group.insert(0, clip);
        }
      }
    }

    return [
      for (final folder in folders)
        for (final clip in groups[folder]!) clip.id,
    ];
  }

  void _avoidFirst(
    List<QueueClip> clips,
    String? lastPlayedClipId,
    Set<String> recentClipIds,
  ) {
    if (clips.length < 2) return;
    if (lastPlayedClipId != null && clips.first.id == lastPlayedClipId) {
      final index = clips.indexWhere((clip) => clip.id != lastPlayedClipId);
      if (index > 0) _swap(clips, 0, index);
    }
    if (recentClipIds.isNotEmpty && recentClipIds.contains(clips.first.id)) {
      final index = clips.indexWhere(
        (clip) => !recentClipIds.contains(clip.id),
      );
      if (index > 0) _swap(clips, 0, index);
    }
  }

  void _swap<T>(List<T> values, int a, int b) {
    final value = values[a];
    values[a] = values[b];
    values[b] = value;
  }
}
