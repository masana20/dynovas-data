import 'package:dynovas_data/core/theme/app_theme.dart';
import 'package:dynovas_data/features/support/presentation/support_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'SupportScreen renders Official Support Email horizontally without squeezing text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SupportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final emailLabel = find.text('Official Support Email');
      expect(emailLabel, findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);

      // Previously OutlinedButton's infinite minimumSize crushed this text vertically (~600px tall).
      final labelSize = tester.getSize(emailLabel);
      expect(labelSize.height, lessThan(40));
      expect(labelSize.width, greaterThan(100));
    },
  );
}
