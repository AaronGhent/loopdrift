class FolderNode<T> {
  FolderNode({required this.name, required this.path});

  final String name;
  final String path;
  final Map<String, FolderNode<T>> children = {};
  final List<T> clips = [];

  int get totalClipCount {
    var count = clips.length;
    for (final child in children.values) {
      count += child.totalClipCount;
    }
    return count;
  }

  List<T> get allClips {
    final result = <T>[];
    void visit(FolderNode<T> node) {
      result.addAll(node.clips);
      final sorted = node.children.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      for (final child in sorted) {
        visit(child);
      }
    }

    visit(this);
    return result;
  }
}

class FolderTreeBuilder {
  const FolderTreeBuilder._();

  static FolderNode<T> build<T>(
    List<T> items,
    String Function(T item) parentPathOf,
  ) {
    final root = FolderNode<T>(name: '', path: '');
    for (final item in items) {
      final segments = parentPathOf(item)
          .replaceAll('\\', '/')
          .split('/')
          .where((segment) => segment.isNotEmpty)
          .toList();
      var node = root;
      var path = '';
      for (final segment in segments) {
        path = path.isEmpty ? segment : '$path/$segment';
        node = node.children.putIfAbsent(
          segment,
          () => FolderNode<T>(name: segment, path: path),
        );
      }
      node.clips.add(item);
    }
    return root;
  }
}
