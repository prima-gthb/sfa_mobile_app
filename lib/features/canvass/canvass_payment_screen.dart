import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/config_providers.dart';
import '../../core/models/billing.dart';
import '../../core/models/canvass.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_controls.dart';
import '../billing/billing_providers.dart';
import '../billing/transfer_proof_field.dart';
import '../sync/sync_controller.dart';
import 'canvass_providers.dart';

class CanvassPaymentScreen extends ConsumerStatefulWidget {
  const CanvassPaymentScreen({super.key});

  @override
  ConsumerState<CanvassPaymentScreen> createState() => _CanvassPaymentScreenState();
}

class _CanvassPaymentScreenState extends ConsumerState<CanvassPaymentScreen> {
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  String? _invoiceName;
  String? _mode;
  Uint8List? _proofBytes;
  bool _submitting = false;

  bool _requiresTransferProof(List<PaymentMode> modes, String? selected) {
    if (selected == null || selected.isEmpty) return false;
    final mode = modes.where((m) => m.modeOfPayment == selected).firstOrNull;
    if (mode == null) return true;
    return !mode.isCash;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  void _selectInvoice(CanvassInvoice invoice) {
    setState(() {
      _invoiceName = invoice.name;
      _amountController.text = formatRupiahInput(invoice.availableToPay);
    });
  }

  Future<void> _submit(
    CanvassSession session,
    CanvassInvoice invoice,
    List<PaymentMode> modes,
  ) async {
    if (_submitting) return;
    final amount = parseRupiahInput(_amountController.text);
    if (amount == null || amount <= 0) {
      _show('Jumlah pembayaran tidak valid.');
      return;
    }
    if (amount > invoice.availableToPay + 0.01) {
      _show(
        'Jumlah melebihi sisa yang dapat dibayar '
        '(${formatMoney(invoice.availableToPay, currency: 'IDR')}).',
      );
      return;
    }
    final mode = _mode ?? (modes.isNotEmpty ? modes.first.modeOfPayment : null);
    if (mode == null || mode.isEmpty) {
      _show('Pilih mode pembayaran.');
      return;
    }
    final needsProof = _requiresTransferProof(modes, mode);
    if (needsProof && _proofBytes == null) {
      _show('Foto bukti transfer wajib diambil.');
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Simpan Pembayaran Canvass?',
      message: 'Simpan pembayaran ${formatMoney(amount, currency: 'IDR')} '
          'untuk faktur ${invoice.name}?',
      confirmLabel: 'Simpan',
      confirmKey: const Key('confirmCanvassPaymentButton'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _submitting = true);
    try {
      final config = ref.read(sfaConfigProvider);
      String? deviceId;
      try {
        deviceId = await ref.read(deviceIdProvider.future);
      } catch (_) {}
      final uuid = const Uuid().v4();
      final outcome = await ref.read(canvassRepositoryProvider).createPayment(
        {
          'uuid': uuid,
          'customer': invoice.customer,
          'sales_invoice': invoice.name,
          'amount': amount,
          'mode_of_payment': mode,
          'reference_no': _referenceController.text.trim().isEmpty
              ? null
              : _referenceController.text.trim(),
          'session': session.name,
          'client_created_at': DateTime.now().toIso8601String(),
        },
        maxRetries: config.maxSyncRetries,
        deviceId: deviceId,
        photoBytes: needsProof ? _proofBytes : null,
        attachmentName: 'transfer_proof_$uuid.jpg',
      );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      if (!mounted) return;
      if (outcome.isSuccess) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassSessionDetailProvider(session.name));
        ref.invalidate(canvassHistoryProvider);
        final payment = outcome.payment;
        if (payment != null && (payment.receiptNo ?? '').isNotEmpty) {
          context.pushReplacement(
            '/payment-receipt/${Uri.encodeComponent(payment.name)}',
          );
        } else {
          _show(
            outcome.status == 'exists'
                ? 'Draft pembayaran sudah ada di server.'
                : 'Draft pembayaran canvass tersimpan.',
          );
          context.pop(true);
        }
      } else if (outcome.status == 'pending') {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassSessionDetailProvider(session.name));
        _show(
          outcome.message ??
              'Pembayaran tersimpan offline. Bukti bernomor tersedia setelah sinkron.',
        );
        context.pop(true);
      } else if (outcome.isReview) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassSessionDetailProvider(session.name));
        _show(
          outcome.message ??
              'Pembayaran melebihi sisa yang dapat dibayar dan ditandai Perlu Review.',
        );
        context.pop(true);
      } else {
        _show(outcome.message ?? 'Gagal menyimpan pembayaran canvass.');
      }
    } on ApiException catch (e) {
      if (mounted) _show(e.message);
    } catch (e) {
      if (mounted) _show(e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(canvassCurrentProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran Canvass')),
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
          final modesAsync = ref.watch(paymentModesProvider);
          return detailAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(canvassSessionDetailProvider(session.name)),
            ),
            data: (detail) {
              final invoices = detail.invoices
                  .where((inv) => inv.outstandingAmount > 0.01)
                  .toList();
              if (invoices.isEmpty) {
                return const ErrorView(
                  message: 'Tidak ada faktur canvass dengan outstanding pada sesi ini.',
                );
              }
              final selected = invoices.where((inv) => inv.name == _invoiceName).firstOrNull;
              if (selected == null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _invoiceName == null) _selectInvoice(invoices.first);
                });
              }
              return modesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorView(
                  message: e.toString(),
                  onRetry: () => ref.invalidate(paymentModesProvider),
                ),
                data: (modes) {
                  final effectiveMode = _mode ??
                      (modes.isNotEmpty ? modes.first.modeOfPayment : null);
                  final modeValue = modes.any(
                    (m) => m.modeOfPayment == effectiveMode,
                  )
                      ? effectiveMode
                      : null;
                  final needsProof = _requiresTransferProof(
                    modes,
                    modeValue,
                  );
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: selected?.name,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Faktur Canvass',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final invoice in invoices)
                            DropdownMenuItem(
                              value: invoice.name,
                              child: Text(
                                '${invoice.customerName ?? invoice.customer} • '
                                '${invoice.name} • ${formatMoney(invoice.outstandingAmount, currency: 'IDR')}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          final invoice = invoices.where((i) => i.name == value).firstOrNull;
                          if (invoice != null) _selectInvoice(invoice);
                        },
                      ),
                      const SizedBox(height: 12),
                      if (selected != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Outstanding ${formatMoney(selected.outstandingAmount, currency: 'IDR')}'
                            ' • Menunggu konfirmasi ${formatMoney(selected.pendingConfirmationAmount, currency: 'IDR')}'
                            ' • Sisa dapat dibayar ${formatMoney(selected.availableToPay, currency: 'IDR')}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      RupiahField(
                        controller: _amountController,
                        label: 'Jumlah Pembayaran',
                        textFieldKey: const Key('canvassPaymentAmountField'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: modeValue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Mode Pembayaran',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final mode in modes)
                            DropdownMenuItem(
                              value: mode.modeOfPayment,
                              child: Text(
                                mode.type == null
                                    ? mode.modeOfPayment
                                    : '${mode.modeOfPayment} (${mode.type})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(() => _mode = value),
                      ),
                      if (needsProof) ...[
                        const SizedBox(height: 12),
                        TransferProofField(
                          photo: _proofBytes,
                          onChanged: (value) =>
                              setState(() => _proofBytes = value),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _referenceController,
                        decoration: const InputDecoration(
                          labelText: 'No. Referensi (opsional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _submitting || selected == null
                            ? null
                            : () => _submit(session, selected, modes),
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(_submitting ? 'Menyimpan...' : 'Simpan Draft Pembayaran'),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Pembayaran dikonfirmasi (submit) oleh Accounts User.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
