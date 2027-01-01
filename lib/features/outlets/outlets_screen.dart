import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config_providers.dart';
import '../../core/geo/location_service.dart';
import '../../core/map/map_service.dart';
import '../../core/models/outlet.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'outlet_providers.dart';
import 'outlet_repository.dart';

class OutletsScreen extends ConsumerStatefulWidget {
  const OutletsScreen({super.key});

  @override
  ConsumerState<OutletsScreen> createState() => _OutletsScreenState();
}

class _OutletsScreenState extends ConsumerState<OutletsScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );
  Timer? _debounce;
  String _query = '';
  bool _nearbyActive = false;
  bool _nearbyBusy = false;
  List<Outlet>? _nearbyResults;
  String? _nearbyError;
  bool _nearbyErrorIsLocation = false;
  DeviceLocation? _userLocation;
  DeviceLocation? _mapCenter;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _query = value.trim();
      });
    });
  }

  Future<void> _findNearby() async {
    setState(() {
      _nearbyBusy = true;
      _nearbyActive = true;
      _nearbyError = null;
      _nearbyErrorIsLocation = false;
    });
    try {
      final location = await ref
          .read(locationServiceProvider)
          .currentPosition();
      final outlets = await ref
          .read(outletRepositoryProvider)
          .nearby(latitude: location.latitude, longitude: location.longitude);
      if (!mounted) return;
      setState(() {
        _nearbyResults = outlets;
        _userLocation = location;
        _mapCenter = location;
      });
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _nearbyResults = null;
        _nearbyError = e.message;
        _nearbyErrorIsLocation = true;
      });
      _showMessage(e.message);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _nearbyResults = null;
        _nearbyError = e.message;
        _nearbyErrorIsLocation = false;
      });
      _showMessage(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _nearbyResults = null;
        _nearbyError = e.toString();
        _nearbyErrorIsLocation = false;
      });
      _showMessage(e.toString());
    } finally {
      if (mounted) setState(() => _nearbyBusy = false);
    }
  }

  void _clearNearby() {
    setState(() {
      _nearbyActive = false;
      _nearbyResults = null;
      _nearbyError = null;
      _nearbyErrorIsLocation = false;
    });
  }

  Future<void> _locateMe() async {
    try {
      final location = await ref
          .read(locationServiceProvider)
          .currentPosition();
      if (!mounted) return;
      setState(() {
        _userLocation = location;
        _mapCenter = location;
        _nearbyError = null;
      });
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _nearbyError = e.message;
        _nearbyErrorIsLocation = true;
      });
      _showMessage(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _nearbyError = e.toString();
        _nearbyErrorIsLocation = false;
      });
      _showMessage(e.toString());
    }
  }

  Future<void> _refresh() async {
    if (_nearbyActive) {
      await _findNearby();
      return;
    }
    ref.invalidate(outletsQueryProvider(_query));
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTokens.danger),
    );
  }

  double? _distanceFor(Outlet outlet) {
    if (outlet.distanceKm != null) return outlet.distanceKm;
    final location = _userLocation;
    if (location == null || !outlet.hasCoordinates) return null;
    final meters = const Distance().as(
      LengthUnit.Meter,
      LatLng(location.latitude, location.longitude),
      LatLng(outlet.latitude!, outlet.longitude!),
    );
    return meters / 1000;
  }

  void _openOutlet(Outlet outlet) {
    context.push('/outlet/${Uri.encodeComponent(outlet.name)}');
  }

  void _openCheckin(Outlet outlet) {
    context.push('/checkin/${Uri.encodeComponent(outlet.name)}');
  }

  void _showOutletSheet(Outlet outlet) {
    final distance = _distanceFor(outlet);
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                outlet.customerName,
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(outlet.name, style: theme.textTheme.bodySmall),
              if (distance != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.near_me_outlined, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('Jarak ${formatDistanceKm(distance)}'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const Key('outletSheetDetail'),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _openOutlet(outlet);
                },
                icon: const Icon(Icons.info_outline),
                label: const Text('Detail'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('outletSheetCheckin'),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _openCheckin(outlet);
                },
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Check-in'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasNearby = _nearbyResults != null;
    final hasNearbyError = _nearbyError != null;
    final asyncResult = hasNearby || hasNearbyError
        ? null
        : ref.watch(outletsQueryProvider(_query));
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;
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
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        ),
                ),
              ),
            ),
            if (hasNearbyError)
              Expanded(
                child: _buildShell(
                  OutletsResult(outlets: const [], syncedAt: null),
                  isWide: isWide,
                  error: _nearbyError,
                ),
              )
            else if (hasNearby)
              Expanded(
                child: _buildShell(
                  OutletsResult(
                    outlets: _nearbyResults!,
                    syncedAt: DateTime.now(),
                  ),
                  isWide: isWide,
                ),
              )
            else
              Expanded(
                child: asyncResult!.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => ErrorView(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(outletsQueryProvider(_query)),
                  ),
                  data: (result) => _buildShell(result, isWide: isWide),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildShell(
    OutletsResult result, {
    required bool isWide,
    String? error,
  }) {
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${result.outlets.length} outlet',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          FilterChip(
            key: const Key('outletNearbyChip'),
            label: const Text('Terdekat'),
            avatar: _nearbyBusy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location, size: 18),
            selected: _nearbyActive,
            onSelected: _nearbyBusy
                ? null
                : (selected) => selected ? _findNearby() : _clearNearby(),
          ),
        ],
      ),
    );
    if (isWide) {
      return Column(
        children: [
          header,
          Expanded(
            child: Row(
              children: [
                Expanded(flex: 5, child: _buildList(result, error)),
                const VerticalDivider(width: 1),
                Expanded(flex: 6, child: _buildMap(result, error)),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'Daftar'),
            Tab(icon: Icon(Icons.map_outlined), text: 'Peta'),
          ],
        ),
        header,
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [_buildList(result, error), _buildMap(result, error)],
          ),
        ),
      ],
    );
  }

  Widget _buildList(OutletsResult result, String? error) {
    if (error != null) {
      return EmptyState(
        icon: _nearbyErrorIsLocation
            ? Icons.location_off_outlined
            : Icons.error_outline,
        title: _nearbyErrorIsLocation
            ? 'Izin lokasi ditolak'
            : 'Gagal memuat outlet terdekat',
        message: error,
        actionLabel: 'Coba lagi',
        onAction: _findNearby,
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96, top: 4),
        children: [
          if (result.fromCache)
            InfoBanner(
              text:
                  'Menampilkan cache — sinkron terakhir ${formatDateTime(result.syncedAt)}',
              icon: Icons.cloud_off_outlined,
              tone: AppStatusTone.warning,
            ),
          if (result.outlets.isEmpty)
            const SizedBox(
              height: 280,
              child: EmptyState(
                icon: Icons.storefront_outlined,
                title: 'Outlet tidak ditemukan',
                message: 'Coba ubah kata kunci pencarian atau matikan filter Terdekat.',
              ),
            ),
          for (final outlet in result.outlets)
            _OutletCard(
              outlet: outlet,
              distanceKm: _distanceFor(outlet),
              onTap: () => _openOutlet(outlet),
            ),
        ],
      ),
    );
  }

  Widget _buildMap(OutletsResult result, String? error) {
    if (error != null) {
      return EmptyState(
        icon: _nearbyErrorIsLocation
            ? Icons.location_off_outlined
            : Icons.error_outline,
        title: _nearbyErrorIsLocation
            ? 'Izin lokasi ditolak'
            : 'Gagal memuat outlet terdekat',
        message: error,
        actionLabel: 'Coba lagi',
        onAction: _nearbyErrorIsLocation ? _locateMe : _findNearby,
      );
    }
    final outlets = result.outlets;
    final withCoords = outlets.where((o) => o.hasCoordinates).toList();
    if (withCoords.isEmpty) {
      return EmptyState(
        icon: Icons.location_off_outlined,
        title: outlets.isEmpty
            ? 'Belum ada outlet'
            : 'Outlet belum memiliki koordinat',
        message: outlets.isEmpty
            ? 'Data outlet belum tersedia untuk ditampilkan di peta.'
            : 'Lengkapi koordinat outlet melalui geo-tag agar tampil di peta.',
        actionLabel: 'Lokasi saya',
        onAction: _locateMe,
      );
    }
    final config = ref.watch(sfaConfigProvider);
    final service = mapServiceFor(config);
    final center = _mapCenter ?? _userLocation;
    return Stack(
      children: [
        Positioned.fill(
          child: KeyedSubtree(
            key: ValueKey('map-${center?.latitude}-${center?.longitude}'),
            child: service.build(
              context,
              MapViewData(
                outlets: withCoords,
                userLatitude: _userLocation?.latitude,
                userLongitude: _userLocation?.longitude,
                centerLatitude: center?.latitude,
                centerLongitude: center?.longitude,
              ),
              onOutletTap: _showOutletSheet,
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 36,
          child: FilledButton.tonalIcon(
            key: const Key('outletMyLocationButton'),
            onPressed: _locateMe,
            icon: const Icon(Icons.my_location),
            label: const Text('Lokasi saya'),
          ),
        ),
      ],
    );
  }
}

class _OutletCard extends StatelessWidget {
  const _OutletCard({
    required this.outlet,
    required this.distanceKm,
    required this.onTap,
  });

  final Outlet outlet;
  final double? distanceKm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locationText = [
      if (outlet.territory != null && outlet.territory!.isNotEmpty)
        outlet.territory!,
      if (outlet.city != null && outlet.city!.isNotEmpty) outlet.city!,
    ].join(' • ');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTokens.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTokens.primaryBorder),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  size: 18,
                  color: AppTokens.primaryDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      outlet.customerName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppTokens.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      outlet.name,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (locationText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          locationText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    if (distanceKm != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: StatusChip(
                          label: 'Jarak ${formatDistanceKm(distanceKm)}',
                          tone: AppStatusTone.info,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppTokens.textSubtle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
