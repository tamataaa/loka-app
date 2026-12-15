import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';

class ContributeScreen extends StatelessWidget {
  const ContributeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actions = [
      (
        icon: Icons.add_location_alt_outlined,
        title: 'Tambah Hidden Gem Semarang',
        description:
            'Tandai koordinat kafe baru di peta, lengkapi info Wi-Fi, colokan, musholla, dan foto meja kerja.',
      ),
      (
        icon: Icons.speed_rounded,
        title: 'Update Kondisi Real-Time',
        description:
            'Laporkan kecepatan Wi-Fi terbaru, ketersediaan colokan, dan tingkat kebisingan. Trigger PostgreSQL otomatis menghitung ulang skor kafe.',
      ),
      (
        icon: Icons.photo_camera_outlined,
        title: 'Unggah Foto Suasana & Colokan',
        description:
            'Bantu pekerja remote lain melihat posisi meja, pencahayaan, dan fasilitas musholla sebelum datang.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Kontribusi Komunitas')),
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
                  Icons.people_outline_rounded,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: LokaSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Crowdsourced WFC — Tahap 2',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Skema tabel `cafe_reports` & `cafe_photos` lengkap dengan trigger agregasi otomatis sudah siap di Supabase. Form input & upload foto akan diaktifkan pada Tahap 2.',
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
          ...actions.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(LokaRadii.sm),
                        ),
                        child: Icon(
                          item.icon,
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
                              item.title,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.description,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
