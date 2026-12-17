import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/library_repository.dart';
import '../logging/redactor.dart';

class DiagnosticsReport {
  const DiagnosticsReport({
    required this.sources,
    required this.clips,
    required this.hdrClips,
    required this.positions,
    required this.luts,
    required this.destinations,
    required this.hasQueueSnapshot,
    required this.generatedAt,
  });

  final int sources;
  final int clips;
  final int hdrClips;
  final int positions;
  final int luts;
  final int destinations;
  final bool hasQueueSnapshot;
  final String generatedAt;

  String toText() {
    return [
      'Loopdrift diagnostics',
      'generated: $generatedAt',
      'sources: $sources',
      'clips: $clips',
      'hdr clips: $hdrClips',
      'saved positions: $positions',
      'luts: $luts',
      'broadcast destinations: $destinations',
      'queue snapshot: ${hasQueueSnapshot ? 'yes' : 'no'}',
    ].join('\n');
  }
}

class DiagnosticsService {
  DiagnosticsService(this.repository);

  final LibraryRepository repository;

  Future<DiagnosticsReport> collect() async {
    return DiagnosticsReport(
      sources: await repository.sourceCount(),
      clips: await repository.clipCount(),
      hdrClips: await repository.hdrClipCount(),
      positions: await repository.positionCount(),
      luts: await repository.lutCount(),
      destinations: await repository.broadcastDestinationCount(),
      hasQueueSnapshot: await repository.loadQueueSnapshot() != null,
      generatedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  Future<File> export(String logText) async {
    final report = await collect();
    final directory = await getApplicationSupportDirectory();
    final file = File(
      p.join(
        directory.path,
        'loopdrift-diagnostics-${DateTime.now().millisecondsSinceEpoch}.txt',
      ),
    );
    await file.parent.create(recursive: true);
    await file.writeAsString(
      '${report.toText()}\n\nLog\n${Redactor.redact(logText)}\n',
    );
    return file;
  }
}
