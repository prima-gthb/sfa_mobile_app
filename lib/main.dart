import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/diagnostics/crash_logger.dart';
import 'core/storage/session_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sessionStore = SecureSessionStore();
  final supportDir = await getApplicationSupportDirectory();
  final crashLogger = CrashLogger(
    file: File(p.join(supportDir.path, 'diagnostics.log')),
  );
  await crashLogger.load();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    crashLogger.record(details.exception, details.stack, context: 'flutter');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    crashLogger.record(error, stack, context: 'platform');
    return true;
  };
  runZonedGuarded(
    () async {
      final database = await openAppDatabase(sessionStore);
      runApp(
        ProviderScope(
          overrides: [
            sessionStoreProvider.overrideWithValue(sessionStore),
            appDatabaseProvider.overrideWithValue(database),
            crashLoggerProvider.overrideWithValue(crashLogger),
          ],
          child: const SfaApp(),
        ),
      );
    },
    (error, stack) => crashLogger.record(error, stack, context: 'zone'),
  );
}
