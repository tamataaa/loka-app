import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:loka/app/theme/loka_theme.dart';
import 'package:loka/core/ml/loka_ml_api_service.dart';
import 'package:loka/features/auth/data/auth_repository.dart';
import 'package:loka/features/auth/domain/loka_user.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/cafe_detail/presentation/screens/cafe_detail_screen.dart';
import 'package:loka/features/contribute/data/cafe_review_repository.dart';
import 'package:loka/features/contribute/presentation/screens/contribute_screen.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

class _MockMlHttpClient extends http.BaseClient {
  _MockMlHttpClient(this._handler);

  final Future<http.Response> Function(http.BaseRequest request) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _handler(request);
    return http.StreamedResponse(
      Stream<List<int>>.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  }
}

class _FakeLokaMlApiService extends LokaMlApiService {
  @override
  Future<MlSentimentResult?> predictSentiment(String text) async {
    return const MlSentimentResult(
      sentiment: 'Positif',
      confidence: 0.94,
      probabilities: {'Positif': 0.94, 'Netral': 0.04, 'Negatif': 0.02},
    );
  }

  @override
  Future<MlWfcClassResult?> predictWfcClass(
    CafeSpot cafe, {
    double averageRating = 4.2,
    double pingMs = 30.0,
  }) async {
    return const MlWfcClassResult(
      wfcClass: 'Ideal Meeting',
      confidence: 0.92,
      wfcScore: 88,
      probabilities: {
        'Ideal Meeting': 0.92,
        'Cocok Nugas': 0.07,
        'Nongkrong Santai': 0.01,
      },
    );
  }

  @override
  Future<MlClusterResult?> predictCluster(
    CafeSpot cafe, {
    double averageRating = 4.2,
  }) async {
    return const MlClusterResult(
      clusterId: 0,
      clusterLabel: 'Hardcore WFC',
    );
  }

  @override
  Future<MlBestTimeResult?> predictBestTime({
    required double baseDownloadMbps,
    required int dayOfWeek,
  }) async {
    final dayNames = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    final hourly = List.generate(15, (i) {
      final hour = 8 + i;
      return MlHourlyPrediction(
        hour: hour,
        timeLabel: '${hour.toString().padLeft(2, '0')}:00',
        predictedMbps: (baseDownloadMbps - i * 1.5).clamp(10.0, 200.0),
        crowdScore: (22.0 + i * 4.5).clamp(10.0, 95.0),
      );
    });
    return MlBestTimeResult(
      dayOfWeek: dayOfWeek,
      dayName: dayNames[dayOfWeek],
      isWeekend: dayOfWeek >= 5,
      hourlyPredictions: hourly,
      bestHours: hourly.take(3).toList(),
      summary: 'Hari ${dayNames[dayOfWeek]}, waktu terbaik WFC pukul 08:00, 09:00, 10:00.',
    );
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
  avgWifiDownMbps: 85,
  avgWifiUpMbps: 40,
  outletAvailability: OutletAvailability.abundant,
  noiseLevel: NoiseLevel.quiet,
  minMenuPriceIdr: 18000,
  openTime: '00:00',
  closeTime: '23:59',
  is24Hours: true,
  isLateNight: true,
  hasMusholla: true,
  hasMeetingRoom: true,
  hasIndoorAc: true,
  hasOutdoorArea: false,
  hasParkingMotor: true,
  hasParkingCar: false,
  coverPhotoUrl: '',
  verifiedCount: 5,
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('LokaMlApiService parses all 4 endpoints and handles errors safely', () async {
    expect(LokaMlApiService.effectiveBaseMbps(0), 25.0);
    expect(LokaMlApiService.effectiveBaseMbps(75), 75.0);

    final okClient = _MockMlHttpClient((req) async {
      switch (req.url.path) {
        case '/ml/sentiment':
          return http.Response(
            '{"sentiment":"Positif","confidence":0.91,"probabilities":{"Positif":0.91,"Netral":0.06,"Negatif":0.03}}',
            200,
          );
        case '/ml/wfc-class':
          return http.Response(
            '{"wfc_class":"Ideal Meeting","confidence":0.89,"wfc_score":86,"probabilities":{"Ideal Meeting":0.89,"Cocok Nugas":0.09,"Nongkrong Santai":0.02}}',
            200,
          );
        case '/ml/cluster':
          return http.Response(
            '{"name":"Arah Coffee","cluster_id":0,"cluster_label":"Hardcore WFC"}',
            200,
          );
        case '/ml/best-time':
          return http.Response(
            '{"day_of_week":1,"day_name":"Selasa","is_weekend":false,"hourly_predictions":[{"hour":8,"time_label":"08:00","predicted_mbps":76.5,"crowd_score":20.0}],"best_hours":[{"hour":8,"time_label":"08:00","predicted_mbps":76.5,"crowd_score":20.0}],"summary":"Terbaik pukul 08:00."}',
            200,
          );
        default:
          return http.Response('not found', 404);
      }
    });

    final service = LokaMlApiService(client: okClient, baseUrl: 'http://test');
    final cafe = _sampleCafe();

    final sentiment = await service.predictSentiment('Wi-Fi kencang sekali');
    expect(sentiment?.sentiment, 'Positif');
    expect(sentiment?.confidencePercent, 91);

    final wfcClass = await service.predictWfcClass(cafe);
    expect(wfcClass?.wfcClass, 'Ideal Meeting');
    expect(wfcClass?.wfcScore, 86);

    final cluster = await service.predictCluster(cafe);
    expect(cluster?.clusterLabel, 'Hardcore WFC');

    final bestTime = await service.predictBestTime(
      baseDownloadMbps: 80,
      dayOfWeek: 1,
    );
    expect(bestTime?.dayName, 'Selasa');
    expect(bestTime?.bestHours.single.timeLabel, '08:00');

    final failingService = LokaMlApiService(
      client: _MockMlHttpClient((_) async => http.Response('err', 500)),
      baseUrl: 'http://test',
    );
    expect(await failingService.predictSentiment('Halo'), isNull);
    expect(await failingService.predictWfcClass(cafe), isNull);
    expect(await failingService.predictCluster(cafe), isNull);
    expect(
      await failingService.predictBestTime(baseDownloadMbps: 50, dayOfWeek: 0),
      isNull,
    );
  });

  test('LokaMlApiService uses 25s timeout, trims trailing slash, and warmUp calls /health', () async {
    final defaultService = LokaMlApiService();
    expect(defaultService.timeout, const Duration(seconds: 25));

    String? seenPath;
    String? seenMethod;
    final warmService = LokaMlApiService(
      client: _MockMlHttpClient((req) async {
        seenMethod = req.method;
        seenPath = req.url.toString();
        return http.Response('{"status":"ok"}', 200);
      }),
      baseUrl: 'https://loka-ml-service.onrender.com/// ',
    );

    expect(warmService.baseUrl, 'https://loka-ml-service.onrender.com');
    expect(await warmService.warmUp(), isTrue);
    expect(seenMethod, 'GET');
    expect(seenPath, 'https://loka-ml-service.onrender.com/health');

    final errorWarmService = LokaMlApiService(
      client: _MockMlHttpClient((_) async => http.Response('sleeping', 503)),
      baseUrl: 'https://loka-ml-service.onrender.com',
    );
    expect(await errorWarmService.warmUp(), isFalse);
  });

  testWidgets('CafeDetailScreen renders ML insights card and switches days at 390x844', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final cafe = _sampleCafe();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lokaMlApiServiceProvider.overrideWithValue(_FakeLokaMlApiService()),
          cafeReviewRepositoryProvider.overrideWithValue(
            MockCafeReviewRepository(),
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
      find.text('Analisis AI & Jam Terbaik WFC'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Ideal Meeting · 92%'), findsOneWidget);
    expect(find.text('Hardcore WFC'), findsOneWidget);
    expect(find.textContaining('08:00'), findsWidgets);

    final satBtn = find.text('Sab');
    await tester.ensureVisible(satBtn);
    await tester.tap(satBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('Hari Sabtu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ContributeScreen shows live debounced sentiment badge cleanly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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
          lokaMlApiServiceProvider.overrideWithValue(_FakeLokaMlApiService()),
        ],
        child: MaterialApp(
          theme: LokaTheme.light(),
          home: const ContributeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final reviewField = find.byType(TextField);
    await tester.ensureVisible(reviewField);
    await tester.enterText(
      reviewField,
      'Wi-Fi kencang banget dan kopinya enak sekali buat nugas!',
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Sentimen Ulasan: Positif (94%)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
