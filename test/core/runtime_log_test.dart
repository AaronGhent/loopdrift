import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/core/logging/runtime_log.dart';

void main() {
  test('keeps the newest lines and caps the buffer', () {
    final log = RuntimeLog(maxLines: 3);
    log.add('one');
    log.add('two');
    log.add('three');
    log.add('four');

    expect(log.lines.length, 3);
    expect(log.text, isNot(contains('one')));
    expect(log.text, contains('two'));
    expect(log.text, contains('four'));
  });

  test('captures debugPrint output after install and restores it', () {
    final log = RuntimeLog();
    final previous = debugPrint;
    log.install();
    debugPrint('loopdrift runtime log test');
    log.uninstall();
    expect(log.text, contains('loopdrift runtime log test'));
    debugPrint = previous;
  });
}
