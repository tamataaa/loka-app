import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/contribute/data/cafe_report_repository.dart';
import 'package:loka/features/contribute/data/network_info_service.dart';
import 'package:loka/features/contribute/data/wifi_speedtest_service.dart';
import 'package:loka/features/contribute/domain/cafe_report_input.dart';
import 'package:loka/features/contribute/presentation/widgets/cafe_picker_sheet.dart';
import 'package:loka/features/contribute/presentation/widgets/loka_speed_gauge.dart';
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
  NetworkIspInfo? _ispInfo;
  bool _isDetectingIsp = false;
  ConnectionKind? _measuredConnection;
  ConnectionKind? _checkedConnection;
  bool _isRunningSpeedtest = false;
  bool _isFromSpeedtest = false;
  bool _isSubmitting = false;
  bool _speedtestCancelled = false;
  bool _isDisposed = false;
  WifiSpeedtestService? _activeSpeedtestService;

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
    _activeSpeedtestService?.abortActiveRun();
    _activeSpeedtestService = null;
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

  Future<void> _detectIsp() async {
    try {
      final info = await ref.read(ispInfoServiceProvider).fetchIspInfo();
      if (!mounted || _isDisposed || _speedtestCancelled) return;
      setState(() {
        _ispInfo = info;
        _isDetectingIsp = false;
      });
    } catch (_) {
      if (!mounted || _isDisposed) return;
      setState(() => _isDetectingIsp = false);
    }
  }

  Future<void> _startSpeedtest() async {
    if (_isRunningSpeedtest) return;
    setState(() {
      _isRunningSpeedtest = true;
      _speedtestCancelled = false;
      _isDetectingIsp = true;
      _speedtest = const SpeedtestProgress(
        stage: SpeedtestStage.ping,
        progress: 0.05,
      );
    });

    final latestConn = await ref
        .read(networkConnectionServiceProvider)
        .checkConnection();
    if (!mounted || _isDisposed || _speedtestCancelled) return;
    setState(() {
      _checkedConnection = latestConn;
      _measuredConnection = latestConn;
    });

    unawaited(_detectIsp());

    try {
      final service = ref.read(wifiSpeedtestServiceProvider);
      _activeSpeedtestService = service;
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
    } finally {
      _activeSpeedtestService = null;
    }
  }

  void _cancelSpeedtest() {
    _activeSpeedtestService?.abortActiveRun();
    _activeSpeedtestService = null;
    setState(() {
      _speedtestCancelled = true;
      _isRunningSpeedtest = false;
      _isDetectingIsp = false;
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
      _showSnack('Masuk terlebih dahulu untuk mengirim laporan.');
      GoRouter.maybeOf(context)?.go('/profile');
      return;
    }

    final targetCafeId = _selectedCafeId ?? fallbackCafeId;
    if (targetCafeId == null || !cafes.any((c) => c.id == targetCafeId)) {
      _showSnack('Pilih kafe terlebih dahulu.', isError: true);
      return;
    }

    final currentConnection =
        _checkedConnection ??
        ref.read(connectionKindProvider).valueOrNull ??
        ConnectionKind.unknown;
    final isOnWifi =
        _measuredConnection == ConnectionKind.wifi ||
        (_measuredConnection == null &&
            currentConnection == ConnectionKind.wifi);

    final input = CafeReportInput(
      cafeId: targetCafeId,
      wifiDownMbps: _parseMbps(_wifiDownController.text),
      wifiUpMbps: _parseMbps(_wifiUpController.text),
      outletAvailability: _outletAvailability,
      noiseLevel: _noiseLevel,
      ispName: (isOnWifi && _ispInfo != null) ? _ispInfo!.ispName : null,
      note: _noteController.text,
    );

    if (!input.hasAnySignal) {
      _showSnack(
        'Isi minimal satu kondisi kafe.',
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
        _measuredConnection = null;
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

  RoundedRectangleBorder _cardShape(ThemeData theme) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: theme.colorScheme.outlineVariant),
    );
  }

  InputDecoration _softInputDecoration(
    ThemeData theme, {
    required String labelText,
    String? hintText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      filled: true,
      fillColor: theme.colorScheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.lokaColors;
    final connectionAsync = ref.watch(connectionKindProvider);
    ref.listen<AsyncValue<ConnectionKind>>(connectionKindProvider, (_, next) {
      final kind = next.valueOrNull;
      if (kind != null && kind != _checkedConnection && mounted) {
        setState(() => _checkedConnection = kind);
      }
    });
    final connectionKind =
        _checkedConnection ??
        connectionAsync.valueOrNull ??
        ConnectionKind.unknown;
    final isMobileData = connectionKind == ConnectionKind.mobile;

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

    final isDark = theme.brightness == Brightness.dark;
    final downloadMbps = switch (_speedtest.stage) {
      SpeedtestStage.download => _speedtest.liveMbps,
      SpeedtestStage.upload || SpeedtestStage.done => _speedtest.downloadMbps,
      _ => null,
    };
    final uploadMbps = switch (_speedtest.stage) {
      SpeedtestStage.upload => _speedtest.liveMbps,
      SpeedtestStage.done => _speedtest.uploadMbps,
      _ => null,
    };
    final downloadValue = downloadMbps != null
        ? downloadMbps.toStringAsFixed(1).replaceAll('.', ',')
        : '—';
    final uploadValue = uploadMbps != null
        ? uploadMbps.toStringAsFixed(1).replaceAll('.', ',')
        : '—';

    final gaugeSpeedMbps = switch (_speedtest.stage) {
      SpeedtestStage.download => _speedtest.liveMbps ?? 0,
      SpeedtestStage.upload => _speedtest.liveMbps ?? 0,
      SpeedtestStage.done => _speedtest.downloadMbps ?? 0,
      _ => 0.0,
    };
    final isUploadPhase = _speedtest.stage == SpeedtestStage.upload;
    final gaugePhaseLabel = switch (_speedtest.stage) {
      SpeedtestStage.ping => 'Mengukur Ping...',
      SpeedtestStage.download => 'Unduh · Mbps',
      SpeedtestStage.upload => 'Unggah · Mbps',
      SpeedtestStage.done => 'Unduh · Mbps',
      SpeedtestStage.error => 'Gagal Mengukur',
      SpeedtestStage.idle => 'Siap Ukur · Mbps',
    };

    final suitability = WfcSuitabilityScores.fromMeasurements(
      downloadMbps: downloadMbps,
      uploadMbps: uploadMbps,
      pingMs: _speedtest.pingMs,
    );

    final indigoColor =
        isDark ? const Color(0xFFA5B4FC) : const Color(0xFF5B50E6);
    final downloadBg =
        isDark ? const Color(0xFF0E2B26) : const Color(0xFFECF7F3);
    final downloadBorder =
        isDark ? const Color(0xFF1A433C) : const Color(0xFFD6EDE5);
    final downloadIconBg =
        isDark ? const Color(0xFF153E36) : const Color(0xFFD5EFE6);
    final uploadBg =
        isDark ? const Color(0xFF1E1B33) : const Color(0xFFF2F0FE);
    final uploadBorder =
        isDark ? const Color(0xFF332D57) : const Color(0xFFE1DCFA);
    final uploadIconBg =
        isDark ? const Color(0xFF2B264C) : const Color(0xFFE2DDFD);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            LokaSpacing.md,
            LokaSpacing.md,
            LokaSpacing.md,
            MediaQuery.paddingOf(context).bottom + LokaSpacing.xl,
          ),
          children: [
            Text(
              'Wi-Fi Speedtest',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: LokaSpacing.md),

            // 1. Cafe Picker
            Text(
              'Pilih Kafe yang Dikunjungi',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: LokaSpacing.xs),
            Card(
              shape: _cardShape(theme),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: cafes.isEmpty ? null : () => _openCafePicker(cafes),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LokaSpacing.md,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.local_cafe_rounded,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedCafe?.name ??
                                  (cafesAsync.isLoading
                                      ? 'Memuat daftar kafe...'
                                      : 'Pilih lokasi kafe'),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              selectedCafe?.district ?? 'Pilih kafe',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.search_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: LokaSpacing.md),

            // 2. Automatic Wi-Fi Speedtest Card
            Card(
              shape: _cardShape(theme),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LokaSpacing.md,
                  vertical: 14,
                ),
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
                        Expanded(
                          child: Text(
                            'Wi-Fi Speedtest Otomatis',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (_isFromSpeedtest)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: semantic.goodContainer,
                              borderRadius: BorderRadius.circular(
                                LokaRadii.pill,
                              ),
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
                    if (isMobileData) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.moderateContainer,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: semantic.moderate.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.signal_cellular_alt_rounded,
                              size: 18,
                              color: semantic.moderate,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Kamu sedang memakai Data Seluler. Sambungkan ke Wi-Fi kafe dulu agar data akurat.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? theme.colorScheme.onSurface
                                      : semantic.moderate,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    // 2 side-by-side Download / Upload metric cards
                    Row(
                      children: [
                        Expanded(
                          child: _ThroughputCard(
                            label: 'Unduh',
                            value: downloadValue,
                            icon: Icons.arrow_downward_rounded,
                            backgroundColor: downloadBg,
                            borderColor: downloadBorder,
                            iconBgColor: downloadIconBg,
                            accentColor: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: LokaSpacing.sm),
                        Expanded(
                          child: _ThroughputCard(
                            label: 'Unggah',
                            value: uploadValue,
                            icon: Icons.arrow_upward_rounded,
                            backgroundColor: uploadBg,
                            borderColor: uploadBorder,
                            iconBgColor: uploadIconBg,
                            accentColor: indigoColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Ping ms strip (Idle / Unduh / Unggah)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Ping ms',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 14),
                            _PingInlineItem(
                              icon: Icons.schedule_rounded,
                              iconColor: theme.colorScheme.onSurfaceVariant,
                              label: 'Idle',
                              value: _speedtest.pingMs?.toString() ?? '—',
                            ),
                            const SizedBox(width: 14),
                            _PingInlineItem(
                              icon: Icons.arrow_downward_rounded,
                              iconColor: theme.colorScheme.primary,
                              label: 'Unduh',
                              value:
                                  _speedtest.downloadPingMs?.toString() ?? '—',
                            ),
                            const SizedBox(width: 14),
                            _PingInlineItem(
                              icon: Icons.arrow_upward_rounded,
                              iconColor: indigoColor,
                              label: 'Unggah',
                              value: _speedtest.uploadPingMs?.toString() ?? '—',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Kelayakan WFC 4 mini cards
                    Text(
                      'Kelayakan WFC',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _SuitabilityMiniCard(
                            icon: Icons.web_asset_rounded,
                            label: 'Browsing/Nugas',
                            score: suitability.browsing,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _SuitabilityMiniCard(
                            icon: Icons.videocam_outlined,
                            label: 'Video Call',
                            score: suitability.videoCall,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _SuitabilityMiniCard(
                            icon: Icons.smart_display_outlined,
                            label: 'Streaming',
                            score: suitability.streaming,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _SuitabilityMiniCard(
                            icon: Icons.file_upload_outlined,
                            label: 'Upload File Besar',
                            score: suitability.largeUpload,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Radial Speedometer Gauge
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: LokaSpeedGauge(
                        speedMbps: gaugeSpeedMbps,
                        phaseLabel: gaugePhaseLabel,
                        isUploadPhase: isUploadPhase,
                        isIdle: _speedtest.stage == SpeedtestStage.idle,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // ISP & City Footer Row
                    Row(
                      children: [
                        Icon(
                          Icons.router_outlined,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _ispInfo != null
                                ? (_ispInfo!.city != null &&
                                          _ispInfo!.city!.trim().isNotEmpty
                                      ? _ispInfo!.displayLabel
                                      : '${_ispInfo!.ispName} · ${selectedCafe?.district ?? 'Semarang'}')
                                : (_isDetectingIsp
                                      ? 'Mendeteksi provider...'
                                      : 'Cloudflare Speedtest · ${selectedCafe?.district ?? 'Semarang'}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (connectionKind == ConnectionKind.wifi ||
                            connectionKind == ConnectionKind.mobile) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: connectionKind == ConnectionKind.wifi
                                  ? theme.colorScheme.primaryContainer
                                  : semantic.moderateContainer,
                              borderRadius: BorderRadius.circular(
                                LokaRadii.pill,
                              ),
                            ),
                            child: Text(
                              connectionKind == ConnectionKind.wifi
                                  ? 'Wi-Fi'
                                  : 'Data Seluler',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: connectionKind == ConnectionKind.wifi
                                    ? theme.colorScheme.primary
                                    : semantic.moderate,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (_isRunningSpeedtest) ...[
                      const SizedBox(height: LokaSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(LokaRadii.pill),
                        child: LinearProgressIndicator(
                          value: _speedtest.progress,
                          minHeight: 6,
                        ),
                      ),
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
                      const SizedBox(height: LokaSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: _startSpeedtest,
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.wifi_rounded, size: 19),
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
              shape: _cardShape(theme),
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Form Laporan Kondisi WFC',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_isFromSpeedtest) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            _measuredConnection == ConnectionKind.mobile
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_rounded,
                            size: 16,
                            color: _measuredConnection == ConnectionKind.mobile
                                ? semantic.moderate
                                : semantic.good,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _measuredConnection == ConnectionKind.mobile
                                  ? 'Diukur via Data Seluler · pastikan angka sesuai Wi-Fi kafe'
                                  : 'Terisi otomatis dari Speedtest',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color:
                                    _measuredConnection == ConnectionKind.mobile
                                    ? semantic.moderate
                                    : semantic.good,
                              ),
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
                            decoration: _softInputDecoration(
                              theme,
                              labelText: 'Unduh (Mbps)',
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
                            decoration: _softInputDecoration(
                              theme,
                              labelText: 'Unggah (Mbps)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: LokaSpacing.md),
                    Text(
                      'Ketersediaan Colokan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: LokaSpacing.xs),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: OutletAvailability.values.map((level) {
                        final selected = _outletAvailability == level;
                        return ChoiceChip(
                          label: Text(level.label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: theme.colorScheme.primaryContainer,
                          backgroundColor: theme.colorScheme.surface,
                          side: BorderSide(
                            color: selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outlineVariant,
                          ),
                          labelStyle: theme.textTheme.labelMedium?.copyWith(
                            color: selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _outletAvailability = selected ? null : level;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: LokaSpacing.md),
                    Text(
                      'Tingkat Kebisingan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: LokaSpacing.xs),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: NoiseLevel.values.map((level) {
                        final selected = _noiseLevel == level;
                        return ChoiceChip(
                          label: Text(level.label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: theme.colorScheme.primaryContainer,
                          backgroundColor: theme.colorScheme.surface,
                          side: BorderSide(
                            color: selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outlineVariant,
                          ),
                          labelStyle: theme.textTheme.labelMedium?.copyWith(
                            color: selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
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
                      decoration: _softInputDecoration(
                        theme,
                        labelText: 'Catatan (opsional)',
                        hintText: 'Tambahkan catatan singkat...',
                      ),
                    ),
                    const SizedBox(height: LokaSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: (_isSubmitting || _isRunningSpeedtest)
                            ? null
                            : () => _submitReport(
                                cafes,
                                fallbackCafeId: selectedCafe?.id,
                              ),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Kirim Laporan Kondisi'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _stageLabel(SpeedtestProgress progress) {
    return switch (progress.stage) {
      SpeedtestStage.ping => 'Mengukur latensi (ping)...',
      SpeedtestStage.download => progress.liveMbps != null
          ? 'Mengukur kecepatan unduh · ${progress.liveMbps!.toStringAsFixed(1)} Mbps'
          : 'Mengukur kecepatan unduh...',
      SpeedtestStage.upload => progress.liveMbps != null
          ? 'Mengukur kecepatan unggah · ${progress.liveMbps!.toStringAsFixed(1)} Mbps'
          : 'Mengukur kecepatan unggah...',
      SpeedtestStage.done => 'Pengukuran selesai',
      SpeedtestStage.error => progress.errorMessage ?? 'Pengukuran gagal',
      SpeedtestStage.idle => '',
    };
  }
}

class _ThroughputCard extends StatelessWidget {
  const _ThroughputCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.iconBgColor,
    required this.accentColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color iconBgColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: accentColor),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: theme.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  'Mbps',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PingInlineItem extends StatelessWidget {
  const _PingInlineItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: iconColor),
        const SizedBox(width: 3),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SuitabilityMiniCard extends StatelessWidget {
  const _SuitabilityMiniCard({
    required this.icon,
    required this.label,
    required this.score,
  });

  final IconData icon;
  final String label;
  final int score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inactiveDot =
        isDark ? const Color(0xFF2E423E) : const Color(0xFFD5DFDC);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(height: 4),
          SizedBox(
            height: 14,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final active = index < score;
              return Container(
                width: 5.5,
                height: 5.5,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? theme.colorScheme.primary : inactiveDot,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
