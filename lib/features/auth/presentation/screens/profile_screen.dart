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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: const AuthScreen(showAppBar: false),
      );
    }

    final collectionsCount =
        ref.watch(userCollectionsProvider).valueOrNull?.length ?? 0;
    final reviewsCount = ref.watch(userReviewsProvider).valueOrNull?.length ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          LokaSpacing.md,
          LokaSpacing.sm,
          LokaSpacing.md,
          LokaSpacing.xl,
        ),
        children: [
          // 1. User Profile Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(LokaSpacing.md),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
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
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: LokaSpacing.sm),
                  Text(user.displayName, style: theme.textTheme.titleLarge),
                  if (user.email.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: LokaSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(LokaRadii.pill),
                    ),
                    child: Text(
                      'Kontributor WFC',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: LokaSpacing.md),

          // 2. Stats Row
          Row(
            children: [
              Expanded(
                child: _ProfileStatCard(
                  icon: Icons.bookmarks_rounded,
                  label: 'Koleksi Spot',
                  value: '$collectionsCount',
                ),
              ),
              const SizedBox(width: LokaSpacing.sm),
              Expanded(
                child: _ProfileStatCard(
                  icon: Icons.star_rounded,
                  label: 'Kafe Dinilai',
                  value: '$reviewsCount',
                ),
              ),
            ],
          ),

          const SizedBox(height: LokaSpacing.md),

          // 3. Quick Navigation Shortcuts
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.bookmarks_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Koleksi Spot Saya'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => GoRouter.maybeOf(context)?.go('/collections'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.rate_review_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Riwayat Penilaian'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => GoRouter.maybeOf(context)?.go('/contribute'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.speed_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Uji Wi-Fi Speedtest'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => GoRouter.maybeOf(context)?.go('/speedtest'),
                ),
              ],
            ),
          ),

          const SizedBox(height: LokaSpacing.lg),

          // 4. Sign Out Action
          SizedBox(
            width: double.infinity,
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
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar'),
            ),
          ),
        ],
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
      child: Padding(
        padding: const EdgeInsets.all(LokaSpacing.md),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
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
