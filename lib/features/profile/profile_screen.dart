import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/config_providers.dart';
import '../../core/db/app_database.dart';
import '../../core/providers.dart';
import '../auth/auth_controller.dart';
import '../sync/sync_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final profile = auth.profile;
    final theme = Theme.of(context);
    final initials = _initials(profile?.fullName ?? profile?.user ?? '?');

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTokens.primarySoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppTokens.primaryBorder),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppTokens.primaryDark,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            profile?.fullName ?? '-',
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
          ),
        ),
        Center(
          child: Text(profile?.user ?? '-', style: theme.textTheme.bodySmall),
        ),
        if (profile?.email != null)
          Center(
            child: Text(profile!.email!, style: theme.textTheme.bodySmall),
          ),
        if (profile != null && !profile.isSfaUser)
          const InfoBanner(
            text:
                'Akun ini belum ditautkan ke Employee untuk SFA. Hubungi admin bila fitur absensi/kunjungan ditolak.',
            icon: Icons.warning_amber_rounded,
            tone: AppStatusTone.warning,
          ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              _row('Role', profile?.roles.join(', ') ?? '-'),
              _row(
                'Employee',
                [
                  if (profile?.employeeNameDisplay != null)
                    profile!.employeeNameDisplay!,
                  if (profile?.employeeName != null)
                    '(${profile!.employeeName})',
                ].join(' '),
              ),
              _row('Sales Person', profile?.salesPerson ?? '-'),
              _row('Company', profile?.company ?? '-'),
              _row('Territory', (profile?.territories ?? const []).join(', ')),
              _row('Gudang', (profile?.warehouses ?? const []).join(', ')),
            ],
          ),
        ),
        Card(
          child: Column(
            children: [
              _row('Server', auth.serverUrl),
              _row('Map Provider', ref.watch(sfaConfigProvider).mapProvider),
              _row('Versi App', AppConfig.appVersion),
            ],
          ),
        ),
        if (auth.error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              auth.error!,
              style: TextStyle(color: theme.colorScheme.error),
              textAlign: TextAlign.center,
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: auth.busy
                      ? null
                      : () async {
                          await ref
                              .read(authControllerProvider.notifier)
                              .reloadProfile();
                          if (!context.mounted) return;
                          if (ref.read(authControllerProvider).error == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Profil diperbarui.'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat Ulang Profil'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTokens.dangerSoft,
                    foregroundColor: AppTokens.danger,
                    side: const BorderSide(color: AppTokens.dangerBorder),
                  ),
                  onPressed: () => _handleLogout(context, ref),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Keluar'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Widget _row(String label, String value) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          color: AppTokens.textMuted,
        ),
      ),
      subtitle: Text(
        value.trim().isEmpty ? '-' : value,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppTokens.text,
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final owner = ref.read(currentOwnerProvider);
    final db = ref.read(appDatabaseProvider);
    final active = owner == null ? 0 : await db.activeOutboxCount(owner);
    if (!context.mounted) return;
    if (active > 0) {
      final runSync = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Masih ada antrean sinkron'),
          content: Text(
            'Terdapat $active data yang belum tersinkron ke server. '
            'Sinkronkan terlebih dahulu sebelum keluar agar data tidak hilang.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('logoutSyncNowButton'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sinkron sekarang'),
            ),
          ],
        ),
      );
      if (runSync != true) return;
      await ref.read(syncControllerProvider.notifier).syncNow();
      final remaining = owner == null ? 0 : await db.activeOutboxCount(owner);
      if (!context.mounted) return;
      if (remaining > 0) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Sinkron belum selesai'),
            content: Text(
              'Masih ada $remaining antrean. Periksa tab Order, selesaikan konflik '
              'atau kegagalan, lalu coba keluar lagi.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
        return;
      }
      if (!context.mounted) return;
    }
    await _confirmLogout(context, ref);
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari aplikasi?'),
        content: const Text(
          'Cache data lokal akan dihapus setelah antrean kosong. '
          'Anda perlu login kembali untuk menggunakan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final loggedOut = await ref.read(authControllerProvider.notifier).logout();
    if (!loggedOut && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Masih ada antrean sinkron. Sinkronkan atau selesaikan antrean sebelum keluar.',
          ),
        ),
      );
    }
  }
}
