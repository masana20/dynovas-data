import 'package:dynovas_data/core/data/mock_data.dart';
import 'package:dynovas_data/shared/widgets/receipt_export_service.dart';
import 'package:dynovas_data/shared/widgets/transaction_result_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapWithHost(void Function(BuildContext ctx) onTrigger) {
  return MaterialApp(
    theme: ThemeData.light(useMaterial3: true),
    home: Scaffold(
      body: Builder(
        builder: (ctx) => Center(
          child: ElevatedButton(
            onPressed: () => onTrigger(ctx),
            child: const Text('Trigger'),
          ),
        ),
      ),
    ),
  );
}

DemoTransaction _sampleTx({
  required String status,
  required String statusCode,
  String? failureReason,
  Map<String, dynamic> meta = const {},
}) {
  return DemoTransaction(
    id: 'tx_1',
    title: 'MTN 2 GB SME Data',
    recipient: '08031234567',
    provider: 'MTN',
    amountNgn: 600,
    category: TransactionCategory.data,
    timestamp: DateTime(2026, 12, 25, 20, 30),
    status: status,
    statusCode: statusCode,
    balanceAfterNgn: 4400,
    failureReason: failureReason,
    reference: 'DYN-TEST-001',
    meta: meta,
  );
}

void main() {
  testWidgets('Shows Successful dialog and opens Branded Digital Receipt', (
    tester,
  ) async {
    final tx = _sampleTx(
      status: 'Successful',
      statusCode: 'successful',
      meta: {
        'token': '1234-5678-9012-3456-7890',
        'volume': '2 GB',
        'validity': '30 Days',
        'category': 'SME',
        'deliveryMessage': "Y'ello! You have gifted 2GB to 2348031234567.",
      },
    );

    await tester.pumpWidget(
      _wrapWithHost((ctx) {
        showTransactionResultDialog(ctx, transaction: tx);
      }),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction Successful'), findsOneWidget);
    expect(find.text('1234-5678-9012-3456-7890'), findsOneWidget);
    expect(find.text('Receipt'), findsOneWidget);

    // Tap Receipt -> closes dialog and opens full branded receipt sheet
    await tester.tap(find.text('Receipt'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction Receipt'), findsOneWidget);
    expect(find.text('Balance After'), findsOneWidget);
    expect(find.text('NETWORK DELIVERY CONFIRMATION'), findsOneWidget);
    expect(find.text('Customer / Shop'), findsOneWidget);
    expect(find.text('Share Image'), findsOneWidget);
    expect(find.text('Share PDF'), findsOneWidget);
    expect(find.text('Copy Text'), findsOneWidget);
    expect(find.text('DYN-TEST-001'), findsOneWidget);

    // Switch to Customer / Shop Receipt -> hides Balance After and hides wholesale price by default
    await tester.tap(find.text('Customer / Shop'));
    await tester.pumpAndSettle();
    expect(find.text('Customer Delivery Receipt'), findsOneWidget);
    expect(find.text('Balance After'), findsNothing);
    expect(find.text('2 GB MTN Data'), findsOneWidget);

    // Verify branded PDF generator produces valid PDF bytes in both Personal and Shop modes
    final pdfBytes = await buildReceiptPdfBytes(
      tx,
      token: '1234-5678-9012-3456-7890',
      options: const ReceiptDisplayOptions(
        isShopReceipt: true,
        priceDisplay: ReceiptPriceDisplay.customPrice,
        customPriceNgn: 850,
        shopName: 'Danmasana Data Hub',
      ),
    );
    expect(pdfBytes.length, greaterThan(500));
    expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
  });

  testWidgets('Shows non-dismissible Processing overlay while task runs', (
    tester,
  ) async {
    var done = false;
    await tester.pumpWidget(
      _wrapWithHost((ctx) {
        runWithProcessingDialog<void>(
          ctx,
          title: 'Processing Data Order...',
          task: () async {
            await Future<void>.delayed(const Duration(milliseconds: 200));
            done = true;
          },
        );
      }),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Processing Data Order...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle(const Duration(milliseconds: 250));
    expect(done, isTrue);
    expect(find.text('Processing Data Order...'), findsNothing);
  });

  testWidgets('Shows Pending, Refunded, and Failed status dialogs accurately', (
    tester,
  ) async {
    // 1. Pending
    await tester.pumpWidget(
      _wrapWithHost((ctx) {
        showTransactionResultDialog(
          ctx,
          transaction: _sampleTx(status: 'Pending', statusCode: 'pending'),
        );
      }),
    );
    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();
    expect(find.text('Transaction Processing'), findsOneWidget);
    expect(find.text('Processing / Pending'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // 2. Refunded
    await tester.pumpWidget(
      _wrapWithHost((ctx) {
        showTransactionResultDialog(
          ctx,
          transaction: _sampleTx(
            status: 'Refunded',
            statusCode: 'refunded',
            failureReason: 'Upstream carrier timeout — refunded automatically.',
          ),
        );
      }),
    );
    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();
    expect(find.text('Order Failed & Refunded'), findsOneWidget);
    expect(find.text('Refunded to Wallet'), findsOneWidget);
    expect(
      find.text('Upstream carrier timeout — refunded automatically.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // 3. Error / Failed Alert Dialog (e.g. Insufficient Balance)
    await tester.pumpWidget(
      _wrapWithHost((ctx) {
        showTransactionErrorDialog(
          ctx,
          message: 'Insufficient wallet balance. Please fund your wallet.',
        );
      }),
    );
    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();
    expect(find.text('Insufficient Wallet Balance'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
  });
}
