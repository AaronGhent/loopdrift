import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class SecretStore {
  const SecretStore();

  static const MethodChannel _channel = MethodChannel(
    'nz.aghent.loopdrift/secret_store',
  );

  Future<void> write(String key, String value) async {
    try {
      await _channel.invokeMethod<void>('write', {'key': key, 'value': value});
    } on MissingPluginException {
      await _writeFallbackSecret(key, value);
    } on PlatformException {
      if (Platform.isAndroid) rethrow;
      await _writeFallbackSecret(key, value);
    }
  }

  Future<String?> read(String key) async {
    try {
      return await _channel.invokeMethod<String>('read', {'key': key});
    } on MissingPluginException {
      return _readFallbackSecret(key);
    } on PlatformException {
      if (Platform.isAndroid) rethrow;
      return _readFallbackSecret(key);
    }
  }

  Future<void> delete(String key) async {
    try {
      await _channel.invokeMethod<void>('delete', {'key': key});
    } on MissingPluginException {
      await _deleteFallbackSecret(key);
    } on PlatformException {
      if (Platform.isAndroid) rethrow;
      await _deleteFallbackSecret(key);
    }
  }

  Future<void> _writeFallbackSecret(String key, String value) async {
    final values = await _readFallback();
    values[key] = value;
    await _writeFallback(values);
  }

  Future<String?> _readFallbackSecret(String key) async {
    final values = await _readFallback();
    return values[key];
  }

  Future<void> _deleteFallbackSecret(String key) async {
    final values = await _readFallback();
    values.remove(key);
    await _writeFallback(values);
  }

  Future<Map<String, String>> _readFallback() async {
    final file = await _fallbackFile();
    if (!await file.exists()) return {};
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is String)
            entry.key as String: entry.value as String,
      };
    } on FormatException {
      return {};
    }
  }

  Future<void> _writeFallback(Map<String, String> values) async {
    final file = await _fallbackFile();
    if (!await file.exists()) {
      await file.create();
    }
    if (!Platform.isWindows) {
      // Restrict the file before any secret is written into it.
      final result = await Process.run('chmod', ['600', file.path]);
      if (result.exitCode != 0) {
        throw FileSystemException(
          'Cannot restrict the secrets file permissions.',
          file.path,
        );
      }
    }
    await file.writeAsString(jsonEncode(values));
  }

  Future<File> _fallbackFile() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return File(p.join(directory.path, 'secrets.json'));
  }
}
