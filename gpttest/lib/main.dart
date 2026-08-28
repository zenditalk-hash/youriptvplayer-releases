import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app/stream_forge_app.dart';
import 'services/diagnostics_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DiagnosticsService.instance.initialize();
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow(
      const WindowOptions(
        size: Size(1440, 900),
        minimumSize: Size(1040, 680),
        center: true,
        title: 'StreamForge',
        backgroundColor: Color(0xFF080A0F),
      ),
      () async => windowManager.show(),
    );
  }
  runApp(const ProviderScope(child: StreamForgeApp()));
}
