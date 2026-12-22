import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loka/core/utils/cafe_photo_resolver.dart';
import 'package:loka/features/cafe_detail/presentation/widgets/workspace_gallery.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

CafeSpot _sampleCafe({
  required String name,
  required String slug,
  String coverPhotoUrl = '',
}) {
  return CafeSpot(
    id: 'test-$slug',
    name: name,
    slug: slug,
    tagline: '',
    address: 'Jl. Pemuda, Semarang',
    district: 'Semarang Tengah',
    city: 'Semarang',
    latitude: -6.98,
    longitude: 110.42,
    distanceMeters: 150,
    avgWifiDownMbps: 0,
    avgWifiUpMbps: 0,
    outletAvailability: OutletAvailability.moderate,
    noiseLevel: NoiseLevel.moderate,
    minMenuPriceIdr: 18000,
    openTime: '08:00',
    closeTime: '22:00',
    is24Hours: false,
    isLateNight: false,
    hasMusholla: false,
    hasMeetingRoom: false,
    hasIndoorAc: true,
    hasOutdoorArea: false,
    hasParkingMotor: true,
    hasParkingCar: false,
    coverPhotoUrl: coverPhotoUrl,
    verifiedCount: 0,
  );
}

void main() {
  test('CafePhotoResolver normalizes cafe names and resolves aliases cleanly', () {
    expect(
      CafePhotoResolver.resolveAssetPath(name: 'Converso Coffee & Eatery'),
      'assets/images/cafes/converso-coffee-eatery.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(name: 'Rosti Resto & Cafe'),
      'assets/images/cafes/rosti-resto-cafe.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(name: 'Steam & Brew.Co'),
      'assets/images/cafes/steam-brew-co.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(name: 'Steam & Brew Co'),
      'assets/images/cafes/steam-brew-co.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(
        name: 'Lentera Eatery & Pastry A. Yani',
      ),
      'assets/images/cafes/lentera-eatery-pastry-a-yani.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(name: "Dud's Cafe"),
      'assets/images/cafes/duds-cafe.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(name: 'Kopi Maju 57 - Rinjani'),
      'assets/images/cafes/kopi-maju-57-rinjani.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(name: 'Folkafe Rinjani'),
      'assets/images/cafes/folkafe-siranda.jpg',
    );
    expect(
      CafePhotoResolver.resolveAssetPath(name: 'Kafe Fiktif Tanpa Foto'),
      isNull,
    );
  });

  test('Every registered slug in CafePhotoResolver exists on disk', () {
    expect(CafePhotoResolver.availableSlugs.length, 38);
    for (final slug in CafePhotoResolver.availableSlugs) {
      final path = '${CafePhotoResolver.assetDirectory}$slug.jpg';
      expect(
        File(path).existsSync(),
        isTrue,
        reason: 'Missing local asset file: $path',
      );
    }
  });

  testWidgets('WorkspaceGallery uses local cafe photo when URL is empty', (
    WidgetTester tester,
  ) async {
    final cafeWithAsset = _sampleCafe(
      name: 'Arah Coffee Kota Lama',
      slug: 'arah-coffee-kota-lama',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WorkspaceGallery(cafe: cafeWithAsset)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada foto lokasi'), findsNothing);
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/cafes/arah-coffee-kota-lama.jpg',
    );
    expect(tester.takeException(), isNull);

    final cafeWithoutAsset = _sampleCafe(
      name: 'Kafe Tanpa Foto',
      slug: 'kafe-tanpa-foto',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WorkspaceGallery(cafe: cafeWithoutAsset)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada foto lokasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
