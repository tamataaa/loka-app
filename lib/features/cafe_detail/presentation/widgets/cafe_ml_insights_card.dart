import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/ml/loka_ml_api_service.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class CafeMlInsightsCard extends ConsumerStatefulWidget {
  const CafeMlInsightsCard({super.key, required this.cafe});

  final CafeSpot cafe;

  @override
  ConsumerState<CafeMlInsightsCard> createState() => _CafeMlInsightsCardState();
}

class _CafeMlInsightsCardState extends ConsumerState<CafeMlInsightsCard> {
  static const _dayShortLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  late int _selectedDayOfWeek;

  @override
  void initState() {
    super.initState();
    _selectedDayOfWeek = (DateTime.now().weekday - 1).clamp(0, 6);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;

    final insightAsync = ref.watch(cafeMlInsightProvider(widget.cafe));
    final baseMbps = LokaMlApiService.effectiveBaseMbps(
      widget.cafe.avgWifiDownMbps,
    );
    final bestTimeAsync = ref.watch(
      cafeBestTimeProvider((
        cafeId: widget.cafe.id,
        baseMbps: baseMbps,
        dayOfWeek: _selectedDayOfWeek,
      )),
    );

    final insight = insightAsync.valueOrNull;
    final bestTime = bestTimeAsync.valueOrNull;

    // Hide cleanly when the optional ML backend is offline.
    if (insight == null && bestTime == null) {
      return const SizedBox.shrink();
    }

    final bestHourSet = bestTime != null
        ? bestTime.bestHours.map((h) => h.hour).toSet()
        : const <int>{};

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
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Analisis AI & Jam Terbaik WFC',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            if (insight != null) ...[
              const SizedBox(height: LokaSpacing.sm),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (insight.wfcClass != null)
                    _buildWfcClassBadge(
                      theme: theme,
                      semantic: semantic,
                      result: insight.wfcClass!,
                    ),
                  if (insight.cluster != null)
                    _buildClusterBadge(
                      theme: theme,
                      result: insight.cluster!,
                    ),
                ],
              ),
            ],

            if (bestTime != null) ...[
              const SizedBox(height: LokaSpacing.md),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              const SizedBox(height: LokaSpacing.sm),
              Text(
                'Prediksi Jam Terbaik WFC',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: LokaSpacing.xs),

              // 7 compact day chips fitting 390px comfortably
              Row(
                children: List.generate(_dayShortLabels.length, (index) {
                  final selected = index == _selectedDayOfWeek;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: index == 0 ? 0 : 2,
                        right: index == 6 ? 0 : 2,
                      ),
                      child: Material(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () =>
                              setState(() => _selectedDayOfWeek = index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _dayShortLabels[index],
                                  maxLines: 1,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: selected
                                        ? theme.colorScheme.onPrimary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: LokaSpacing.sm),

              // Top 3 recommended hours
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: bestTime.bestHours.map((hour) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.goodContainer,
                      borderRadius: BorderRadius.circular(LokaRadii.pill),
                    ),
                    child: Text(
                      '${hour.timeLabel} · ${hour.predictedMbps.toStringAsFixed(0)} Mbps',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: semantic.good,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: LokaSpacing.sm),

              // Compact 15-bar hourly crowd chart (08:00 - 22:00)
              SizedBox(
                height: 68,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: bestTime.hourlyPredictions.map((entry) {
                    final isBest = bestHourSet.contains(entry.hour);
                    final barHeight = (entry.crowdScore / 100.0 * 44.0).clamp(
                      6.0,
                      44.0,
                    );
                    final barColor = isBest
                        ? semantic.good
                        : (entry.crowdScore >= 75
                              ? semantic.moderate
                              : theme.colorScheme.primary.withValues(
                                  alpha: 0.35,
                                ));
                    final showTick = entry.hour % 3 == 0 || entry.hour == 8 || entry.hour == 22;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Tooltip(
                          message:
                              '${entry.timeLabel}: ${entry.predictedMbps.toStringAsFixed(1)} Mbps · Ramai ${entry.crowdScore.round()}/100',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: barHeight,
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                height: 14,
                                child: showTick
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          entry.hour.toString().padLeft(2, '0'),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontSize: 9,
                                                color: isBest
                                                    ? semantic.good
                                                    : theme
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                                fontWeight: isBest
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                              ),
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (bestTime.summary.isNotEmpty) ...[
                const SizedBox(height: LokaSpacing.xs),
                Text(
                  bestTime.summary,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWfcClassBadge({
    required ThemeData theme,
    required LokaSemanticColors semantic,
    required MlWfcClassResult result,
  }) {
    final (Color fg, Color bg, IconData icon) = switch (result.wfcClass) {
      'Ideal Meeting' => (
        semantic.good,
        semantic.goodContainer,
        Icons.videocam_outlined,
      ),
      'Cocok Nugas' => (
        theme.colorScheme.primary,
        theme.colorScheme.primaryContainer,
        Icons.laptop_mac_rounded,
      ),
      _ => (
        semantic.moderate,
        semantic.moderateContainer,
        Icons.local_cafe_outlined,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(LokaRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          Text(
            '${result.wfcClass} · ${result.confidencePercent}%',
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClusterBadge({
    required ThemeData theme,
    required MlClusterResult result,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(LokaRadii.pill),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.hub_outlined,
            size: 15,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Text(
            result.clusterLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
