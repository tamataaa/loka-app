import 'package:flutter/material.dart';

import 'package:loka/core/utils/cafe_photo_resolver.dart';

/// Displays a cafe photo with safe priority fallback:
/// 1. Valid HTTP/HTTPS [photoUrl] via [Image.network]
/// 2. Matching local asset under `assets/images/cafes/` via [Image.asset]
/// 3. Provided [placeholder] widget
class CafePhotoView extends StatelessWidget {
  const CafePhotoView({
    super.key,
    required this.photoUrl,
    required this.cafeName,
    this.cafeSlug,
    this.fit = BoxFit.cover,
    required this.placeholder,
  });

  final String? photoUrl;
  final String cafeName;
  final String? cafeSlug;
  final BoxFit fit;
  final Widget placeholder;

  bool _isValidNetworkUrl(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Widget _buildLocalOrPlaceholder(String? localAssetPath) {
    if (localAssetPath != null) {
      return Image.asset(
        localAssetPath,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    return placeholder;
  }

  @override
  Widget build(BuildContext context) {
    final localAssetPath = CafePhotoResolver.resolveAssetPath(
      slug: cafeSlug,
      name: cafeName,
    );

    if (_isValidNetworkUrl(photoUrl)) {
      return Image.network(
        photoUrl!.trim(),
        fit: fit,
        errorBuilder: (_, _, _) => _buildLocalOrPlaceholder(localAssetPath),
      );
    }

    return _buildLocalOrPlaceholder(localAssetPath);
  }
}
