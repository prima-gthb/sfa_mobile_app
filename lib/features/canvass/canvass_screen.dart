import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/models/canvass.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_controls.dart';
import '../auth/auth_controller.dart';
import '../sync/sync_controller.dart';
import '../sync/sync_repository.dart';
import 'canvass_providers.dart';
import '../../core/theme/app_tokens.dart';

class CanvassScreen extends ConsumerStatefulWidget {
  const CanvassScreen({super.key});

  @override
  ConsumerState<CanvassScreen> createState() => _CanvassScreenState();
}

class _CanvassScreenState extends ConsumerState<CanvassScreen> {
  final _openingCashController = TextEditingController(text: formatRupiahInput(0));
  final _notesController = TextEditingController();
  String? _vehicleWarehouse;
  String? _openError;
  bool _busy = false;

  @override
  void dispose() {
    _openingCashController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _openSession() async {
    if (_busy) return;
    final warehouse = _vehicleWarehouse;
    if (warehouse == null || warehouse.isEmpty) {
      setState(() => _openError = 'Pilih gudang kendaraan.');
      return;
    }
    final cash = parseRupiahInput(_openingCashController.text);
    if (cash == null || cash < 0) {
      setState(() => _openError = 'Modal kas awal tidak valid.');
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Buka Sesi Canvass?',
      message: 'Buka sesi di $warehouse dengan modal kas awal '
          '${formatMoney(cash, currency: 'IDR')}?',
      confirmLabel: 'Buka Sesi',
      confirmKey: const Key('confirmOpenCanvassButton'),
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _openError = null;
    });
    try {
      final result = await ref.read(canvassRepositoryProvider).openSession({
        'uuid': const Uuid().v4(),
        'vehicle_warehouse': warehouse,
        'opening_cash': cash,
        'session_date': DateTime.now().toIso8601String().split('T').first,
        'notes': _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      });
      if (!mounted) return;
      if (result.isSuccess) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassHistoryProvider);
        _openingCashController.text = formatRupiahInput(0);
        _notesController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sesi ${result.session?.name ?? ''} dibuka.')),
        );
      } else {
        setState(() => _openError = result.message ?? 'Gagal membuka sesi canvass.');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _openError = e.message);
    } catch (e) {
      if (mounted) setState(() => _openError = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showSessionBlockers(List<SyncOutboxEntry> blockers) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sesi Belum Dapat Ditutup'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masih ada ${blockers.length} antrean sesi ini yang belum selesai. '
                'Sinkronkan ulang atau selesaikan transaksi yang ditolak melalui '
                'keputusan server (Perlu Review).',
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final entry in blockers)
                        Padding(
                          key: Key('sessionBlocker-${entry.opUuid}'),
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${entry.opType} • ${entry.status} • ${entry.opUuid}'
                            '${(entry.lastError ?? '').trim().isEmpty ? '' : '\n${entry.lastError}'}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _closeSession(CanvassSession session) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      SyncPushReport? report;
      try {
        report = await ref
            .read(syncControllerProvider.notifier)
            .syncNow(pull: false);
      } catch (_) {
        report = null;
      }
      if (!mounted) return;
      if (report == null) {
        _showMessage('Status antrean belum dapat dipastikan. Sesi tidak ditutup.');
        return;
      }
      List<SyncOutboxEntry> blockers;
      try {
        blockers = await ref
            .read(canvassRepositoryProvider)
            .sessionBlockers(session);
      } catch (_) {
        if (mounted) {
          _showMessage(
            'Status antrean belum dapat dipastikan. Sesi tidak ditutup.',
          );
        }
        return;
      }
      if (!mounted) return;
      if (blockers.isNotEmpty) {
        await _showSessionBlockers(blockers);
        return;
      }
      CanvassSession fresh;
      try {
        fresh = await ref
            .read(canvassRepositoryProvider)
            .sessionDetail(session.name);
      } catch (_) {
        if (mounted) {
          _showMessage(
            'Data sesi terbaru belum dapat dimuat. Sesi tidak ditutup.',
          );
        }
        return;
      }
      if (!mounted) return;
      if (!fresh.isOpen) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassHistoryProvider);
        _showMessage('Sesi ${fresh.name} sudah berstatus ${fresh.status}.');
        return;
      }
      final depositedController = TextEditingController(
        text: formatRupiahInput(fresh.cashExpected),
      );
      final refController = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Tutup Sesi Canvass'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Kas seharusnya: ${formatMoney(fresh.cashExpected, currency: 'IDR')}',
              ),
              const SizedBox(height: 8),
              RupiahField(
                controller: depositedController,
                label: 'Jumlah Setoran',
                textFieldKey: const Key('canvassDepositField'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: refController,
                decoration: const InputDecoration(
                  labelText: 'No. Referensi Setoran (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Tutup Sesi'),
            ),
          ],
        ),
      );
      final depositText = depositedController.text;
      final refText = refController.text.trim();
      depositedController.dispose();
      refController.dispose();
      if (confirmed != true || !mounted) return;
      final deposited = parseRupiahInput(depositText);
      if (deposited == null || deposited < 0) {
        _showMessage('Jumlah setoran tidak valid.');
        return;
      }
      final closeConfirmed = await showConfirmationDialog(
        context,
        title: 'Tutup Sesi Canvass?',
        message: 'Tutup sesi ${fresh.name} dengan setoran '
            '${formatMoney(deposited, currency: 'IDR')}?',
        confirmLabel: 'Tutup Sesi',
        confirmKey: const Key('confirmCloseCanvassButton'),
      );
      if (!closeConfirmed || !mounted) return;
      final deposits = deposited > 0
          ? [
              CanvassDeposit(
                depositDate: DateTime.now(),
                modeOfPayment: 'Cash',
                amount: deposited,
                referenceNo: refText.isEmpty ? null : refText,
              ),
            ]
          : const <CanvassDeposit>[];
      final result = await ref.read(canvassRepositoryProvider).closeSession(
            name: fresh.name,
            depositedAmount: deposited,
            deposits: deposits,
          );
      if (!mounted) return;
      if (result.isSuccess) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassHistoryProvider);
        ref.invalidate(canvassSessionDetailProvider);
        ref.invalidate(canvassVehicleStockProvider);
        _showMessage(
          'Sesi ditutup. Selisih kas: '
          '${formatMoney(result.session?.varianceAmount ?? 0, currency: 'IDR')}',
        );
      } else {
        _showMessage(result.message ?? 'Gagal menutup sesi.');
      }
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    } catch (e) {
      if (mounted) {
        _showMessage(
          'Status antrean belum dapat dipastikan. Sesi tidak ditutup.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(canvassCurrentProvider);
    ref.invalidate(canvassWarehousesProvider);
    ref.invalidate(canvassVehicleStockProvider);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).profile;
    final currentAsync = ref.watch(canvassCurrentProvider);
    final canCanvass = profile?.isCanvasser ?? false;
    final canStock = profile?.isStockUser ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Canvass'),
        actions: [
          IconButton(
            tooltip: 'Riwayat',
            onPressed: () => context.push('/canvass-history'),
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (!canCanvass && canStock)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: const Text('Muat / Retur Stok Canvass'),
                    subtitle: const Text('Kelola perpindahan stok gudang utama ↔ gudang kendaraan.'),
                    trailing: FilledButton(
                      onPressed: () => context.push('/canvass-stock'),
                      child: const Text('Buka'),
                    ),
                  ),
                ),
              ),
            if (!canCanvass)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Mode canvass hanya tersedia untuk role Canvasser.'),
              )
            else
              currentAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => ErrorView(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(canvassCurrentProvider),
                ),
                data: (session) {
                  if (session == null) {
                    return _OpenSessionForm(
                      openingCashController: _openingCashController,
                      notesController: _notesController,
                      vehicleWarehouse: _vehicleWarehouse,
                      error: _openError,
                      busy: _busy,
                      onWarehouseChanged: (value) => setState(() => _vehicleWarehouse = value),
                      onOpen: _openSession,
                    );
                  }
                  return _SessionContent(
                    session: session,
                    busy: _busy,
                    onClose: () => _closeSession(session),
                  );
                },
              ),
            if (canStock)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/canvass-stock'),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Muat / Retur Stok (Stock User)'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OpenSessionForm extends ConsumerWidget {
  const _OpenSessionForm({
    required this.openingCashController,
    required this.notesController,
    required this.vehicleWarehouse,
    required this.error,
    required this.busy,
    required this.onWarehouseChanged,
    required this.onOpen,
  });

  final TextEditingController openingCashController;
  final TextEditingController notesController;
  final String? vehicleWarehouse;
  final String? error;
  final bool busy;
  final ValueChanged<String?> onWarehouseChanged;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warehousesAsync = ref.watch(canvassWarehousesProvider);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: warehousesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(canvassWarehousesProvider),
            ),
            data: (warehouses) {
              final vehicles = warehouses.vehicleWarehouses;
              final selected = vehicles.any((w) => w.name == vehicleWarehouse)
                  ? vehicleWarehouse
                  : null;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buka Sesi Canvass',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  if (vehicles.isEmpty)
                    const Text(
                      'Tidak ada gudang kendaraan dalam izin Anda. Pastikan User Permission Warehouse gudang kendaraan sudah diatur.',
                      style: TextStyle(color: AppTokens.warning),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: selected,
                      decoration: const InputDecoration(
                        labelText: 'Gudang Kendaraan',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final wh in vehicles)
                          DropdownMenuItem(
                            value: wh.name,
                            child: Text(wh.warehouseName ?? wh.name),
                          ),
                      ],
                      onChanged: onWarehouseChanged,
                    ),
                  const SizedBox(height: 12),
                  RupiahField(
                    controller: openingCashController,
                    label: 'Modal Kas Awal',
                    textFieldKey: const Key('openingCashField'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(error!, style: const TextStyle(color: AppTokens.danger)),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: busy || vehicles.isEmpty ? null : onOpen,
                      icon: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow_outlined),
                      label: Text(busy ? 'Membuka...' : 'Buka Sesi'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SessionContent extends ConsumerWidget {
  const _SessionContent({
    required this.session,
    required this.busy,
    required this.onClose,
  });

  final CanvassSession session;
  final bool busy;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stockAsync = ref.watch(canvassVehicleStockProvider(session.name));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          session.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      const StatusChip(label: 'Open', color: AppTokens.success),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      session.vehicleWarehouseName ?? session.vehicleWarehouse ?? '-',
                      if (session.sessionDate != null) formatDate(session.sessionDate),
                    ].join(' • '),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _kv('Modal', formatMoney(session.openingCash, currency: 'IDR')),
                      _kv('Invoiced', formatMoney(session.totalInvoiced, currency: 'IDR')),
                      _kv('Collected', formatMoney(session.totalCollected, currency: 'IDR')),
                      _kv('Returns', formatMoney(session.totalReturns, currency: 'IDR')),
                      _kv('Kas Seharusnya', formatMoney(session.cashExpected, currency: 'IDR')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dokumen: ${session.invoiceCount} invoice • '
                    '${session.returnCount} retur • ${session.paymentCount} pembayaran',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (session.loadStockEntry != null)
                    Text(
                      'Muat stok: ${session.loadStockEntry}'
                      '${session.returnStockEntry != null ? ' • Retur stok: ${session.returnStockEntry}' : ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => context.push('/canvass-invoice'),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Jual (Invoice)'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/canvass-payment'),
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Pembayaran'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/canvass-return'),
                icon: const Icon(Icons.assignment_return_outlined),
                label: const Text('Retur'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : onClose,
                icon: const Icon(Icons.lock_outline),
                label: const Text('Tutup Sesi'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/canvass-history'),
                icon: const Icon(Icons.history),
                label: const Text('Riwayat'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Stok Gudang Kendaraan',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        stockAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(canvassVehicleStockProvider(session.name)),
          ),
          data: (result) {
            if (result.items.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Gudang kendaraan kosong.'),
              );
            }
            return Column(
              children: [
                for (final item in result.items)
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      dense: true,
                      title: Text(item.itemName ?? item.itemCode),
                      subtitle: Text(
                        '${item.itemCode} • ${formatQty(item.availableQty)} ${item.uom ?? ''} tersedia '
                        '(aktual ${formatQty(item.actualQty)})',
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _kv(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
