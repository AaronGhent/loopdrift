import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../playback/queue/queue_builder.dart';
import 'folder_tree.dart';

class FolderScreen extends StatelessWidget {
  const FolderScreen({
    required this.title,
    required this.node,
    required this.onOpen,
    this.onPlayFolder,
    super.key,
  });

  final String title;
  final FolderNode<ClipEntry> node;
  final void Function(ClipEntry clip, List<ClipEntry> queue) onOpen;
  final void Function(List<ClipEntry> clips, QueueMode mode)? onPlayFolder;

  @override
  Widget build(BuildContext context) {
    final folders = node.children.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final clips = [...node.clips]..sort((a, b) => a.name.compareTo(b.name));
    final queue = node.allClips;

    if (folders.isEmpty && clips.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: Text('No clips or folders.')),
      );
    }

    final items = <Widget>[
      if (node.path.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(node.path, style: Theme.of(context).textTheme.bodySmall),
        ),
      if (onPlayFolder != null && queue.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => onPlayFolder!(queue, QueueMode.sequential),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play folder'),
              ),
              OutlinedButton.icon(
                onPressed: () => onPlayFolder!(queue, QueueMode.shuffle),
                icon: const Icon(Icons.shuffle),
                label: const Text('Shuffle folder'),
              ),
            ],
          ),
        ),
      if (folders.isNotEmpty || clips.isNotEmpty) const Divider(height: 1),
      for (final folder in folders)
        ListTile(
          leading: const Icon(Icons.folder),
          title: Text(folder.name),
          subtitle: Text('${folder.totalClipCount} clips'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FolderScreen(
                  title: folder.name,
                  node: folder,
                  onOpen: onOpen,
                  onPlayFolder: onPlayFolder,
                ),
              ),
            );
          },
        ),
      for (final clip in clips)
        ListTile(
          leading: const Icon(Icons.video_file),
          title: Text(clip.name),
          subtitle: Text(clip.relPath),
          trailing: clip.isHdr
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'HDR',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null,
          onTap: () => onOpen(clip, queue),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: Text('${queue.length} clips')),
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => items[index],
      ),
    );
  }
}
