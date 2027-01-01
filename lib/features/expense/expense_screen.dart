import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/config_providers.dart';
import '../../core/models/expense.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../sync/sync_controller.dart';
import 'expense_providers.dart';
import '../../core/theme/app_tokens.dart';

class ExpenseScreen extends ConsumerStatefulWidget {
  const ExpenseScreen({super.key});

  @override
  ConsumerState<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends ConsumerState<ExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  final _remark = TextEditingController();
  String _uuid = const Uuid().v4();
  String? _expenseType;
  DateTime _expenseDate = expenseDateOnly(DateTime.now());
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _remark.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = expenseDateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate.isAfter(now) ? now : _expenseDate,
      firstDate: now.subtract(const Duration(days: 90)),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _expenseDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final type = _expenseType;
    if (type == null || type.isEmpty) {
      setState(() => _error = 'Jenis biaya wajib dipilih.');
      return;
    }
    final amount = parseRupiahInput(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Nominal biaya harus lebih dari 0.');
      return;
    }
    if (isExpenseDateInFuture(_expenseDate)) {
      setState(() => _error = 'Tanggal biaya tidak boleh di masa depan.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      String? deviceId;
      try {
        deviceId = await ref.read(deviceIdProvider.future);
      } catch (_) {}
      final result = await ref
          .read(expenseRepositoryProvider)
          .submitClaim(
            uuid: _uuid,
            expenseType: type,
            amount: amount,
            expenseDate: _expenseDate,
            description: _description.text,
            remark: _remark.text,
            maxRetries: ref.read(sfaConfigProvider).maxSyncRetries,
            deviceId: deviceId,
            appVersion: AppConfig.appVersion,
          );
      if (!mounted) return;
      if (result.isSynced) {
        await _showResultDialog(
          title: 'Pengajuan Terkirim',
          message:
              'Pengajuan biaya ${formatRupiah(amount)} tersimpan dan menunggu persetujuan supervisor di Desk.',
        );
        if (!mounted) return;
        _resetForm(keepType: true);
      } else if (result.isPending) {
        await _showResultDialog(
          title: 'Tersimpan Offline',
          message:
              result.message ??
              'Pengajuan biaya tersimpan di antrean offline dan akan dikirim saat koneksi tersedia.',
        );
        if (!mounted) return;
        _resetForm(keepType: true);
      } else {
        setState(() => _error = result.message ?? 'Pengajuan biaya gagal dikirim.');
      }
      if (!mounted) return;
      ref.invalidate(expenseClaimsProvider);
      await ref.read(syncControllerProvider.notifier).refreshCounts();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _resetForm({bool keepType = false}) {
    setState(() {
      _uuid = const Uuid().v4();
      _amount.clear();
      _description.clear();
      _remark.clear();
      _expenseDate = expenseDateOnly(DateTime.now());
      if (!keepType) _expenseType = null;
      _error = null;
    });
  }

  Future<void> _showResultDialog({
    required String title,
    required String message,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final optionsAsync = ref.watch(expenseOptionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Biaya Lapangan')),
      body: optionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(expenseOptionsProvider),
        ),
        data: (options) {
          if (_expenseType == null && options.expenseTypes.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() => _expenseType = options.expenseTypes.first.name);
              }
            });
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(expenseOptionsProvider);
              ref.invalidate(expenseClaimsProvider);
              await Future<void>.delayed(const Duration(milliseconds: 300));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Ajukan biaya operasional lapangan. Approval dilakukan supervisor di Desk Frappe.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          DropdownButtonFormField<String>(
                            key: const Key('expenseTypeField'),
                            initialValue: _expenseType,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Jenis Biaya *',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                            items: [
                              for (final type in options.expenseTypes)
                                DropdownMenuItem(
                                  value: type.name,
                                  child: Text(type.name),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _expenseType = value),
                            validator: (value) =>
                                (value == null || value.isEmpty)
                                    ? 'Jenis biaya wajib dipilih'
                                    : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('expenseAmountField'),
                            controller: _amount,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Nominal *',
                              prefixText: '${options.currency ?? 'Rp'} ',
                              prefixIcon: const Icon(Icons.payments_outlined),
                            ),
                            validator: (value) {
                              final parsed = parseRupiahInput(value ?? '');
                              if (parsed == null || parsed <= 0) {
                                return 'Nominal wajib diisi dan lebih dari 0';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            key: const Key('expenseDateField'),
                            onTap: _pickDate,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Tanggal Biaya *',
                                prefixIcon: Icon(Icons.event_outlined),
                              ),
                              child: Text(formatDate(_expenseDate)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('expenseDescriptionField'),
                            controller: _description,
                            maxLines: 2,
                            maxLength: 500,
                            decoration: const InputDecoration(
                              labelText: 'Keterangan',
                              prefixIcon: Icon(Icons.notes_outlined),
                            ),
                          ),
                          TextFormField(
                            key: const Key('expenseRemarkField'),
                            controller: _remark,
                            maxLines: 2,
                            maxLength: 500,
                            decoration: const InputDecoration(
                              labelText: 'Catatan Tambahan',
                              prefixIcon: Icon(Icons.comment_outlined),
                            ),
                          ),
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              key: const Key('expenseSubmitButton'),
                              onPressed: _submitting ? null : _submit,
                              icon: _submitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.send_outlined),
                              label: const Text('Kirim Pengajuan'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Riwayat Pengajuan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                _ClaimsSection(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ClaimsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claimsAsync = ref.watch(expenseClaimsProvider);
    return claimsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(8),
        child: Text(
          'Gagal memuat riwayat: $error',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
      data: (claims) {
        if (claims.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada pengajuan biaya.'),
            ),
          );
        }
        return Column(
          children: [
            for (final claim in claims)
              Card(
                child: ListTile(
                  leading: Icon(
                    claim.pendingSync
                        ? Icons.cloud_upload_outlined
                        : Icons.receipt_long_outlined,
                  ),
                  title: Text(
                    formatMoney(claim.totalClaimedAmount, currency: claim.currency),
                  ),
                  subtitle: Text(
                    [
                      formatDate(claim.postingDate),
                      if (claim.expenses.isNotEmpty)
                        claim.expenses.first.expenseType,
                      if (claim.remark != null) claim.remark!,
                    ].where((e) => e.trim().isNotEmpty).join(' • '),
                  ),
                  trailing: StatusChip(
                    label: claim.approvalStatus ?? claim.status ?? '-',
                    color: claim.pendingSync
                        ? AppTokens.warning
                        : claim.isApproved
                        ? AppTokens.success
                        : null,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
