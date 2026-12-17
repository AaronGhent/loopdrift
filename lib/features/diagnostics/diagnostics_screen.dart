import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/diagnostics/diagnostics_service.dart';
import '../../core/logging/runtime_log.dart';
import '../../core/security/secret_store.dart';
import '../../data/database_provider.dart';

class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  late final DiagnosticsService _service = DiagnosticsService(
    ref.read(libraryRepositoryProvider),
  );
  late Future<DiagnosticsReport> _report = _service.collect();
  String? _lastExport;
  String? _secretStatus;

  Future<void> _export() async {
    final log = RuntimeLog.instance.text;
    final file = await _service.export(log.isEmpty ? 'No log entries.' : log);
    if (!mounted) return;
    setState(() => _lastExport = file.path);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Exported ${file.path}')));
  }

  Future<void> _testSecretStore() async {
    const store = SecretStore();
    final key = 'diagnostics_${DateTime.now().microsecondsSinceEpoch}';
    try {
      await store.write(key, 'ok');
      final value = await store.read(key);
      await store.delete(key);
      if (!mounted) return;
      setState(() {
        _secretStatus = value == 'ok'
            ? 'Secret store ok.'
            : 'Secret store returned the wrong value.';
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() {
        _secretStatus = 'Secret store is unavailable on this platform.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _secretStatus = 'Secret store failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnostics'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _report = _service.collect()),
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: FutureBuilder<DiagnosticsReport>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final report = snapshot.data;
          if (report == null) {
            return const Center(child: Text('Diagnostics unavailable.'));
          }
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              SelectableText(report.toText()),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _export,
                icon: const Icon(Icons.download),
                label: const Text('Export redacted log'),
              ),
              if (_lastExport != null) ...[
                const SizedBox(height: 12),
                SelectableText('Last export: $_lastExport'),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _testSecretStore,
                icon: const Icon(Icons.key),
                label: const Text('Test secret store'),
              ),
              if (_secretStatus != null) ...[
                const SizedBox(height: 8),
                Text(_secretStatus!),
              ],
            ],
          );
        },
      ),
    );
  }
}
