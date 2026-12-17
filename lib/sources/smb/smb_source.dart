import 'dart:convert';

class SmbSourceConfig {
  const SmbSourceConfig({
    required this.host,
    required this.share,
    this.user = '',
    this.seal = true,
    this.signing = true,
  });

  final String host;
  final String share;
  final String user;
  final bool seal;
  final bool signing;

  String get displayName => 'SMB $host/$share';

  Map<String, Object?> toJson() {
    return {
      'host': host,
      'share': share,
      'user': user,
      'seal': seal,
      'signing': signing,
    };
  }

  factory SmbSourceConfig.fromJson(String text) {
    final decoded = jsonDecode(text);
    if (decoded is! Map) {
      throw const FormatException('Invalid SMB source configuration.');
    }
    return SmbSourceConfig(
      host: decoded['host'] as String? ?? '',
      share: decoded['share'] as String? ?? '',
      user: decoded['user'] as String? ?? '',
      seal: decoded['seal'] as bool? ?? true,
      signing: decoded['signing'] as bool? ?? true,
    );
  }

  String secretKey(int sourceId) => passwordKey(sourceId);

  static String passwordKey(int sourceId) => 'smb:password:$sourceId';

  static String locatorPrefix(int sourceId) => 'smb://source/$sourceId/';

  static String locatorFor(int sourceId, String relativePath) {
    return '${locatorPrefix(sourceId)}$relativePath';
  }

  static SmbLocator? parseLocator(String locator) {
    const scheme = 'smb://source/';
    if (!locator.startsWith(scheme)) return null;
    final rest = locator.substring(scheme.length);
    final slash = rest.indexOf('/');
    if (slash <= 0) return null;
    final sourceId = int.tryParse(rest.substring(0, slash));
    if (sourceId == null) return null;
    return SmbLocator(
      sourceId: sourceId,
      relativePath: rest.substring(slash + 1),
    );
  }
}

class SmbLocator {
  const SmbLocator({required this.sourceId, required this.relativePath});

  final int sourceId;
  final String relativePath;
}
