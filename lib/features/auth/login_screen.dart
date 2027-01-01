import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: ref.read(authControllerProvider).serverUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    final busy = auth.busy || auth.isAuthorizing;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppTokens.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTokens.primaryBorder),
                      ),
                      child: const Icon(
                        Icons.storefront_outlined,
                        size: 28,
                        color: AppTokens.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppConfig.appName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sales Force Automation untuk distributor',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            key: const Key('serverUrlField'),
                            controller: _urlController,
                            enabled: !busy,
                            keyboardType: TextInputType.url,
                            autocorrect: false,
                            decoration: InputDecoration(
                              labelText: 'URL Server Frappe',
                              hintText: AppConfig.serverUrlHint,
                              prefixIcon: const Icon(Icons.dns_outlined),
                              helperText: AppConfig.serverUrlHelperText,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (auth.isAuthorizing) ...[
                            const LinearProgressIndicator(minHeight: 3),
                            const SizedBox(height: 12),
                            const Text(
                              'Menunggu otorisasi di browser...\nSetelah login, Anda akan dikembalikan ke aplikasi.',
                              textAlign: TextAlign.center,
                            ),
                          ] else
                            FilledButton.icon(
                              key: const Key('loginButton'),
                              onPressed: auth.busy
                                  ? null
                                  : () => ref
                                        .read(authControllerProvider.notifier)
                                        .beginLogin(_urlController.text),
                              icon: auth.busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.login, size: 18),
                              label: Text(
                                auth.busy
                                    ? 'Menghubungi server...'
                                    : 'Masuk dengan Frappe',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (auth.error != null) ...[
                    const SizedBox(height: 10),
                    InfoBanner(
                      text: auth.error!,
                      icon: Icons.error_outline,
                      tone: AppStatusTone.danger,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Login aman OAuth2 + PKCE (S256)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Client ID: ${AppConfig.oauthClientId}\n'
                            'Redirect URI: ${AppConfig.oauthRedirectUri}\n'
                            'Scope: ${AppConfig.oauthScopes.join(', ')}',
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.45,
                              color: AppTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}