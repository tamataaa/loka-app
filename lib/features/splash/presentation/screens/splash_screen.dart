import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.autoNavigateDuration = const Duration(milliseconds: 2800),
  });

  final Duration? autoNavigateDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _autoTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _entranceController.forward();

    final duration = widget.autoNavigateDuration;
    if (duration != null) {
      _autoTimer = Timer(duration, _goToExplore);
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _entranceController.dispose();
    super.dispose();
  }

  void _goToExplore() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _autoTimer?.cancel();
    GoRouter.maybeOf(context)?.go('/explore');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final backgroundColor = isDark
        ? LokaColors.backgroundDark
        : LokaColors.splashBackgroundLight;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SplashContourPainter(
                  lineColor: isDark
                      ? LokaColors.primaryDark.withValues(alpha: 0.14)
                      : LokaColors.primaryLight.withValues(alpha: 0.12),
                  warmDotColor: isDark
                      ? LokaColors.accentWarmDark
                      : LokaColors.accentWarmLight,
                  tealDotColor: isDark
                      ? LokaColors.primaryDark.withValues(alpha: 0.72)
                      : const Color(0xFF5EA897),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: LokaSpacing.xl,
                vertical: LokaSpacing.lg,
              ),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/loka_logo.png',
                            width: 176,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: const Icon(
                                Icons.local_cafe_rounded,
                                size: 52,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: LokaSpacing.lg),
                          Text(
                            'Temukan spot. Kerja nyaman.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? LokaColors.inkPrimaryDark
                                  : const Color(0xFF284843),
                            ),
                          ),
                          const SizedBox(height: LokaSpacing.xs),
                          Text(
                            'KAFE & WFC DI SEMARANG',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 4),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: _goToExplore,
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? LokaColors.primaryDark
                            : LokaColors.primaryLight,
                        foregroundColor: isDark
                            ? LokaColors.onPrimaryDark
                            : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(LokaRadii.md),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Mulai Jelajah'),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: LokaSpacing.md),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashContourPainter extends CustomPainter {
  const _SplashContourPainter({
    required this.lineColor,
    required this.warmDotColor,
    required this.tealDotColor,
  });

  final Color lineColor;
  final Color warmDotColor;
  final Color tealDotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    // Top organic contour waves
    for (var i = 0; i < 6; i++) {
      final offset = i * 28.0;
      final path = Path()
        ..moveTo(-20, h * 0.14 + offset)
        ..cubicTo(
          w * 0.25,
          h * 0.22 + offset,
          w * 0.62,
          h * 0.02 + offset,
          w + 20,
          h * 0.08 + offset,
        );
      canvas.drawPath(path, linePaint);
    }

    // Bottom organic contour waves
    for (var i = 0; i < 4; i++) {
      final offset = i * 26.0;
      final path = Path()
        ..moveTo(-20, h * 0.90 + offset)
        ..cubicTo(
          w * 0.30,
          h * 0.87 + offset,
          w * 0.65,
          h * 0.98 + offset,
          w + 20,
          h * 0.88 + offset,
        );
      canvas.drawPath(path, linePaint);
    }

    // Top accent dots
    canvas.drawCircle(
      Offset(w * 0.14, h * 0.168),
      5.5,
      Paint()..color = warmDotColor,
    );
    canvas.drawCircle(
      Offset(w * 0.75, h * 0.135),
      5.5,
      Paint()..color = tealDotColor,
    );

    // Bottom accent dots
    canvas.drawCircle(
      Offset(w * 0.24, h * 0.915),
      5.5,
      Paint()..color = tealDotColor,
    );
    canvas.drawCircle(
      Offset(w * 0.80, h * 0.945),
      5.5,
      Paint()..color = warmDotColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SplashContourPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.warmDotColor != warmDotColor ||
      oldDelegate.tealDotColor != tealDotColor;
}
