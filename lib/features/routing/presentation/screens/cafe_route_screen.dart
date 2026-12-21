import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/utils/geo_utils.dart';
import 'package:loka/core/widgets/live_user_location_layer.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/location_provider.dart';
import 'package:loka/features/routing/data/route_service.dart';

class CafeRouteScreen extends ConsumerStatefulWidget {
  const CafeRouteScreen({
    super.key,
    required this.cafe,
    this.enableNetworkTiles = true,
  });

  final CafeSpot cafe;
  final bool enableNetworkTiles;

  @override
  ConsumerState<CafeRouteScreen> createState() => _CafeRouteScreenState();
}

class _CafeRouteScreenState extends ConsumerState<CafeRouteScreen> {
  final MapController _mapController = MapController();
  TravelMode _travelMode = TravelMode.driving;
  CafeRouteResult? _route;
  LatLng? _lastRouteOrigin;
  bool _isLoading = false;
  bool _showSteps = false;
  bool _followUserGps = false;
  int _routeRequestSeq = 0;

  LatLng get _destination =>
      LatLng(widget.cafe.latitude, widget.cafe.longitude);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (widget.enableNetworkTiles) {
        await ref
            .read(locationProvider.notifier)
            .ensureLiveLocation(silent: true);
      }
      if (mounted) {
        await _loadRoute();
      }
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadRoute({TravelMode? modeOverride}) async {
    final requestId = ++_routeRequestSeq;
    final activeMode = modeOverride ?? _travelMode;
    final location = ref.read(locationProvider);
    final origin = LatLng(location.latitude, location.longitude);

    setState(() {
      _isLoading = true;
      _travelMode = activeMode;
      _lastRouteOrigin = origin;
    });

    final result = await ref
        .read(routeServiceProvider)
        .fetchRoute(
          origin: origin,
          destination: _destination,
          mode: activeMode,
        );

    if (!mounted || requestId != _routeRequestSeq) return;
    setState(() {
      _route = result;
      _isLoading = false;
    });

    _fitRouteBounds(result.points);
  }

  void _fitRouteBounds(List<LatLng> points) {
    if (points.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final bounds = LatLngBounds.fromPoints(points);
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.fromLTRB(80, 128, 80, 250),
          ),
        );
      } catch (_) {
        // Ignore if map controller isn't attached yet (e.g., headless tests).
      }
    });
  }

  void _centerOnUser() {
    final location = ref.read(locationProvider);
    try {
      _mapController.move(LatLng(location.latitude, location.longitude), 15.2);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final location = ref.watch(locationProvider);
    final origin = LatLng(location.latitude, location.longitude);

    ref.listen<UserLocationState>(locationProvider, (prev, next) {
      if (!mounted) return;
      if (_followUserGps &&
          next.isLiveGps &&
          (prev?.latitude != next.latitude ||
              prev?.longitude != next.longitude)) {
        try {
          _mapController.move(
            LatLng(next.latitude, next.longitude),
            _mapController.camera.zoom,
          );
        } catch (_) {}
      }
      final prevOrigin = _lastRouteOrigin;
      if (prevOrigin == null) return;
      final movedMeters = calculateDistanceMeters(
        lat1: prevOrigin.latitude,
        lng1: prevOrigin.longitude,
        lat2: next.latitude,
        lng2: next.longitude,
      );
      if (movedMeters > 20 && !_isLoading) {
        _loadRoute();
      }
    });

    const osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    const darkMapColorFilter = ColorFilter.matrix(<double>[
      -0.88, 0, 0, 0, 232,
      0, -0.88, 0, 0, 232,
      0, 0, -0.88, 0, 236,
      0, 0, 0, 1, 0,
    ]);

    final routePoints = _route?.points ?? [origin, _destination];

    return Scaffold(
      body: Stack(
        children: [
          // 1. Full-screen Interactive In-App Route Map
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(
                  (origin.latitude + _destination.latitude) / 2,
                  (origin.longitude + _destination.longitude) / 2,
                ),
                initialZoom: 13.0,
                minZoom: 10.0,
                maxZoom: 18.0,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onPositionChanged: (_, hasGesture) {
                  if (hasGesture && _followUserGps && mounted) {
                    setState(() => _followUserGps = false);
                  }
                },
              ),
              children: [
                if (widget.enableNetworkTiles)
                  TileLayer(
                    urlTemplate: osmTileUrl,
                    userAgentPackageName: 'id.loka.loka',
                    tileBuilder: isDark
                        ? (context, tileWidget, tile) => ColorFiltered(
                            colorFilter: darkMapColorFilter,
                            child: tileWidget,
                          )
                        : null,
                  )
                else
                  Container(color: theme.colorScheme.surfaceContainerLow),
                UserLocationAccuracyLayer(location: location),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      strokeWidth: 9.0,
                      color: theme.colorScheme.surface.withValues(alpha: 0.9),
                    ),
                    Polyline(
                      points: routePoints,
                      strokeWidth: 5.5,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    // Destination (Cafe)
                    Marker(
                      point: _destination,
                      width: 180,
                      height: 60,
                      alignment: Alignment.topCenter,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(
                                LokaRadii.pill,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x28000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              widget.cafe.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.location_on_rounded,
                            color: theme.colorScheme.primary,
                            size: 32,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                LiveUserLocationMarkerLayer(
                  location: location,
                  animatePulse: widget.enableNetworkTiles && location.isLiveGps,
                ),
              ],
            ),
          ),

          // 2. Floating Top Bar (Back + Destination + Origin)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  LokaSpacing.md,
                  LokaSpacing.xs,
                  LokaSpacing.md,
                  0,
                ),
                child: Material(
                  color: theme.colorScheme.surface.withValues(alpha: 0.96),
                  elevation: 2,
                  shadowColor: const Color(0x22000000),
                  borderRadius: BorderRadius.circular(LokaRadii.lg),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: LokaSpacing.xs,
                      vertical: LokaSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Kembali',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.cafe.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                location.isLiveGps
                                    ? 'Dari GPS Ponsel'
                                    : 'Dari ${location.label}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Floating Right Controls (GPS, Fit Route, Refresh)
          Positioned(
            right: LokaSpacing.md,
            bottom: 224,
            child: Column(
              children: [
                _RouteMapButton(
                  tooltip: 'Ke lokasi GPS saya',
                  onPressed: () async {
                    setState(() => _followUserGps = true);
                    if (!location.isLiveGps && widget.enableNetworkTiles) {
                      await ref
                          .read(locationProvider.notifier)
                          .requestLiveLocation();
                    }
                    _centerOnUser();
                  },
                  child: Icon(
                    Icons.my_location_rounded,
                    size: 20,
                    color: _followUserGps && location.isLiveGps
                        ? theme.colorScheme.primary
                        : null,
                  ),
                ),
                const SizedBox(height: LokaSpacing.xs),
                _RouteMapButton(
                  tooltip: 'Sesuaikan seluruh rute',
                  onPressed: () {
                    if (_followUserGps) {
                      setState(() => _followUserGps = false);
                    }
                    _fitRouteBounds(routePoints);
                  },
                  child: const Icon(Icons.fit_screen_rounded, size: 20),
                ),
                const SizedBox(height: LokaSpacing.xs),
                _RouteMapButton(
                  tooltip: 'Perbarui rute',
                  onPressed: _isLoading ? null : () => _loadRoute(),
                  child: _isLoading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
          ),

          // 4. Bottom In-App Route Info Sheet
          Positioned(
            left: LokaSpacing.md,
            right: LokaSpacing.md,
            bottom: LokaSpacing.md,
            child: SafeArea(
              top: false,
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<TravelMode>(
                          segments: TravelMode.values
                              .map(
                                (mode) => ButtonSegment<TravelMode>(
                                  value: mode,
                                  icon: Icon(mode.icon, size: 18),
                                  label: Text(mode.label),
                                ),
                              )
                              .toList(),
                          selected: {_travelMode},
                          onSelectionChanged: _isLoading
                              ? null
                              : (selection) =>
                                    _loadRoute(modeOverride: selection.first),
                        ),
                      ),
                      const SizedBox(height: LokaSpacing.sm),
                      if (_isLoading && _route == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Menghitung rute...'),
                            ],
                          ),
                        )
                      else if (_route != null) ...[
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatRouteDuration(_route!.durationSeconds),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(width: 8),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(
                                      formatDistance(_route!.distanceMeters),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_route!.steps.isNotEmpty)
                                TextButton.icon(
                                  onPressed: () =>
                                      setState(() => _showSteps = !_showSteps),
                                  icon: Icon(
                                    _showSteps
                                        ? Icons.expand_more_rounded
                                        : Icons.expand_less_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    'Langkah Rute (${_route!.steps.length})',
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (_route!.isFallbackDirectLine)
                          Text(
                            'Estimasi garis lurus (offline)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        if (_showSteps && _route!.steps.isNotEmpty) ...[
                          const Divider(height: LokaSpacing.md),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight:
                                  MediaQuery.sizeOf(context).height * 0.24,
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: _route!.steps.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final step = _route!.steps[index];
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _stepIcon(step.maneuverType,
                                            step.maneuverModifier),
                                        size: 18,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          step.instruction,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ),
                                      if (step.distanceMeters > 0)
                                        Text(
                                          formatDistance(step.distanceMeters),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _stepIcon(String type, String? modifier) {
    final mod = (modifier ?? '').toLowerCase();
    if (type == 'arrive') return Icons.flag_rounded;
    if (type == 'depart') return Icons.trip_origin_rounded;
    if (type == 'roundabout' || type == 'rotary') {
      return Icons.roundabout_right_rounded;
    }
    if (mod.contains('uturn') || type == 'uturn') {
      return Icons.u_turn_left_rounded;
    }
    if (mod.contains('left')) return Icons.turn_left_rounded;
    if (mod.contains('right')) return Icons.turn_right_rounded;
    return Icons.straight_rounded;
  }
}

class _RouteMapButton extends StatelessWidget {
  const _RouteMapButton({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: theme.colorScheme.surface,
        elevation: 2,
        shadowColor: const Color(0x22000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LokaRadii.md),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LokaRadii.md),
          onTap: onPressed,
          child: SizedBox(width: 48, height: 48, child: Center(child: child)),
        ),
      ),
    );
  }
}
