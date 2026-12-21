import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/core/widgets/wfc_metric_pill.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class WfcTelemetrySection extends StatelessWidget {
  const WfcTelemetrySection({super.key, required this.cafe});

  final CafeSpot cafe;

  RoundedRectangleBorder _cardShape(ThemeData theme) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: theme.colorScheme.outlineVariant),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;

    final wifiVerdictTone = wifiTone(cafe.avgWifiDownMbps);
    final (Color verdictFg, Color verdictBg) = switch (wifiVerdictTone) {
      MetricTone.good => (semantic.good, semantic.goodContainer),
      MetricTone.moderate => (semantic.moderate, semantic.moderateContainer),
      MetricTone.poor => (semantic.poor, semantic.poorContainer),
      MetricTone.neutral => (
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.surfaceContainer,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Internet Telemetry Card
        Card(
          shape: _cardShape(theme),
          child: Padding(
            padding: const EdgeInsets.all(LokaSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Performa Wi-Fi Terukur',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: LokaSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: verdictBg,
                        borderRadius: BorderRadius.circular(LokaRadii.pill),
                      ),
                      child: Text(
                        _wifiVerdict(cafe.avgWifiDownMbps),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: verdictFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LokaSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _SpeedStatBox(
                        label: 'Rata-rata Unduh',
                        value: formatMbps(cafe.avgWifiDownMbps),
                      ),
                    ),
                    const SizedBox(width: LokaSpacing.sm),
                    Expanded(
                      child: _SpeedStatBox(
                        label: 'Rata-rata Unggah',
                        value: formatMbps(cafe.avgWifiUpMbps),
                      ),
                    ),
                  ],
                ),
                if (cafe.latestIspName != null) ...[
                  const SizedBox(height: LokaSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withValues(
                        alpha: 0.65,
                      ),
                      borderRadius: BorderRadius.circular(LokaRadii.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.router_outlined,
                          size: 14,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Provider: ${cafe.latestIspName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (cafe.wifiStabilityNote != null &&
                    cafe.wifiStabilityNote!.trim().isNotEmpty) ...[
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

        // 2. Outlets & Noise Objective 2-Column Equal-Height Grid
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MetricInfoCard(
                  title: 'Colokan Listrik',
                  pillLabel: cafe.outletAvailability.label,
                  tone: outletTone(cafe.outletAvailability),
                  description:
                      cafe.outletNotes ?? cafe.outletAvailability.description,
                ),
              ),
              const SizedBox(width: LokaSpacing.sm),
              Expanded(
                child: _MetricInfoCard(
                  title: 'Kebisingan',
                  pillLabel: cafe.noiseLevel.label,
                  tone: noiseTone(cafe.noiseLevel),
                  description: cafe.noiseNotes ?? cafe.noiseLevel.description,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: LokaSpacing.sm),

        // 3. Dedicated Musholla & Facilities Card
        Card(
          shape: _cardShape(theme),
          child: Padding(
            padding: const EdgeInsets.all(LokaSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fasilitas Pendukung WFC',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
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
                    borderRadius: BorderRadius.circular(14),
                    border: cafe.hasMusholla
                        ? null
                        : Border.all(color: theme.colorScheme.outlineVariant),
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
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (cafe.hasMusholla &&
                                cafe.mushollaNotes != null &&
                                cafe.mushollaNotes!.trim().isNotEmpty)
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
          shape: _cardShape(theme),
          child: Padding(
            padding: const EdgeInsets.all(LokaSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.payments_outlined,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: LokaSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Menu termurah mulai ${formatIdr(cafe.minMenuPriceIdr)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (cafe.recommendedMenu != null &&
                              cafe.recommendedMenu!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Rekomendasi hemat: ${cafe.recommendedMenu}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LokaSpacing.sm),
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                const SizedBox(height: LokaSpacing.sm),
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.access_time_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: LokaSpacing.sm),
                    Expanded(
                      child: Text(
                        formatOperatingHours(
                          openTime: cafe.openTime,
                          closeTime: cafe.closeTime,
                          is24Hours: cafe.is24Hours,
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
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

class _SpeedStatBox extends StatelessWidget {
  const _SpeedStatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricInfoCard extends StatelessWidget {
  const _MetricInfoCard({
    required this.title,
    required this.pillLabel,
    required this.tone,
    required this.description,
  });

  final String title;
  final String pillLabel;
  final MetricTone tone;
  final String description;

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

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(LokaSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(LokaRadii.pill),
              ),
              child: Text(
                pillLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
            ),
          ],
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: available
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.55)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(LokaRadii.sm),
        border: Border.all(
          color: available
              ? theme.colorScheme.primary.withValues(alpha: 0.25)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: available
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: available ? FontWeight.w600 : FontWeight.w500,
              color: available
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              decoration: available ? null : TextDecoration.lineThrough,
            ),
          ),
        ],
      ),
    );
  }
}
