import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config_providers.dart';
import 'location_repository.dart';
import 'location_tracking_controller.dart';
import '../../core/theme/app_tokens.dart';

class LocationConsentCard extends ConsumerWidget {
  const LocationConsentCard({super.key});

  Future<void> _giveConsent(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izinkan Pelacakan Lokasi?'),
        content: const Text(
          'SFA Mobile akan mencatat lokasi Anda hanya selama periode absen masuk '
          'sampai absen pulang. Saat pelacakan aktif, notifikasi foreground '
          'ditampilkan. Data lokasi dipakai untuk verifikasi kunjungan dan '
          'supervisi di Desk Frappe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirmLocationConsentButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(locationConsentProvider.notifier).giveConsent();
    if (!context.mounted) return;
    final state = ref.read(locationConsentProvider);
    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan persetujuan: ${state.error}'),
          backgroundColor: AppTokens.danger,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Persetujuan tersimpan. Pelacakan aktif saat Anda absen masuk.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(sfaConfigProvider);
    final consentAsync = ref.watch(locationConsentProvider);
    final tracking = ref.watch(locationTrackingControllerProvider);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: consentAsync.when(
          loading: () => const Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 8),
              Expanded(child: Text('Memuat status persetujuan lokasi...')),
            ],
          ),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status persetujuan lokasi gagal dimuat: $error'),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(locationConsentProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang'),
              ),
            ],
          ),
          data: (consent) {
            if (consent.given) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: AppTokens.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tracking.active
                              ? 'Pelacakan lokasi aktif (absen masuk s.d. pulang)'
                              : 'Persetujuan pelacakan lokasi aktif',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tracking.active
                        ? 'Notifikasi foreground tampil selama pelacakan. '
                              '${tracking.queuedPoints > 0 ? '${tracking.queuedPoints} titik masuk antrean sinkron.' : ''}'
                        : 'Lokasi hanya dicatat antara absen masuk dan absen pulang.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (tracking.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        tracking.error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        config.locationTrackingEnabled
                            ? 'Pelacakan lokasi belum diizinkan'
                            : 'Persetujuan pelacakan lokasi belum diberikan',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Berikan persetujuan agar lokasi dapat dicatat selama jam kerja '
                  '(absen masuk sampai absen pulang).',
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('giveLocationConsentButton'),
                    onPressed: () => _giveConsent(context, ref),
                    icon: const Icon(Icons.verified_user_outlined),
                    label: const Text('Setujui Pelacakan Lokasi'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
