import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../home/providers/demo_wallet_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _selectedFilter = 'All';

  static const List<String> _filters = [
    'All',
    'Data',
    'Airtime',
    'Utilities',
    'Wallet',
  ];

  bool _matchesFilter(DemoTransaction tx) {
    switch (_selectedFilter) {
      case 'Data':
        return tx.category == TransactionCategory.data;
      case 'Airtime':
        return tx.category == TransactionCategory.airtime;
      case 'Utilities':
        return tx.category == TransactionCategory.cable ||
            tx.category == TransactionCategory.electricity;
      case 'Wallet':
        return tx.category == TransactionCategory.funding;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final filtered = wallet.transactions.where(_matchesFilter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Transaction History')),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: DemoModeBanner(
                title: 'Local Preview Ledger',
                message:
                    'Sample and test transactions stay on this device. ${ApiConfig.demoBannerMessage}',
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final label = _filters[index];
                  final active = _selectedFilter == label;
                  return ChoiceChip(
                    label: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: active ? Colors.white : DynovasColors.charcoal,
                      ),
                    ),
                    selected: active,
                    selectedColor: DynovasColors.royalBlue,
                    backgroundColor: DynovasColors.surfaceWhite,
                    side: BorderSide(
                      color: active
                          ? DynovasColors.royalBlue
                          : DynovasColors.borderSubtle,
                    ),
                    onSelected: (_) => setState(() => _selectedFilter = label),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_rounded,
                              size: 48,
                              color: DynovasColors.charcoalMuted,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No preview transactions in this category yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: DynovasColors.charcoalMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final tx = filtered[index];
                        return Card(
                          child: TransactionListTile(
                            transaction: tx,
                            onTap: () =>
                                showTransactionReceiptSheet(context, tx),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class TransactionListTile extends StatelessWidget {
  const TransactionListTile({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  final DemoTransaction transaction;
  final VoidCallback onTap;

  IconData _iconFor(TransactionCategory cat) {
    switch (cat) {
      case TransactionCategory.data:
        return Icons.wifi_tethering_rounded;
      case TransactionCategory.airtime:
        return Icons.phone_android_rounded;
      case TransactionCategory.cable:
        return Icons.tv_rounded;
      case TransactionCategory.electricity:
        return Icons.bolt_rounded;
      case TransactionCategory.funding:
        return Icons.account_balance_wallet_rounded;
    }
  }

  Color _colorFor(TransactionCategory cat) {
    switch (cat) {
      case TransactionCategory.data:
        return DynovasColors.royalBlue;
      case TransactionCategory.airtime:
        return DynovasColors.brandGreen;
      case TransactionCategory.cable:
        return DynovasColors.skyCyan;
      case TransactionCategory.electricity:
        return DynovasColors.goldenAmber;
      case TransactionCategory.funding:
        return DynovasColors.brandGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.category == TransactionCategory.funding;
    final accent = _colorFor(transaction.category);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(_iconFor(transaction.category), color: accent, size: 22),
      ),
      title: Text(
        transaction.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: DynovasColors.charcoal,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          '${transaction.recipient} • ${DynovasFormatters.shortDate(transaction.timestamp)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            color: DynovasColors.charcoalMuted,
          ),
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${isCredit ? '+' : '-'}${DynovasFormatters.ngn(transaction.amountNgn)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: isCredit
                  ? DynovasColors.brandGreen
                  : DynovasColors.charcoal,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: DynovasColors.surfaceTint,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              transaction.status,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: DynovasColors.royalBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void showTransactionReceiptSheet(BuildContext context, DemoTransaction tx) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: DynovasColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Preview Receipt',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: DynovasColors.charcoal,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: DynovasColors.brandGreen.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      tx.status,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: DynovasColors.brandGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _ReceiptRow(label: 'Service', value: tx.title),
              _ReceiptRow(label: 'Provider', value: tx.provider),
              _ReceiptRow(label: 'Recipient', value: tx.recipient),
              _ReceiptRow(
                label: 'Amount',
                value: DynovasFormatters.ngn(tx.amountNgn),
              ),
              _ReceiptRow(label: 'Reference', value: tx.reference),
              _ReceiptRow(
                label: 'Date',
                value: DynovasFormatters.fullDate(tx.timestamp),
              ),
              const SizedBox(height: 14),
              const DemoModeBanner(
                title: 'Preview Only',
                message: ApiConfig.demoBannerMessage,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                child: const Text('Close Receipt'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: DynovasColors.charcoalMuted,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: DynovasColors.charcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
