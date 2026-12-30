import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config_providers.dart';
import '../../core/models/stock.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/barcode_scanner_screen.dart';
import '../../core/widgets/common.dart';
import 'stock_repository.dart';

class StockSearchScreen extends ConsumerStatefulWidget {
  const StockSearchScreen({
    super.key,
    this.customer,
    this.customerName,
    this.warehouse,
    this.pickMode = false,
  });

  final String? customer;
  final String? customerName;
  final String? warehouse;
  final bool pickMode;

  @override
  ConsumerState<StockSearchScreen> createState() => _StockSearchScreenState();
}

class _StockSearchScreenState extends ConsumerState<StockSearchScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  bool _loading = false;
  String? _error;
  String _query = '';
  bool _activeOnly = true;
  StockSearchResult? _result;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runSearch(''));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runSearch(value.trim());
    });
  }

  Future<void> _openScanner() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (!mounted || code == null || code.trim().isEmpty) return;
    _debounce?.cancel();
    final trimmed = code.trim();
    _searchController.value = TextEditingValue(
      text: trimmed,
      selection: TextSelection.collapsed(offset: trimmed.length),
    );
    setState(() {});
    await _runSearch(trimmed);
  }

  void _onActiveOnlyChanged(bool value) {
    if (value == _activeOnly) return;
    _debounce?.cancel();
    setState(() => _activeOnly = value);
    _runSearch(_searchController.text.trim());
  }

  Future<void> _runSearch(String term) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _query = term;
    });
    try {
      final result = await ref.read(stockRepositoryProvider).search(
            query: term,
            customer: widget.customer,
            warehouse: widget.warehouse,
            activeOnly: _activeOnly,
          );
      if (!mounted) return;
      setState(() => _result = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(sfaConfigProvider);
    final result = _result;
    final title = widget.pickMode ? 'Pilih Item' : 'Cek Stok';
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            if (widget.customerName != null)
              Text(
                widget.customerName!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (widget.warehouse != null)
              Text(
                widget.warehouse!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              key: const Key('stockSearchField'),
              controller: _searchController,
              onChanged: _onChanged,
              onSubmitted: (value) {
                _debounce?.cancel();
                _runSearch(value.trim());
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama, kode, atau pindai barcode',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onChanged('');
                        },
                      ),
                    IconButton(
                      key: const Key('stockScanButton'),
                      tooltip: 'Pindai barcode dengan kamera',
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: _openScanner,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SwitchListTile(
              key: const Key('stockActiveOnlySwitch'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Hanya produk aktif'),
              value: _activeOnly,
              onChanged: _onActiveOnlyChanged,
            ),
          ),
          if (widget.customer == null && widget.warehouse == null)
            const InfoBanner(
              text: 'Harga default (bukan harga khusus outlet). Buka dari outlet untuk harga sesuai outlet.',
              icon: Icons.storefront_outlined,
            ),
          if (result != null && result.fromCache)
            InfoBanner(
              text: 'Data offline — sinkron terakhir ${formatDateTime(result.syncedAt)}',
              icon: Icons.cloud_off_outlined,
            ),
          if (result != null &&
              result.fromCache &&
              result.isStale(config.offlineStockMaxAgeHours))
            InfoBanner(
              text: 'Data stok mungkin kedaluwarsa (lebih dari ${config.offlineStockMaxAgeHours} jam). Sinkron ulang saat online.',
              icon: Icons.warning_amber_rounded,
            ),
          if (_loading) const LinearProgressIndicator(),
          Expanded(child: _buildBody(result)),
        ],
      ),
    );
  }

  Widget _buildBody(StockSearchResult? result) {
    if (_error != null && result == null) {
      return ErrorView(message: _error!, onRetry: () => _runSearch(_query));
    }
    if (result == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (result.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _runSearch(_query),
        child: ListView(
          children: const [
            Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Item tidak ditemukan.')),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _runSearch(_query),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: result.items.length,
        itemBuilder: (context, index) {
          final item = result.items[index];
          return _StockItemTile(
            item: item,
            onTap: () => _onItemTap(item),
            pickMode: widget.pickMode,
          );
        },
      ),
    );
  }

  void _onItemTap(StockItem item) {
    if (widget.pickMode) {
      if (item.disabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item nonaktif tidak dapat ditambahkan.')),
        );
        return;
      }
      context.pop<StockItem>(item);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StockItemDetailSheet(
        initialItem: item,
        customer: widget.customer,
      ),
    );
  }
}

class _StockItemTile extends StatelessWidget {
  const _StockItemTile({
    required this.item,
    required this.onTap,
    required this.pickMode,
  });

  final StockItem item;
  final VoidCallback onTap;
  final bool pickMode;

  @override
  Widget build(BuildContext context) {
    final price = item.price;
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: const Icon(Icons.inventory_2_outlined),
        ),
        title: Text(
          item.itemName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              '${item.itemCode} • Tersedia ${formatQty(item.availableQty)} ${item.displayUom}',
            ),
            if (item.disabled) ...[
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: StatusChip(label: 'Nonaktif', color: Colors.red),
              ),
            ],
            if (price != null) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    formatMoney(price.rate, currency: price.currency),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  if (price.hasDiscount) ...[
                    const SizedBox(width: 6),
                    Text(
                      formatMoney(price.priceListRate, currency: price.currency),
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ] else
              const Text('Harga belum tersedia offline', style: TextStyle(fontSize: 12)),
            if (item.promo.hasPromo) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final rule in item.promo.rules)
                    StatusChip(
                      label: rule.description ??
                          rule.title ??
                          (rule.discountPercentage > 0
                              ? 'Promo ${formatPercent(rule.discountPercentage)}'
                              : 'Promo'),
                      color: Colors.deepOrange,
                    ),
                  if (item.promo.freeItems.isNotEmpty)
                    const StatusChip(label: 'Bonus item', color: Colors.purple),
                ],
              ),
            ],
          ],
        ),
        trailing: pickMode
            ? Icon(
                item.disabled ? Icons.block : Icons.add_circle_outline,
                color: item.disabled ? Colors.grey : null,
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}

class StockItemDetailSheet extends ConsumerStatefulWidget {
  const StockItemDetailSheet({
    super.key,
    required this.initialItem,
    this.customer,
  });

  final StockItem initialItem;
  final String? customer;

  @override
  ConsumerState<StockItemDetailSheet> createState() => _StockItemDetailSheetState();
}

class _StockItemDetailSheetState extends ConsumerState<StockItemDetailSheet> {
  late StockItem _item;
  late String _uom;
  double _qty = 1;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _item = widget.initialItem;
    _uom = _item.displayUom;
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated = await ref.read(stockRepositoryProvider).itemDetail(
            _item.itemCode,
            customer: widget.customer,
            qty: _qty,
            uom: _uom,
            activeOnly: !_item.disabled,
          );
      if (!mounted) return;
      setState(() {
        _item = updated;
        if (updated.displayUom.isNotEmpty) _uom = updated.displayUom;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final price = _item.price;
    final stock = _item.stock;
    final uoms = _item.uoms.isNotEmpty
        ? _item.uoms
        : [ItemUomInfo(uom: _item.displayUom, conversionFactor: 1)];
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _item.itemName,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                if (_item.disabled)
                  const StatusChip(label: 'Nonaktif', color: Colors.red),
              ],
            ),
            Text('${_item.itemCode} • ${_item.stockUom ?? '-'}'),
            if (_loading) const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _uom,
                    decoration: const InputDecoration(labelText: 'Satuan'),
                    items: [
                      for (final uom in uoms)
                        if (uom.uom.isNotEmpty)
                          DropdownMenuItem(
                            value: uom.uom,
                            child: Text(
                              '${uom.uom} (x${formatQty(uom.conversionFactor)})',
                            ),
                          ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _uom = value);
                      _refresh();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _qty <= 1
                            ? null
                            : () {
                                setState(() => _qty -= 1);
                                _refresh();
                              },
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Expanded(
                        child: Text(
                          formatQty(_qty),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() => _qty += 1);
                          _refresh();
                        },
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Harga', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    if (price != null) ...[
                      Row(
                        children: [
                          Text(
                            formatMoney(price.rate, currency: price.currency),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          if (price.hasDiscount) ...[
                            const SizedBox(width: 8),
                            Text(
                              formatMoney(price.priceListRate, currency: price.currency),
                              style: const TextStyle(decoration: TextDecoration.lineThrough),
                            ),
                          ],
                        ],
                      ),
                    ] else
                      Text(
                        _item.disabled
                            ? 'Harga tidak tersedia untuk item nonaktif'
                            : 'Harga belum tersedia offline',
                      ),
                    if (price != null && price.hasDiscount)
                      Text(
                        'Diskon ${formatPercent(price.discountPercentage)} '
                        '(${formatMoney(price.discountAmount, currency: price.currency)})',
                        style: const TextStyle(fontSize: 12, color: Colors.deepOrange),
                      ),
                    if (price != null && price.priceList != null)
                      Text(
                        'Price List: ${price.priceList}',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            if (_item.promo.hasPromo) ...[
              const SizedBox(height: 8),
              Card(
                color: Colors.deepOrange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.local_offer, size: 18, color: Colors.deepOrange.shade800),
                          const SizedBox(width: 6),
                          Text('Promo aktif', style: theme.textTheme.titleSmall),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (final rule in _item.promo.rules)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${rule.title ?? rule.name}'
                            '${rule.description != null ? ': ${rule.description}' : ''}'
                            '${rule.minQty != null ? ' (min ${formatQty(rule.minQty)} ${price?.uom ?? _uom})' : ''}'
                            '${rule.validUpto != null ? ' s/d ${rule.validUpto}' : ''}',
                          ),
                        ),
                      for (final free in _item.promo.freeItems)
                        Text(
                          '• Bonus ${free.itemName ?? free.itemCode} '
                          '${formatQty(free.qty)} ${free.uom ?? ''}',
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Stok per Gudang', style: theme.textTheme.titleSmall),
                    if (stock == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text('Data stok belum tersedia offline.'),
                      )
                    else ...[
                      const SizedBox(height: 4),
                      Text(
                        'Total tersedia ${formatQty(stock.availableInUom)} ${stock.uom ?? _item.displayUom} '
                        '(aktual ${formatQty(stock.actualQty)}, reserved ${formatQty(stock.reservedQty)})',
                        style: theme.textTheme.bodySmall,
                      ),
                      const Divider(),
                      for (final row in stock.byWarehouse)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(row.warehouseName),
                          subtitle: Text(
                            'Tersedia ${formatQty(row.availableInUom)} • '
                            'Aktual ${formatQty(row.actualQty)} • '
                            'Reserved ${formatQty(row.reservedQty)} ${stock.uom ?? ''}',
                          ),
                          trailing: row.isVehicle
                              ? const StatusChip(label: 'Kendaraan', color: Colors.blueGrey)
                              : null,
                        ),
                    ],
                  ],
                ),
              ),
            ),
            if (widget.customer != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Harga & promo dihitung server untuk outlet terpilih.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
