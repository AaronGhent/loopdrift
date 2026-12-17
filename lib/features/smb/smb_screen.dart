import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/security/secret_store.dart';
import '../../data/database_provider.dart';
import '../../sources/smb/smb_importer.dart';

class SmbScreen extends ConsumerStatefulWidget {
  const SmbScreen({super.key});

  @override
  ConsumerState<SmbScreen> createState() => _SmbScreenState();
}

class _SmbScreenState extends ConsumerState<SmbScreen> {
  final _host = TextEditingController();
  final _share = TextEditingController();
  final _user = TextEditingController();
  final _password = TextEditingController();
  bool _seal = true;
  bool _signing = true;
  bool _busy = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _loadSources();
  }

  Future<void> _loadSources() async {
    await ref.read(libraryRepositoryProvider).sources();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _host.dispose();
    _share.dispose();
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  SmbImporter get _importer => SmbImporter(
    repository: ref.read(libraryRepositoryProvider),
    secrets: const SecretStore(),
  );

  Future<void> _test() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final count = await _importer.testConnection(
        host: _host.text.trim(),
        share: _share.text.trim(),
        user: _user.text.trim(),
        password: _password.text,
        seal: _seal,
        signing: _signing,
      );
      if (!mounted) return;
      setState(() => _status = 'Connected. $count entries in share root.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Connection failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAndScan() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final count = await _importer.import(
        host: _host.text.trim(),
        share: _share.text.trim(),
        user: _user.text.trim(),
        password: _password.text,
        seal: _seal,
        signing: _signing,
      );
      if (!mounted) return;
      _password.clear();
      setState(() => _status = 'Imported $count clips.');
      await _loadSources();
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'SMB scan failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rescan(int sourceId) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final count = await _importer.rescan(sourceId);
      if (!mounted) return;
      setState(() => _status = 'Rescanned $count clips.');
      await _loadSources();
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'SMB rescan failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = ref.read(libraryRepositoryProvider).sourcesByKind('smb');
    return Scaffold(
      appBar: AppBar(title: const Text('SMB')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _host,
            decoration: const InputDecoration(
              labelText: 'Host',
              hintText: '192.168.1.10',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _share,
            decoration: const InputDecoration(labelText: 'Share'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _user,
            decoration: const InputDecoration(labelText: 'User'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _seal,
            onChanged: (value) => setState(() => _seal = value ?? false),
            title: const Text('Require SMB3 encryption'),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _signing,
            onChanged: (value) => setState(() => _signing = value ?? false),
            title: const Text('Require SMB signing'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton(
                onPressed: _busy ? null : _test,
                child: const Text('Test connection'),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _busy ? null : _saveAndScan,
                child: const Text('Save and scan'),
              ),
            ],
          ),
          if (_status != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_status!),
            ),
          const SizedBox(height: 16),
          Text(
            'Saved SMB sources',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          FutureBuilder(
            future: future,
            builder: (context, snapshot) {
              final sources = snapshot.data ?? const [];
              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }
              if (sources.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No SMB sources yet.'),
                );
              }
              return Column(
                children: [
                  for (final source in sources)
                    ListTile(
                      leading: const Icon(Icons.storage),
                      title: Text(source.name),
                      subtitle: Text(
                        '${source.status}, ${source.clipCount} clips',
                      ),
                      trailing: IconButton(
                        tooltip: 'Rescan',
                        onPressed: _busy ? null : () => _rescan(source.id),
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
