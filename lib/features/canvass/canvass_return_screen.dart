import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/config_providers.dart';
import '../../core/models/canvass.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_controls.dart';
import '../sync/sync_controller.dart';
import 'canvass_providers.dart';

class CanvassReturnScreen extends ConsumerStatefulWidget {
  const CanvassReturnScreen({super.key});

  @override
  ConsumerState<CanvassReturnScreen> createState() => _CanvassReturnScreenState();
}

class _CanvassReturnScreenState extends ConsumerState<CanvassReturnScreen> {
  String? _invoiceName;

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(canvassCurrentProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Retur Canvass')),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          message: e.toString(),
          onRetry: () => ref.invalidate(canvassCurrentProvider),
        ),
        data: (session) {
          if (session == null) {
            return const ErrorView(
              message: 'Tidak ada sesi canvass Open. Buka sesi terlebih dahulu.',
            );
          }
          final detailAsync = ref.watch(canvassSessionDetailProvider(session.name));
          return detailAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(canvassSessionDetailProvider(session.name)),
            ),
            data: (detail) {
              final invoices = detail.invoices;
              if (invoices.isEmpty) {
                return const ErrorView(
                  message: 'Belum ada faktur canvass yang dapat diretur pada sesi ini.',
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const InfoBanner(
                    text:
                        'Retur wajib disetujui Sales Manager lalu diterima gudang sebelum stok dan nota kredit diproses.',
                    icon: Icons.fact_check_outlined,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: invoices.any((i) => i.name == _invoiceName)
                        ? _invoiceName
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Faktur Asal',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final invoice in invoices)
                        DropdownMenuItem(
                          value: invoice.name,
                          child: Text(
                            '${invoice.customerName ?? invoice.customer} • '
                            '${invoice.name} • ${formatMoney(invoice.grandTotal, currency: 'IDR')}',
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _invoiceName = value),
                  ),
                  const SizedBox(height: 12),
                  if (_invoiceName == null)
                    const Text('Pilih faktur asal untuk melihat item yang dapat diretur.')
                  else
                    _ReturnItemsForm(
                      key: ValueKey(_invoiceName),
                      invoiceName: _invoiceName!,
                      sessionName: session.name,
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ReturnItemsForm extends ConsumerStatefulWidget {
  const _ReturnItemsForm({
    super.key,
    required this.invoiceName,
    required this.sessionName,
  });

  final String invoiceName;
  final String sessionName;

  @override
  ConsumerState<_ReturnItemsForm> createState() => _ReturnItemsFormState();
}

class _ReturnItemsFormState extends ConsumerState<_ReturnItemsForm> {
  final Map<String, TextEditingController> _controllers = {};
  bool _submitting = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _ensureControllers(CanvassInvoice invoice) {
    for (final item in invoice.items) {
      final key = '${item.itemCode}|${item.uom ?? ''}';
      _controllers.putIfAbsent(
        key,
        () => TextEditingController(text: formatQty(item.qty.abs())),
      );
    }
  }

  Future<void> _submit(CanvassInvoice invoice) async {
    if (_submitting) return;
    final items = <Map<String, dynamic>>[];
    for (final item in invoice.items) {
      final key = '${item.itemCode}|${item.uom ?? ''}';
      final qty = double.tryParse(
        (_controllers[key]?.text ?? '').trim().replaceAll(',', '.'),
      );
      if (qty != null && qty > 0) {
        items.add({
          'item_code': item.itemCode,
          'qty': qty,
          if (item.uom != null) 'uom': item.uom,
        });
      }
    }
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi minimal satu qty retur.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final config = ref.read(sfaConfigProvider);
      String? deviceId;
      try {
        deviceId = await ref.read(deviceIdProvider.future);
      } catch (_) {}
      final outcome = await ref.read(canvassRepositoryProvider).createReturn(
        {
          'uuid': const Uuid().v4(),
          'return_against': invoice.name,
          'items': items,
          'session': widget.sessionName,
          'client_created_at': DateTime.now().toIso8601String(),
        },
        maxRetries: config.maxSyncRetries,
        deviceId: deviceId,
      );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      if (!mounted) return;
      if (outcome.isSuccess && outcome.invoice != null) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassVehicleStockProvider);
        ref.invalidate(canvassSessionDetailProvider(widget.sessionName));
        ref.invalidate(canvassHistoryProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Retur ${outcome.invoice!.name} diajukan dan menunggu persetujuan Sales Manager.',
            ),
          ),
        );
        context.pop(true);
      } else if (outcome.status == 'pending') {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassHistoryProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.message ?? 'Retur canvass tersimpan offline dan akan disinkronkan.',
            ),
          ),
        );
        context.pop(true);
      } else if (outcome.isReview) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassHistoryProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.message ??
                  'Nota retur canvass ditolak server dan ditandai Perlu Review untuk supervisor.',
            ),
          ),
        );
        context.pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(outcome.message ?? 'Gagal membuat retur canvass.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(canvassInvoiceDetailProvider(widget.invoiceName));
    return detailAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        message: e.toString(),
        onRetry: () => ref.invalidate(canvassInvoiceDetailProvider(widget.invoiceName)),
      ),
      data: (invoice) {
        _ensureControllers(invoice);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in invoice.items)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.itemName ?? item.itemCode,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatQty(item.qty)} ${item.uom ?? ''} x '
                        '${formatMoney(item.rate, currency: 'IDR')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      QtyStepper(
                        controller: _controllers['${item.itemCode}|${item.uom ?? ''}']!,
                        min: 0,
                        label: 'Qty retur',
                        textFieldKey: ValueKey(
                          'return-qty-${item.itemCode}-${item.uom ?? ''}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _submitting ? null : () => _submit(invoice),
              icon: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.assignment_return_outlined),
              label: Text(_submitting ? 'Menyimpan...' : 'Ajukan Retur Canvass'),
            ),
          ],
        );
      },
    );
  }
}
