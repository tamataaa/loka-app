import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/auth/presentation/screens/auth_screen.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  RoundedRectangleBorder _cardShape(ThemeData theme, {double radius = 20}) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: theme.colorScheme.outlineVariant),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  LokaSpacing.md,
                  LokaSpacing.md,
                  LokaSpacing.md,
                  0,
                ),
                child: Text(
                  'Profil',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              const Expanded(child: AuthScreen(showAppBar: false)),
            ],
          ),
        ),
      );
    }

    final collectionsCount =
        ref.watch(userCollectionsProvider).valueOrNull?.length ?? 0;
    final reviewsCount = ref.watch(userReviewsProvider).valueOrNull?.length ?? 0;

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
              'Profil',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: LokaSpacing.md),

            // 1. User Profile Header Card
            Card(
              shape: _cardShape(theme, radius: 22),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LokaSpacing.md,
                  vertical: LokaSpacing.lg,
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      backgroundImage: user.avatarUrl != null
                          ? NetworkImage(user.avatarUrl!)
                          : null,
                      onBackgroundImageError: user.avatarUrl != null
                          ? (_, _) {}
                          : null,
                      child: user.avatarUrl == null
                          ? Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName[0].toUpperCase()
                                  : 'W',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: LokaSpacing.sm),
                    Text(
                      user.displayName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (user.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: LokaSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(LokaRadii.pill),
                      ),
                      child: Text(
                        'Kontributor WFC',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: LokaSpacing.md),

            // 2. Stats Row (2 Columns)
            Row(
              children: [
                Expanded(
                  child: _ProfileStatCard(
                    icon: Icons.bookmark_border_rounded,
                    label: 'Koleksi Spot',
                    value: '$collectionsCount',
                  ),
                ),
                const SizedBox(width: LokaSpacing.sm),
                Expanded(
                  child: _ProfileStatCard(
                    icon: Icons.star_outline_rounded,
                    label: 'Kafe Dinilai',
                    value: '$reviewsCount',
                  ),
                ),
              ],
            ),

            const SizedBox(height: LokaSpacing.md),

            // 3. Quick Navigation Shortcuts Card
            Card(
              shape: _cardShape(theme),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _ProfileMenuTile(
                    icon: Icons.bookmark_border_rounded,
                    label: 'Koleksi Spot Saya',
                    onTap: () => GoRouter.maybeOf(context)?.go('/collections'),
                  ),
                  Divider(height: 1, color: theme.colorScheme.outlineVariant),
                  _ProfileMenuTile(
                    icon: Icons.star_outline_rounded,
                    label: 'Riwayat Penilaian',
                    onTap: () => GoRouter.maybeOf(context)?.go('/contribute'),
                  ),
                  Divider(height: 1, color: theme.colorScheme.outlineVariant),
                  _ProfileMenuTile(
                    icon: Icons.wifi_rounded,
                    label: 'Uji Wi-Fi Speedtest',
                    onTap: () => GoRouter.maybeOf(context)?.go('/speedtest'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: LokaSpacing.md),

            // 4. Sign Out Action
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authRepositoryProvider).signOut();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Berhasil keluar dari akun.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                  foregroundColor: theme.colorScheme.primary,
                  side: BorderSide(color: theme.colorScheme.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Keluar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LokaSpacing.md,
          vertical: LokaSpacing.md,
        ),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 24),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LokaSpacing.md,
          vertical: 15,
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 22),
            const SizedBox(width: LokaSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.onSurfaceVariant,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
