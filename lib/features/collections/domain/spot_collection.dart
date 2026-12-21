import 'package:flutter/material.dart';

class SpotCollection {
  const SpotCollection({
    required this.id,
    required this.userId,
    required this.title,
    this.iconName = 'bookmark',
    this.description,
    this.isDefault = false,
    required this.createdAt,
    this.cafeIds = const [],
  });

  final String id;
  final String userId;
  final String title;
  final String iconName;
  final String? description;
  final bool isDefault;
  final DateTime createdAt;
  final List<String> cafeIds;

  int get itemCount => cafeIds.length;

  bool containsCafe(String cafeId) => cafeIds.contains(cafeId);

  IconData get iconData => collectionIconFromName(iconName);

  SpotCollection copyWith({
    String? id,
    String? userId,
    String? title,
    String? iconName,
    String? description,
    bool? isDefault,
    DateTime? createdAt,
    List<String>? cafeIds,
  }) {
    return SpotCollection(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      iconName: iconName ?? this.iconName,
      description: description ?? this.description,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      cafeIds: cafeIds ?? this.cafeIds,
    );
  }

  factory SpotCollection.fromJson(Map<String, dynamic> json) {
    final rawItems = json['collection_items'];
    final parsedItems = <({String cafeId, DateTime savedAt})>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          final cafeId = item['cafe_id'] as String?;
          if (cafeId == null || cafeId.isEmpty) continue;
          final savedAtRaw = item['saved_at'] as String?;
          final savedAt = savedAtRaw != null
              ? DateTime.tryParse(savedAtRaw) ??
                    DateTime.fromMillisecondsSinceEpoch(0)
              : DateTime.fromMillisecondsSinceEpoch(0);
          parsedItems.add((cafeId: cafeId, savedAt: savedAt));
        }
      }
      parsedItems.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    }

    final createdAtRaw = json['created_at'] as String?;
    return SpotCollection(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? (json['title'] as String).trim()
          : 'Koleksi Spot',
      iconName: (json['icon_name'] as String?) ?? 'bookmark',
      description: json['description'] as String?,
      isDefault: (json['is_default'] as bool?) ?? false,
      createdAt: createdAtRaw != null
          ? DateTime.tryParse(createdAtRaw) ?? DateTime.now()
          : DateTime.now(),
      cafeIds: parsedItems.map((e) => e.cafeId).toList(),
    );
  }
}

IconData collectionIconFromName(String name) {
  switch (name) {
    case 'nightlight':
      return Icons.nightlight_round;
    case 'mosque':
      return Icons.mosque_rounded;
    case 'meeting':
      return Icons.video_call_rounded;
    case 'savings':
      return Icons.savings_outlined;
    case 'favorite':
      return Icons.favorite_rounded;
    case 'coffee':
      return Icons.local_cafe_rounded;
    case 'bookmark':
    default:
      return Icons.bookmark_rounded;
  }
}

const List<({String name, String label, IconData icon})>
kCollectionIconOptions = [
  (name: 'bookmark', label: 'Umum', icon: Icons.bookmark_rounded),
  (name: 'favorite', label: 'Favorit', icon: Icons.favorite_rounded),
  (name: 'coffee', label: 'Ngopi', icon: Icons.local_cafe_rounded),
  (name: 'nightlight', label: 'Malam', icon: Icons.nightlight_round),
  (name: 'mosque', label: 'Musholla', icon: Icons.mosque_rounded),
  (name: 'meeting', label: 'Meeting', icon: Icons.video_call_rounded),
  (name: 'savings', label: 'Hemat', icon: Icons.savings_outlined),
];

const List<({String iconName, String title, String subtitle})>
kCollectionTemplates = [
  (
    iconName: 'nightlight',
    title: 'Spot Nugas Tengah Malam',
    subtitle: 'Kafe buka ≥ 23:00 atau 24 jam di Semarang',
  ),
  (
    iconName: 'mosque',
    title: 'WFC Nyaman + Musholla',
    subtitle: 'Spot produktif dengan fasilitas musholla & wudhu bersih',
  ),
  (
    iconName: 'meeting',
    title: 'Kafe Buat Meeting',
    subtitle: 'Zona tenang, Wi-Fi cepat, atau ruang rapat kedap suara',
  ),
  (
    iconName: 'savings',
    title: 'Kafe Hemat Mahasiswa',
    subtitle: 'Menu termurah ≤ Rp20.000 dekat Tembalang & Sampangan',
  ),
];
