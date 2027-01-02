import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/diagnostics/crash_logger.dart';
import 'core/providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_controller.dart';
import 'features/location/location_tracking_host.dart';
import 'features/sync/sync_controller.dart';

class SfaApp extends ConsumerStatefulWidget {
  const SfaApp({super.key});

  @override
  ConsumerState<SfaApp> createState() => _SfaAppState();
}

class _SfaAppState extends ConsumerState<SfaApp> {
  StreamSubscription<Uri>? _linkSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _linkSubscription = AppLinks().uriLinkStream.listen((uri) {
      ref.read(authControllerProvider.notifier).handleRedirect(uri);
    });
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((result) => result != ConnectivityResult.none);
      if (online && ref.read(authControllerProvider).isLoggedIn) {
        unawaited(
          ref
              .read(authControllerProvider.notifier)
              .reloadProfile()
              .then((_) {
                if (ref.read(authControllerProvider).isLoggedIn) {
                  ref.read(syncControllerProvider.notifier).syncNow();
                }
              }),
        );
        _flushCrashLogs();
      }
    });
  }

  void _flushCrashLogs() {
    if (!ref.read(authControllerProvider).isLoggedIn) return;
    unawaited(
      ref.read(crashLoggerProvider).flush(ref.read(sfaApiProvider)),
    );
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.isLoggedIn && previous?.isLoggedIn != true) {
        _flushCrashLogs();
      }
    });
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
      builder: (context, child) =>
          LocationTrackingHost(child: child ?? const SizedBox.shrink()),
    );
  }
}
