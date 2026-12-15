import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/widgets/wfc_metric_pill.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/location_provider.dart';

class LokaMapView extends StatelessWidget {
  const LokaMapView({
    super.key,
    required this.mapController,
    required this.location,
    required this.cafes,
    required this.selectedCafeId,
    required this.onSelectCafe,
    required this.onTapMapBackground,
    required this.onRequestGps,
    this.enableNetworkTiles = true,
  });

  final MapController mapController;
  final UserLocationState location;
  final List<CafeSpot> cafes;
  final String? selectedCafeId;
  final ValueChanged<CafeSpot> onSelectCafe;
  final VoidCallback onTapMapBackground;
  final VoidCallback onRequestGps;
  final bool enableNetworkTiles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    const darkMapColorFilter = ColorFilter.matrix(<double>[
      -0.88, 0, 0, 0, 232,
      0, -0.88, 0, 0, 232,
      0, 0, -0.88, 0, 236,
      0, 0, 0, 1, 0,
    ]);

    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: LatLng(location.latitude, location.longitude),
            initialZoom: 12.6,
            minZoom: 10.5,
            maxZoom: 18.0,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, _) => onTapMapBackground(),
          ),
          children: [
            if (enableNetworkTiles)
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
            MarkerLayer(
              markers: [
                // User GPS / Semarang center puck
                Marker(
                  point: LatLng(location.latitude, location.longitude),
                  width: 34,
                  height: 34,
                  child: _UserLocationPuck(isLiveGps: location.isLiveGps),
                ),
                // Cafe markers (render selected pin last so it stays on top)
                ..._orderedCafes.map(
                  (cafe) => Marker(
                    point: LatLng(cafe.latitude, cafe.longitude),
                    width: 152,
                    height: 44,
                    alignment: Alignment.center,
                    child: _CafeWifiMarker(
                      cafe: cafe,
                      isSelected: cafe.id == selectedCafeId,
                      onTap: () => onSelectCafe(cafe),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        // Floating right-side map controls (Zoom + GPS)
        Positioned(
          right: LokaSpacing.md,
          bottom: 224,
          child: Column(
            children: [
              _MapControlButton(
                tooltip: 'Gunakan lokasi GPS saat ini',
                onPressed: onRequestGps,
                child: location.isLocating
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.primary,
                        ),
                      )
                    : Icon(
                        location.isLiveGps
                            ? Icons.my_location_rounded
                            : Icons.location_searching_rounded,
                        size: 20,
                        color: location.isLiveGps
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                      ),
              ),
              const SizedBox(height: LokaSpacing.xs),
              _MapControlButton(
                tooltip: 'Perbesar peta',
                onPressed: () {
                  final camera = mapController.camera;
                  mapController.move(
                    camera.center,
                    (camera.zoom + 1.0).clamp(10.5, 18.0),
                  );
                },
                child: const Icon(Icons.add_rounded, size: 20),
              ),
              const SizedBox(height: LokaSpacing.xs),
              _MapControlButton(
                tooltip: 'Perkecil peta',
                onPressed: () {
                  final camera = mapController.camera;
                  mapController.move(
                    camera.center,
                    (camera.zoom - 1.0).clamp(10.5, 18.0),
                  );
                },
                child: const Icon(Icons.remove_rounded, size: 20),
              ),
            ],
          ),
        ),
        // Compact OpenStreetMap / Leaflet attribution chip
        Positioned(
          left: LokaSpacing.sm,
          bottom: 222,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '© OpenStreetMap · Leaflet',
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
            ),
          ),
        ),
      ],
    );
  }

  List<CafeSpot> get _orderedCafes {
    if (selectedCafeId == null) return cafes;
    final others = cafes.where((c) => c.id != selectedCafeId).toList();
    final selected = cafes.where((c) => c.id == selectedCafeId);
    return [...others, ...selected];
  }
}

class _UserLocationPuck extends StatelessWidget {
  const _UserLocationPuck({required this.isLiveGps});

  final bool isLiveGps;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Center(
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary.withValues(alpha: 0.18),
        ),
        child: Center(
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLiveGps ? primary : const Color(0xFF2563EB),
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _CafeWifiMarker extends StatelessWidget {
  const _CafeWifiMarker({
    required this.cafe,
    required this.isSelected,
    required this.onTap,
  });

  final CafeSpot cafe;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;

    final statusColor = switch (wifiTone(cafe.avgWifiDownMbps)) {
      MetricTone.good => semantic.good,
      MetricTone.moderate => semantic.moderate,
      MetricTone.poor => semantic.poor,
      MetricTone.neutral => theme.colorScheme.primary,
    };

    final bgColor = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.surface;
    final fgColor = isSelected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: AnimatedScale(
          scale: isSelected ? 1.08 : 1.0,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(LokaRadii.pill),
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? Colors.white : statusColor,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '${cafe.avgWifiDownMbps.round()} Mbps',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (cafe.hasMusholla) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.mosque_rounded,
                    size: 12,
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : semantic.good,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onPressed;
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
