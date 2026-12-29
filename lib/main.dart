import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/storage/session_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await openAppDatabase();
  runApp(
    ProviderScope(
      overrides: [
        sessionStoreProvider.overrideWithValue(SecureSessionStore()),
        appDatabaseProvider.overrideWithValue(database),
      ],
      child: const SfaApp(),
    ),
  );
}
