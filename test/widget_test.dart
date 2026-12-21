import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dynovas_data/app.dart';
import 'package:dynovas_data/core/utils/app_text_styles.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Splash transitions to 3-slide onboarding and reaches Home', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: DynovasDataApp()));

    // Splash renders
    expect(find.textContaining('Dynovas Integrated Limited'), findsOneWidget);

    // Wait for splash auto-navigation timer
    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pumpAndSettle();

    // Onboarding Slide 1 visible
    expect(find.text('Instant Mobile Data & Airtime Top-Up'), findsOneWidget);

    // Skip to Home shell
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Home preview shell visible
    expect(find.text('Wallet Balance'), findsOneWidget);
    expect(find.text('Buy Data'), findsOneWidget);
    expect(find.text('Buy Airtime'), findsOneWidget);
  });

  testWidgets(
    'Buy Data preview flow validates phone and shows demo confirmation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({'dynovas_onboarding_seen': true});

      await tester.pumpWidget(const ProviderScope(child: DynovasDataApp()));
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Navigate to Buy Data
      final buyDataTile = find.text('Buy Data');
      await tester.ensureVisible(buyDataTile);
      await tester.pumpAndSettle();
      await tester.tap(buyDataTile);
      await tester.pumpAndSettle();
      expect(find.text('Buy Mobile Data'), findsOneWidget);

      // Fill sample number & submit
      await tester.tap(find.text('Sample'));
      await tester.pumpAndSettle();

      final submitBtn = find.textContaining('Test Data Purchase');
      await tester.scrollUntilVisible(
        submitBtn,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Auto-scrolled to top — demo confirmation banner appears cleanly
      expect(find.textContaining('Preview Order Recorded'), findsOneWidget);
      expect(
        find.textContaining(
          'Live transactions activate once server connection is enabled.',
        ),
        findsWidgets,
      );
    },
  );

  testWidgets('AppTextStyles scales smoothly across compact and large phones', (
    WidgetTester tester,
  ) async {
    Future<double> measure(double width) async {
      late double scaled;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 800)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                scaled = AppTextStyles.sp(context, 16);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return scaled;
    }

    final smallPhone = await measure(320);
    final standardPhone = await measure(375);
    final largePhone = await measure(430);
    final tablet = await measure(900);

    expect(smallPhone, lessThan(standardPhone));
    expect(standardPhone, equals(16.0));
    expect(largePhone, greaterThan(standardPhone));
    // Clamped so tablets never blow up font sizes
    expect(tablet, lessThanOrEqualTo(16.0 * 1.18 + 0.01));
  });
}
