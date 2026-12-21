import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:loka/app/app.dart';
import 'package:loka/app/theme/loka_theme.dart';
import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/auth/presentation/screens/profile_screen.dart';
import 'package:loka/features/cafe_detail/presentation/screens/cafe_detail_screen.dart';
import 'package:loka/features/collections/data/collections_repository.dart';
import 'package:loka/features/collections/domain/spot_collection.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/collections/presentation/screens/collections_screen.dart';
import 'package:loka/features/contribute/data/cafe_report_repository.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';
import 'package:loka/features/contribute/data/wifi_speedtest_service.dart';
import 'package:loka/features/contribute/domain/cafe_review.dart';
import 'package:loka/features/contribute/presentation/screens/contribute_screen.dart';
import 'package:loka/features/contribute/presentation/screens/speedtest_screen.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/routing/data/route_service.dart';

class _FakeSpeedtest extends WifiSpeedtestService {
  @override
  Future<SpeedtestResult> run({
    required void Function(SpeedtestProgress progress) onProgress,
    bool Function()? isCancelled,
  }) async {
    onProgress(
      const SpeedtestProgress(
        stage: SpeedtestStage.done,
        progress: 1.0,
        pingMs: 18,
        downloadMbps: 92.5,
        uploadMbps: 44.2,
      ),
    );
    return SpeedtestResult(
      downloadMbps: 92.5,
      uploadMbps: 44.2,
      pingMs: 18,
      measuredAt: DateTime(2026, 12, 22),
    );
  }
}

class _FakeRouteService extends OsrmRouteService {
  @override
  Future<CafeRouteResult> fetchRoute({
    required LatLng origin,
    required LatLng destination,
    TravelMode mode = TravelMode.driving,
  }) async {
    return CafeRouteResult(
      points: [origin, destination],
      distanceMeters: 11500,
      durationSeconds: 1140,
      mode: mode,
      steps: [
        RouteStep(
          instruction: 'Mulai perjalanan melalui Jl. Kaligawe Raya ke Jl. Barito',
          distanceMeters: 11500,
          durationSeconds: 1140,
          maneuverType: 'depart',
          location: origin,
        ),
      ],
    );
  }
}

CafeSpot _longSampleCafe() => CafeSpot(
  id: '11111111-1111-4111-8111-000000000001',
  name: 'Arah Coffee & Workspace Kota Lama Semarang',
  slug: 'arah-coffee-kota-lama',
  tagline: 'Spot kerja nyaman dengan suasana heritage dan Wi-Fi stabil',
  address: 'Jl. Cendrawasih No. 40, Tanjung Mas, Semarang Utara, Kota Semarang',
  district: 'Semarang Utara',
  city: 'Semarang',
  latitude: -6.9685,
  longitude: 110.4275,
  distanceMeters: 3400,
  avgWifiDownMbps: 86.5,
  avgWifiUpMbps: 42.0,
  wifiStabilityNote: 'Wi-Fi stabil untuk video call HD dan kerja tim harian.',
  outletAvailability: OutletAvailability.abundant,
  outletNotes: 'Setiap meja panjang tersedia stopkontak ganda.',
  noiseLevel: NoiseLevel.moderate,
  noiseNotes: 'Suasana kafe normal, nyaman menggunakan earphone.',
  minMenuPriceIdr: 18000,
  recommendedMenu: 'Es Kopi Susu (Rp18.000)',
  openTime: '00:00',
  closeTime: '23:59',
  is24Hours: true,
  isLateNight: true,
  hasMusholla: true,
  mushollaNotes: 'Musholla bersih dan ber-AC di lantai 1.',
  hasMeetingRoom: true,
  hasIndoorAc: true,
  hasOutdoorArea: true,
  hasParkingMotor: true,
  hasParkingCar: false,
  seatingCapacity: 60,
  coverPhotoUrl: '',
  verifiedCount: 12,
  lastVerifiedAt: DateTime(2026, 12, 21),
  recentReports: [
    CafeReport(
      id: 'rep-1',
      reporterName: 'Naufal Adji',
      createdAt: DateTime(2026, 12, 21),
      wifiDownMbps: 86.5,
      outletAvailability: OutletAvailability.abundant,
      noiseLevel: NoiseLevel.moderate,
      ispName: 'Biznet Networks',
      note: 'Colokan banyak di lantai 2 dan AC dingin.',
    ),
  ],
);

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Splash, Explore Map/List, and Filter Sheet fit 390x844 with zero overflow', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      const ProviderScope(
        child: LokaApp(enableNetworkTiles: false),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate from Splash to Explore
    await tester.tap(find.text('Mulai Jelajah'));
    await tester.pumpAndSettle();

    // Switch to List view
    await tester.tap(find.byTooltip('Lihat sebagai daftar'));
    await tester.pumpAndSettle();

    // Open Filter WFC Presisi sheet
    await tester.tap(find.byTooltip('Filter WFC Presisi'));
    await tester.pumpAndSettle();

    // Apply filter sheet to close
    await tester.tap(find.text('Tampilkan Semua Spot'));
    await tester.pumpAndSettle();

    // Tap through all 5 floating bottom navigation tabs at 390x844
    for (final tabLabel in const [
      'Speedtest',
      'Koleksi',
      'Kontribusi',
      'Profil',
      'Jelajah',
    ]) {
      await tester.tap(find.text(tabLabel));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('CafeDetailScreen and CafeRouteScreen fit 390x844 with zero overflow', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);
    final cafe = _longSampleCafe();
    final mockReviews = MockCafeReviewRepository(
      initialReviews: [
        CafeReview(
          id: 'rev-1',
          cafeId: cafe.id,
          userId: 'u-1',
          reviewerName: 'Tamata Contributor',
          rating: 5,
          reviewText: 'Sangat nyaman buat kerja remote seharian di Semarang.',
          visitedAt: DateTime(2026, 12, 21),
          createdAt: DateTime(2026, 12, 21),
          updatedAt: DateTime(2026, 12, 21),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routeServiceProvider.overrideWithValue(_FakeRouteService()),
          cafeReviewRepositoryProvider.overrideWithValue(mockReviews),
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

    // Scroll through the entire CafeDetailScreen
    await tester.scrollUntilVisible(
      find.text('Penilaian Pengunjung'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    // Open in-app route screen and expand steps
    await tester.tap(find.text('Buka Rute'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Langkah Rute (1)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SpeedtestScreen fits 390x844 in idle and completed states', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);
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
          cafeReportRepositoryProvider.overrideWithValue(
            MockCafeReportRepository(),
          ),
          wifiSpeedtestServiceProvider.overrideWithValue(_FakeSpeedtest()),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const SpeedtestScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final startBtn = find.text('Mulai Speedtest Otomatis');
    await tester.ensureVisible(startBtn);
    await tester.pumpAndSettle();
    await tester.tap(startBtn);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Kirim Laporan Kondisi'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('CollectionsScreen fits 390x844 in logged-out, empty, populated, and detail states', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);

    // 1. Logged out
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepository()),
          collectionsRepositoryProvider.overrideWithValue(
            MockCollectionsRepository(),
          ),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const CollectionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 2. Logged in empty (showing mint banner + templates)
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
          collectionsRepositoryProvider.overrideWithValue(
            MockCollectionsRepository(),
          ),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const CollectionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 3. Logged in populated + tap into CollectionDetailScreen
    final populatedCols = MockCollectionsRepository(
      initialCollections: [
        SpotCollection(
          id: 'col-1',
          userId: 'u-1',
          title: 'Spot WFC Favorit Tembalang',
          iconName: 'mosque',
          description: 'Wi-Fi cepat dan musholla bersih',
          createdAt: DateTime(2026, 12, 22),
          cafeIds: const ['11111111-1111-4111-8111-000000000001'],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          collectionsRepositoryProvider.overrideWithValue(populatedCols),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const CollectionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spot WFC Favorit Tembalang'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ContributeScreen fits 390x844 in logged-out and logged-in states', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('contribute-logged-out'),
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepository()),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const ContributeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final mockAuth = MockAuthRepository(
      initialUser: const LokaUser(
        id: 'u-1',
        email: 'tamata@loka.id',
        displayName: 'Tamata',
      ),
    );
    addTearDown(mockAuth.dispose);
    final mockReviews = MockCafeReviewRepository(
      initialReviews: [
        CafeReview(
          id: 'rev-1',
          cafeId: '11111111-1111-4111-8111-000000000001',
          userId: 'u-1',
          reviewerName: 'Tamata',
          rating: 4,
          reviewText: 'Tenang buat fokus nugas sampai malam.',
          visitedAt: DateTime(2026, 12, 22),
          createdAt: DateTime(2026, 12, 22),
          updatedAt: DateTime(2026, 12, 22),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('contribute-logged-in'),
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          cafeReviewRepositoryProvider.overrideWithValue(mockReviews),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const ContributeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Tenang buat fokus nugas sampai malam.'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfileScreen fits 390x844 in logged-out and logged-in states', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);

    // Logged out (embedded AuthScreen)
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('profile-logged-out'),
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepository()),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Logged in
    final mockAuth = MockAuthRepository(
      initialUser: const LokaUser(
        id: 'u-1',
        email: 'miiiineeee22@gmail.com',
        displayName: 'Tamata',
      ),
    );
    addTearDown(mockAuth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('profile-logged-in'),
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          collectionsRepositoryProvider.overrideWithValue(
            MockCollectionsRepository(),
          ),
          cafeReviewRepositoryProvider.overrideWithValue(
            MockCafeReviewRepository(),
          ),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
