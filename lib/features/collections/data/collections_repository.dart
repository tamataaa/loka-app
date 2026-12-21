import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/collections/domain/spot_collection.dart';

abstract class CollectionsRepository {
  Future<List<SpotCollection>> fetchUserCollections(String userId);

  Future<SpotCollection> createCollection({
    required LokaUser user,
    required String title,
    String iconName = 'bookmark',
    String? description,
    bool isDefault = false,
  });

  Future<void> renameCollection({
    required String collectionId,
    required String title,
    String? description,
  });

  Future<void> deleteCollection(String collectionId);

  Future<void> addCafeToCollection({
    required String collectionId,
    required String cafeId,
  });

  Future<void> removeCafeFromCollection({
    required String collectionId,
    required String cafeId,
  });
}

class SupabaseCollectionsRepository implements CollectionsRepository {
  SupabaseCollectionsRepository(this._client, this._authRepository);

  final SupabaseClient _client;
  final AuthRepository _authRepository;

  static const _selectColumns =
      'id, user_id, title, icon_name, description, is_default, created_at, '
      'collection_items(cafe_id, saved_at)';

  @override
  Future<List<SpotCollection>> fetchUserCollections(String userId) async {
    final response = await _client
        .from('collections')
        .select(_selectColumns)
        .eq('user_id', userId)
        .order('is_default', ascending: false)
        .order('created_at', ascending: true);

    return (response as List)
        .whereType<Map<String, dynamic>>()
        .map(SpotCollection.fromJson)
        .toList();
  }

  @override
  Future<SpotCollection> createCollection({
    required LokaUser user,
    required String title,
    String iconName = 'bookmark',
    String? description,
    bool isDefault = false,
  }) async {
    await _authRepository.ensureProfileExists(user);
    final trimmedDesc = description?.trim();
    final inserted = await _client
        .from('collections')
        .insert({
          'user_id': user.id,
          'title': title.trim(),
          'icon_name': iconName,
          'description': (trimmedDesc != null && trimmedDesc.isNotEmpty)
              ? trimmedDesc
              : null,
          'is_default': isDefault,
        })
        .select(_selectColumns)
        .single();

    return SpotCollection.fromJson(inserted);
  }

  @override
  Future<void> renameCollection({
    required String collectionId,
    required String title,
    String? description,
  }) async {
    final trimmedDesc = description?.trim();
    await _client
        .from('collections')
        .update({
          'title': title.trim(),
          'description': (trimmedDesc != null && trimmedDesc.isNotEmpty)
              ? trimmedDesc
              : null,
        })
        .eq('id', collectionId);
  }

  @override
  Future<void> deleteCollection(String collectionId) async {
    await _client.from('collections').delete().eq('id', collectionId);
  }

  @override
  Future<void> addCafeToCollection({
    required String collectionId,
    required String cafeId,
  }) async {
    try {
      await _client.from('collection_items').insert({
        'collection_id': collectionId,
        'cafe_id': cafeId,
      });
    } on PostgrestException catch (e) {
      // Duplicate key means cafe is already saved in this collection.
      if (e.code == '23505') return;
      rethrow;
    }
  }

  @override
  Future<void> removeCafeFromCollection({
    required String collectionId,
    required String cafeId,
  }) async {
    await _client
        .from('collection_items')
        .delete()
        .eq('collection_id', collectionId)
        .eq('cafe_id', cafeId);
  }
}

class MockCollectionsRepository implements CollectionsRepository {
  MockCollectionsRepository({List<SpotCollection>? initialCollections})
    : _collections = [...?initialCollections];

  final List<SpotCollection> _collections;
  int _seq = 1;

  @override
  Future<List<SpotCollection>> fetchUserCollections(String userId) async {
    final filtered = _collections.where((c) => c.userId == userId).toList()
      ..sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return a.createdAt.compareTo(b.createdAt);
      });
    return filtered;
  }

  @override
  Future<SpotCollection> createCollection({
    required LokaUser user,
    required String title,
    String iconName = 'bookmark',
    String? description,
    bool isDefault = false,
  }) async {
    final trimmedDesc = description?.trim();
    final created = SpotCollection(
      id: 'mock-col-${_seq++}',
      userId: user.id,
      title: title.trim(),
      iconName: iconName,
      description: (trimmedDesc != null && trimmedDesc.isNotEmpty)
          ? trimmedDesc
          : null,
      isDefault: isDefault,
      createdAt: DateTime.now(),
    );
    _collections.add(created);
    return created;
  }

  @override
  Future<void> renameCollection({
    required String collectionId,
    required String title,
    String? description,
  }) async {
    final idx = _collections.indexWhere((c) => c.id == collectionId);
    if (idx == -1) return;
    final trimmedDesc = description?.trim();
    _collections[idx] = _collections[idx].copyWith(
      title: title.trim(),
      description: (trimmedDesc != null && trimmedDesc.isNotEmpty)
          ? trimmedDesc
          : null,
    );
  }

  @override
  Future<void> deleteCollection(String collectionId) async {
    _collections.removeWhere((c) => c.id == collectionId);
  }

  @override
  Future<void> addCafeToCollection({
    required String collectionId,
    required String cafeId,
  }) async {
    final idx = _collections.indexWhere((c) => c.id == collectionId);
    if (idx == -1) return;
    final existing = _collections[idx];
    if (existing.cafeIds.contains(cafeId)) return;
    _collections[idx] = existing.copyWith(
      cafeIds: [cafeId, ...existing.cafeIds],
    );
  }

  @override
  Future<void> removeCafeFromCollection({
    required String collectionId,
    required String cafeId,
  }) async {
    final idx = _collections.indexWhere((c) => c.id == collectionId);
    if (idx == -1) return;
    final existing = _collections[idx];
    _collections[idx] = existing.copyWith(
      cafeIds: existing.cafeIds.where((id) => id != cafeId).toList(),
    );
  }
}
