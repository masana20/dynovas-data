import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dynovas_data/core/network/api_client.dart';
import 'package:dynovas_data/core/network/token_storage.dart';
import 'package:dynovas_data/core/theme/app_theme.dart';
import 'package:dynovas_data/features/identity/presentation/verify_identity_screen.dart';

void main() {
  testWidgets(
    'VerifyIdentityScreen opens focused form sheet on tap, checks NDPA consent, and renders verified output + PDF slips',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final storage = SecureTokenStorage();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(storage),
            apiClientProvider.overrideWithValue(
              ApiClient(tokenStorage: storage, useMockMode: true),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const VerifyIdentityScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Main screen shows clean service list (no form fields cluttering the directory)
      expect(
        find.text('NIN Verification + Premium Plastic Slip'),
        findsOneWidget,
      );
      expect(find.text('BVN Basic Verification + PDF Report'), findsOneWidget);
      expect(find.byKey(const Key('identity_identifier_field')), findsNothing);

      // Tap Sample button on Premium NIN card -> opens interactive Sample Preview sheet
      await tester.tap(
        find.byKey(const Key('sample_btn_identity_nin_premium')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sample Output Preview'), findsOneWidget);
      expect(
        find.byKey(const Key('sample_preview_canvas_premium_slip')),
        findsOneWidget,
      );
      await tester.tap(find.text('Got it — Close Preview'));
      await tester.pumpAndSettle();

      // Tap Premium NIN service card -> opens focused form bottom sheet
      await tester.tap(
        find.byKey(const Key('identity_service_identity_nin_premium')),
      );
      await tester.pumpAndSettle();

      final idField = find.byKey(const Key('identity_identifier_field'));
      expect(idField, findsOneWidget);
      await tester.enterText(idField, '12345678901');
      await tester.pump();

      // Tap Verify without consent -> shows inline NDPA consent error
      final submitBtn = find.byKey(const Key('identity_verify_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('NDPA'), findsWidgets);

      // Check NDPA consent box and submit
      final consentBox = find.byKey(const Key('identity_consent_checkbox'));
      await tester.ensureVisible(consentBox);
      await tester.pumpAndSettle();
      await tester.tap(consentBox);
      await tester.pumpAndSettle();

      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Confirm 4-digit PIN (default 1234) in TransactionAuthSheet
      for (final digit in ['1', '2', '3', '4']) {
        final keyFinder = find.text(digit).last;
        await tester.tap(keyFinder);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Verified result card + all 3 NIN PDF slip buttons appear right at top of screen
      expect(
        find.byKey(const Key('identity_verified_result_card')),
        findsOneWidget,
      );
      expect(find.text('VERIFIED SUCCESSFULLY'), findsOneWidget);
      expect(
        find.byKey(const Key('download_slip_premium_slip')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('download_slip_standard_slip')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('download_slip_regular_slip')),
        findsOneWidget,
      );
    },
  );
}
