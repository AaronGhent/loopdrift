import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/core/security/secret_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('nz.aghent.loopdrift/secret_store');
  final values = <String, String>{};

  setUp(() {
    values.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = call.arguments as Map<Object?, Object?>;
          final key = args['key'] as String;
          if (call.method == 'write') {
            values[key] = args['value'] as String;
            return null;
          }
          if (call.method == 'read') return values[key];
          if (call.method == 'delete') {
            values.remove(key);
            return null;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('writes, reads, and deletes a secret', () async {
    const store = SecretStore();

    await store.write('token', 'value');
    expect(await store.read('token'), 'value');
    await store.delete('token');
    expect(await store.read('token'), isNull);
  });
}
