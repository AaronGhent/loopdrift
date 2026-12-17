import 'dart:io';

import 'package:path/path.dart' as p;

class VariantResolver {
  const VariantResolver._();

  static String preferred(String locator) => resolve(locator) ?? locator;

  static String? resolve(String locator) {
    if (locator.startsWith('content://')) return null;
    final file = File(locator);
    if (!file.existsSync()) return null;

    final directory = file.parent.path;
    final name = p.basename(locator);
    final base = p.basenameWithoutExtension(locator);
    final candidates = [
      p.join(directory, '1080p', name),
      p.join(directory, '1080p', '$base.1080p.mp4'),
      p.join(directory, '$base.1080p.mp4'),
    ];
    for (final candidate in candidates) {
      if (File(candidate).existsSync()) return candidate;
    }
    return null;
  }
}
