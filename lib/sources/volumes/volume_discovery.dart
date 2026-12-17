import 'package:path/path.dart' as p;

class VolumeInfo {
  const VolumeInfo({
    required this.path,
    required this.name,
    required this.kind,
  });

  final String path;
  final String name;
  final String kind;
}

class VolumeDiscovery {
  const VolumeDiscovery._();

  static const Set<String> ignoredMountPoints = {
    '/',
    '/boot',
    '/boot/efi',
    '/dev',
    '/proc',
    '/sys',
    '/run',
    '/tmp',
  };

  static List<VolumeInfo> fromMountInfo(String source) {
    final volumes = <VolumeInfo>[];
    for (final line in source.split('\n')) {
      final fields = line.trim().split(RegExp(r'\s+'));
      if (fields.length < 10) continue;
      final separator = fields.indexOf('-');
      if (separator < 0 || separator + 1 >= fields.length) continue;

      final mountPoint = _unescape(fields[4]);
      if (ignoredMountPoints.contains(mountPoint)) continue;
      if (!_isUserMount(mountPoint)) continue;

      volumes.add(
        VolumeInfo(
          path: mountPoint,
          name: p.basename(mountPoint),
          kind: fields[separator + 1],
        ),
      );
    }
    return volumes;
  }

  static List<VolumeInfo> fromWindowsDrives(Iterable<String> letters) {
    return [
      for (final letter in letters)
        VolumeInfo(path: '$letter:\\', name: '$letter:', kind: 'windows'),
    ];
  }

  static List<VolumeInfo> fromMacVolumes(Iterable<String> names) {
    return [
      for (final name in names)
        VolumeInfo(path: '/Volumes/$name', name: name, kind: 'macos'),
    ];
  }

  static bool _isUserMount(String path) {
    return path.startsWith('/media/') ||
        path.startsWith('/run/media/') ||
        path.startsWith('/mnt/');
  }

  static String _unescape(String value) {
    return value
        .replaceAll(r'\040', ' ')
        .replaceAll(r'\011', '\t')
        .replaceAll(r'\012', '\n')
        .replaceAll(r'\134', r'\');
  }
}
