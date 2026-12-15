import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:loka/app/app.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Explore screen loads Semarang spots, filters Musholla, and opens detail', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: LokaApp(enableNetworkTiles: false),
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

    // Scroll down to verify Peak Hours chart renders
    await tester.scrollUntilVisible(
      find.text('Grafik Jam Ramai'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Grafik Jam Ramai'), findsOneWidget);
  });
}
