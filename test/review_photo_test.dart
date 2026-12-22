import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:loka/app/theme/loka_theme.dart';
import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/cafe_detail/presentation/screens/cafe_detail_screen.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';
import 'package:loka/features/contribute/data/review_photo_picker_service.dart';
import 'package:loka/features/contribute/domain/cafe_review.dart';
import 'package:loka/features/contribute/presentation/screens/contribute_screen.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

// Minimal valid 1x1 transparent PNG
final Uint8List _kSamplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakeReviewPhotoPickerService implements ReviewPhotoPickerService {
  _FakeReviewPhotoPickerService({required this.permissionResult});

  MediaPermissionResult permissionResult;
  int openSettingsCalls = 0;

  @override
  Future<MediaPermissionResult> requestPermission(
    ReviewPhotoSource source,
  ) async {
    return permissionResult;
  }

  @override
  Future<PickedReviewPhoto?> pickPhoto(ReviewPhotoSource source) async {
    return PickedReviewPhoto(
      bytes: _kSamplePngBytes,
      fileName: 'sample.png',
    );
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCalls++;
    return true;
  }
}

CafeSpot _sampleCafe() => const CafeSpot(
  id: '11111111-1111-4111-8111-000000000001',
  name: 'Arah Coffee Kota Lama',
  slug: 'arah-coffee-kota-lama',
  tagline: 'Heritage WFC spot',
  address: 'Jl. Cendrawasih No. 40, Semarang Utara',
  district: 'Semarang Utara',
  city: 'Semarang',
  latitude: -6.9685,
  longitude: 110.4275,
  distanceMeters: 500,
  avgWifiDownMbps: 75,
  avgWifiUpMbps: 35,
  outletAvailability: OutletAvailability.abundant,
  noiseLevel: NoiseLevel.quiet,
  minMenuPriceIdr: 18000,
  openTime: '00:00',
  closeTime: '23:59',
  is24Hours: true,
  isLateNight: true,
  hasMusholla: true,
  hasMeetingRoom: false,
  hasIndoorAc: true,
  hasOutdoorArea: false,
  hasParkingMotor: true,
  hasParkingCar: false,
  coverPhotoUrl: '',
  verifiedCount: 1,
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('CafeReview parses and copies photo_url cleanly', () {
    final parsed = CafeReview.fromJson({
      'id': 'r1',
      'cafe_id': 'c1',
      'user_id': 'u1',
      'reviewer_name': 'Tamata',
      'rating': 5,
      'review_text': 'Mantap',
      'photo_url': 'https://example.com/photo.jpg',
      'visited_at': '2026-12-22',
    });
    expect(parsed.photoUrl, 'https://example.com/photo.jpg');
    expect(parsed.copyWith(clearPhotoUrl: true).photoUrl, isNull);
  });

  testWidgets('Handles denied and permanentlyDenied photo permissions cleanly', (
    WidgetTester tester,
  ) async {
    final fakePicker = _FakeReviewPhotoPickerService(
      permissionResult: MediaPermissionResult.denied,
    );
    final mockAuth = MockAuthRepository(
      initialUser: const LokaUser(
        id: 'u-1',
        email: 'tamata@loka.id',
        displayName: 'Tamata',
      ),
    );
    addTearDown(mockAuth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          reviewPhotoPickerServiceProvider.overrideWithValue(fakePicker),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const ContributeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final addPhoto = find.text('Tambah foto dari Kamera / Galeri');
    await tester.ensureVisible(addPhoto);
    await tester.tap(addPhoto);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil dari Kamera'));
    await tester.pumpAndSettle();

    expect(
      find.text('Izin kamera diperlukan untuk menambahkan foto suasana kafe.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Hapus foto'), findsNothing);

    // Permanently denied -> dialog with Buka Pengaturan
    fakePicker.permissionResult = MediaPermissionResult.permanentlyDenied;
    await tester.tap(addPhoto);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();

    expect(find.text('Buka Pengaturan'), findsOneWidget);
    await tester.tap(find.text('Buka Pengaturan'));
    await tester.pumpAndSettle();
    expect(fakePicker.openSettingsCalls, 1);
  });

  testWidgets(
    'Picks, removes, uploads review photo, and renders thumbnails at 390x844',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakePicker = _FakeReviewPhotoPickerService(
        permissionResult: MediaPermissionResult.granted,
      );
      final mockAuth = MockAuthRepository(
        initialUser: const LokaUser(
          id: 'u-1',
          email: 'tamata@loka.id',
          displayName: 'Tamata',
        ),
      );
      final mockReviews = MockCafeReviewRepository();
      addTearDown(mockAuth.dispose);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('contribute-photo-upload'),
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            cafeReviewRepositoryProvider.overrideWithValue(mockReviews),
            reviewPhotoPickerServiceProvider.overrideWithValue(fakePicker),
          ],
          child: MaterialApp(
            theme: LokaTheme.light(),
            home: const ContributeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pick photo from camera and verify preview + remove
      final addPhoto = find.text('Tambah foto dari Kamera / Galeri');
      await tester.ensureVisible(addPhoto);
      await tester.tap(addPhoto);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ambil dari Kamera'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Hapus foto'), findsOneWidget);
      await tester.tap(find.byTooltip('Hapus foto'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah foto dari Kamera / Galeri'), findsOneWidget);

      // Pick again, select 5 stars, and submit
      await tester.tap(find.text('Tambah foto dari Kamera / Galeri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari Galeri'));
      await tester.pumpAndSettle();

      final star5 = find.byTooltip('5 bintang');
      await tester.ensureVisible(star5);
      await tester.tap(star5);
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(FilledButton, 'Kirim Penilaian');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(mockReviews.uploadedPhotos.length, 1);
      final savedReviews = await mockReviews.fetchReviewsByUser('u-1');
      expect(savedReviews.single.photoUrl, isNotNull);
      expect(
        savedReviews.single.photoUrl,
        mockReviews.uploadedPhotos.single.url,
      );
      // Thumbnail rendered in Riwayat Penilaian Saya
      expect(find.byType(Image), findsWidgets);
      expect(tester.takeException(), isNull);

      // Thumbnail also rendered in CafeDetailScreen Penilaian Pengunjung
      final cafe = _sampleCafe();
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('detail-review-photo'),
          overrides: [
            cafeReviewRepositoryProvider.overrideWithValue(
              MockCafeReviewRepository(
                initialReviews: [
                  CafeReview(
                    id: 'rev-photo',
                    cafeId: cafe.id,
                    userId: 'u-1',
                    reviewerName: 'Tamata',
                    rating: 5,
                    reviewText: 'Keren banget suasananya!',
                    photoUrl: savedReviews.single.photoUrl,
                    visitedAt: DateTime(2026, 12, 22),
                    createdAt: DateTime(2026, 12, 22),
                    updatedAt: DateTime(2026, 12, 22),
                  ),
                ],
              ),
            ),
          ],
          child: MaterialApp(
            theme: LokaTheme.light(),
            home: CafeDetailScreen(
              cafeId: cafe.id,
              initialCafe: cafe,
              enableNetworkTiles: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Keren banget suasananya!'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
