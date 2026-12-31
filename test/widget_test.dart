import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sfa_mobile/core/storage/session_store.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/auth/login_screen.dart';

void main() {
  testWidgets('LoginScreen menampilkan field server dan tombol login OAuth', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(MemorySessionStore()),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const LoginScreen()),
      ),
    );

    expect(find.byKey(const Key('serverUrlField')), findsOneWidget);
    expect(find.byKey(const Key('loginButton')), findsOneWidget);
    expect(find.text('Masuk dengan Frappe'), findsOneWidget);
    expect(find.text('SFA Mobile'), findsOneWidget);
    expect(find.text('Emulator Android: http://10.0.2.2:8001'), findsOneWidget);
  });
}
