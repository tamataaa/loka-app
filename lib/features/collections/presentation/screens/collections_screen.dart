import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';

class CollectionsScreen extends StatelessWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final presetFolders = [
      (
        icon: Icons.nightlight_round,
        title: 'Spot Nugas Tengah Malam',
        subtitle: 'Kafe buka ≥ 23:00 atau 24 jam di Semarang',
      ),
      (
        icon: Icons.mosque_rounded,
        title: 'WFC Nyaman + Musholla',
        subtitle: 'Spot produktif dengan fasilitas musholla & wudhu bersih',
      ),
      (
        icon: Icons.video_call_rounded,
        title: 'Kafe Buat Meeting',
        subtitle: 'Zona tenang, Wi-Fi cepat, atau ruang rapat kedap suara',
      ),
      (
        icon: Icons.savings_outlined,
        title: 'Kafe Hemat Mahasiswa',
        subtitle: 'Menu termurah ≤ Rp20.000 dekat Tembalang & Sampangan',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Koleksi Spot')),
      body: ListView(
        padding: const EdgeInsets.all(LokaSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(LokaSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(LokaRadii.lg),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.bookmarks_outlined,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: LokaSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Siap Dibangun di Tahap 2',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tabel `collections` & `collection_items` beserta RLS Supabase sudah tersedia. Di Tahap 2 kamu bisa menyimpan kafe favorit ke daftar pribadi di bawah ini.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: LokaSpacing.md),
          ...presetFolders.map(
            (folder) => Padding(
              padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.surfaceContainer,
                    child: Icon(
                      folder.icon,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: Text(folder.title, style: theme.textTheme.titleSmall),
                  subtitle: Text(
                    folder.subtitle,
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Daftar "${folder.title}" akan aktif saat integrasi login Tahap 2.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
