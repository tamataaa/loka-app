import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/widgets/live_user_location_layer.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/location_provider.dart';

class LokaMapView extends StatefulWidget {
  const LokaMapView({
    super.key,
    required this.mapController,
    required this.location,
    required this.cafes,
    required this.selectedCafeId,
    required this.onSelectCafe,
    required this.onTapMapBackground,
    required this.onRequestGps,
    this.isFollowingUser = false,
    this.onUserPan,
    this.enableNetworkTiles = true,
  });

  static const double initialMapZoom = 12.6;
  static const double labelVisibleZoomThreshold = 14.2;

  final MapController mapController;
  final UserLocationState location;
  final List<CafeSpot> cafes;
  final String? selectedCafeId;
  final ValueChanged<CafeSpot> onSelectCafe;
  final VoidCallback onTapMapBackground;
  final VoidCallback onRequestGps;
  final bool isFollowingUser;
  final VoidCallback? onUserPan;
  final bool enableNetworkTiles;

  @override
  State<LokaMapView> createState() => _LokaMapViewState();
}

class _LokaMapViewState extends State<LokaMapView> {
  bool _showCafeNames =
      LokaMapView.initialMapZoom >= LokaMapView.labelVisibleZoomThreshold;

  List<CafeSpot> get _orderedCafes {
    if (widget.selectedCafeId == null) return widget.cafes;
    final others = widget.cafes
        .where((c) => c.id != widget.selectedCafeId)
        .toList();
    final selected = widget.cafes.where((c) => c.id == widget.selectedCafeId);
    return [...others, ...selected];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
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
          mapController: widget.mapController,
          options: MapOptions(
            initialCenter: LatLng(
              widget.location.latitude,
              widget.location.longitude,
            ),
            initialZoom: LokaMapView.initialMapZoom,
            minZoom: 10.5,
            maxZoom: 18.0,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onPositionChanged: (camera, hasGesture) {
              final shouldShowNames =
                  camera.zoom >= LokaMapView.labelVisibleZoomThreshold;
              if (shouldShowNames != _showCafeNames) {
                setState(() => _showCafeNames = shouldShowNames);
              }
              if (hasGesture) widget.onUserPan?.call();
            },
            onTap: (_, _) => widget.onTapMapBackground(),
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
            UserLocationAccuracyLayer(location: widget.location),
            MarkerLayer(
              markers: _orderedCafes
                  .map(
                    (cafe) => Marker(
                      point: LatLng(cafe.latitude, cafe.longitude),
                      width: _showCafeNames ? 188 : 44,
                      height: _showCafeNames ? 44 : 44,
                      // Keep the 44px cup center pinned on the exact coordinate
                      // when expanding right to show the cafe name.
                      alignment: _showCafeNames
                          ? const Alignment(0.766, 0.0)
                          : Alignment.center,
                      child: _CafePinMarker(
                        cafe: cafe,
                        isSelected: cafe.id == widget.selectedCafeId,
                        showLabel: _showCafeNames,
                        onTap: () => widget.onSelectCafe(cafe),
                      ),
                    ),
                  )
                  .toList(),
            ),
            LiveUserLocationMarkerLayer(
              location: widget.location,
              animatePulse:
                  widget.enableNetworkTiles && widget.location.isLiveGps,
            ),
          ],
        ),
        // Floating right-side map controls (Zoom + GPS)
        Positioned(
          right: LokaSpacing.md,
          bottom: bottomInset + 224,
          child: Column(
            children: [
              _MapControlButton(
                tooltip: 'Gunakan lokasi GPS saat ini',
                onPressed: widget.onRequestGps,
                child: widget.location.isLocating
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.primary,
                        ),
                      )
                    : Icon(
                        widget.location.isLiveGps && widget.isFollowingUser
                            ? Icons.my_location_rounded
                            : Icons.location_searching_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
              ),
              const SizedBox(height: LokaSpacing.xs),
              _MapControlButton(
                tooltip: 'Perbesar peta',
                onPressed: () {
                  final camera = widget.mapController.camera;
                  widget.mapController.move(
                    camera.center,
                    (camera.zoom + 1.0).clamp(10.5, 18.0),
                  );
                },
                child: Icon(
                  Icons.add_rounded,
                  size: 21,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: LokaSpacing.xs),
              _MapControlButton(
                tooltip: 'Perkecil peta',
                onPressed: () {
                  final camera = widget.mapController.camera;
                  widget.mapController.move(
                    camera.center,
                    (camera.zoom - 1.0).clamp(10.5, 18.0),
                  );
                },
                child: Icon(
                  Icons.remove_rounded,
                  size: 21,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        // Compact OpenStreetMap / Leaflet attribution chip
        Positioned(
          left: LokaSpacing.sm,
          bottom: bottomInset + 220,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(LokaRadii.pill),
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
}

class _CafePinMarker extends StatelessWidget {
  const _CafePinMarker({
    required this.cafe,
    required this.isSelected,
    required this.showLabel,
    required this.onTap,
  });

  static const Color _cafePinCoral = Color(0xFFD9483B);

  final CafeSpot cafe;
  final bool isSelected;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fillColor = isSelected ? theme.colorScheme.primary : _cafePinCoral;
    final circleSize = isSelected ? 34.0 : 28.0;
    final iconSize = isSelected ? 17.0 : 15.0;

    final pinIcon = SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isSelected)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withValues(alpha: 0.22),
                ),
              ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              width: circleSize,
              height: circleSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fillColor,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.local_cafe_rounded,
                size: iconSize,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );

    if (!showLabel) {
      return GestureDetector(
        onTap: onTap,
        child: pinIcon,
      );
    }

    final textColor = isSelected
        ? theme.colorScheme.primary
        : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B));
    final haloColor = isDark
        ? const Color(0xFF0F172A)
        : Colors.white;
    final baseStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 11.5,
      height: 1.15,
      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          pinIcon,
          const SizedBox(width: 4),
          Expanded(
            child: Stack(
              children: [
                Text(
                  cafe.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baseStyle?.copyWith(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 3.0
                      ..color = haloColor,
                  ),
                ),
                Text(
                  cafe.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baseStyle?.copyWith(color: textColor),
                ),
              ],
            ),
          ),
        ],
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x180D2E2A),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: SizedBox(width: 48, height: 48, child: Center(child: child)),
          ),
        ),
      ),
    );
  }
}
