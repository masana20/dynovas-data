import 'dart:convert';

import 'package:dynovas_data/core/data/mock_data.dart';
import 'package:dynovas_data/core/utils/formatters.dart';
import 'package:dynovas_data/features/topup/providers/saved_recipients_provider.dart';
import 'package:dynovas_data/shared/widgets/recipient_phone_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'Normalizes Nigerian numbers and detects mobile networks accurately',
    () {
      expect(
        DynovasFormatters.toLocalNigerianPhone('+234 803 123 4567'),
        '08031234567',
      );
      expect(
        DynovasFormatters.toLocalNigerianPhone('2348029914400'),
        '08029914400',
      );
      expect(detectNigerianNetwork('08031234567'), TelecomNetwork.mtn);
      expect(detectNigerianNetwork('+234 802 991 4400'), TelecomNetwork.airtel);
      expect(detectNigerianNetwork('08057712309'), TelecomNetwork.glo);
      expect(detectNigerianNetwork('08091112233'), TelecomNetwork.nineMobile);
    },
  );

  testWidgets(
    'Shows saved quick-pick chips, live autocomplete on typing, auto-switches network, and picks from mobile contacts',
    (tester) async {
      final seeded = [
        SavedRecipient(
          phone: '08031234567',
          networkCode: 'MTN',
          lastService: 'Data',
          lastUsedAt: DateTime(2026, 12, 27, 12, 0),
          label: 'Auwal',
          useCount: 3,
        ),
        SavedRecipient(
          phone: '08029914400',
          networkCode: 'AIRTEL',
          lastService: 'Airtime',
          lastUsedAt: DateTime(2026, 12, 27, 11, 0),
          useCount: 1,
        ),
      ];
      SharedPreferences.setMockInitialValues({
        'dynovas_saved_recipients_v1': jsonEncode(
          seeded.map((e) => e.toJson()).toList(),
        ),
      });

      final controller = TextEditingController();
      var activeNetwork = TelecomNetwork.mtn;
      String? pickedLabel;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: RecipientPhoneField(
                      title: '2. Recipient Phone Number',
                      fieldKey: const Key('test_phone_field'),
                      controller: controller,
                      selectedNetwork: activeNetwork,
                      hintText: 'e.g. 08031234567',
                      onContactLabelChanged: (lbl) => pickedLabel = lbl,
                      onNetworkSelected: (net) =>
                          setState(() => activeNetwork = net),
                      onPickContactOverride: () async =>
                          const PickedPhoneContact(
                            phone: '+234 805 771 2309',
                            name: 'Musa Bello',
                          ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Saved quick-pick chips & Saved (2) header appear before typing
      expect(
        find.byKey(const Key('open_saved_recipients_btn')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('recent_chip_08031234567')), findsOneWidget);
      expect(find.byKey(const Key('recent_chip_08029914400')), findsOneWidget);

      // 2. Focus field and type "0802" -> autocomplete filters to Airtel number
      await tester.tap(find.byKey(const Key('test_phone_field')));
      await tester.enterText(find.byKey(const Key('test_phone_field')), '0802');
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('recipient_autocomplete_dropdown')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('autocomplete_item_08029914400')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('autocomplete_item_08031234567')),
        findsNothing,
      );

      // 3. Tap matching Airtel suggestion -> fills phone AND switches network to Airtel
      await tester.tap(find.byKey(const Key('autocomplete_item_08029914400')));
      await tester.pumpAndSettle();
      expect(controller.text, '08029914400');
      expect(activeNetwork, TelecomNetwork.airtel);

      // 4. Tap Mobile Contacts picker -> normalizes +234 Glo number & switches network to Glo
      await tester.tap(find.byKey(const Key('pick_contact_btn')));
      await tester.pumpAndSettle();
      expect(controller.text, '08057712309');
      expect(activeNetwork, TelecomNetwork.glo);
      expect(pickedLabel, 'Musa Bello');
      expect(find.textContaining('Contact: Musa Bello'), findsOneWidget);

      controller.dispose();
    },
  );
}
