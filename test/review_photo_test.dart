import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:loka/app/theme/loka_theme.dart';
import 'package:loka/core/ml/cafe_photo_classifier.dart';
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
      localPath: 'sample.png',
    );
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCalls++;
    return true;
  }
}

class _FakeCafePhotoClassifier implements CafePhotoClassifier {
  _FakeCafePhotoClassifier(this.result);

  CafePhotoClassification result;

  @override
  Future<CafePhotoClassification> classifyFile(String filePath) async => result;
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

  test('CafeReview parses and copies photo_url and photo_category cleanly', () {
    final parsed = CafeReview.fromJson({
      'id': 'r1',
      'cafe_id': 'c1',
      'user_id': 'u1',
      'reviewer_name': 'Tamata',
      'rating': 5,
      'review_text': 'Mantap',
      'photo_url': 'https://example.com/photo.jpg',
      'photo_category': CafePhotoCategories.foodAndDrink,
      'visited_at': '2026-12-22',
    });
    expect(parsed.photoUrl, 'https://example.com/photo.jpg');
    expect(parsed.photoCategory, CafePhotoCategories.foodAndDrink);
    expect(parsed.copyWith(clearPhotoUrl: true).photoUrl, isNull);
    expect(parsed.copyWith(clearPhotoCategory: true).photoCategory, isNull);
  });

  test('CafePhotoClassifier maps ML Kit labels accurately to Loka categories', () {
    final food = CafePhotoClassifier.classifyLabels(const [
      DetectedImageLabel(label: 'Coffee', confidence: 0.91),
      DetectedImageLabel(label: 'Cup', confidence: 0.85),
      DetectedImageLabel(label: 'Pastry', confidence: 0.72),
    ]);
    expect(food.category, CafePhotoCategories.foodAndDrink);
    expect(food.confidencePercent, 91);
    expect(food.rawLabels.length, 3);
    expect(food.isRelevant, isTrue);

    final tablewareOnly = CafePhotoClassifier.classifyLabels(const [
      DetectedImageLabel(label: 'Tableware', confidence: 0.82),
    ]);
    expect(tablewareOnly.category, CafePhotoCategories.foodAndDrink);
    expect(tablewareOnly.isRelevant, isTrue);

    final workspace = CafePhotoClassifier.classifyLabels(const [
      DetectedImageLabel(label: 'Laptop', confidence: 0.88),
      DetectedImageLabel(label: 'Desk', confidence: 0.79),
    ]);
    expect(workspace.category, CafePhotoCategories.workspace);
    expect(workspace.isRelevant, isTrue);

    final outdoor = CafePhotoClassifier.classifyLabels(const [
      DetectedImageLabel(label: 'Outdoor', confidence: 0.90),
      DetectedImageLabel(label: 'Tree', confidence: 0.76),
    ]);
    expect(outdoor.category, CafePhotoCategories.outdoor);
    expect(outdoor.isRelevant, isTrue);

    final generalCafe = CafePhotoClassifier.classifyLabels(const [
      DetectedImageLabel(label: 'Cafe', confidence: 0.81),
    ]);
    expect(generalCafe.category, CafePhotoCategories.ambience);
    expect(generalCafe.isRelevant, isTrue);

    final irrelevant = CafePhotoClassifier.classifyLabels(const [
      DetectedImageLabel(label: 'Dog', confidence: 0.88),
      DetectedImageLabel(label: 'Car', confidence: 0.70),
    ]);
    expect(irrelevant.category, CafePhotoCategories.ambience);
    expect(irrelevant.isRelevant, isFalse);

    final empty = CafePhotoClassifier.classifyLabels(const []);
    expect(empty.category, CafePhotoCategories.ambience);
    expect(empty.isRelevant, isFalse);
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
          cafePhotoClassifierProvider.overrideWithValue(
            _FakeCafePhotoClassifier(
              const CafePhotoClassification(
                category: CafePhotoCategories.foodAndDrink,
                confidence: 0.91,
                rawLabels: ['Coffee'],
                isRelevant: true,
              ),
            ),
          ),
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
    'Classifies photo, allows manual override, warns when irrelevant, and shows badges at 390x844',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakePicker = _FakeReviewPhotoPickerService(
        permissionResult: MediaPermissionResult.granted,
      );
      final fakeClassifier = _FakeCafePhotoClassifier(
        const CafePhotoClassification(
          category: CafePhotoCategories.foodAndDrink,
          confidence: 0.91,
          rawLabels: ['Coffee', 'Cup'],
          isRelevant: true,
        ),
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
          key: const ValueKey('contribute-ml-upload'),
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            cafeReviewRepositoryProvider.overrideWithValue(mockReviews),
            reviewPhotoPickerServiceProvider.overrideWithValue(fakePicker),
            cafePhotoClassifierProvider.overrideWithValue(fakeClassifier),
          ],
          child: MaterialApp(
            theme: LokaTheme.light(),
            home: const ContributeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Pick photo -> ML badge shown -> remove
      final addPhoto = find.text('Tambah foto dari Kamera / Galeri');
      await tester.ensureVisible(addPhoto);
      await tester.tap(addPhoto);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ambil dari Kamera'));
      await tester.pumpAndSettle();

      expect(
        find.text('✨ Kategori Otomatis: Makanan & Minuman (91%)'),
        findsOneWidget,
      );
      expect(find.byTooltip('Hapus foto'), findsOneWidget);
      await tester.tap(find.byTooltip('Hapus foto'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah foto dari Kamera / Galeri'), findsOneWidget);

      // 2. Irrelevant photo -> amber note shown -> still allowed to override & submit
      fakeClassifier.result = const CafePhotoClassification(
        category: CafePhotoCategories.ambience,
        confidence: 0.62,
        rawLabels: ['Car'],
        isRelevant: false,
      );
      await tester.tap(find.text('Tambah foto dari Kamera / Galeri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari Galeri'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Foto mungkin kurang sesuai dengan suasana kafe. Pastikan foto menampilkan area kafe atau menu.',
        ),
        findsOneWidget,
      );

      // Manual category override via ChoiceChip
      final overrideChip = find.widgetWithText(
        ChoiceChip,
        CafePhotoCategories.workspace,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(overrideChip);
      await tester.pumpAndSettle();

      final star5 = find.byTooltip('5 bintang');
      await tester.drag(find.byType(ListView).first, const Offset(0, 350));
      await tester.pumpAndSettle();
      await tester.tap(star5);
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(FilledButton, 'Kirim Penilaian');
      await tester.drag(find.byType(ListView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(mockReviews.uploadedPhotos.length, 1);
      final savedReviews = await mockReviews.fetchReviewsByUser('u-1');
      expect(savedReviews.single.photoUrl, isNotNull);
      expect(savedReviews.single.photoCategory, CafePhotoCategories.workspace);
      expect(tester.takeException(), isNull);

      // Badge & thumbnail rendered in CafeDetailScreen Penilaian Pengunjung
      final cafe = _sampleCafe();
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('detail-ml-badge'),
          overrides: [
            cafeReviewRepositoryProvider.overrideWithValue(
              MockCafeReviewRepository(
                initialReviews: [
                  CafeReview(
                    id: 'rev-ml',
                    cafeId: cafe.id,
                    userId: 'u-1',
                    reviewerName: 'Tamata',
                    rating: 5,
                    reviewText: 'Keren banget suasananya!',
                    photoUrl: savedReviews.single.photoUrl,
                    photoCategory: CafePhotoCategories.workspace,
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
      expect(find.text(CafePhotoCategories.workspace), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
