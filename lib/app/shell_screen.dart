import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LokaShellScreen extends StatelessWidget {
  const LokaShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (
      label: 'Jelajah',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore_rounded,
    ),
    (
      label: 'Speedtest',
      icon: Icons.speed_outlined,
      selectedIcon: Icons.speed_rounded,
    ),
    (
      label: 'Koleksi',
      icon: Icons.bookmark_border_rounded,
      selectedIcon: Icons.bookmark_rounded,
    ),
    (
      label: 'Kontribusi',
      icon: Icons.rate_review_outlined,
      selectedIcon: Icons.rate_review_rounded,
    ),
    (
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  void _onSelectDestination(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onSelectDestination,
              labelType: NavigationRailLabelType.all,
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _FloatingBottomNavBar(
        destinations: _destinations,
        currentIndex: navigationShell.currentIndex,
        onSelectDestination: _onSelectDestination,
      ),
    );
  }
}

typedef _NavDestination = ({
  String label,
  IconData icon,
  IconData selectedIcon,
});

class _FloatingBottomNavBar extends StatelessWidget {
  const _FloatingBottomNavBar({
    required this.destinations,
    required this.currentIndex,
    required this.onSelectDestination,
  });

  final List<_NavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelectDestination;

  static const _barRadius = 28.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final barColor = isDark
        ? theme.colorScheme.surface.withValues(alpha: 0.90)
        : const Color(0xF2FFFFFF);
    final borderColor = isDark
        ? theme.colorScheme.outlineVariant
        : const Color(0xFFE8ECE9);
    final inactiveColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF6B7B76);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_barRadius),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? const Color(0x52000000)
                    : const Color(0x1F0D2E2A),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_barRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(_barRadius),
                  border: Border.all(color: borderColor),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: Row(
                    children: List.generate(destinations.length, (index) {
                      final dest = destinations[index];
                      final isSelected = index == currentIndex;
                      final activeColor = theme.colorScheme.primary;

                      return Expanded(
                        child: Semantics(
                          selected: isSelected,
                          button: true,
                          label: dest.label,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () => onSelectDestination(index),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  width: isSelected ? 48 : 34,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? theme.colorScheme.primaryContainer
                                              .withValues(alpha: 0.92)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      isSelected
                                          ? dest.selectedIcon
                                          : dest.icon,
                                      size: 21,
                                      color: isSelected
                                          ? activeColor
                                          : inactiveColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    style:
                                        (theme.textTheme.labelSmall ??
                                                const TextStyle(fontSize: 10.5))
                                            .copyWith(
                                              fontSize: 10.5,
                                              height: 1.15,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? activeColor
                                                  : inactiveColor,
                                            ),
                                    child: Text(dest.label, maxLines: 1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
