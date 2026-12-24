import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:loka/app/app.dart';
import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/auth/presentation/screens/auth_screen.dart';
import 'package:loka/features/auth/presentation/screens/profile_screen.dart';
import 'package:loka/features/cafe_detail/presentation/screens/cafe_detail_screen.dart';
import 'package:loka/features/collections/data/collections_repository.dart';
import 'package:loka/features/collections/domain/spot_collection.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/collections/presentation/screens/collections_screen.dart';
import 'package:loka/features/contribute/data/cafe_report_repository.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';
import 'package:loka/features/contribute/data/network_info_service.dart';
import 'package:loka/features/contribute/data/wifi_speedtest_service.dart';
import 'package:loka/features/contribute/presentation/screens/contribute_screen.dart';
import 'package:loka/features/contribute/presentation/screens/speedtest_screen.dart';
import 'package:loka/features/contribute/presentation/widgets/loka_speed_gauge.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/presentation/providers/location_provider.dart';
import 'package:loka/features/explore/presentation/providers/wfc_filter_provider.dart';
import 'package:loka/features/explore/presentation/widgets/cafe_preview_carousel.dart';
import 'package:loka/features/explore/presentation/widgets/loka_map_view.dart';
import 'package:loka/features/routing/data/route_service.dart';

class _FakeRouteService extends OsrmRouteService {
  @override
  Future<CafeRouteResult> fetchRoute({
    required LatLng origin,
    required LatLng destination,
    TravelMode mode = TravelMode.driving,
  }) async {
    return CafeRouteResult(
      points: [origin, destination],
      distanceMeters: 2400,
      durationSeconds: 480,
      mode: mode,
      steps: [
        RouteStep(
          instruction: 'Mulai perjalanan melalui Jl. Pandanaran',
          distanceMeters: 2400,
          durationSeconds: 480,
          maneuverType: 'depart',
          location: origin,
        ),
      ],
    );
  }
}

class _FakeWifiSpeedtestService extends WifiSpeedtestService {
  @override
  Future<SpeedtestResult> run({
    required void Function(SpeedtestProgress progress) onProgress,
    bool Function()? isCancelled,
  }) async {
    onProgress(
      const SpeedtestProgress(
        stage: SpeedtestStage.done,
        progress: 1.0,
        pingMs: 14,
        downloadMbps: 88.4,
        uploadMbps: 42.7,
      ),
    );
    return SpeedtestResult(
      downloadMbps: 88.4,
      uploadMbps: 42.7,
      pingMs: 14,
      measuredAt: DateTime(2026, 12, 21),
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'Explore screen loads Semarang spots, filters Musholla, and opens detail',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: LokaApp(
            enableNetworkTiles: false,
            initialLocation: '/explore',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Semarang spots & Musholla quick filter chip appear
      expect(find.text('10 spot · Simpang Lima, Semarang'), findsOneWidget);
      expect(find.text('Ada Musholla'), findsOneWidget);

      // Tap Musholla quick filter -> should narrow from 10 to 9 spots
      await tester.tap(find.text('Ada Musholla'));
      await tester.pumpAndSettle();
      expect(find.text('9 spot · Simpang Lima, Semarang'), findsOneWidget);

      // Switch to List mode and open the first cafe detail screen
      await tester.tap(find.byTooltip('Lihat sebagai daftar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Detail').first);
      await tester.pumpAndSettle();

      // Verify Data-Driven Cafe Detail sections render
      expect(find.text('Performa Wi-Fi Terukur'), findsOneWidget);
      expect(find.text('Musholla Tersedia'), findsOneWidget);
      expect(find.text('Buka Rute'), findsOneWidget);

      // Scroll down to verify Community reports section renders
      await tester.scrollUntilVisible(
        find.text('Laporan Kondisi Terbaru'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Laporan Kondisi Terbaru'), findsOneWidget);
    },
  );

  testWidgets(
    'Empty cover photo, photos, and tagline render cleanly without error',
    (WidgetTester tester) async {
      const emptyCafe = CafeSpot(
        id: 'empty-cafe-1',
        name: 'Kafe Tanpa Foto',
        slug: 'kafe-tanpa-foto',
        tagline: '',
        address: 'Jl. Pandanaran No. 1, Semarang',
        district: 'Semarang Tengah',
        city: 'Semarang',
        latitude: -6.99,
        longitude: 110.42,
        distanceMeters: 250,
        avgWifiDownMbps: 0,
        avgWifiUpMbps: 0,
        outletAvailability: OutletAvailability.moderate,
        noiseLevel: NoiseLevel.moderate,
        minMenuPriceIdr: 15000,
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
        coverPhotoUrl: '',
        verifiedCount: 0,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 196,
                child: CafeSummaryCard(cafe: emptyCafe, onTap: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kafe Tanpa Foto'), findsOneWidget);
      expect(find.byIcon(Icons.local_cafe_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CafeDetailScreen(
              cafeId: 'empty-cafe-1',
              initialCafe: emptyCafe,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Belum ada foto lokasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Search debounce filters results and Reset clears TextField text',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: LokaApp(
            enableNetworkTiles: false,
            initialLocation: '/explore',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'zzznomatch');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('Tidak ada spot yang cocok'), findsOneWidget);
      expect(
        tester.widget<TextField>(searchField).controller?.text,
        'zzznomatch',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(searchField).controller?.text, '');
      expect(find.text('10 spot · Simpang Lima, Semarang'), findsOneWidget);
    },
  );

  testWidgets(
    'SpeedtestScreen auto-fills speedtest results and submits report',
    (WidgetTester tester) async {
      final mockAuth = MockAuthRepository(
        initialUser: const LokaUser(
          id: 'u-1',
          email: 'tester@loka.id',
          displayName: 'Budi Tester',
        ),
      );
      final mockReports = MockCafeReportRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            cafeReportRepositoryProvider.overrideWithValue(mockReports),
            wifiSpeedtestServiceProvider.overrideWithValue(
              _FakeWifiSpeedtestService(),
            ),
            networkConnectionServiceProvider.overrideWithValue(
              _FakeNetworkConnectionService(ConnectionKind.unknown),
            ),
            ispInfoServiceProvider.overrideWithValue(_FakeIspInfoService()),
          ],
          child: const MaterialApp(home: SpeedtestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Profile card is separated from SpeedtestScreen
      expect(find.text('Budi Tester'), findsNothing);
      // Ensure zero simulation labels are rendered
      expect(find.text('SIMULASI'), findsNothing);
      expect(find.textContaining('Simulasi'), findsNothing);
      expect(find.byType(LokaSpeedGauge), findsOneWidget);

      final startBtn = find.text('Mulai Speedtest Otomatis');
      await tester.ensureVisible(startBtn);
      await tester.pumpAndSettle();
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      expect(find.text('Terisi otomatis dari Speedtest'), findsOneWidget);
      expect(find.text('SIMULASI'), findsNothing);
      expect(find.textContaining('Simulasi'), findsNothing);
      expect(find.text('88.4'), findsOneWidget);
      expect(find.text('42.7'), findsOneWidget);

      final submitBtn = find.widgetWithText(
        FilledButton,
        'Kirim Laporan Kondisi',
      );
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(mockReports.submittedReports.length, 1);
      final submitted = mockReports.submittedReports.single;
      expect(submitted.input.wifiDownMbps, 88.4);
      expect(submitted.input.wifiUpMbps, 42.7);
      expect(submitted.user.displayName, 'Budi Tester');

      mockAuth.dispose();
    },
  );

  testWidgets(
    'AuthScreen shows confirmation banner and resends confirmation email',
    (WidgetTester tester) async {
      final mockAuth = MockAuthRepository(requireEmailConfirmation: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(mockAuth)],
          child: const MaterialApp(home: AuthScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Budi Kontributor',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'budi@loka.id',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kata Sandi'),
        'rahasia123',
      );

      final createBtn = find.widgetWithText(FilledButton, 'Buat Akun');
      await tester.ensureVisible(createBtn);
      await tester.pumpAndSettle();
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Email Diperlukan'), findsOneWidget);
      expect(find.textContaining('budi@loka.id'), findsWidgets);

      final resendBtn = find.text('Kirim Ulang Email Konfirmasi');
      await tester.ensureVisible(resendBtn);
      await tester.pumpAndSettle();
      await tester.tap(resendBtn);
      await tester.pumpAndSettle();

      expect(mockAuth.resendCount, 1);

      mockAuth.dispose();
    },
  );

  testWidgets(
    'Save cafe from CafeDetailScreen, view in CollectionsScreen, and remove',
    (WidgetTester tester) async {
      final mockAuth = MockAuthRepository(
        initialUser: const LokaUser(
          id: 'u-1',
          email: 'tester@loka.id',
          displayName: 'Budi Tester',
        ),
      );
      final mockCollections = MockCollectionsRepository();
      const targetCafeId = '11111111-1111-4111-8111-000000000001';

      // 1. Open CafeDetailScreen and save into quick collection "Favorit WFC"
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            collectionsRepositoryProvider.overrideWithValue(mockCollections),
          ],
          child: const MaterialApp(
            home: CafeDetailScreen(cafeId: targetCafeId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Simpan'), findsOneWidget);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Favorit WFC'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Tersimpan'), findsOneWidget);

      // 2. Open CollectionsScreen with the same repository and verify it lists 1 spot
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            collectionsRepositoryProvider.overrideWithValue(mockCollections),
          ],
          child: const MaterialApp(home: CollectionsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Favorit WFC'), findsOneWidget);
      expect(find.text('1 spot'), findsOneWidget);

      // 3. Open CollectionDetailScreen and remove the saved cafe
      await tester.tap(find.text('Favorit WFC'));
      await tester.pumpAndSettle();

      expect(find.text('Kala Ruang Kopi & Kerja'), findsOneWidget);
      await tester.tap(find.byTooltip('Hapus dari koleksi'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada spot tersimpan'), findsOneWidget);

      mockAuth.dispose();
    },
  );

  testWidgets(
    'SpeedtestScreen ignores Explore search filter and rename dialog disposes cleanly',
    (WidgetTester tester) async {
      final mockAuth = MockAuthRepository(
        initialUser: const LokaUser(
          id: 'u-1',
          email: 'tester@loka.id',
          displayName: 'Budi Tester',
        ),
      );
      final mockCollections = MockCollectionsRepository(
        initialCollections: [
          SpotCollection(
            id: 'col-1',
            userId: 'u-1',
            title: 'Koleksi Lama',
            createdAt: DateTime(2026, 12, 21),
          ),
        ],
      );

      // 1. Even with Explore search filtering out everything, SpeedtestScreen shows all cafes
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(mockAuth)],
      );
      addTearDown(container.dispose);
      container.read(wfcFilterProvider.notifier).setSearchQuery('zzznomatch');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SpeedtestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pilih lokasi kafe'), findsNothing);
      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Cari nama kafe atau kecamatan...'),
        'Kala Ruang',
      );
      await tester.pumpAndSettle();
      expect(find.text('Kala Ruang Kopi & Kerja'), findsOneWidget);
      await tester.tap(find.text('Kala Ruang Kopi & Kerja'));
      await tester.pumpAndSettle();
      expect(find.text('Kala Ruang Kopi & Kerja'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Rename collection dialog updates title cleanly without disposed controller errors
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            collectionsRepositoryProvider.overrideWithValue(mockCollections),
          ],
          child: const MaterialApp(home: CollectionsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Koleksi Lama'), findsOneWidget);
      await tester.tap(find.byTooltip('Opsi koleksi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ubah Nama'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Koleksi'),
        'Koleksi Baru Semarang',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Koleksi Baru Semarang'), findsOneWidget);
      expect(tester.takeException(), isNull);

      mockAuth.dispose();
    },
  );

  testWidgets('Navigation bar shows 5 separated tabs in order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: LokaApp(enableNetworkTiles: false, initialLocation: '/explore'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jelajah'), findsOneWidget);
    expect(find.text('Speedtest'), findsOneWidget);
    expect(find.text('Koleksi'), findsOneWidget);
    expect(find.text('Kontribusi'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  testWidgets(
    'SplashScreen renders branding and navigates to Explore on button tap',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: LokaApp(enableNetworkTiles: false)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Temukan spot. Kerja nyaman.'), findsOneWidget);
      expect(find.text('KAFE & WFC DI SEMARANG'), findsOneWidget);
      expect(find.text('Mulai Jelajah'), findsOneWidget);

      await tester.tap(find.text('Mulai Jelajah'));
      await tester.pumpAndSettle();

      expect(find.text('Jelajah'), findsOneWidget);
      expect(find.text('Speedtest'), findsOneWidget);
      expect(find.text('Koleksi'), findsOneWidget);
      expect(find.text('Kontribusi'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
    },
  );

  testWidgets(
    'ContributeScreen submits visited cafe star rating and shows history',
    (WidgetTester tester) async {
      final mockAuth = MockAuthRepository(
        initialUser: const LokaUser(
          id: 'u-1',
          email: 'tester@loka.id',
          displayName: 'Budi Tester',
        ),
      );
      final mockReviews = MockCafeReviewRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            cafeReviewRepositoryProvider.overrideWithValue(mockReviews),
          ],
          child: const MaterialApp(home: ContributeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Beri Penilaian Kunjungan'), findsOneWidget);
      await tester.tap(find.byTooltip('5 bintang'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Ulasan kunjungan (opsional)'),
        'Nyaman banget buat kerja seharian!',
      );

      final submitBtn = find.widgetWithText(FilledButton, 'Kirim Penilaian');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final savedReviews = await mockReviews.fetchReviewsByUser('u-1');
      expect(savedReviews.length, 1);
      expect(savedReviews.single.rating, 5);
      expect(find.text('Nyaman banget buat kerja seharian!'), findsWidgets);

      mockAuth.dispose();
    },
  );

  testWidgets(
    'CafeDetailScreen opens in-app CafeRouteScreen on Buka Rute tap',
    (WidgetTester tester) async {
      const targetCafeId = '11111111-1111-4111-8111-000000000001';

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            routeServiceProvider.overrideWithValue(_FakeRouteService()),
          ],
          child: const MaterialApp(
            home: CafeDetailScreen(
              cafeId: targetCafeId,
              enableNetworkTiles: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Rute'));
      await tester.pumpAndSettle();

      expect(find.text('~8 mnt'), findsOneWidget);
      expect(find.text('2,4 km'), findsOneWidget);
      expect(find.text('Motor / Mobil'), findsOneWidget);
      expect(find.text('Jalan Kaki'), findsOneWidget);
    },
  );

  testWidgets('ProfileScreen displays logged-in profile and stats separately', (
    WidgetTester tester,
  ) async {
    final mockAuth = MockAuthRepository(
      initialUser: const LokaUser(
        id: 'u-1',
        email: 'budi@loka.id',
        displayName: 'Budi Tester',
      ),
    );
    final mockCollections = MockCollectionsRepository(
      initialCollections: [
        SpotCollection(
          id: 'col-1',
          userId: 'u-1',
          title: 'Favorit WFC',
          createdAt: DateTime(2026, 12, 21),
        ),
      ],
    );
    final mockReviews = MockCafeReviewRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          collectionsRepositoryProvider.overrideWithValue(mockCollections),
          cafeReviewRepositoryProvider.overrideWithValue(mockReviews),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi Tester'), findsOneWidget);
    expect(find.text('budi@loka.id'), findsOneWidget);
    expect(find.text('Kontributor WFC'), findsOneWidget);
    expect(find.text('Koleksi Spot'), findsOneWidget);
    expect(find.text('Kafe Dinilai'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Keluar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Keluar'), findsOneWidget);

    mockAuth.dispose();
  });

  testWidgets(
    'LokaMapView shows coffee-cup icons when zoomed out and reveals cafe names on zoom in',
    (WidgetTester tester) async {
      final mapController = MapController();
      addTearDown(mapController.dispose);

      const sampleCafe = CafeSpot(
        id: 'cafe-pin-1',
        name: 'Ruang Interaksi Coffee',
        slug: 'ruang-interaksi-coffee',
        tagline: 'Kopi nyaman buat kerja',
        address: 'Jl. Indraprasta No. 1, Semarang',
        district: 'Semarang Barat',
        city: 'Semarang',
        latitude: -6.9932,
        longitude: 110.4203,
        distanceMeters: 100,
        avgWifiDownMbps: 0,
        avgWifiUpMbps: 0,
        outletAvailability: OutletAvailability.abundant,
        noiseLevel: NoiseLevel.moderate,
        minMenuPriceIdr: 20000,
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
        coverPhotoUrl: '',
        verifiedCount: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LokaMapView(
              mapController: mapController,
              location: UserLocationState.semarangDefault,
              cafes: const [sampleCafe],
              selectedCafeId: null,
              enableNetworkTiles: false,
              onSelectCafe: (_) {},
              onTapMapBackground: () {},
              onRequestGps: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default zoom (12.6): only coffee-cup icon, no "0 Mbps", no cafe name label.
      expect(find.byIcon(Icons.local_cafe_rounded), findsOneWidget);
      expect(find.text('0 Mbps'), findsNothing);
      expect(find.text('Ruang Interaksi Coffee'), findsNothing);

      // Zoom in twice: 12.6 -> 13.6 -> 14.6 (>= 14.2 threshold) -> name appears.
      await tester.tap(find.byTooltip('Perbesar peta'));
      await tester.pumpAndSettle();
      expect(find.text('Ruang Interaksi Coffee'), findsNothing);

      await tester.tap(find.byTooltip('Perbesar peta'));
      await tester.pumpAndSettle();
      expect(find.text('Ruang Interaksi Coffee'), findsWidgets);
      expect(find.byIcon(Icons.local_cafe_rounded), findsOneWidget);

      // Zoom out once: 14.6 -> 13.6 (< 14.2 threshold) -> name hides again.
      await tester.tap(find.byTooltip('Perkecil peta'));
      await tester.pumpAndSettle();
      expect(find.text('Ruang Interaksi Coffee'), findsNothing);
      expect(find.byIcon(Icons.local_cafe_rounded), findsOneWidget);
    },
  );

  testWidgets(
    'SpeedtestScreen warns on mobile data and only submits ispName on Wi-Fi',
    (WidgetTester tester) async {
      final mockAuth = MockAuthRepository(
        initialUser: const LokaUser(
          id: 'u-1',
          email: 'tester@loka.id',
          displayName: 'Budi Tester',
        ),
      );
      addTearDown(mockAuth.dispose);

      // 1. Mobile Data: amber warning shown, ispName NOT saved on submit.
      final mobileReports = MockCafeReportRepository();
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('speedtest-mobile'),
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            cafeReportRepositoryProvider.overrideWithValue(mobileReports),
            wifiSpeedtestServiceProvider.overrideWithValue(
              _FakeWifiSpeedtestService(),
            ),
            networkConnectionServiceProvider.overrideWithValue(
              _FakeNetworkConnectionService(ConnectionKind.mobile),
            ),
            ispInfoServiceProvider.overrideWithValue(_FakeIspInfoService()),
          ],
          child: const MaterialApp(home: SpeedtestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Kamu sedang memakai Data Seluler. Sambungkan ke Wi-Fi kafe dulu agar data akurat.',
        ),
        findsOneWidget,
      );

      final mobileStart = find.text('Mulai Speedtest Otomatis');
      await tester.ensureVisible(mobileStart);
      await tester.pumpAndSettle();
      await tester.tap(mobileStart);
      await tester.pumpAndSettle();

      expect(find.text('Biznet Networks · Semarang'), findsOneWidget);
      expect(
        find.text('Diukur via Data Seluler · pastikan angka sesuai Wi-Fi kafe'),
        findsOneWidget,
      );

      final mobileSubmit = find.widgetWithText(
        FilledButton,
        'Kirim Laporan Kondisi',
      );
      await tester.ensureVisible(mobileSubmit);
      await tester.pumpAndSettle();
      await tester.tap(mobileSubmit);
      await tester.pumpAndSettle();

      expect(mobileReports.submittedReports.length, 1);
      expect(mobileReports.submittedReports.single.input.ispName, isNull);

      // 2. Wi-Fi: no warning banner, ispName IS saved on submit.
      final wifiReports = MockCafeReportRepository();
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('speedtest-wifi'),
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            cafeReportRepositoryProvider.overrideWithValue(wifiReports),
            wifiSpeedtestServiceProvider.overrideWithValue(
              _FakeWifiSpeedtestService(),
            ),
            networkConnectionServiceProvider.overrideWithValue(
              _FakeNetworkConnectionService(ConnectionKind.wifi),
            ),
            ispInfoServiceProvider.overrideWithValue(_FakeIspInfoService()),
          ],
          child: const MaterialApp(home: SpeedtestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Kamu sedang memakai Data Seluler. Sambungkan ke Wi-Fi kafe dulu agar data akurat.',
        ),
        findsNothing,
      );
      expect(find.text('Wi-Fi'), findsOneWidget);

      final wifiStart = find.text('Mulai Speedtest Otomatis');
      await tester.ensureVisible(wifiStart);
      await tester.pumpAndSettle();
      await tester.tap(wifiStart);
      await tester.pumpAndSettle();

      expect(find.text('Biznet Networks · Semarang'), findsOneWidget);
      expect(find.text('Terisi otomatis dari Speedtest'), findsOneWidget);

      final wifiSubmit = find.widgetWithText(
        FilledButton,
        'Kirim Laporan Kondisi',
      );
      await tester.ensureVisible(wifiSubmit);
      await tester.pumpAndSettle();
      await tester.tap(wifiSubmit);
      await tester.pumpAndSettle();

      expect(wifiReports.submittedReports.length, 1);
      expect(
        wifiReports.submittedReports.single.input.ispName,
        'Biznet Networks',
      );

      // 3. CafeDetailScreen shows latest ISP provider badge.
      final cafeWithIsp = CafeSpot(
        id: '11111111-1111-4111-8111-000000000099',
        name: 'Kafe Provider Test',
        slug: 'kafe-provider-test',
        tagline: 'Nyaman WFC',
        address: 'Jl. Pemuda No. 1',
        district: 'Semarang Tengah',
        city: 'Semarang',
        latitude: -6.98,
        longitude: 110.42,
        distanceMeters: 250,
        avgWifiDownMbps: 88.4,
        avgWifiUpMbps: 42.7,
        outletAvailability: OutletAvailability.abundant,
        noiseLevel: NoiseLevel.quiet,
        minMenuPriceIdr: 20000,
        openTime: '08:00',
        closeTime: '22:00',
        is24Hours: false,
        isLateNight: false,
        hasMusholla: true,
        hasMeetingRoom: false,
        hasIndoorAc: true,
        hasOutdoorArea: false,
        hasParkingMotor: true,
        hasParkingCar: false,
        coverPhotoUrl: '',
        verifiedCount: 1,
        recentReports: [
          CafeReport(
            id: 'r-isp',
            reporterName: 'Budi Tester',
            createdAt: DateTime(2026, 12, 22),
            wifiDownMbps: 88.4,
            wifiUpMbps: 42.7,
            ispName: 'Biznet Networks',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('detail-isp'),
          child: MaterialApp(
            home: CafeDetailScreen(
              cafeId: cafeWithIsp.id,
              initialCafe: cafeWithIsp,
              enableNetworkTiles: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Provider: Biznet Networks'), findsOneWidget);
    },
  );
}

class _FakeNetworkConnectionService implements NetworkConnectionService {
  _FakeNetworkConnectionService(this.kind);

  final ConnectionKind kind;

  @override
  Future<ConnectionKind> checkConnection() async => kind;

  @override
  Stream<ConnectionKind> watchConnection() =>
      const Stream<ConnectionKind>.empty();
}

class _FakeIspInfoService extends IspInfoService {
  @override
  Future<NetworkIspInfo?> fetchIspInfo() async =>
      const NetworkIspInfo(ispName: 'Biznet Networks', city: 'Semarang');
}
