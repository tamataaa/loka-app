import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:loka/features/explore/presentation/providers/location_provider.dart';

const Color _liveGpsBlue = Color(0xFF2563EB);
const Color _fallbackSlateBlue = Color(0xFF64748B);

/// Draws the translucent GPS accuracy ring in real meters around the user's
/// live phone location.
class UserLocationAccuracyLayer extends StatelessWidget {
  const UserLocationAccuracyLayer({super.key, required this.location});

  final UserLocationState location;

  @override
  Widget build(BuildContext context) {
    if (!location.isLiveGps) return const SizedBox.shrink();

    final radiusMeters = (location.accuracyMeters ?? 18.0).clamp(8.0, 120.0);
    return CircleLayer(
      circles: [
        CircleMarker(
          point: LatLng(location.latitude, location.longitude),
          useRadiusInMeter: true,
          radius: radiusMeters,
          color: _liveGpsBlue.withValues(alpha: 0.14),
          borderColor: _liveGpsBlue.withValues(alpha: 0.35),
          borderStrokeWidth: 1.2,
        ),
      ],
    );
  }
}

/// Realistic animated user GPS beacon with smooth coordinate interpolation,
/// directional heading cone, and optional radar pulse animation.
class LiveUserLocationMarkerLayer extends StatefulWidget {
  const LiveUserLocationMarkerLayer({
    super.key,
    required this.location,
    this.animatePulse = true,
  });

  final UserLocationState location;
  final bool animatePulse;

  @override
  State<LiveUserLocationMarkerLayer> createState() =>
      _LiveUserLocationMarkerLayerState();
}

class _LiveUserLocationMarkerLayerState
    extends State<LiveUserLocationMarkerLayer>
    with TickerProviderStateMixin {
  late final AnimationController _moveController;
  late final Animation<double> _moveCurve;
  late final AnimationController _pulseController;

  late double _fromLat;
  late double _fromLng;
  late double _toLat;
  late double _toLng;

  bool get _shouldPulse => widget.animatePulse && widget.location.isLiveGps;

  @override
  void initState() {
    super.initState();
    _fromLat = widget.location.latitude;
    _fromLng = widget.location.longitude;
    _toLat = widget.location.latitude;
    _toLng = widget.location.longitude;

    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _moveCurve = CurvedAnimation(
      parent: _moveController,
      curve: Curves.easeOutCubic,
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (_shouldPulse) {
      _pulseController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LiveUserLocationMarkerLayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.location.latitude != widget.location.latitude ||
        oldWidget.location.longitude != widget.location.longitude) {
      final t = _moveCurve.value;
      _fromLat = _fromLat + (_toLat - _fromLat) * t;
      _fromLng = _fromLng + (_toLng - _fromLng) * t;
      _toLat = widget.location.latitude;
      _toLng = widget.location.longitude;
      _moveController.forward(from: 0);
    }

    if (_shouldPulse && !_pulseController.isAnimating) {
      _pulseController.repeat();
    } else if (!_shouldPulse && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _moveController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _moveCurve,
      builder: (context, _) {
        final t = _moveController.isAnimating || _moveController.isCompleted
            ? _moveCurve.value
            : 1.0;
        final lat = _fromLat + (_toLat - _fromLat) * t;
        final lng = _fromLng + (_toLng - _fromLng) * t;

        return MarkerLayer(
          markers: [
            Marker(
              point: LatLng(lat, lng),
              width: 64,
              height: 64,
              alignment: Alignment.center,
              child: _LiveUserBeacon(
                isLiveGps: widget.location.isLiveGps,
                headingDegrees: widget.location.headingDegrees,
                pulseAnimation: _shouldPulse ? _pulseController : null,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LiveUserBeacon extends StatelessWidget {
  const _LiveUserBeacon({
    required this.isLiveGps,
    required this.headingDegrees,
    required this.pulseAnimation,
  });

  final bool isLiveGps;
  final double? headingDegrees;
  final Animation<double>? pulseAnimation;

  @override
  Widget build(BuildContext context) {
    final dotColor = isLiveGps ? _liveGpsBlue : _fallbackSlateBlue;

    return Stack(
      alignment: Alignment.center,
      children: [
        if (pulseAnimation != null)
          AnimatedBuilder(
            animation: pulseAnimation!,
            builder: (context, _) {
              final value = pulseAnimation!.value;
              final size = 18.0 + (42.0 * value);
              final opacity = (1.0 - value) * 0.38;
              return Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _liveGpsBlue.withValues(alpha: opacity),
                ),
              );
            },
          ),
        if (isLiveGps && headingDegrees != null)
          Transform.rotate(
            angle: headingDegrees! * (math.pi / 180.0),
            child: CustomPaint(
              size: const Size(56, 56),
              painter: _HeadingConePainter(color: _liveGpsBlue),
            ),
          ),
        Container(
          width: 17,
          height: 17,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dotColor,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeadingConePainter extends CustomPainter {
  const _HeadingConePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.48;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.45),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(rect);

    const sweepAngle = 0.9; // ~51 degrees cone pointing up (0° = North)
    const startAngle = -math.pi / 2 - (sweepAngle / 2);
    canvas.drawArc(rect, startAngle, sweepAngle, true, paint);
  }

  @override
  bool shouldRepaint(covariant _HeadingConePainter oldDelegate) =>
      oldDelegate.color != color;
}
