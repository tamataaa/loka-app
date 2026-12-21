import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

enum MetricTone { good, moderate, poor, neutral }

class WfcMetricPill extends StatelessWidget {
  const WfcMetricPill({
    super.key,
    required this.icon,
    required this.label,
    this.tone = MetricTone.neutral,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final MetricTone tone;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;

    final (Color fg, Color bg) = switch (tone) {
      MetricTone.good => (semantic.good, semantic.goodContainer),
      MetricTone.moderate => (semantic.moderate, semantic.moderateContainer),
      MetricTone.poor => (semantic.poor, semantic.poorContainer),
      MetricTone.neutral => (
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.surfaceContainer,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 4.5 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(LokaRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: (compact
                    ? theme.textTheme.labelSmall
                    : theme.textTheme.labelMedium)
                ?.copyWith(color: fg, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

MetricTone wifiTone(double mbps) {
  if (mbps >= 75) return MetricTone.good;
  if (mbps >= 40) return MetricTone.moderate;
  return MetricTone.poor;
}

MetricTone outletTone(OutletAvailability availability) {
  return switch (availability) {
    OutletAvailability.abundant => MetricTone.good,
    OutletAvailability.moderate => MetricTone.moderate,
    OutletAvailability.scarce => MetricTone.poor,
  };
}

MetricTone noiseTone(NoiseLevel level) {
  return switch (level) {
    NoiseLevel.quiet => MetricTone.good,
    NoiseLevel.moderate => MetricTone.moderate,
    NoiseLevel.lively => MetricTone.poor,
  };
}

/// Compact row of core objective WFC signals (Wi-Fi, Outlets, Noise, Musholla).
class CafeQuickMetricsRow extends StatelessWidget {
  const CafeQuickMetricsRow({super.key, required this.cafe});

  final CafeSpot cafe;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        WfcMetricPill(
          icon: Icons.wifi_rounded,
          label: formatMbps(cafe.avgWifiDownMbps),
          tone: wifiTone(cafe.avgWifiDownMbps),
          compact: true,
        ),
        WfcMetricPill(
          icon: Icons.power_rounded,
          label: 'Colokan ${cafe.outletAvailability.label}',
          tone: outletTone(cafe.outletAvailability),
          compact: true,
        ),
        WfcMetricPill(
          icon: Icons.graphic_eq_rounded,
          label: cafe.noiseLevel.label,
          tone: noiseTone(cafe.noiseLevel),
          compact: true,
        ),
        if (cafe.hasMusholla)
          const WfcMetricPill(
            icon: Icons.mosque_rounded,
            label: 'Musholla',
            tone: MetricTone.good,
            compact: true,
          ),
      ],
    );
  }
}
