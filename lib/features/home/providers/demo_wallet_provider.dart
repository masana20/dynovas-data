import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/utils/formatters.dart';
import '../../notifications/models/app_notification.dart';
import '../../notifications/providers/notifications_provider.dart';

class DemoWalletState {
  const DemoWalletState({
    required this.balanceNgn,
    required this.balanceHidden,
    required this.transactions,
  });

  final int balanceNgn;
  final bool balanceHidden;
  final List<DemoTransaction> transactions;

  DemoWalletState copyWith({
    int? balanceNgn,
    bool? balanceHidden,
    List<DemoTransaction>? transactions,
  }) {
    return DemoWalletState(
      balanceNgn: balanceNgn ?? this.balanceNgn,
      balanceHidden: balanceHidden ?? this.balanceHidden,
      transactions: transactions ?? this.transactions,
    );
  }
}

class DemoWalletNotifier extends StateNotifier<DemoWalletState> {
  DemoWalletNotifier(this._ref)
    : super(
        DemoWalletState(
          balanceNgn: MockData.initialDemoBalanceNgn,
          balanceHidden: false,
          transactions: MockData.initialTransactions(),
        ),
      );

  final Ref _ref;
  int _seq = 100;

  NotificationCategory _mapNotifCategory(TransactionCategory category) {
    switch (category) {
      case TransactionCategory.data:
        return NotificationCategory.data;
      case TransactionCategory.airtime:
        return NotificationCategory.airtime;
      case TransactionCategory.cable:
        return NotificationCategory.cable;
      case TransactionCategory.electricity:
        return NotificationCategory.electricity;
      case TransactionCategory.exam:
        return NotificationCategory.exam;
      case TransactionCategory.funding:
        return NotificationCategory.wallet;
    }
  }

  void toggleBalanceVisibility() {
    state = state.copyWith(balanceHidden: !state.balanceHidden);
  }

  DemoTransaction recordDemoPurchase({
    required String title,
    required String recipient,
    required String provider,
    required int amountNgn,
    required TransactionCategory category,
  }) {
    _seq += 1;
    final now = DateTime.now();
    final tx = DemoTransaction(
      id: 'tx_demo_$_seq',
      title: title,
      recipient: recipient,
      provider: provider,
      amountNgn: amountNgn,
      category: category,
      timestamp: now,
      status: 'Successful',
      reference:
          'DYN-DEMO-${now.millisecondsSinceEpoch.toString().substring(7)}',
    );
    final updatedBalance = (state.balanceNgn - amountNgn).clamp(0, 999999999);
    state = state.copyWith(
      balanceNgn: updatedBalance,
      transactions: [tx, ...state.transactions],
    );
    _ref
        .read(notificationsProvider.notifier)
        .sendPushAndRecord(
          title: '$title Successful',
          body:
              '${DynovasFormatters.ngn(amountNgn)} for $recipient (${tx.reference}). Tap to view receipt.',
          category: _mapNotifCategory(category),
          target: NotificationRouteTarget(
            route: '/transactions',
            transactionId: tx.id,
          ),
        );
    return tx;
  }

  DemoTransaction recordDemoFunding(
    int amountNgn, {
    String title = 'Wallet Funding (Preview)',
    String provider = 'Preview Credit',
  }) {
    _seq += 1;
    final now = DateTime.now();
    final tx = DemoTransaction(
      id: 'tx_fund_$_seq',
      title: title,
      recipient: 'Dynovas Wallet',
      provider: provider,
      amountNgn: amountNgn,
      category: TransactionCategory.funding,
      timestamp: now,
      status: 'Successful',
      reference:
          'DYN-FUND-${now.millisecondsSinceEpoch.toString().substring(7)}',
    );
    state = state.copyWith(
      balanceNgn: state.balanceNgn + amountNgn,
      transactions: [tx, ...state.transactions],
    );
    _ref
        .read(notificationsProvider.notifier)
        .sendPushAndRecord(
          title: 'Wallet Credited (${DynovasFormatters.ngn(amountNgn)})',
          body: '$title via $provider. Tap to view receipt.',
          category: NotificationCategory.wallet,
          target: NotificationRouteTarget(
            route: '/transactions',
            transactionId: tx.id,
          ),
        );
    return tx;
  }

  void resetDemoData() {
    state = DemoWalletState(
      balanceNgn: MockData.initialDemoBalanceNgn,
      balanceHidden: false,
      transactions: MockData.initialTransactions(),
    );
  }
}

final demoWalletProvider =
    StateNotifierProvider<DemoWalletNotifier, DemoWalletState>(
      (ref) => DemoWalletNotifier(ref),
    );
