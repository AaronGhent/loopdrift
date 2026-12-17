import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/playback/hdr/hdr_classifier.dart';
import 'package:loopdrift/sources/probe/video_probe.dart';
import 'package:loopdrift/sources/saf/saf_importer.dart';
import 'package:loopdrift/sources/saf/saf_scanner.dart';

class _FakeSafSource implements SafTreeSource {
  _FakeSafSource({required this.tree, required this.files});

  final SafTree? tree;
  final List<SafFile> files;
  List<String>? videoExtensions;
  List<String>? systemDirectories;

  @override
  Future<SafTree?> pickTree() async => tree;

  @override
  Future<List<SafFile>> listTree(
    SafTree tree, {
    required List<String> videoExtensions,
    required List<String> systemDirectories,
  }) async {
    this.videoExtensions = videoExtensions;
    this.systemDirectories = systemDirectories;
    return files;
  }
}

class _FakeProbe extends VideoProbeService {
  _FakeProbe(this.result);

  final VideoProbeResult? result;
  int calls = 0;

  @override
  Future<VideoProbeResult?> probe(String uri) async {
    calls++;
    return result;
  }
}

void main() {
  late LoopdriftDatabase database;
  late LibraryRepository repository;

  setUp(() {
    database = LoopdriftDatabase.memory();
    repository = LibraryRepository(database);
  });

  tearDown(() => database.close());

  test('parses SAF tree and file rows', () {
    final tree = SafTree.fromMap({
      'uri':
          'content://com.android.externalstorage.documents/tree/primary%3AMovies',
      'name': 'Movies',
    });
    expect(tree.name, 'Movies');
    expect(tree.uri, contains('primary%3AMovies'));

    final file = SafFile.fromMap({
      'uri':
          'content://com.android.externalstorage.documents/document/primary%3AMovies%2Fclip.mp4',
      'name': 'clip.mp4',
      'relativePath': 'Sub/clip.mp4',
      'parentPath': 'Sub',
      'sizeBytes': 1024,
      'mtimeMs': 5000,
      'mimeType': 'video/mp4',
    });
    expect(file.name, 'clip.mp4');
    expect(file.relativePath, 'Sub/clip.mp4');
    expect(file.parentPath, 'Sub');
    expect(file.sizeBytes, 1024);
    expect(file.mtimeMs, 5000);
  });

  test('imports a SAF tree with probe metadata and scan counts', () async {
    final source = _FakeSafSource(
      tree: const SafTree(
        uri: 'content://tree/primary%3AMovies',
        name: 'Movies',
      ),
      files: const [
        SafFile(
          uri: 'content://doc/primary%3AMovies%2Fclip.mp4',
          name: 'clip.mp4',
          relativePath: 'clip.mp4',
          parentPath: '',
          sizeBytes: 1000,
          mtimeMs: 10,
        ),
        SafFile(
          uri: 'content://doc/primary%3AMovies%2FSub%2Fother.mkv',
          name: 'other.mkv',
          relativePath: 'Sub/other.mkv',
          parentPath: 'Sub',
          sizeBytes: 2000,
          mtimeMs: 20,
        ),
      ],
    );
    final probe = _FakeProbe(
      const VideoProbeResult(
        isHdr: true,
        transfer: ColorTransfer.pq,
        primaries: ColorPrimaries.bt2020,
        width: 3840,
        height: 2160,
        bitDepth: 10,
        codec: 'video/hevc',
      ),
    );
    final importer = SafImporter(
      repository: repository,
      source: source,
      probeService: probe,
      batchSize: 1,
    );

    final count = await importer.importTree();

    expect(count, 2);
    expect(source.videoExtensions, contains('mp4'));
    expect(source.systemDirectories, contains(r'$recycle.bin'));
    expect(probe.calls, 2);
    final sourceRow = await repository.sourceByKind('saf');
    expect(sourceRow?.name, 'Movies');
    expect(sourceRow?.clipCount, 2);
    final clips = await repository.clipsForSource(sourceRow!.id);
    expect(clips.map((clip) => clip.relPath), ['Sub/other.mkv', 'clip.mp4']);
    expect(clips.every((clip) => clip.isHdr), isTrue);
    expect(clips.every((clip) => clip.width == 3840), isTrue);
    expect(clips.first.key, 'saf:${sourceRow.id}/Sub/other.mkv');
    expect(clips.first.locator, contains('other.mkv'));
  });

  test('returns null when the picker is cancelled', () async {
    final source = _FakeSafSource(tree: null, files: const []);
    final importer = SafImporter(
      repository: repository,
      source: source,
      probeService: _FakeProbe(null),
    );

    expect(await importer.importTree(), isNull);
    expect(await repository.sourceCount(), 0);
  });
}
