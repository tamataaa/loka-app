import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class PeakHoursChart extends StatefulWidget {
  const PeakHoursChart({super.key, required this.cafe});

  final CafeSpot cafe;

  @override
  State<PeakHoursChart> createState() => _PeakHoursChartState();
}

class _PeakHoursChartState extends State<PeakHoursChart> {
  int? _touchedHour;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
    final currentHour = DateTime.now().hour;

    final startHour = widget.cafe.is24Hours ? 0 : 7;
    final endHour = 23;
    final visibleHours = [for (var h = startHour; h <= endHour; h++) h];

    final activeHour = _touchedHour ?? currentHour;
    final activeDensity =
        (activeHour >= 0 && activeHour < widget.cafe.peakHours.length)
        ? widget.cafe.peakHours[activeHour]
        : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(LokaSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Grafik Jam Ramai', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Pola kepadatan pengunjung per jam (WIB)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.goodContainer,
                    borderRadius: BorderRadius.circular(LokaRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: semantic.good,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Fokus: ${widget.cafe.bestFocusWindowLabel}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: semantic.good,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: LokaSpacing.sm),
            // Live / touched hour summary line
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(LokaRadii.sm),
              ),
              child: Row(
                children: [
                  Text(
                    '${activeHour.toString().padLeft(2, '0')}:00 WIB',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activeHour == currentHour
                          ? 'Sekarang · ${_crowdLabel(activeDensity)} ($activeDensity%)'
                          : '${_crowdLabel(activeDensity)} ($activeDensity%)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: LokaSpacing.md),
            SizedBox(
              height: 152,
              child: BarChart(
                BarChartData(
                  maxY: 100,
                  minY: 0,
                  alignment: BarChartAlignment.spaceBetween,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 50,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: theme.colorScheme.outlineVariant,
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final hour = group.x;
                        final pct = rod.toY.round();
                        return BarTooltipItem(
                          '${hour.toString().padLeft(2, '0')}:00\n${_crowdLabel(pct)} ($pct%)',
                          theme.textTheme.labelSmall!.copyWith(
                            color: theme.colorScheme.onInverseSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.spot == null) {
                        return;
                      }
                      final hour = response.spot!.touchedBarGroup.x;
                      if (_touchedHour != hour) {
                        setState(() => _touchedHour = hour);
                      }
                    },
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (value, _) {
                          final hour = value.toInt();
                          final step = widget.cafe.is24Hours ? 4 : 3;
                          if ((hour - startHour) % step != 0 &&
                              hour != endHour) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${hour.toString().padLeft(2, '0')}h',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: hour == currentHour
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: hour == currentHour
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: visibleHours.map((hour) {
                    final density = hour < widget.cafe.peakHours.length
                        ? widget.cafe.peakHours[hour].toDouble()
                        : 0.0;
                    final isCurrent = hour == currentHour;
                    final isTouched = hour == _touchedHour;

                    Color barColor;
                    if (isCurrent || isTouched) {
                      barColor = theme.colorScheme.primary;
                    } else if (density >= 80) {
                      barColor = semantic.moderate.withValues(alpha: 0.78);
                    } else if (density <= 0) {
                      barColor = theme.colorScheme.surfaceContainerHighest;
                    } else {
                      barColor = theme.colorScheme.primary.withValues(
                        alpha: 0.34,
                      );
                    }

                    return BarChartGroupData(
                      x: hour,
                      barRods: [
                        BarChartRodData(
                          toY: density == 0 ? 3 : density,
                          width: widget.cafe.is24Hours ? 8 : 11,
                          color: barColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _crowdLabel(int density) {
    if (density <= 0) return 'Tutup';
    if (density < 40) return 'Sepi · Sangat kondusif';
    if (density < 70) return 'Sedang · Nyaman bekerja';
    if (density < 85) return 'Cukup ramai';
    return 'Jam puncak · Padat';
  }
}
