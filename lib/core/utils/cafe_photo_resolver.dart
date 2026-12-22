import 'package:loka/features/explore/domain/cafe_spot.dart';

/// Resolves Supabase cafe names/slugs to verified local `.jpg` photo assets
/// bundled under `assets/images/cafes/` so missing photos never throw
/// `Unable to load asset`.
class CafePhotoResolver {
  const CafePhotoResolver._();

  static const String assetDirectory = 'assets/images/cafes/';

  /// Exact stems of the 38 verified `.jpg` files in `assets/images/cafes/`.
  static const Set<String> availableSlugs = {
    'anantari-coffee',
    'antarakata-coffee',
    'arah-coffee-kota-lama',
    'bloomery-patisserie-kota-lama',
    'boskaf-coffee',
    'cafe-pelangi',
    'converso-coffee-eatery',
    'duds-cafe',
    'eastman-coffee-house',
    'ejaan-coffee-house',
    'encycoffeedia',
    'firstdate-by-kays',
    'folkafe-ngaliyan',
    'folkafe-siranda',
    'kayo-coffee-and-space',
    'keizai-coffee',
    'kopi-kemenangan',
    'kopi-luwak-cafe-paragon',
    'kopi-maju-57-lempongsari',
    'kopi-maju-57-rinjani',
    'kurogi',
    'lentera-eatery-pastry-a-yani',
    'levain-cafe',
    'lingkar-coffee-idea',
    'makabana-all-day-cafe',
    'miles-cafe-eatery',
    'moment-coffee-space',
    'obsidian-coffee-eatery',
    'pushup-coffee',
    'rosti-resto-cafe',
    'spiegel-bar-bistro',
    'steam-brew-co',
    'strada-coffee-cafe',
    'tekodeko-koffiehuis',
    'terikat-kopi',
    'the-blue-lotus-coffee-house',
    'tong-tji-cafe',
    'verve-bistro-coffee-bar',
  };

  /// Alias map for known naming differences between database entries and local
  /// asset filenames.
  static const Map<String, String> _slugAliases = {
    'folkafe-rinjani': 'folkafe-siranda',
    'kopi-luwak-cafe': 'kopi-luwak-cafe-paragon',
    'steam-and-brew-co': 'steam-brew-co',
    'converso-coffee-and-eatery': 'converso-coffee-eatery',
    'rosti-resto-and-cafe': 'rosti-resto-cafe',
    'moment-coffee-and-space': 'moment-coffee-space',
    'strada-coffee-and-cafe': 'strada-coffee-cafe',
    'lingkar-coffee-and-idea': 'lingkar-coffee-idea',
    'obsidian-coffee-and-eatery': 'obsidian-coffee-eatery',
    'spiegel-bar-and-bistro': 'spiegel-bar-bistro',
    'verve-bistro-and-coffee-bar': 'verve-bistro-coffee-bar',
    'miles-cafe-and-eatery': 'miles-cafe-eatery',
    'lentera-eatery-and-pastry-a-yani': 'lentera-eatery-pastry-a-yani',
  };

  static final RegExp _apostropheRegex = RegExp(r"['’`]+");
  static final RegExp _nonAlnumRegex = RegExp(r'[^a-z0-9]+');
  static final RegExp _multiSpaceRegex = RegExp(r'\s+');

  /// Normalizes a cafe name or slug into kebab-case matching local filenames.
  ///
  /// Examples:
  /// - `Converso Coffee & Eatery` -> `converso-coffee-eatery`
  /// - `Rosti Resto & Cafe` -> `rosti-resto-cafe`
  /// - `Steam & Brew.Co` -> `steam-brew-co`
  /// - `Lentera Eatery & Pastry A. Yani` -> `lentera-eatery-pastry-a-yani`
  /// - `Dud's Cafe` -> `duds-cafe`
  static String normalizeToSlug(String input) {
    final lower = input.trim().toLowerCase();
    if (lower.isEmpty) return '';
    return lower
        .replaceAll(_apostropheRegex, '')
        .replaceAll(_nonAlnumRegex, ' ')
        .trim()
        .replaceAll(_multiSpaceRegex, '-');
  }

  static String? _lookupSlug(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = normalizeToSlug(raw);
    if (normalized.isEmpty) return null;
    if (availableSlugs.contains(normalized)) return normalized;
    final alias = _slugAliases[normalized];
    if (alias != null && availableSlugs.contains(alias)) return alias;
    return null;
  }

  /// Resolves the matching bundled slug from `slug` first, then `name`.
  static String? resolveSlug({String? slug, String? name}) {
    return _lookupSlug(slug) ?? _lookupSlug(name);
  }

  /// Returns the full Flutter asset path if a matching local `.jpg` exists.
  static String? resolveAssetPath({String? slug, String? name}) {
    final resolved = resolveSlug(slug: slug, name: name);
    if (resolved == null) return null;
    return '$assetDirectory$resolved.jpg';
  }
}

extension CafeSpotPhotoX on CafeSpot {
  String? get localAssetPhotoPath =>
      CafePhotoResolver.resolveAssetPath(slug: slug, name: name);
}
