import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/media/photo_service.dart';
import '../../core/theme/app_tokens.dart';

class TransferProofField extends ConsumerWidget {
  const TransferProofField({
    super.key,
    required this.photo,
    required this.onChanged,
  });

  final Uint8List? photo;
  final ValueChanged<Uint8List?> onChanged;

  Future<void> _capture(BuildContext context, WidgetRef ref) async {
    try {
      final bytes = await ref
          .read(photoServiceProvider)
          .takePhoto(frontCamera: false);
      if (bytes != null && bytes.isNotEmpty) onChanged(bytes);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto bukti transfer: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Foto Bukti Transfer *',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          'Wajib untuk pembayaran non-tunai. Simpan bukti transfer yang jelas.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (photo != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              photo!,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 90,
                alignment: Alignment.center,
                color: AppTokens.neutralSoft,
                child: const Text('Pratinjau foto tidak tersedia'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _capture(context, ref),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Ganti Foto'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => onChanged(null),
                child: const Text('Hapus'),
              ),
            ],
          ),
        ] else
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('transferProofButton'),
              onPressed: () => _capture(context, ref),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Ambil Foto Bukti Transfer'),
            ),
          ),
      ],
    );
  }
}
