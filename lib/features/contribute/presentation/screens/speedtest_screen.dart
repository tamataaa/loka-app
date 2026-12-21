import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/contribute/data/cafe_report_repository.dart';
import 'package:loka/features/contribute/data/wifi_speedtest_service.dart';
import 'package:loka/features/contribute/domain/cafe_report_input.dart';
import 'package:loka/features/contribute/presentation/widgets/cafe_picker_sheet.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/explore_cafes_provider.dart';

class SpeedtestScreen extends ConsumerStatefulWidget {
  const SpeedtestScreen({super.key, this.initialCafeId});

  final String? initialCafeId;

  @override
  ConsumerState<SpeedtestScreen> createState() => _SpeedtestScreenState();
}

class _SpeedtestScreenState extends ConsumerState<SpeedtestScreen> {
  final _wifiDownController = TextEditingController();
  final _wifiUpController = TextEditingController();
  final _noteController = TextEditingController();

  String? _selectedCafeId;
  OutletAvailability? _outletAvailability;
  NoiseLevel? _noiseLevel;

  SpeedtestProgress _speedtest = SpeedtestProgress.idle;
  bool _isRunningSpeedtest = false;
  bool _isFromSpeedtest = false;
  bool _isSubmitting = false;
  bool _speedtestCancelled = false;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _selectedCafeId = widget.initialCafeId;
  }

  @override
  void didUpdateWidget(covariant SpeedtestScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCafeId != null &&
        widget.initialCafeId != oldWidget.initialCafeId) {
      setState(() => _selectedCafeId = widget.initialCafeId);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _speedtestCancelled = true;
    _wifiDownController.dispose();
    _wifiUpController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? theme.colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _startSpeedtest() async {
    if (_isRunningSpeedtest) return;
    setState(() {
      _isRunningSpeedtest = true;
      _speedtestCancelled = false;
      _speedtest = const SpeedtestProgress(
        stage: SpeedtestStage.ping,
        progress: 0.05,
      );
    });

    try {
      final service = ref.read(wifiSpeedtestServiceProvider);
      final result = await service.run(
        isCancelled: () => _speedtestCancelled || _isDisposed,
        onProgress: (progress) {
          if (!mounted || _isDisposed || _speedtestCancelled) return;
          setState(() => _speedtest = progress);
        },
      );

      if (!mounted || _isDisposed || _speedtestCancelled) return;
      setState(() {
        _isRunningSpeedtest = false;
        _isFromSpeedtest = true;
        _wifiDownController.text = result.downloadMbps.toStringAsFixed(1);
        _wifiUpController.text = result.uploadMbps.toStringAsFixed(1);
      });
      _showSnack(
        'Speedtest selesai: ${result.downloadMbps.toStringAsFixed(1)} / ${result.uploadMbps.toStringAsFixed(1)} Mbps (ping ${result.pingMs} ms).',
      );
    } on SpeedtestCancelledException {
      if (!mounted || _isDisposed) return;
      setState(() {
        _isRunningSpeedtest = false;
        _speedtest = SpeedtestProgress.idle;
      });
    } catch (e) {
      if (!mounted || _isDisposed) return;
      setState(() {
        _isRunningSpeedtest = false;
        _speedtest = const SpeedtestProgress(
          stage: SpeedtestStage.error,
          progress: 0,
          errorMessage: 'Gagal mengukur Wi-Fi. Pastikan koneksi aktif.',
        );
      });
      _showSnack('Speedtest gagal: $e', isError: true);
    }
  }

  void _cancelSpeedtest() {
    setState(() {
      _speedtestCancelled = true;
      _isRunningSpeedtest = false;
      _speedtest = SpeedtestProgress.idle;
    });
  }

  double? _parseMbps(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final val = double.tryParse(normalized);
    if (val == null || val < 0) return null;
    return val;
  }

  Future<void> _submitReport(
    List<CafeSpot> cafes, {
    String? fallbackCafeId,
  }) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showSnack(
        'Silakan masuk di menu Profil terlebih dahulu untuk mengirim laporan.',
      );
      GoRouter.maybeOf(context)?.go('/profile');
      return;
    }

    final targetCafeId = _selectedCafeId ?? fallbackCafeId;
    if (targetCafeId == null || !cafes.any((c) => c.id == targetCafeId)) {
      _showSnack('Pilih kafe terlebih dahulu.', isError: true);
      return;
    }

    final input = CafeReportInput(
      cafeId: targetCafeId,
      wifiDownMbps: _parseMbps(_wifiDownController.text),
      wifiUpMbps: _parseMbps(_wifiUpController.text),
      outletAvailability: _outletAvailability,
      noiseLevel: _noiseLevel,
      note: _noteController.text,
    );

    if (!input.hasAnySignal) {
      _showSnack(
        'Jalankan Speedtest atau isi minimal satu informasi kondisi kafe.',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(cafeReportRepositoryProvider)
          .submitReport(input: input, user: user);

      ref.invalidate(allSemarangCafesProvider);
      ref.invalidate(exploreCafesProvider);
      ref.invalidate(cafeByIdProvider(targetCafeId));

      if (!mounted) return;
      setState(() {
        _wifiDownController.clear();
        _wifiUpController.clear();
        _noteController.clear();
        _outletAvailability = null;
        _noiseLevel = null;
        _isFromSpeedtest = false;
        _speedtest = SpeedtestProgress.idle;
      });
      _showSnack('Laporan terkirim! Data kafe otomatis diperbarui.');
    } catch (e) {
      _showSnack('Gagal mengirim laporan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _openCafePicker(List<CafeSpot> cafes) async {
    final selected = await showCafePickerSheet(
      context,
      cafes: cafes,
      selectedCafeId: _selectedCafeId,
    );
    if (selected != null && mounted) {
      setState(() => _selectedCafeId = selected.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
    final cafesAsync = ref.watch(allSemarangCafesProvider);
    final cafes = cafesAsync.valueOrNull ?? const <CafeSpot>[];

    CafeSpot? selectedCafe;
    if (_selectedCafeId != null) {
      for (final c in cafes) {
        if (c.id == _selectedCafeId) {
          selectedCafe = c;
          break;
        }
      }
    }
    if (selectedCafe == null && cafes.isNotEmpty && _selectedCafeId == null) {
      selectedCafe = cafes.first;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Wi-Fi Speedtest')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          LokaSpacing.md,
          LokaSpacing.sm,
          LokaSpacing.md,
          LokaSpacing.xl,
        ),
        children: [
          // 1. Cafe Picker
          Text('Pilih Kafe', style: theme.textTheme.titleSmall),
          const SizedBox(height: LokaSpacing.xs),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.local_cafe_rounded,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                selectedCafe?.name ??
                    (cafesAsync.isLoading
                        ? 'Memuat daftar kafe...'
                        : 'Pilih lokasi kafe'),
                style: theme.textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                selectedCafe?.district ??
                    'Tap untuk mencari kafe di Kota Semarang',
                style: theme.textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.search_rounded),
              onTap: cafes.isEmpty ? null : () => _openCafePicker(cafes),
            ),
          ),

          const SizedBox(height: LokaSpacing.md),

          // 2. Automatic Wi-Fi Speedtest Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(LokaSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.speed_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Wi-Fi Speedtest Otomatis',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (_isFromSpeedtest)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.goodContainer,
                            borderRadius: BorderRadius.circular(LokaRadii.pill),
                          ),
                          child: Text(
                            'Siap kirim',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: semantic.good,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ukur ping, kecepatan unduh, & unggah Wi-Fi tempat kamu berada secara langsung, lalu otomatis mengisi form laporan.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _SpeedMetricTile(
                          label: 'Ping',
                          value: _speedtest.pingMs != null
                              ? '${_speedtest.pingMs} ms'
                              : '--',
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.xs),
                      Expanded(
                        child: _SpeedMetricTile(
                          label: 'Unduh',
                          value: _speedtest.downloadMbps != null
                              ? '${_speedtest.downloadMbps!.toStringAsFixed(1)} Mbps'
                              : (_speedtest.stage == SpeedtestStage.download &&
                                        _speedtest.liveMbps != null
                                    ? '${_speedtest.liveMbps!.toStringAsFixed(1)} Mbps'
                                    : '--'),
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.xs),
                      Expanded(
                        child: _SpeedMetricTile(
                          label: 'Unggah',
                          value: _speedtest.uploadMbps != null
                              ? '${_speedtest.uploadMbps!.toStringAsFixed(1)} Mbps'
                              : '--',
                        ),
                      ),
                    ],
                  ),
                  if (_isRunningSpeedtest) ...[
                    const SizedBox(height: LokaSpacing.md),
                    LinearProgressIndicator(value: _speedtest.progress),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _stageLabel(_speedtest),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        TextButton(
                          onPressed: _cancelSpeedtest,
                          child: const Text('Batal'),
                        ),
                      ],
                    ),
                  ] else ...[
                    if (_speedtest.stage == SpeedtestStage.error &&
                        _speedtest.errorMessage != null) ...[
                      const SizedBox(height: LokaSpacing.sm),
                      Text(
                        _speedtest.errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: LokaSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _startSpeedtest,
                        icon: const Icon(Icons.network_check_rounded),
                        label: Text(
                          _speedtest.stage == SpeedtestStage.done
                              ? 'Ukur Ulang Speedtest'
                              : 'Mulai Speedtest Otomatis',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: LokaSpacing.md),

          // 3. Report Form Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(LokaSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Form Laporan Kondisi WFC',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (_isFromSpeedtest) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: semantic.good,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Terisi otomatis dari Speedtest',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: semantic.good,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: LokaSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _wifiDownController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) {
                            if (_isFromSpeedtest) {
                              setState(() => _isFromSpeedtest = false);
                            }
                          },
                          decoration: const InputDecoration(
                            labelText: 'Unduh (Mbps)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _wifiUpController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) {
                            if (_isFromSpeedtest) {
                              setState(() => _isFromSpeedtest = false);
                            }
                          },
                          decoration: const InputDecoration(
                            labelText: 'Unggah (Mbps)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  Text('Ketersediaan Colokan', style: theme.textTheme.titleSmall),
                  const SizedBox(height: LokaSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: OutletAvailability.values.map((level) {
                      final selected = _outletAvailability == level;
                      return ChoiceChip(
                        label: Text(level.label),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _outletAvailability = selected ? null : level;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  Text('Tingkat Kebisingan', style: theme.textTheme.titleSmall),
                  const SizedBox(height: LokaSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: NoiseLevel.values.map((level) {
                      final selected = _noiseLevel == level;
                      return ChoiceChip(
                        label: Text(level.label),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _noiseLevel = selected ? null : level;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  TextField(
                    controller: _noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan lapangan (opsional)',
                      hintText:
                          'Misal: Wi-Fi stabil buat Zoom, colokan banyak di lantai 2.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (_isSubmitting || _isRunningSpeedtest)
                          ? null
                          : () => _submitReport(
                              cafes,
                              fallbackCafeId: selectedCafe?.id,
                            ),
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                      label: const Text('Kirim Laporan Kondisi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _stageLabel(SpeedtestProgress progress) {
    return switch (progress.stage) {
      SpeedtestStage.ping => 'Mengukur latensi (ping)...',
      SpeedtestStage.download => progress.liveMbps != null
          ? 'Mengukur kecepatan unduh · ${progress.liveMbps!.toStringAsFixed(1)} Mbps'
          : 'Mengukur kecepatan unduh...',
      SpeedtestStage.upload => 'Mengukur kecepatan unggah...',
      SpeedtestStage.done => 'Pengukuran selesai',
      SpeedtestStage.error => progress.errorMessage ?? 'Pengukuran gagal',
      SpeedtestStage.idle => '',
    };
  }
}

class _SpeedMetricTile extends StatelessWidget {
  const _SpeedMetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(LokaRadii.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
