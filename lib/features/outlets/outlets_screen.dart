import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config_providers.dart';
import '../../core/geo/location_service.dart';
import '../../core/map/map_service.dart';
import '../../core/models/outlet.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'outlet_providers.dart';
import 'outlet_repository.dart';

class OutletsScreen extends ConsumerStatefulWidget {
  const OutletsScreen({super.key});

  @override
  ConsumerState<OutletsScreen> createState() => _OutletsScreenState();
}

class _OutletsScreenState extends ConsumerState<OutletsScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _showMap = false;
  bool _nearbyBusy = false;
  List<Outlet>? _nearbyResults;
  DeviceLocation? _userLocation;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _query = value.trim();
        _nearbyResults = null;
      });
    });
  }

  Future<void> _findNearby() async {
    setState(() => _nearbyBusy = true);
    try {
      final location = await ref.read(locationServiceProvider).currentPosition();
      final outlets = await ref.read(outletRepositoryProvider).nearby(
            latitude: location.latitude,
            longitude: location.longitude,
          );
      if (!mounted) return;
      setState(() {
        _nearbyResults = outlets;
        _userLocation = location;
        _showMap = true;
      });
    } on LocationException catch (e) {
      _showMessage(e.message);
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage(e.toString());
    } finally {
      if (mounted) setState(() => _nearbyBusy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  void _openOutlet(Outlet outlet) {
    context.push('/outlet/${Uri.encodeComponent(outlet.name)}');
  }

  @override
  Widget build(BuildContext context) {
    final hasNearby = _nearbyResults != null;
    final asyncResult =
        hasNearby ? null : ref.watch(outletsQueryProvider(_query));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            key: const Key('outletSearchField'),
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari nama, kode, atau telepon outlet',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _nearbyBusy ? null : _findNearby,
                  icon: _nearbyBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: const Text('Terdekat'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.list),
                      label: Text('Daftar'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.map_outlined),
                      label: Text('Peta'),
                    ),
                  ],
                  selected: {_showMap},
                  onSelectionChanged: (selection) =>
                      setState(() => _showMap = selection.first),
                ),
              ),
              if (hasNearby) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Hapus hasil terdekat',
                  onPressed: () => setState(() => _nearbyResults = null),
                  icon: const Icon(Icons.filter_alt_off_outlined),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: hasNearby
              ? _buildData(
                  context,
                  OutletsResult(
                    outlets: _nearbyResults!,
                    syncedAt: DateTime.now(),
                  ),
                )
              : asyncResult!.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => ErrorView(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(outletsQueryProvider(_query)),
                  ),
                  data: (result) => _buildData(context, result),
                ),
        ),
      ],
    );
  }

  Widget _buildData(BuildContext context, OutletsResult result) {
    if (_showMap) {
      final config = ref.watch(sfaConfigProvider);
      final service = mapServiceFor(config);
      return Column(
        children: [
          if (result.fromCache)
            InfoBanner(
              text: 'Menampilkan cache — sinkron terakhir ${formatDateTime(result.syncedAt)}',
              icon: Icons.cloud_off_outlined,
            ),
          Expanded(
            child: service.build(
              context,
              MapViewData(
                outlets: result.outlets,
                userLatitude: _userLocation?.latitude,
                userLongitude: _userLocation?.longitude,
              ),
              onOutletTap: _openOutlet,
            ),
          ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        if (_nearbyResults != null) {
          await _findNearby();
        } else {
          ref.invalidate(outletsQueryProvider(_query));
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          if (result.fromCache)
            InfoBanner(
              text: 'Menampilkan cache — sinkron terakhir ${formatDateTime(result.syncedAt)}',
              icon: Icons.cloud_off_outlined,
            ),
          if (result.outlets.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Outlet tidak ditemukan.')),
            ),
          for (final outlet in result.outlets)
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.storefront)),
              title: Text(outlet.customerName),
              subtitle: Text(
                [
                  outlet.name,
                  if (outlet.territory != null) outlet.territory!,
                  if (outlet.city != null) outlet.city!,
                  if (outlet.distanceKm != null) formatDistanceKm(outlet.distanceKm),
                ].join(' • '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openOutlet(outlet),
            ),
        ],
      ),
    );
  }
}
