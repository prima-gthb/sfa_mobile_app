import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/config_providers.dart';
import '../../core/models/billing.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_controls.dart';
import '../sync/sync_controller.dart';
import 'billing_providers.dart';
import 'transfer_proof_field.dart';

class PaymentDraftScreen extends ConsumerStatefulWidget {
  const PaymentDraftScreen({
    super.key,
    required this.invoice,
    required this.customer,
    this.customerName,
    this.outstanding = 0,
    this.available,
    this.pendingConfirmation = 0,
    this.dueDate,
    this.storeVisit,
  });

  final String invoice;
  final String customer;
  final String? customerName;
  final double outstanding;
  final double? available;
  final double pendingConfirmation;
  final DateTime? dueDate;
  final String? storeVisit;

  double get availableToPay {
    final value = available;
    if (value != null) return value < 0 ? 0 : value;
    final computed = outstanding - pendingConfirmation;
    return computed < 0 ? 0 : computed;
  }

  @override
  ConsumerState<PaymentDraftScreen> createState() => _PaymentDraftScreenState();
}

class _PaymentDraftScreenState extends ConsumerState<PaymentDraftScreen> {
  final _uuid = const Uuid().v4();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  final _remarksController = TextEditingController();
  String? _mode;
  Uint8List? _proofBytes;
  DateTime? _referenceDate;
  bool _submitting = false;

  bool _requiresTransferProof(List<PaymentMode> modes, String? selected) {
    if (selected == null || selected.isEmpty) return false;
    final mode = modes.where((m) => m.modeOfPayment == selected).firstOrNull;
    if (mode == null) return true;
    return !mode.isCash;
  }

  @override
  void initState() {
    super.initState();
    _amountController.text = formatRupiahInput(widget.availableToPay);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _referenceDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null && mounted) {
      setState(() => _referenceDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final amount = parseRupiahInput(_amountController.text);
    if (amount == null || amount <= 0) {
      _show('Jumlah pembayaran harus lebih dari 0.');
      return;
    }
    if (widget.outstanding > 0 && amount > widget.availableToPay + 0.01) {
      _show(
        'Jumlah melebihi sisa yang dapat dibayar '
        '(${formatMoney(widget.availableToPay, currency: 'IDR')}).',
      );
      return;
    }
    final modes =
        ref.read(paymentModesProvider).asData?.value ?? const <PaymentMode>[];
    final selectedMode = _mode ??
        (modes.isNotEmpty ? modes.first.modeOfPayment : null);
    if (selectedMode == null || selectedMode.isEmpty) {
      _show('Pilih mode pembayaran.');
      return;
    }
    final needsProof = _requiresTransferProof(modes, selectedMode);
    if (needsProof && _proofBytes == null) {
      _show('Foto bukti transfer wajib diambil.');
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Simpan Draft Pembayaran?',
      message: 'Simpan pembayaran ${formatMoney(amount, currency: 'IDR')} '
          'untuk faktur ${widget.invoice}?',
      confirmLabel: 'Simpan',
      confirmKey: const Key('confirmPaymentButton'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _submitting = true);
    final payload = <String, dynamic>{
      'uuid': _uuid,
      'customer': widget.customer,
      'sales_invoice': widget.invoice,
      'amount': amount,
      'mode_of_payment': selectedMode,
      'reference_no': _referenceController.text.trim().isEmpty
          ? null
          : _referenceController.text.trim(),
      'reference_date': _referenceDate?.toIso8601String().split('T').first,
      'remarks': _remarksController.text.trim().isEmpty
          ? null
          : _remarksController.text.trim(),
      'store_visit': widget.storeVisit,
      'client_created_at': DateTime.now().toIso8601String(),
    };
    try {
      final config = ref.read(sfaConfigProvider);
      String? deviceId;
      try {
        deviceId = await ref.read(deviceIdProvider.future);
      } catch (_) {}
      final outcome = await ref.read(billingRepositoryProvider).createDraft(
            payload,
            maxRetries: config.maxSyncRetries,
            deviceId: deviceId,
            photoBytes: needsProof ? _proofBytes : null,
            attachmentName: 'transfer_proof_$_uuid.jpg',
          );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      if (!mounted) return;
      if (outcome.isSynced) {
        final payment = outcome.payment;
        if (payment != null && (payment.receiptNo ?? '').isNotEmpty) {
          context.pushReplacement(
            '/payment-receipt/${Uri.encodeComponent(payment.name)}',
          );
        } else {
          _show(
            outcome.status == 'exists'
                ? 'Draft pembayaran sudah ada di server.'
                : 'Draft pembayaran tersimpan.',
          );
          Navigator.of(context).pop(true);
        }
      } else if (outcome.isPending) {
        _show(
          outcome.message ??
              'Draft pembayaran tersimpan offline dan menunggu sinkronisasi.',
        );
        Navigator.of(context).pop(true);
      } else if (outcome.isReview) {
        _show(
          outcome.message ??
              'Pembayaran melebihi sisa yang dapat dibayar dan ditandai Perlu Review.',
        );
        Navigator.of(context).pop(true);
      } else {
        _show(outcome.message ?? 'Gagal menyimpan draft pembayaran.');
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
    final modesAsync = ref.watch(paymentModesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Draft Pembayaran')),
      body: modesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(paymentModesProvider),
        ),
        data: (modes) {
          final selectedMode = _mode ?? (modes.isNotEmpty ? modes.first.modeOfPayment : null);
          final needsProof = _requiresTransferProof(modes, selectedMode);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.customerName ?? widget.customer,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text('Faktur: ${widget.invoice}'),
                      if (widget.dueDate != null)
                        Text('Jatuh tempo: ${formatDate(widget.dueDate)}'),
                      const SizedBox(height: 4),
                      Text(
                        'Outstanding: ${formatMoney(widget.outstanding, currency: 'IDR')}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (widget.pendingConfirmation > 0.01)
                        Text(
                          'Menunggu konfirmasi: ${formatMoney(widget.pendingConfirmation, currency: 'IDR')}',
                          style: const TextStyle(color: AppTokens.warning),
                        ),
                      Text(
                        'Sisa dapat dibayar: ${formatMoney(widget.availableToPay, currency: 'IDR')}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              RupiahField(
                controller: _amountController,
                label: 'Jumlah Pembayaran',
                textFieldKey: const Key('paymentAmountField'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: modes.any((m) => m.modeOfPayment == selectedMode)
                    ? selectedMode
                    : null,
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
                  onChanged: (value) => setState(() => _proofBytes = value),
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
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal Referensi (opsional)',
                    border: OutlineInputBorder(),
                  ),
                  child: Text(_referenceDate == null ? '-' : formatDate(_referenceDate)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _remarksController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_submitting ? 'Menyimpan...' : 'Simpan Draft Pembayaran'),
              ),
            ],
          );
        },
      ),
    );
  }
}
