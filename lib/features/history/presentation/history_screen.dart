import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/bottom_sheet_picker.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../home/providers/demo_wallet_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, this.initialTransactionId});

  final String? initialTransactionId;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _selectedService = 'All service';
  String _selectedStatus = 'All Status';
  String? _handledInitialTxId;

  @override
  void initState() {
    super.initState();
    _scheduleOpenInitialReceipt(widget.initialTransactionId);
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTransactionId != oldWidget.initialTransactionId) {
      _scheduleOpenInitialReceipt(widget.initialTransactionId);
    }
  }

  void _scheduleOpenInitialReceipt(String? txId) {
    if (txId == null || txId.isEmpty || txId == _handledInitialTxId) return;
    _handledInitialTxId = txId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final txs = ref.read(demoWalletProvider).transactions;
      for (final tx in txs) {
        if (tx.id == txId || tx.reference == txId) {
          showTransactionReceiptSheet(context, tx);
          return;
        }
      }
    });
  }

  static const List<String> _serviceOptions = [
    'All service',
    'Data',
    'Airtime',
    'Cable TV',
    'Electricity',
    'Exam PINs',
    'Funding',
  ];

  static const List<String> _statusOptions = [
    'All Status',
    'Successful',
    'Pending',
    'Failed',
  ];

  bool _matchesFilters(DemoTransaction tx) {
    final serviceMatch = switch (_selectedService) {
      'Data' => tx.category == TransactionCategory.data,
      'Airtime' => tx.category == TransactionCategory.airtime,
      'Cable TV' => tx.category == TransactionCategory.cable,
      'Electricity' => tx.category == TransactionCategory.electricity,
      'Exam PINs' => tx.category == TransactionCategory.exam,
      'Funding' => tx.category == TransactionCategory.funding,
      _ => true,
    };

    final statusMatch = switch (_selectedStatus) {
      'Successful' => tx.status.toLowerCase() == 'successful',
      'Pending' => tx.status.toLowerCase() == 'pending',
      'Failed' => tx.status.toLowerCase() == 'failed',
      _ => true,
    };

    return serviceMatch && statusMatch;
  }

  Future<void> _pickServiceFilter() async {
    final picked = await showOptionBottomSheet<String>(
      context: context,
      title: 'Filter by Service',
      subtitle: 'Choose a service category to filter your transactions.',
      selectedValue: _selectedService,
      options: _serviceOptions
          .map((s) => BottomSheetOption<String>(value: s, title: s))
          .toList(),
    );
    if (picked != null) {
      setState(() => _selectedService = picked);
    }
  }

  Future<void> _pickStatusFilter() async {
    final picked = await showOptionBottomSheet<String>(
      context: context,
      title: 'Filter by Status',
      subtitle: 'Show transactions by delivery status.',
      selectedValue: _selectedStatus,
      options: _statusOptions
          .map((s) => BottomSheetOption<String>(value: s, title: s))
          .toList(),
    );
    if (picked != null) {
      setState(() => _selectedStatus = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final allTx = wallet.transactions;
    final filtered = allTx.where(_matchesFilters).toList();

    final successCount = allTx
        .where((t) => t.status.toLowerCase() == 'successful')
        .length;
    final pendingCount = allTx
        .where((t) => t.status.toLowerCase() == 'pending')
        .length;
    final failedCount = allTx
        .where((t) => t.status.toLowerCase() == 'failed')
        .length;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Page Header + Inline Bottom-Sheet Filters
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                context.rs(14),
                context.rs(16),
                context.rs(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transactions',
                    style: AppTextStyles.headlineMedium(context),
                  ),
                  SizedBox(height: context.rs(12)),
                  Wrap(
                    spacing: context.rs(18),
                    runSpacing: 6,
                    children: [
                      _InlineFilterTrigger(
                        key: const Key('tx_filter_service'),
                        label: 'Filter By: $_selectedService',
                        onTap: _pickServiceFilter,
                      ),
                      _InlineFilterTrigger(
                        key: const Key('tx_filter_status'),
                        label: _selectedStatus,
                        onTap: _pickStatusFilter,
                      ),
                    ],
                  ),
                  SizedBox(height: context.rs(14)),

                  // 3 Crisp KPI Status Summary Cards
                  Row(
                    children: [
                      Expanded(
                        child: _StatusSummaryCard(
                          label: 'Successful\nTransaction',
                          count: successCount,
                          icon: Icons.check_circle_outline_rounded,
                          accentColor: AppColors.success,
                          bgColor: AppColors.successBg,
                          onTap: () =>
                              setState(() => _selectedStatus = 'Successful'),
                        ),
                      ),
                      SizedBox(width: context.rs(8)),
                      Expanded(
                        child: _StatusSummaryCard(
                          label: 'Pending\nTransaction',
                          count: pendingCount,
                          icon: Icons.schedule_rounded,
                          accentColor: AppColors.warning,
                          bgColor: AppColors.warningBg,
                          onTap: () =>
                              setState(() => _selectedStatus = 'Pending'),
                        ),
                      ),
                      SizedBox(width: context.rs(8)),
                      Expanded(
                        child: _StatusSummaryCard(
                          label: 'Failed\nTransaction',
                          count: failedCount,
                          icon: Icons.cancel_outlined,
                          accentColor: AppColors.error,
                          bgColor: AppColors.errorBg,
                          onTap: () =>
                              setState(() => _selectedStatus = 'Failed'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: AppColors.hairlineBorder),

            // Borderless Clean Transactions List on Pure White
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(context.rs(32)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 44,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No transactions match this filter.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium(context),
                            ),
                            if (_selectedService != 'All service' ||
                                _selectedStatus != 'All Status') ...[
                              const SizedBox(height: 10),
                              TextButton(
                                onPressed: () => setState(() {
                                  _selectedService = 'All service';
                                  _selectedStatus = 'All Status';
                                }),
                                child: Text(
                                  'Reset filters',
                                  style: AppTextStyles.labelLarge(
                                    context,
                                    color: AppColors.ctaCopper,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        context.rs(16),
                        context.rs(8),
                        context.rs(16),
                        context.rs(24),
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final tx = filtered[index];
                        return TransactionListTile(
                          transaction: tx,
                          onTap: () => showTransactionReceiptSheet(context, tx),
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

class _InlineFilterTrigger extends StatelessWidget {
  const _InlineFilterTrigger({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.bodyMedium(
                context,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusSummaryCard extends StatelessWidget {
  const _StatusSummaryCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.bgColor,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color accentColor;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.all(context.rs(10)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.55),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 14, color: accentColor),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall(
                        context,
                        color: AppColors.textPrimary,
                      ).copyWith(height: 1.2),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.rs(10)),
              Text(
                '$count',
                style: AppTextStyles.headlineSmall(
                  context,
                  color: AppColors.textPrimary,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Borderless, crisp fintech transaction row matching our refined visual system.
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
        return Icons.wifi_rounded;
      case TransactionCategory.airtime:
        return Icons.phone_android_outlined;
      case TransactionCategory.cable:
        return Icons.live_tv_outlined;
      case TransactionCategory.electricity:
        return Icons.bolt_outlined;
      case TransactionCategory.exam:
        return Icons.school_outlined;
      case TransactionCategory.funding:
        return Icons.account_balance_wallet_outlined;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'successful':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      case 'failed':
        return AppColors.error;
      default:
        return AppColors.ctaCopper;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.rs(11)),
        child: Row(
          children: [
            Container(
              width: context.rs(44),
              height: context.rs(44),
              decoration: const BoxDecoration(
                color: AppColors.softCopperTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _iconFor(transaction.category),
                color: const Color(0xFF374151),
                size: 20,
              ),
            ),
            SizedBox(width: context.rs(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleSmall(context),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DynovasFormatters.shortDate(transaction.timestamp),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  transaction.status,
                  style: AppTextStyles.labelSmall(
                    context,
                    color: _statusColor(transaction.status),
                  ).copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 3),
                Text(
                  DynovasFormatters.ngn(transaction.amountNgn),
                  style: AppTextStyles.price(context, baseSize: 14.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showTransactionReceiptSheet(BuildContext context, DemoTransaction tx) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Transaction Receipt',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headlineSmall(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tx.status,
                    style: AppTextStyles.labelMedium(
                      context,
                      color: AppColors.success,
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
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text:
                                'Dynovas Data Receipt | ${tx.title} | ${DynovasFormatters.ngn(tx.amountNgn)} | Ref: ${tx.reference}',
                          ),
                        );
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Receipt reference copied.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text('Copy Ref'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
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
          Text(label, style: AppTextStyles.bodySmall(context)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.titleSmall(context),
            ),
          ),
        ],
      ),
    );
  }
}
