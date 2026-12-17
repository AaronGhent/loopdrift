import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'redactor.dart';

class RuntimeLog {
  RuntimeLog({this.maxLines = 500});

  static final RuntimeLog instance = RuntimeLog();

  final int maxLines;
  final ListQueue<String> _lines = ListQueue<String>();
  DebugPrintCallback? _previousPrint;
  FlutterExceptionHandler? _previousError;
  bool _installed = false;

  List<String> get lines => List.unmodifiable(_lines);

  String get text => _lines.join('\n');

  void add(String message) {
    final stamp = DateTime.now().toUtc().toIso8601String();
    _lines.addLast('$stamp ${Redactor.redact(message)}');
    while (_lines.length > maxLines) {
      _lines.removeFirst();
    }
  }

  void clear() => _lines.clear();

  void install() {
    if (_installed) return;
    _installed = true;
    _previousPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null) add(message);
      _previousPrint?.call(message, wrapWidth: wrapWidth);
    };
    _previousError = FlutterError.onError;
    FlutterError.onError = (details) {
      add(details.exceptionAsString());
      _previousError?.call(details);
    };
  }

  void uninstall() {
    if (!_installed) return;
    _installed = false;
    final previous = _previousPrint;
    if (previous != null) debugPrint = previous;
    _previousPrint = null;
    final previousError = _previousError;
    if (previousError != null) FlutterError.onError = previousError;
    _previousError = null;
  }
}
