import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/utils/formatters.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/domain/wfc_filter.dart';
import 'package:loka/features/explore/presentation/providers/wfc_filter_provider.dart';

Future<void> showWfcFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _WfcFilterSheetContent(),
  );
}

class _WfcFilterSheetContent extends ConsumerStatefulWidget {
  const _WfcFilterSheetContent();

  @override
  ConsumerState<_WfcFilterSheetContent> createState() =>
      _WfcFilterSheetContentState();
}

class _WfcFilterSheetContentState
    extends ConsumerState<_WfcFilterSheetContent> {
  late WfcFilter _draft;

  static const _pricePresets = <int?>[null, 20000, 25000, 30000, 40000];
  static const _wifiPresets = <double>[0, 30, 50, 75, 100];

  @override
  void initState() {
    super.initState();
    _draft = ref.read(wfcFilterProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: LokaSpacing.xs),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(LokaRadii.pill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LokaSpacing.md,
                LokaSpacing.sm,
                LokaSpacing.xs,
                LokaSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filter WFC Presisi',
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          'Saring kafe Semarang sesuai kebutuhan kerja saat ini',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _draft = WfcFilter(searchQuery: _draft.searchQuery);
                      });
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(LokaSpacing.md),
                children: [
                  // 1. Minimum Wi-Fi Speed
                  _SectionHeader(
                    title: 'Kecepatan Wi-Fi Minimum',
                    trailing: _draft.minWifiMbps == 0
                        ? 'Semua'
                        : '≥ ${_draft.minWifiMbps.round()} Mbps',
                  ),
                  Slider(
                    value: _draft.minWifiMbps,
                    min: 0,
                    max: 150,
                    divisions: 15,
                    label: _draft.minWifiMbps == 0
                        ? 'Semua'
                        : '${_draft.minWifiMbps.round()} Mbps',
                    onChanged: (value) {
                      setState(() {
                        _draft = _draft.copyWith(minWifiMbps: value);
                      });
                    },
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _wifiPresets.map((mbps) {
                      final selected = _draft.minWifiMbps == mbps;
                      return ChoiceChip(
                        label: Text(
                          mbps == 0 ? 'Semua' : '≥ ${mbps.round()} Mbps',
                        ),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _draft = _draft.copyWith(minWifiMbps: mbps);
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: LokaSpacing.xl),

                  // 2. Outlet Availability
                  const _SectionHeader(title: 'Ketersediaan Colokan'),
                  const SizedBox(height: LokaSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: OutletAvailability.values.map((level) {
                      final selected = _draft.outletLevels.contains(level);
                      return FilterChip(
                        avatar: const Icon(Icons.power_rounded, size: 16),
                        label: Text(level.label),
                        selected: selected,
                        onSelected: (_) {
                          final next = Set<OutletAvailability>.of(
                            _draft.outletLevels,
                          );
                          if (!next.add(level)) next.remove(level);
                          setState(() {
                            _draft = _draft.copyWith(outletLevels: next);
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: LokaSpacing.xl),

                  // 3. Noise Level
                  const _SectionHeader(title: 'Tingkat Kebisingan'),
                  const SizedBox(height: LokaSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: NoiseLevel.values.map((level) {
                      final selected = _draft.noiseLevels.contains(level);
                      return FilterChip(
                        avatar: const Icon(Icons.graphic_eq_rounded, size: 16),
                        label: Text(level.label),
                        selected: selected,
                        onSelected: (_) {
                          final next = Set<NoiseLevel>.of(_draft.noiseLevels);
                          if (!next.add(level)) next.remove(level);
                          setState(() {
                            _draft = _draft.copyWith(noiseLevels: next);
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: LokaSpacing.xl),

                  // 4. Max Minimum Menu Price
                  _SectionHeader(
                    title: 'Batas Harga Menu Termurah',
                    trailing: _draft.maxMinPriceIdr == null
                        ? 'Semua'
                        : '≤ ${formatIdrCompact(_draft.maxMinPriceIdr!)}',
                  ),
                  const SizedBox(height: LokaSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _pricePresets.map((price) {
                      final selected = _draft.maxMinPriceIdr == price;
                      return ChoiceChip(
                        label: Text(
                          price == null
                              ? 'Semua harga'
                              : '≤ ${formatIdrCompact(price)}',
                        ),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _draft = price == null
                                ? _draft.copyWith(clearMaxPrice: true)
                                : _draft.copyWith(maxMinPriceIdr: price);
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: LokaSpacing.xl),

                  // 5. Facilities & Operating Hours (Musholla prioritized!)
                  const _SectionHeader(title: 'Fasilitas & Jam Operasional'),
                  const SizedBox(height: LokaSpacing.xs),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.mosque_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text('Tersedia Musholla'),
                    subtitle: const Text(
                      'Hanya tampilkan spot dengan musholla & tempat wudhu',
                    ),
                    value: _draft.onlyWithMusholla,
                    onChanged: (v) {
                      setState(() {
                        _draft = _draft.copyWith(onlyWithMusholla: v);
                      });
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.nightlight_round),
                    title: const Text('Buka Larut Malam / 24 Jam'),
                    subtitle: const Text(
                      'Cocok untuk nugas atau lembur selepas pukul 23:00',
                    ),
                    value: _draft.onlyLateNight,
                    onChanged: (v) {
                      setState(() {
                        _draft = _draft.copyWith(onlyLateNight: v);
                      });
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.meeting_room_outlined),
                    title: const Text('Ruang Meeting / Phone Booth'),
                    subtitle: const Text(
                      'Ruang tertutup untuk presentasi atau panggilan klien',
                    ),
                    value: _draft.onlyWithMeetingRoom,
                    onChanged: (v) {
                      setState(() {
                        _draft = _draft.copyWith(onlyWithMeetingRoom: v);
                      });
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.ac_unit_rounded),
                    title: const Text('Ruangan Indoor Ber-AC'),
                    value: _draft.onlyIndoorAc,
                    onChanged: (v) {
                      setState(() {
                        _draft = _draft.copyWith(onlyIndoorAc: v);
                      });
                    },
                  ),

                  const SizedBox(height: LokaSpacing.lg),

                  // 6. Sorting
                  const _SectionHeader(title: 'Urutkan Hasil'),
                  const SizedBox(height: LokaSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CafeSortOption.values.map((option) {
                      return ChoiceChip(
                        label: Text(option.label),
                        selected: _draft.sortBy == option,
                        onSelected: (_) {
                          setState(() {
                            _draft = _draft.copyWith(sortBy: option);
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: LokaSpacing.xl),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(LokaSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        ref
                            .read(wfcFilterProvider.notifier)
                            .applyFilter(_draft);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: Text(
                        _draft.activeFilterCount == 0
                            ? 'Tampilkan Semua Spot'
                            : 'Terapkan ${_draft.activeFilterCount} Filter',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
      ],
    );
  }
}
