import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/wfc_metric_pill.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class WfcTelemetrySection extends StatelessWidget {
  const WfcTelemetrySection({super.key, required this.cafe});

  final CafeSpot cafe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Internet Telemetry Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(LokaSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wifi_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Performa Wi-Fi Terukur',
                      style: theme.textTheme.titleMedium,
                    ),
                    const Spacer(),
                    WfcMetricPill(
                      icon: Icons.speed_rounded,
                      label: _wifiVerdict(cafe.avgWifiDownMbps),
                      tone: wifiTone(cafe.avgWifiDownMbps),
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: LokaSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _SpeedStatColumn(
                        label: 'Rata-rata Unduh',
                        value: formatMbps(cafe.avgWifiDownMbps),
                        icon: Icons.arrow_downward_rounded,
                        accent: semantic.good,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 44,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: LokaSpacing.md),
                        child: _SpeedStatColumn(
                          label: 'Rata-rata Unggah',
                          value: formatMbps(cafe.avgWifiUpMbps),
                          icon: Icons.arrow_upward_rounded,
                          accent: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cafe.wifiStabilityNote != null) ...[
                  const SizedBox(height: LokaSpacing.sm),
                  Text(
                    cafe.wifiStabilityNote!,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: LokaSpacing.sm),

        // 2. Outlets & Noise Objective Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Colokan Listrik', style: theme.textTheme.titleSmall),
                      const SizedBox(height: LokaSpacing.xs),
                      WfcMetricPill(
                        icon: Icons.power_rounded,
                        label: cafe.outletAvailability.label,
                        tone: outletTone(cafe.outletAvailability),
                      ),
                      const SizedBox(height: LokaSpacing.xs),
                      Text(
                        cafe.outletNotes ?? cafe.outletAvailability.description,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: LokaSpacing.sm),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kebisingan', style: theme.textTheme.titleSmall),
                      const SizedBox(height: LokaSpacing.xs),
                      WfcMetricPill(
                        icon: Icons.graphic_eq_rounded,
                        label: cafe.noiseLevel.label,
                        tone: noiseTone(cafe.noiseLevel),
                      ),
                      const SizedBox(height: LokaSpacing.xs),
                      Text(
                        cafe.noiseNotes ?? cafe.noiseLevel.description,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: LokaSpacing.sm),

        // 3. Dedicated Musholla & Facilities Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(LokaSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fasilitas Pendukung WFC',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: LokaSpacing.sm),
                // Highlighted Musholla Status Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(LokaSpacing.sm),
                  decoration: BoxDecoration(
                    color: cafe.hasMusholla
                        ? semantic.goodContainer
                        : theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(LokaRadii.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.mosque_rounded,
                        size: 20,
                        color: cafe.hasMusholla
                            ? semantic.good
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: LokaSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cafe.hasMusholla
                                  ? 'Musholla Tersedia'
                                  : 'Belum Ada Musholla di Lokasi',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: cafe.hasMusholla
                                    ? semantic.good
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                            if (cafe.hasMusholla && cafe.mushollaNotes != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  cafe.mushollaNotes!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: LokaSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FacilityBadge(
                      icon: Icons.ac_unit_rounded,
                      label: 'Indoor AC',
                      available: cafe.hasIndoorAc,
                    ),
                    _FacilityBadge(
                      icon: Icons.deck_rounded,
                      label: 'Area Outdoor',
                      available: cafe.hasOutdoorArea,
                    ),
                    _FacilityBadge(
                      icon: Icons.meeting_room_outlined,
                      label: 'Ruang Meeting',
                      available: cafe.hasMeetingRoom,
                    ),
                    _FacilityBadge(
                      icon: Icons.two_wheeler_rounded,
                      label: 'Parkir Motor',
                      available: cafe.hasParkingMotor,
                    ),
                    _FacilityBadge(
                      icon: Icons.directions_car_outlined,
                      label: 'Parkir Mobil',
                      available: cafe.hasParkingCar,
                    ),
                    if (cafe.seatingCapacity != null)
                      _FacilityBadge(
                        icon: Icons.event_seat_outlined,
                        label: '~${cafe.seatingCapacity} kursi',
                        available: true,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: LokaSpacing.sm),

        // 4. Price & Operating Hours Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(LokaSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.payments_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Menu termurah mulai ${formatIdr(cafe.minMenuPriceIdr)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                if (cafe.recommendedMenu != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Rekomendasi hemat: ${cafe.recommendedMenu}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: LokaSpacing.sm),
                const Divider(),
                const SizedBox(height: LokaSpacing.sm),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        formatOperatingHours(
                          openTime: cafe.openTime,
                          closeTime: cafe.closeTime,
                          is24Hours: cafe.is24Hours,
                        ),
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (cafe.isLateNight || cafe.is24Hours)
                      const WfcMetricPill(
                        icon: Icons.nightlight_round,
                        label: 'Ramah Lembur',
                        tone: MetricTone.good,
                        compact: true,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _wifiVerdict(double downMbps) {
    if (downMbps >= 100) return 'Sangat Kencang';
    if (downMbps >= 60) return 'Stabil Meeting HD';
    if (downMbps >= 35) return 'Lancar Kerja';
    return 'Cukup Browsing';
  }
}

class _SpeedStatColumn extends StatelessWidget {
  const _SpeedStatColumn({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 4),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _FacilityBadge extends StatelessWidget {
  const _FacilityBadge({
    required this.icon,
    required this.label,
    required this.available,
  });

  final IconData icon;
  final String label;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: available
            ? theme.colorScheme.surfaceContainerLow
            : Colors.transparent,
        borderRadius: BorderRadius.circular(LokaRadii.sm),
        border: Border.all(
          color: available
              ? theme.colorScheme.outlineVariant
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: available
                ? theme.colorScheme.onSurface
                : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: available
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
              decoration: available ? null : TextDecoration.lineThrough,
            ),
          ),
        ],
      ),
    );
  }
}
