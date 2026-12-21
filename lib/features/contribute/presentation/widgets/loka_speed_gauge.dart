import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Pure rating breakdown (0–5 dots) for Work From Cafe activities based on
/// real measured download, upload, and ping metrics.
@immutable
class WfcSuitabilityScores {
  const WfcSuitabilityScores({
    required this.browsing,
    required this.videoCall,
    required this.streaming,
    required this.largeUpload,
  });

  final int browsing;
  final int videoCall;
  final int streaming;
  final int largeUpload;

  static int _scoreFromSpeed(
    double mbps, {
    required List<double> thresholds,
  }) {
    for (var i = 0; i < thresholds.length; i++) {
      if (mbps < thresholds[i]) return i + 1;
    }
    return 5;
  }

  static WfcSuitabilityScores fromMeasurements({
    required double? downloadMbps,
    required double? uploadMbps,
    required int? pingMs,
  }) {
    final browsing = downloadMbps == null
        ? 0
        : _scoreFromSpeed(downloadMbps, thresholds: const [2, 5, 15, 30]);
    final streaming = downloadMbps == null
        ? 0
        : _scoreFromSpeed(downloadMbps, thresholds: const [5, 12, 25, 50]);

    int videoCall = 0;
    if (downloadMbps != null) {
      final effectiveUp = (uploadMbps ?? downloadMbps) * 2;
      final bottleneck = math.min(downloadMbps, effectiveUp);
      videoCall = _scoreFromSpeed(
        bottleneck,
        thresholds: const [2, 5, 15, 30],
      );
      if (pingMs != null) {
        if (pingMs > 180) {
          videoCall = (videoCall - 2).clamp(1, 5);
        } else if (pingMs > 100) {
          videoCall = (videoCall - 1).clamp(1, 5);
        }
      }
    }

    final largeUpload = uploadMbps == null
        ? 0
        : _scoreFromSpeed(uploadMbps, thresholds: const [3, 10, 25, 50]);

    return WfcSuitabilityScores(
      browsing: browsing,
      videoCall: videoCall,
      streaming: streaming,
      largeUpload: largeUpload,
    );
  }
}

/// Animated radial speedometer with a non-linear Mbps scale tailored for
/// typical Work From Cafe bandwidths (10–100 Mbps).
class LokaSpeedGauge extends StatelessWidget {
  const LokaSpeedGauge({
    super.key,
    required this.speedMbps,
    required this.phaseLabel,
    this.isUploadPhase = false,
    this.isIdle = false,
  });

  final double speedMbps;
  final String phaseLabel;
  final bool isUploadPhase;
  final bool isIdle;

  static const List<double> scaleStops = [
    0,
    5,
    10,
    50,
    100,
    250,
    500,
    1000,
  ];

  /// Maps raw Mbps onto `[0.0, 1.0]` with equal angular weight per scale interval.
  static double mbpsToNormalized(double mbps) {
    if (mbps.isNaN || mbps <= 0) return 0.0;
    if (mbps >= scaleStops.last) return 1.0;

    final intervals = scaleStops.length - 1;
    for (var i = 0; i < intervals; i++) {
      final low = scaleStops[i];
      final high = scaleStops[i + 1];
      if (mbps <= high) {
        final t = (mbps - low) / (high - low);
        return ((i + t) / intervals).clamp(0.0, 1.0);
      }
    }
    return 1.0;
  }

  String _formatMbps(double value) {
    if (isIdle && value <= 0) return '0,0';
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final uploadAccent =
        isDark ? const Color(0xFFA5B4FC) : const Color(0xFF5B50E6);
    final phaseColor = isUploadPhase ? uploadAccent : theme.colorScheme.primary;
    final trackColor =
        isDark ? const Color(0xFF22322F) : const Color(0xFFE6ECE9);
    final labelColor =
        isDark ? const Color(0xFFB5C7C2) : const Color(0xFF2D433E);
    final tickColor =
        isDark ? const Color(0xFF58706B) : const Color(0xFFB6C4BF);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: speedMbps.clamp(0, 1000)),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, animatedMbps, _) {
        final normalized = mbpsToNormalized(animatedMbps);

        return SizedBox(
          height: 204,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _LokaSpeedGaugePainter(
                    normalized: normalized,
                    isUploadPhase: isUploadPhase,
                    isDark: isDark,
                    trackColor: trackColor,
                    tickColor: tickColor,
                    labelColor: labelColor,
                    primaryColor: theme.colorScheme.primary,
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatMbps(animatedMbps),
                        maxLines: 1,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 32,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: theme.colorScheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phaseLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: phaseColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LokaSpeedGaugePainter extends CustomPainter {
  _LokaSpeedGaugePainter({
    required this.normalized,
    required this.isUploadPhase,
    required this.isDark,
    required this.trackColor,
    required this.tickColor,
    required this.labelColor,
    required this.primaryColor,
  });

  final double normalized;
  final bool isUploadPhase;
  final bool isDark;
  final Color trackColor;
  final Color tickColor;
  final Color labelColor;
  final Color primaryColor;

  static const double _startAngle = 5 * math.pi / 6; // 150 deg
  static const double _sweepAngle = 4 * math.pi / 3; // 240 deg
  static const double _strokeWidth = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final radius = math.min(
      (size.width - 44) / 2,
      size.height * 0.56 - 14,
    );
    if (radius <= 40) return;

    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // 1. Background track arc
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, _startAngle, _sweepAngle, false, trackPaint);

    // 2. Progress arc with dynamic gradient
    if (normalized > 0.002) {
      final sweepRatio = _sweepAngle / (2 * math.pi);
      final colors = isUploadPhase
          ? const [
              Color(0xFF4F46E5),
              Color(0xFF7C3AED),
              Color(0xFFF59E0B),
              Color(0xFFF59E0B),
            ]
          : const [
              Color(0xFF0B6B63),
              Color(0xFF0F766E),
              Color(0xFF14B8A6),
              Color(0xFF14B8A6),
            ];
      final stops = <double>[
        0.0,
        sweepRatio * 0.55,
        sweepRatio,
        1.0,
      ];

      final progressPaint = Paint()
        ..shader = SweepGradient(
          colors: colors,
          stops: stops,
          transform: const GradientRotation(_startAngle - 0.15),
        ).createShader(arcRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        arcRect,
        _startAngle,
        _sweepAngle * normalized,
        false,
        progressPaint,
      );
    }

    // 3. Scale tick marks & labels
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final stopsCount = LokaSpeedGauge.scaleStops.length;
    final outerTickR = radius - 14.0;
    final innerTickR = radius - 19.5;
    final labelR = radius - 32.0;

    for (var i = 0; i < stopsCount; i++) {
      final fraction = i / (stopsCount - 1);
      final angle = _startAngle + _sweepAngle * fraction;
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);

      final p1 = Offset(
        center.dx + cosA * outerTickR,
        center.dy + sinA * outerTickR,
      );
      final p2 = Offset(
        center.dx + cosA * innerTickR,
        center.dy + sinA * innerTickR,
      );
      canvas.drawLine(p1, p2, tickPaint);

      final stopLabel = LokaSpeedGauge.scaleStops[i].toInt().toString();
      final tp = TextPainter(
        text: TextSpan(
          text: stopLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: labelColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final labelOffset = Offset(
        center.dx + cosA * labelR - tp.width / 2,
        center.dy + sinA * labelR - tp.height / 2,
      );
      tp.paint(canvas, labelOffset);
    }

    // 4. Tapered needle & center hub
    final needleAngle = _startAngle + _sweepAngle * normalized;
    final needleLength = radius - 42.0;
    final tailLength = 10.0;
    final perpAngle = needleAngle + math.pi / 2;
    const baseHalfWidth = 3.8;
    const tipHalfWidth = 1.3;

    final needleTip = Offset(
      center.dx + math.cos(needleAngle) * needleLength,
      center.dy + math.sin(needleAngle) * needleLength,
    );
    final needleTail = Offset(
      center.dx - math.cos(needleAngle) * tailLength,
      center.dy - math.sin(needleAngle) * tailLength,
    );

    final path = Path()
      ..moveTo(
        needleTip.dx + math.cos(perpAngle) * tipHalfWidth,
        needleTip.dy + math.sin(perpAngle) * tipHalfWidth,
      )
      ..lineTo(
        needleTail.dx + math.cos(perpAngle) * baseHalfWidth,
        needleTail.dy + math.sin(perpAngle) * baseHalfWidth,
      )
      ..lineTo(
        needleTail.dx - math.cos(perpAngle) * baseHalfWidth,
        needleTail.dy - math.sin(perpAngle) * baseHalfWidth,
      )
      ..lineTo(
        needleTip.dx - math.cos(perpAngle) * tipHalfWidth,
        needleTip.dy - math.sin(perpAngle) * tipHalfWidth,
      )
      ..close();

    final needleColor = isUploadPhase
        ? (isDark ? const Color(0xFFA5B4FC) : const Color(0xFF5B50E6))
        : primaryColor;

    canvas.drawPath(
      path,
      Paint()
        ..color = needleColor
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(center, 6.5, Paint()..color = needleColor);
    canvas.drawCircle(
      center,
      2.5,
      Paint()..color = isDark ? const Color(0xFF131E1C) : Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _LokaSpeedGaugePainter oldDelegate) {
    return oldDelegate.normalized != normalized ||
        oldDelegate.isUploadPhase != isUploadPhase ||
        oldDelegate.isDark != isDark ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.tickColor != tickColor ||
        oldDelegate.labelColor != labelColor ||
        oldDelegate.primaryColor != primaryColor;
  }
}
