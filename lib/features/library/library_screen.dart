import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/licenses.dart';
import '../../core/security/secret_store.dart';
import '../../data/database.dart';
import '../../data/database_provider.dart';
import '../../data/library_position_store.dart';
import '../../playback/backend/engine_selector.dart';
import '../../playback/backend/mpv_window_backend.dart';
import '../../playback/queue/queue_builder.dart';
import '../../playback/repeat/repeat_controller.dart';
import '../../playback/resume/resume_policy.dart';
import '../../playback/session/playback_session.dart';
import '../../sources/ios/ios_folder_importer.dart';
import '../../sources/ios/ios_folder_scanner.dart';
import '../../sources/mediastore/media_store_importer.dart';
import '../../sources/probe/video_probe.dart';
import '../../sources/saf/saf_importer.dart';
import '../../sources/scan/scan_coordinator.dart';
import '../../sources/smb/smb_runtime.dart';
import '../../sources/smb/smb_source.dart';
import '../../sources/variants/variant_resolver.dart';
import '../broadcast/broadcast_screen.dart';
import '../dev/test_tools_screen.dart';
import '../diagnostics/diagnostics_screen.dart';
import '../player/player_screen.dart';
import '../transition/crossfade_screen.dart';
import '../transition/desktop_crossfade_screen.dart';
import '../transition/hdr_player_screen.dart';
import '../transition/native_crossfade_screen.dart';
import '../transition/native_single_player_screen.dart';
import 'folder_screen.dart';
import 'folder_tree.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late Future<List<_SourceView>> _future;
  List<_SourceView> _views = const [];
  QueueSnapshot? _snapshot;
  bool _dismissedSnapshot = false;
  int _fadeMs = 3000;
  int _repeatCount = 1;

  late final SmbRuntime _smbRuntime;

  @override
  void initState() {
    super.initState();
    _smbRuntime = SmbRuntime(repository: ref.read(libraryRepositoryProvider));
    _future = _load();
  }

  @override
  void dispose() {
    unawaited(_smbRuntime.close());
    super.dispose();
  }

  PlaybackPositionStore get _positionStore =>
      LibraryPositionStore(ref.read(libraryRepositoryProvider));

  Future<List<_SourceView>> _load() async {
    final repository = ref.read(libraryRepositoryProvider);
    final savedFade = int.tryParse(
      await repository.setting('crossfade_ms') ?? '',
    );
    if (savedFade != null) _fadeMs = savedFade;
    final savedRepeat = int.tryParse(
      await repository.setting('repeat_count') ?? '',
    );
    if (savedRepeat != null && RepeatController.presets.contains(savedRepeat)) {
      _repeatCount = savedRepeat;
    }
    final sources = await repository.sources();
    if (Platform.isIOS) {
      try {
        await IosFolderImporter(
          repository: repository,
          source: const IosFolderScanner(),
        ).resumeBookmarks(sources);
      } catch (_) {
        // Missing plugin or a stale bookmark leaves the index usable.
      }
    }
    final views = <_SourceView>[];
    for (final source in sources) {
      views.add(
        _SourceView(
          source: source,
          clips: await repository.clipsForSource(source.id),
        ),
      );
    }
    _views = views;
    _snapshot = await repository.loadQueueSnapshot();
    return views;
  }

  Future<void> _removeSource(_SourceView view) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove source?'),
        content: Text(
          'Remove "${view.source.name}" and its ${view.clips.length} clips '
          'from Loopdrift? Files on disk stay untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(libraryRepositoryProvider).removeSource(view.source.id);
    if (view.source.kind == 'smb') {
      await const SecretStore().delete(
        SmbSourceConfig.passwordKey(view.source.id),
      );
    }
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Removed ${view.source.name}.')));
  }

  Future<void> _addFolder() async {
    if (Platform.isAndroid) {
      await _addSafFolder();
      return;
    }
    if (Platform.isIOS) {
      await _addIosFolder();
      return;
    }
    final path = await getDirectoryPath();
    if (path == null || !mounted) return;

    final repository = ref.read(libraryRepositoryProvider);
    final sourceId = await repository.addSource(
      kind: 'folder',
      name: p.basename(path),
      configJson: jsonEncode({'path': path}),
    );
    await ScanCoordinator(
      repository: repository,
      probeService: const VideoProbeService(),
    ).scan(sourceId: sourceId, rootPath: path);
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
  }

  Future<void> _addIosFolder() async {
    final importer = IosFolderImporter(
      repository: ref.read(libraryRepositoryProvider),
      source: const IosFolderScanner(),
    );
    try {
      final count = await importer.importFolder();
      if (!mounted || count == null) return;
      setState(() {
        _future = _load();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Imported $count folder videos.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Folder scan failed: $error')));
    }
  }

  Future<void> _addSafFolder() async {
    final importer = SafImporter(
      repository: ref.read(libraryRepositoryProvider),
    );
    try {
      final count = await importer.importTree();
      if (!mounted || count == null) return;
      setState(() {
        _future = _load();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Imported $count folder videos.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Folder scan failed: $error')));
    }
  }

  Future<void> _scanDeviceVideos() async {
    final importer = MediaStoreImporter(
      repository: ref.read(libraryRepositoryProvider),
    );
    try {
      final count = await importer.importVideos();
      if (!mounted) return;
      setState(() {
        _future = _load();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Imported $count device videos.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Device scan failed: $error')));
    }
  }

  void _folderShuffleTest() {
    final clips = <ClipEntry>[
      for (final view in _views)
        for (final clip in view.clips)
          if (clip.relPath.contains('queue_test/')) clip,
    ];
    if (clips.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need two queue_test clips.')),
      );
      return;
    }
    _playClips(clips, 0, QueueMode.folderShuffle, 2);
  }

  Future<void> _setFadeMs(int value) async {
    setState(() => _fadeMs = value);
    await ref
        .read(libraryRepositoryProvider)
        .setSetting('crossfade_ms', '$value');
  }

  Future<void> _setRepeatCount(int value) async {
    setState(() => _repeatCount = value);
    await ref
        .read(libraryRepositoryProvider)
        .setSetting('repeat_count', '$value');
  }

  void _cycleFade() {
    const presets = [500, 1000, 1500, 2000, 3000, 4000, 5000];
    final index = presets.indexOf(_fadeMs);
    unawaited(_setFadeMs(presets[(index + 1) % presets.length]));
  }

  void _cycleRepeat() {
    const presets = RepeatController.presets;
    final index = presets.indexOf(_repeatCount);
    unawaited(_setRepeatCount(presets[(index + 1) % presets.length]));
  }

  String get _repeatLabel {
    return _repeatCount == RepeatController.infinite
        ? 'Repeat inf'
        : 'Repeat $_repeatCount';
  }

  void _openNativePlay() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final match = all.where((clip) => clip.relPath.contains('crossfade_'));
    final clip = match.isNotEmpty
        ? match.first
        : (all.isEmpty ? null : all.first);
    if (clip == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No clip for native playback.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NativeSinglePlayerScreen(
          clip: PlaybackClip(
            key: clip.key,
            locator: clip.locator,
            name: clip.name,
            relativePath: clip.relPath,
            isHdr: clip.isHdr,
          ),
          positionStore: _positionStore,
        ),
      ),
    );
  }

  void _open1080pCrossfade() => _openFilteredCrossfade('res_1080p');

  void _open1856Crossfade() => _openFilteredCrossfade('resources/');

  void _openFilteredCrossfade(String needle) {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final filtered = all
        .where((clip) => clip.relPath.contains(needle))
        .toList();
    final clips = (filtered.length >= 2 ? filtered : all).take(2).toList();
    if (clips.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need two clips for this transition.')),
      );
      return;
    }
    final playable = [
      for (final clip in clips)
        PlaybackClip(
          key: clip.key,
          locator: VariantResolver.preferred(clip.locator),
          name: clip.name,
          relativePath: clip.relPath,
          isHdr: clip.isHdr,
        ),
    ];
    var needsSoftwareFallback = false;
    for (var index = 0; index < clips.length; index++) {
      if (clips[index].height > 1088 &&
          playable[index].locator == clips[index].locator) {
        needsSoftwareFallback = true;
      }
    }
    final screen = Platform.isAndroid
        ? NativeCrossfadeScreen(
            clips: playable,
            fadeDuration: Duration(milliseconds: _fadeMs),
            preferSoftware: needsSoftwareFallback,
            positionStore: _positionStore,
          )
        : CrossfadeScreen(
            clips: playable,
            fadeDuration: Duration(milliseconds: _fadeMs),
          );
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _openCrossfade({bool cutMode = false}) {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final preferred = all
        .where((clip) => clip.relPath.contains('loopdrift_720p/'))
        .toList();
    final candidates = preferred.length >= 2 ? preferred : all;
    final small = candidates
        .where(
          (clip) =>
              clip.width == 0 || (clip.width <= 1280 && clip.height <= 720),
        )
        .take(2)
        .toList();
    final clips = small.length == 2 ? small : candidates.take(2).toList();
    if (clips.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need two clips for the crossfade test.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CrossfadeScreen(
          cutMode: cutMode,
          fadeDuration: Duration(milliseconds: _fadeMs),
          clips: [
            for (final clip in clips)
              PlaybackClip(
                key: clip.key,
                locator: clip.locator,
                name: clip.name,
                relativePath: clip.relPath,
                isHdr: clip.isHdr,
              ),
          ],
        ),
      ),
    );
  }

  void _openClip(ClipEntry clip, List<ClipEntry> queue) {
    final index = queue.indexWhere((item) => item.key == clip.key);
    _playClips(
      queue,
      index < 0 ? 0 : index,
      QueueMode.sequential,
      _repeatCount,
    );
  }

  void _openFolder(_SourceView view) {
    final root = FolderTreeBuilder.build<ClipEntry>(
      view.clips,
      (clip) => clip.parentPath,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FolderScreen(
          title: view.source.name,
          node: root,
          onOpen: _openClip,
          onPlayFolder: (clips, mode) =>
              _playClips(clips, 0, mode, _repeatCount),
        ),
      ),
    );
  }

  void _playClips(
    List<ClipEntry> clips,
    int initialIndex,
    QueueMode mode,
    int repeatCount, {
    bool kiosk = false,
    bool native = true,
  }) {
    if (clips.isEmpty) return;
    final start = initialIndex < 0
        ? 0
        : (initialIndex >= clips.length ? clips.length - 1 : initialIndex);
    final playable = [
      for (final clip in clips)
        PlaybackClip(
          key: clip.key,
          locator: VariantResolver.preferred(clip.locator),
          name: clip.name,
          relativePath: clip.relPath,
          isHdr: clip.isHdr,
        ),
    ];
    if (playable.any((clip) => clip.locator.startsWith('smb://'))) {
      unawaited(
        _playSmbClips(
          playable,
          start,
          mode,
          repeatCount,
          kiosk: kiosk,
          native: native,
        ),
      );
      return;
    }
    _startPlayback(
      playable,
      start,
      mode,
      repeatCount,
      kiosk: kiosk,
      native: native,
    );
  }

  Future<void> _playSmbClips(
    List<PlaybackClip> playable,
    int start,
    QueueMode mode,
    int repeatCount, {
    required bool kiosk,
    required bool native,
  }) async {
    final resolved = <PlaybackClip>[];
    for (final clip in playable) {
      if (!clip.locator.startsWith('smb://')) {
        resolved.add(clip);
        continue;
      }
      try {
        final url = await _smbRuntime.resolve(clip.locator);
        resolved.add(
          PlaybackClip(
            key: clip.key,
            locator: url.toString(),
            name: clip.name,
            relativePath: clip.relativePath,
            isLive: clip.isLive,
            isHdr: clip.isHdr,
            savePosition: clip.savePosition,
            mpvOptions: clip.mpvOptions,
            httpHeaders: clip.httpHeaders,
          ),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('SMB source offline: $error')));
        return;
      }
    }
    if (!mounted) return;
    _startPlayback(
      resolved,
      start,
      mode,
      repeatCount,
      kiosk: kiosk,
      native: native,
    );
  }

  void _startPlayback(
    List<PlaybackClip> playable,
    int start,
    QueueMode mode,
    int repeatCount, {
    required bool kiosk,
    required bool native,
  }) {
    final engine = selectPlaybackEngine(
      isAndroid: Platform.isAndroid,
      isDesktop: Platform.isLinux || Platform.isMacOS || Platform.isWindows,
      native: native,
      kiosk: kiosk,
      clips: playable,
      initialIndex: start,
      repeatCount: repeatCount,
      crossfade:
          _fadeMs > 0 &&
          playable.length >= 2 &&
          playable.every((clip) => !clip.isHdr && !clip.isLive),
    );
    final ordered = engine == PlaybackEngine.nativeCrossfade
        ? _nativeOrder(playable, start, mode)
        : playable;
    switch (engine) {
      case PlaybackEngine.desktopHdrWindow:
        unawaited(_openDesktopHdrWindow(playable[start]));
      case PlaybackEngine.desktopCrossfade:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DesktopCrossfadeScreen(
              clips: playable,
              initialIndex: start,
              mode: mode,
              repeatCount: repeatCount,
              fadeDuration: Duration(milliseconds: _fadeMs),
              kiosk: kiosk,
              positionStore: _positionStore,
            ),
          ),
        );
      case PlaybackEngine.hdrSurface:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HdrPlayerScreen(
              clips: playable,
              initialIndex: start,
              mode: mode,
              repeatCount: repeatCount,
              kiosk: kiosk,
            ),
          ),
        );
      case PlaybackEngine.nativeCrossfade:
        unawaited(
          _positionStore.saveQueueSnapshot(
            clipKeys: [for (final clip in ordered) clip.key],
            currentIndex: 0,
            mode: mode,
            repeatCount: repeatCount,
          ),
        );
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => NativeCrossfadeScreen(
              clips: ordered,
              initialIndex: mode == QueueMode.sequential ? start : 0,
              queueMode: mode,
              fadeDuration: Duration(milliseconds: _fadeMs),
              hold: const Duration(seconds: 9),
              loop: kiosk,
              kiosk: kiosk,
              repeatCount: repeatCount,
              positionStore: _positionStore,
            ),
          ),
        );
      case PlaybackEngine.nativeSingle:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => NativeSinglePlayerScreen(
              clip: playable.first,
              positionStore: _positionStore,
            ),
          ),
        );
      case PlaybackEngine.mediaKit:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlayerScreen(
              clips: playable,
              initialIndex: start,
              mode: mode,
              repeatCount: repeatCount,
              kiosk: kiosk,
            ),
          ),
        );
    }
  }

  /// Play order for the native two-slot player. Sequential keeps the list
  /// order from the chosen clip; shuffle modes use the same builder as
  /// [PlaybackSession].
  List<PlaybackClip> _nativeOrder(
    List<PlaybackClip> playable,
    int start,
    QueueMode mode,
  ) {
    if (mode == QueueMode.sequential) return playable;
    final keys = QueueBuilder().build(
      clips: [
        for (final clip in playable)
          QueueClip(id: clip.key, relativePath: clip.relativePath),
      ],
      mode: mode,
      firstClipId: playable[start].key,
    );
    final byKey = {for (final clip in playable) clip.key: clip};
    return [for (final key in keys) byKey[key]!];
  }

  Future<void> _openDesktopHdrWindow(PlaybackClip clip) async {
    final store = _positionStore;
    final saved = await store.positionFor(clip.key);
    final decision = ResumePolicy.decide(
      positionMs: saved?.positionMs ?? 0,
      durationMs: saved?.durationMs ?? 0,
      isLive: clip.isLive,
      firstPlay: true,
    );
    final startMs = decision == ResumeDecision.resume
        ? saved?.positionMs ?? 0
        : 0;
    final router = DesktopHdrRouter(backend: MpvWindowBackend());
    try {
      final result = await router.play(
        clip: clip,
        startPositionMs: startMs,
        store: store,
      );
      if (!mounted || result == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Returned at ${(result.positionMs / 1000).toStringAsFixed(1)}s',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('HDR window failed: $error')));
    }
  }

  void _openTestTools() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TestToolsScreen(
          tools: [
            TestTool(
              title: 'USB incoming',
              subtitle: 'Play the USB incoming folder.',
              icon: Icons.usb,
              onTap: _openUsbIncoming,
            ),
            TestTool(
              title: '720p test',
              subtitle: 'Play the 720p folder queue.',
              icon: Icons.high_quality,
              onTap: _open720p,
            ),
            TestTool(
              title: '1080p crossfade',
              subtitle: 'Native dissolve between 1080p clips.',
              icon: Icons.compare,
              onTap: _open1080pCrossfade,
            ),
            TestTool(
              title: '1856 crossfade',
              subtitle: 'Native dissolve between the 1856x1152 clips.',
              icon: Icons.aspect_ratio,
              onTap: _open1856Crossfade,
            ),
            TestTool(
              title: 'Native play',
              subtitle: 'Play the newest rendered mix.',
              icon: Icons.smart_display,
              onTap: _openNativePlay,
            ),
            TestTool(
              title: 'Kiosk test',
              subtitle: 'Full-screen loop with hidden chrome.',
              icon: Icons.fullscreen,
              onTap: _openKiosk,
            ),
            TestTool(
              title: 'Native HEVC',
              subtitle: 'Play the 1080p HEVC fixture.',
              icon: Icons.hdr_on,
              onTap: _openNativeHevc,
            ),
            TestTool(
              title: 'HDR Media3',
              subtitle: 'Play an HDR clip through the SurfaceView backend.',
              icon: Icons.hd,
              onTap: _openHdrMedia3,
            ),
            TestTool(
              title: 'Broadcast relay',
              subtitle: 'Stream a clip with the selected LUT.',
              icon: Icons.podcasts,
              onTap: _openBroadcast,
            ),
            TestTool(
              title: '500 clip stress',
              subtitle: 'Loop 500 queue entries through two decoders.',
              icon: Icons.speed,
              onTap: _openStressTest,
            ),
            TestTool(
              title: 'Audio crossfade',
              subtitle: 'Dissolve two clips with different tones.',
              icon: Icons.audiotrack,
              onTap: _openAudioCrossfade,
            ),
            TestTool(
              title: 'Failure fallback',
              subtitle: 'Skip a missing clip and continue.',
              icon: Icons.warning_amber,
              onTap: _openFailureTest,
            ),
            TestTool(
              title: 'Native cut',
              subtitle: 'Switch clips with no fade.',
              icon: Icons.content_cut,
              onTap: _openNativeCut,
            ),
            TestTool(
              title: 'Folder shuffle test',
              subtitle: 'Shuffle subfolders with repeat 2.',
              icon: Icons.shuffle_on,
              onTap: _folderShuffleTest,
            ),
            TestTool(
              title: 'Crossfade test',
              subtitle: 'Flutter transition test with a cut toggle.',
              icon: Icons.gradient,
              onTap: () => _openCrossfade(cutMode: false),
            ),
          ],
        ),
      ),
    );
  }

  void _openDiagnostics() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const DiagnosticsScreen()));
  }

  void _open720p() {
    final clips = <ClipEntry>[
      for (final view in _views)
        for (final clip in view.clips)
          if (clip.relPath.contains('loopdrift_720p/')) clip,
    ];
    if (clips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No 720p test clips found.')),
      );
      return;
    }
    _playClips(clips, 0, QueueMode.sequential, 1);
  }

  void _openUsbIncoming() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final incoming = all
        .where((clip) => clip.relPath.contains('incoming/'))
        .toList();
    if (incoming.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No USB incoming clips found.')),
      );
      return;
    }
    final small = incoming
        .where(
          (clip) => clip.width > 0 && clip.width <= 1280 && clip.height <= 720,
        )
        .take(2)
        .toList();
    final clips = small.length >= 2 ? small : incoming.take(2).toList();
    _playClips(clips, 0, QueueMode.sequential, 1);
  }

  void _openNativeCut() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final clips = all
        .where(
          (clip) =>
              clip.relPath.contains('audio_') ||
              clip.relPath.contains('loopdrift_720p'),
        )
        .take(2)
        .toList();
    if (clips.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need two clips for the cut test.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NativeCrossfadeScreen(
          clips: [
            for (final clip in clips)
              PlaybackClip(
                key: clip.key,
                locator: clip.locator,
                name: clip.name,
                relativePath: clip.relPath,
                isHdr: clip.isHdr,
              ),
          ],
          fadeDuration: Duration(milliseconds: _fadeMs),
          hold: const Duration(seconds: 2),
          cutMode: true,
          positionStore: _positionStore,
        ),
      ),
    );
  }

  void _openFailureTest() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    ClipEntry? good;
    for (final clip in all) {
      if (clip.relPath.contains('audio_')) {
        good = clip;
        break;
      }
    }
    good ??= all.isEmpty ? null : all.first;
    if (good == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No clip for the failure test.')),
      );
      return;
    }
    final base = good;
    final clips = [
      PlaybackClip(
        key: 'failure:good0',
        locator: base.locator,
        name: 'good0',
        relativePath: base.relPath,
      ),
      const PlaybackClip(
        key: 'failure:missing',
        locator: '/sdcard/Movies/loopdrift_missing_clip.mp4',
        name: 'missing',
        relativePath: 'missing.mp4',
      ),
      PlaybackClip(
        key: 'failure:good1',
        locator: base.locator,
        name: 'good1',
        relativePath: base.relPath,
      ),
    ];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NativeCrossfadeScreen(
          clips: clips,
          fadeDuration: const Duration(seconds: 1),
          hold: const Duration(seconds: 2),
          positionStore: _positionStore,
        ),
      ),
    );
  }

  void _openAudioCrossfade() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final clips = all
        .where((clip) => clip.relPath.contains('audio_'))
        .take(2)
        .toList();
    if (clips.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need two audio test clips.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NativeCrossfadeScreen(
          clips: [
            for (final clip in clips)
              PlaybackClip(
                key: clip.key,
                locator: clip.locator,
                name: clip.name,
                relativePath: clip.relPath,
                isHdr: clip.isHdr,
              ),
          ],
          fadeDuration: const Duration(seconds: 2),
          hold: const Duration(seconds: 2),
          repeatCount: 2,
          positionStore: _positionStore,
        ),
      ),
    );
  }

  void _openStressTest() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    ClipEntry? source;
    for (final clip in all) {
      if (clip.relPath.contains('stress_720p')) {
        source = clip;
        break;
      }
    }
    if (source == null) {
      for (final clip in all) {
        if (clip.relPath.contains('loopdrift_720p')) {
          source = clip;
          break;
        }
      }
    }
    if (source == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No stress clip found.')));
      return;
    }
    final base = source;
    final clips = [
      for (var index = 0; index < 500; index++)
        PlaybackClip(
          key: 'stress:$index',
          locator: base.locator,
          name: 'stress_$index',
          relativePath: base.relPath,
        ),
    ];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NativeCrossfadeScreen(
          clips: clips,
          fadeDuration: const Duration(milliseconds: 500),
          hold: const Duration(seconds: 1),
          loop: true,
          kiosk: true,
          positionStore: _positionStore,
        ),
      ),
    );
  }

  void _openNativeHevc() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final candidates = all
        .where(
          (clip) =>
              clip.relPath.contains('hevc_1080p') ||
              clip.relPath.contains('fixture_hdr10_v2'),
        )
        .toList();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No 1080p HEVC clip found.')),
      );
      return;
    }
    final clip = candidates.first;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NativeSinglePlayerScreen(
          clip: PlaybackClip(
            key: clip.key,
            locator: clip.locator,
            name: clip.name,
            relativePath: clip.relPath,
            isHdr: clip.isHdr,
          ),
          positionStore: _positionStore,
        ),
      ),
    );
  }

  void _openHdrMedia3() {
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final candidates = all
        .where(
          (clip) =>
              clip.isHdr ||
              clip.relPath.contains('fixture_hdr10_v2') ||
              clip.relPath.contains('hevc_1080p'),
        )
        .toList();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No HDR fixture found in the library.')),
      );
      return;
    }
    _playClips(candidates.take(2).toList(), 0, QueueMode.sequential, 1);
  }

  void _openBroadcast() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const BroadcastScreen()));
  }

  void _onMenuAction(_LibraryMenuAction action) {
    switch (action) {
      case _LibraryMenuAction.broadcast:
        _openBroadcast();
      case _LibraryMenuAction.kiosk:
        _openKioskLibrary();
      case _LibraryMenuAction.diagnostics:
        _openDiagnostics();
      case _LibraryMenuAction.licences:
        _openLicences();
      case _LibraryMenuAction.testTools:
        _openTestTools();
    }
  }

  void _openLicences() {
    registerNativeLicenses();
    showLicensePage(
      context: context,
      applicationName: 'Loopdrift',
      applicationLegalese:
          'Copyright 2026 Aaron Ghent. Licensed under the Apache License, '
          'Version 2.0.',
    );
  }

  void _openKioskLibrary() {
    final clips = <ClipEntry>[for (final view in _views) ...view.clips];
    if (clips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a source before starting kiosk mode.'),
        ),
      );
      return;
    }
    _playClips(clips, 0, QueueMode.shuffle, _repeatCount, kiosk: true);
  }

  void _openKiosk() {
    final preferred = <ClipEntry>[
      for (final view in _views)
        for (final clip in view.clips)
          if (clip.relPath.contains('loopdrift_720p/')) clip,
    ];
    final clips = preferred.length >= 2
        ? preferred
        : <ClipEntry>[for (final view in _views) ...view.clips];
    if (clips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need clips for kiosk mode.')),
      );
      return;
    }
    _playClips(clips, 0, QueueMode.sequential, 1, kiosk: true);
  }

  void _continueFromSnapshot(QueueSnapshot snapshot) {
    final keys = (jsonDecode(snapshot.clipKeysJson) as List).cast<String>();
    if (keys.isEmpty) return;
    final all = <ClipEntry>[for (final view in _views) ...view.clips];
    final byKey = {for (final clip in all) clip.key: clip};
    final clips = [
      for (final key in keys)
        if (byKey[key] != null) byKey[key]!,
    ];
    if (clips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The saved queue is no longer available.'),
        ),
      );
      return;
    }
    final safeIndex = snapshot.currentIndex < 0
        ? 0
        : (snapshot.currentIndex >= keys.length
              ? keys.length - 1
              : snapshot.currentIndex);
    final currentKey = keys[safeIndex];
    final index = clips.indexWhere((clip) => clip.key == currentKey);
    final mode = QueueMode.values.firstWhere(
      (value) => value.name == snapshot.shuffleMode,
      orElse: () => QueueMode.shuffle,
    );
    _playClips(
      clips,
      index < 0 ? 0 : index,
      mode,
      snapshot.repeatCount,
      native: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          if (Platform.isAndroid)
            IconButton(
              onPressed: _scanDeviceVideos,
              icon: const Icon(Icons.video_library),
              tooltip: 'Scan device videos',
            ),
          IconButton(
            onPressed: _addFolder,
            icon: const Icon(Icons.create_new_folder),
            tooltip: 'Add folder',
          ),
          PopupMenuButton<_LibraryMenuAction>(
            tooltip: 'More',
            onSelected: _onMenuAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: _LibraryMenuAction.broadcast,
                child: Text('Broadcast'),
              ),
              const PopupMenuItem(
                value: _LibraryMenuAction.kiosk,
                child: Text('Kiosk mode'),
              ),
              const PopupMenuItem(
                value: _LibraryMenuAction.diagnostics,
                child: Text('Diagnostics'),
              ),
              const PopupMenuItem(
                value: _LibraryMenuAction.licences,
                child: Text('Licences'),
              ),
              if (kDebugMode)
                const PopupMenuItem(
                  value: _LibraryMenuAction.testTools,
                  child: Text('Test tools'),
                ),
            ],
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _future = _load();
              });
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: FutureBuilder<List<_SourceView>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final views = snapshot.data ?? const <_SourceView>[];
          final queueSnapshot = _snapshot;
          return Column(
            children: [
              if (queueSnapshot != null && !_dismissedSnapshot)
                MaterialBanner(
                  content: const Text('Continue where you left off?'),
                  leading: const Icon(Icons.play_circle_outline),
                  actions: [
                    TextButton(
                      onPressed: () {
                        setState(() => _dismissedSnapshot = true);
                      },
                      child: const Text('Dismiss'),
                    ),
                    FilledButton(
                      onPressed: () => _continueFromSnapshot(queueSnapshot),
                      child: const Text('Continue'),
                    ),
                  ],
                ),
              if (views.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Queue settings',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      OutlinedButton.icon(
                        onPressed: _cycleRepeat,
                        icon: const Icon(Icons.repeat),
                        label: Text(_repeatLabel),
                      ),
                      if (Platform.isAndroid ||
                          Platform.isLinux ||
                          Platform.isMacOS ||
                          Platform.isWindows)
                        OutlinedButton.icon(
                          onPressed: _cycleFade,
                          icon: const Icon(Icons.timelapse),
                          label: Text(
                            'Crossfade ${(_fadeMs / 1000).toStringAsFixed(1)}s',
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: views.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('No sources yet.'),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              alignment: WrapAlignment.center,
                              children: [
                                if (Platform.isAndroid)
                                  FilledButton.icon(
                                    onPressed: _scanDeviceVideos,
                                    icon: const Icon(Icons.video_library),
                                    label: const Text('Scan device videos'),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: _addFolder,
                                  icon: const Icon(Icons.create_new_folder),
                                  label: const Text('Add folder'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : ListView(
                        children: [
                          for (final view in views)
                            _SourceTile(
                              view: view,
                              onPlay: _playClips,
                              onBrowse: () => _openFolder(view),
                              onRemove: () => _removeSource(view),
                              repeatCount: _repeatCount,
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum _LibraryMenuAction { broadcast, kiosk, diagnostics, licences, testTools }

class _SourceView {
  const _SourceView({required this.source, required this.clips});

  final SourceEntry source;
  final List<ClipEntry> clips;
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.view,
    required this.onPlay,
    required this.onBrowse,
    required this.onRemove,
    required this.repeatCount,
  });

  final _SourceView view;
  final void Function(
    List<ClipEntry> clips,
    int index,
    QueueMode mode,
    int repeatCount,
  )
  onPlay;
  final VoidCallback onBrowse;
  final VoidCallback onRemove;
  final int repeatCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    view.source.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Text('${view.clips.length} clips'),
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                  color: Theme.of(context).colorScheme.error,
                  tooltip: 'Remove source',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onBrowse,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Folders'),
                ),
                FilledButton.icon(
                  onPressed: view.clips.isEmpty
                      ? null
                      : () => onPlay(
                          view.clips,
                          0,
                          QueueMode.sequential,
                          repeatCount,
                        ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Play all'),
                ),
                OutlinedButton.icon(
                  onPressed: view.clips.isEmpty
                      ? null
                      : () => onPlay(
                          view.clips,
                          0,
                          QueueMode.shuffle,
                          repeatCount,
                        ),
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Shuffle'),
                ),
                OutlinedButton.icon(
                  onPressed: view.clips.isEmpty
                      ? null
                      : () => onPlay(
                          view.clips,
                          0,
                          QueueMode.folderShuffle,
                          repeatCount,
                        ),
                  icon: const Icon(Icons.shuffle_on),
                  label: const Text('Folder shuffle'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
