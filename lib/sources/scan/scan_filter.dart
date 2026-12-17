class ScanFilter {
  const ScanFilter._();

  static const Set<String> videoExtensions = {
    'mp4',
    'm4v',
    'mkv',
    'webm',
    'mov',
    'avi',
    'wmv',
    'flv',
    'mpg',
    'mpeg',
    'm2ts',
    'mts',
    'ts',
    'ogv',
    '3gp',
    'vob',
    'divx',
    'asf',
    'rmvb',
    'rm',
    'f4v',
  };

  static const Set<String> systemDirectories = {
    '@eadir',
    '#recycle',
    r'$recycle.bin',
    'system volume information',
    '.trashes',
    '.spotlight-v100',
    'lost+found',
  };

  static bool isVideoFile(String name) {
    final lower = name.toLowerCase();
    if (lower.startsWith('._')) return false;
    final dot = lower.lastIndexOf('.');
    if (dot < 0 || dot == lower.length - 1) return false;
    return videoExtensions.contains(lower.substring(dot + 1));
  }

  static bool isSystemDirectory(String name) {
    final lower = name.toLowerCase();
    return name.startsWith('.') || systemDirectories.contains(lower);
  }
}
