import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../library/library_screen.dart';
import '../player/player_screen.dart';
import '../share/shared_media.dart';
import '../smb/smb_screen.dart';
import '../streams/stream_screen.dart';
import '../transition/native_single_player_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SharedMediaInbox _inbox = SharedMediaInbox();

  @override
  void initState() {
    super.initState();
    _inbox.listen(_openShared);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_takePending());
    });
  }

  Future<void> _takePending() async {
    final media = await _inbox.takePending();
    if (media != null) _openShared(media);
  }

  void _openShared(SharedMedia media) {
    if (!mounted) return;
    final clip = media.toPlaybackClip();
    final screen = Platform.isAndroid
        ? NativeSinglePlayerScreen(clip: clip)
        : PlayerScreen(clips: [clip]);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  void dispose() {
    _inbox.dispose();
    super.dispose();
  }

  void _openLibrary() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LibraryScreen()));
  }

  void _openStreams() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const StreamScreen()));
  }

  void _openSmb() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SmbScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Loopdrift', style: textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text(
                'Pick a source to start a queue.',
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 24,
                runSpacing: 24,
                children: [
                  SourceTile(
                    autofocus: true,
                    icon: Icons.folder_open,
                    label: 'Local and USB',
                    message: 'Browse local and USB folders.',
                    onActivate: _openLibrary,
                  ),
                  SourceTile(
                    icon: Icons.lan,
                    label: 'Network',
                    message: 'Browse SMB shares.',
                    onActivate: _openSmb,
                  ),
                  SourceTile(
                    icon: Icons.link,
                    label: 'Streams',
                    message: 'Enter a stream URL.',
                    onActivate: _openStreams,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SourceTile extends StatefulWidget {
  const SourceTile({
    required this.icon,
    required this.label,
    required this.message,
    this.onActivate,
    this.autofocus = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final String message;
  final VoidCallback? onActivate;
  final bool autofocus;

  @override
  State<SourceTile> createState() => _SourceTileState();
}

class _SourceTileState extends State<SourceTile> {
  bool _focused = false;

  void _activate() {
    final action = widget.onActivate;
    if (action != null) {
      action();
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(widget.message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FocusableActionDetector(
      autofocus: widget.autofocus,
      onFocusChange: (focused) => setState(() => _focused = focused),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _activate();
            return null;
          },
        ),
      },
      child: Material(
        color: _focused ? colors.primaryContainer : colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: _focused ? colors.primary : colors.outlineVariant,
            width: _focused ? 3 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _activate,
          child: SizedBox(
            width: 260,
            height: 160,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(widget.icon, size: 40),
                  Text(
                    widget.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
