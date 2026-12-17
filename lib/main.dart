import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

import 'app/loopdrift_app.dart';
import 'core/logging/runtime_log.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  RuntimeLog.instance.install();
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    try {
      await windowManager.ensureInitialized();
    } catch (_) {}
  }
  MediaKit.ensureInitialized();
  runApp(const ProviderScope(child: LoopdriftApp()));
}
