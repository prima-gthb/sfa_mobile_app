import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../../core/models/billing.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'billing_providers.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _onlyOverdue = false;
  bool _busy = false;

  Future<void> _refresh() async {
    ref.invalidate(billingOutstandingProvider);
    ref.invalidate(paymentDraftsProvider);
  }

  Future<void> _submitPayment(PaymentEntryDraft payment) async {
    if (_busy) return;
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Konfirmasi Pembayaran?',
      message:
          'Konfirmasi pembayaran '
          '${formatMoney(payment.receivedAmount, currency: 'IDR')} untuk '
          '${payment.customerName ?? payment.customer}?',
      confirmLabel: 'Konfirmasi',
      confirmKey: const Key('confirmSubmitPaymentButton'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final outcome = await ref
          .read(billingRepositoryProvider)
          .submitPayment(name: payment.name);
      if (!mounted) return;
      if (outcome.isSynced) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pembayaran dikonfirmasi.')),
        );
        ref.invalidate(billingOutstandingProvider);
        ref.invalidate(paymentDraftsProvider);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(outcome.message ?? 'Gagal konfirmasi pembayaran.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final outstandingAsync = ref.watch(
      billingOutstandingProvider(_onlyOverdue),
    );
    final profile = ref.watch(authControllerProvider).profile;
    final canSubmit = profile?.isAccountsUser ?? false;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Penagihan'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Faktur Jatuh Tempo'),
              Tab(text: 'Draft Pembayaran'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  outstandingAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => ErrorView(
                      message: error.toString(),
                      onRetry: () => ref.invalidate(billingOutstandingProvider),
                    ),
                    data: (result) => _OutstandingContent(
                      result: result,
                      onlyOverdue: _onlyOverdue,
                      onToggleOverdue: (value) =>
                          setState(() => _onlyOverdue = value),
                    ),
                  ),
                ],
              ),
            ),
            _PaymentDraftsTab(
              canSubmit: canSubmit,
              busy: _busy,
              onSubmit: _submitPayment,
            ),
          ],
        ),
      ),
    );
  }
}

class _OutstandingContent extends StatelessWidget {
  const _OutstandingContent({
    required this.result,
    required this.onlyOverdue,
    required this.onToggleOverdue,
  });

  final BillingOutstandingResult result;
  final bool onlyOverdue;
  final ValueChanged<bool> onToggleOverdue;

  @override
  Widget build(BuildContext context) {
    final summary = result.summary;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: MetricGrid(
            items: [
              (
                'Total Piutang',
                formatMoney(summary.totalOutstanding, currency: 'IDR'),
                '${summary.count} faktur',
                Icons.account_balance_wallet_outlined,
                null,
              ),
              (
                'Jatuh Tempo',
                formatMoney(summary.overdueOutstanding, currency: 'IDR'),
                '${summary.overdueCount} faktur',
                Icons.warning_amber_rounded,
                Colors.redAccent,
              ),
            ],
          ),
        ),
        SwitchListTile(
          value: onlyOverdue,
          onChanged: onToggleOverdue,
          title: const Text('Hanya faktur jatuh tempo'),
          dense: true,
        ),
        if (result.invoices.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Tidak ada faktur piutang.'),
          ),
        for (final invoice in result.invoices) _InvoiceCard(invoice: invoice),
      ],
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice});

  final OutstandingInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final color = invoice.isOverdue ? Colors.redAccent : Colors.orange;
    final theme = Theme.of(context);
    void open() {
      final query = {
        'invoice': invoice.name,
        'customer': invoice.customer,
        'name': invoice.customerName ?? invoice.customer,
        'amount': invoice.outstandingAmount.toStringAsFixed(2),
        'due': invoice.dueDate?.toIso8601String().split('T').first ?? '',
      };
      context.push(
        Uri(path: '/payment-draft', queryParameters: query).toString(),
      );
    }

    return Card(
      child: InkWell(
        onTap: invoice.isReturn ? null : open,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: const Icon(Icons.receipt_long_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      invoice.customerName ?? invoice.customer,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                [
                  invoice.name,
                  'Jatuh tempo ${formatDate(invoice.dueDate)}',
                  if (invoice.isOverdue) 'Lewat ${invoice.daysOverdue} hari',
                  if (invoice.postingDate != null)
                    'Tanggal ${formatDate(invoice.postingDate)}',
                ].join(' • '),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(
                            invoice.outstandingAmount,
                            currency: invoice.currency,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(
                    label: invoice.isOverdue
                        ? 'Jatuh tempo'
                        : (invoice.status ?? 'Unpaid'),
                    color: color,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentDraftsTab extends ConsumerWidget {
  const _PaymentDraftsTab({
    required this.canSubmit,
    required this.busy,
    required this.onSubmit,
  });

  final bool canSubmit;
  final bool busy;
  final Future<void> Function(PaymentEntryDraft payment) onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftsAsync = ref.watch(paymentDraftsProvider(''));
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(paymentDraftsProvider);
        ref.invalidate(billingOutstandingProvider);
      },
      child: draftsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            ErrorView(
              message: error.toString(),
              onRetry: () => ref.invalidate(paymentDraftsProvider),
            ),
          ],
        ),
        data: (payments) {
          if (payments.isEmpty) {
            return ListView(
              children: const [
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Belum ada draft pembayaran.'),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (final payment in payments)
                _PaymentDraftCard(
                  payment: payment,
                  canSubmit: canSubmit,
                  busy: busy,
                  onSubmit: onSubmit,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PaymentDraftCard extends StatelessWidget {
  const _PaymentDraftCard({
    required this.payment,
    required this.canSubmit,
    required this.busy,
    required this.onSubmit,
  });

  final PaymentEntryDraft payment;
  final bool canSubmit;
  final bool busy;
  final Future<void> Function(PaymentEntryDraft payment) onSubmit;

  @override
  Widget build(BuildContext context) {
    final color = payment.isSubmitted ? Colors.green : Colors.blueGrey;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    payment.customerName ?? payment.customer,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                StatusChip(
                  label: payment.isSubmitted ? 'Terkonfirmasi' : 'Draft',
                  color: color,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                payment.name,
                formatMoney(payment.receivedAmount, currency: 'IDR'),
                if (payment.modeOfPayment != null) payment.modeOfPayment!,
                if (payment.postingDate != null)
                  formatDate(payment.postingDate),
              ].join(' • '),
            ),
            if (payment.references.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  payment.references
                      .map(
                        (ref) =>
                            '${ref.referenceName} (${formatMoney(ref.allocatedAmount, currency: 'IDR')})',
                      )
                      .join(', '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (payment.referenceNo != null || payment.remarks != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  [
                    if (payment.referenceNo != null)
                      'Ref: ${payment.referenceNo}',
                    if (payment.remarks != null) payment.remarks!,
                  ].join(' • '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (payment.isDraft && canSubmit)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: busy ? null : () => onSubmit(payment),
                    icon: const Icon(Icons.verified_outlined),
                    label: const Text('Konfirmasi Pembayaran'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
