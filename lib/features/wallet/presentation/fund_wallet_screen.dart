import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../history/presentation/history_screen.dart';
import '../../home/providers/demo_wallet_provider.dart';
import '../../notifications/providers/notifications_provider.dart';

/// Clean Fund Wallet screen displaying every dedicated virtual bank account
/// in its own container with 1-tap copy icon and pull-to-refresh.
class FundWalletScreen extends ConsumerStatefulWidget {
  const FundWalletScreen({super.key});

  @override
  ConsumerState<FundWalletScreen> createState() => _FundWalletScreenState();
}

class _FundWalletScreenState extends ConsumerState<FundWalletScreen> {
  final _scrollController = ScrollController();
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(demoWalletProvider.notifier).syncFromBackend();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await Future.wait([
        ref.read(demoWalletProvider.notifier).syncFromBackend(),
        ref.read(notificationsProvider.notifier).syncFromBackend(),
      ]);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _copyAccountNumber(VirtualBankAccount bank) {
    Clipboard.setData(ClipboardData(text: bank.accountNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied ${bank.bankName} account number (${bank.accountNumber}).',
        ),
      ),
    );
  }

  Widget _buildBankLeading(VirtualBankAccount bank) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bank.accentColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: bank.accentColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Text(
        bank.shortCode,
        maxLines: 1,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: bank.accentColor,
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  String _formatAccountNumber(String raw) {
    if (raw.length != 10) return raw;
    return '${raw.substring(0, 4)} ${raw.substring(4, 7)} ${raw.substring(7)}';
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final virtualAccounts = wallet.effectiveVirtualAccounts;
    final recentFunding = wallet.transactions
        .where((tx) => tx.category == TransactionCategory.funding)
        .take(5)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fund Wallet'),
        actions: [
          IconButton(
            key: const Key('fund_wallet_refresh_btn'),
            tooltip: 'Refresh wallet',
            onPressed: _refreshing ? null : _handleRefresh,
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          key: const Key('fund_wallet_refresh_indicator'),
          color: AppColors.ctaCopper,
          onRefresh: _handleRefresh,
          child: ListView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: context.pagePadding,
            children: [
              // Wallet Balance Hero Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(context.rs(18)),
                decoration: BoxDecoration(
                  gradient: AppColors.walletGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Available Wallet Balance',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelMedium(
                                    context,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              InkWell(
                                onTap: () => ref
                                    .read(demoWalletProvider.notifier)
                                    .toggleBalanceVisibility(),
                                borderRadius: BorderRadius.circular(99),
                                child: Icon(
                                  wallet.balanceHidden
                                      ? Icons.visibility_off_rounded
                                      : Icons.visibility_rounded,
                                  color: Colors.white70,
                                  size: 17,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: context.rs(6)),
                          Text(
                            wallet.balanceHidden
                                ? '₦ ••••••'
                                : DynovasFormatters.ngn(wallet.balanceNgn),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headlineLarge(
                              context,
                              color: AppColors.pureWhite,
                            ),
                          ),
                          SizedBox(height: context.rs(8)),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warmCaramel.withValues(
                                alpha: 0.22,
                              ),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: AppColors.warmCaramel.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                            child: Text(
                              'Instant Bank Transfer Funding',
                              style: AppTextStyles.badge(
                                context,
                                color: AppColors.warmCaramel,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: context.rs(10)),
                    Container(
                      width: context.rs(52),
                      height: context.rs(52),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: AppColors.warmCaramel,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: context.rs(18)),

              Text(
                'Your Bank Transfer Accounts',
                style: AppTextStyles.titleMedium(context),
              ),
              SizedBox(height: context.rs(4)),
              Text(
                'Transfer to any account below to fund your Dynovas wallet automatically. Standard bank transfer charges apply. Pull down to refresh after transfer.',
                style: AppTextStyles.bodySmall(context),
              ),
              SizedBox(height: context.rs(12)),

              if (virtualAccounts.isEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(context.rs(18)),
                  decoration: BoxDecoration(
                    color: AppColors.pureWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.warmBorder),
                        ),
                        child: const Icon(
                          Icons.account_balance_rounded,
                          color: AppColors.richMahogany,
                          size: 24,
                        ),
                      ),
                      SizedBox(height: context.rs(12)),
                      Text(
                        'Generating Your Bank Account...',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.titleMedium(context),
                      ),
                      SizedBox(height: context.rs(6)),
                      Text(
                        'Pull down or tap Refresh to load your personal bank transfer account.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall(context),
                      ),
                      SizedBox(height: context.rs(12)),
                      OutlinedButton.icon(
                        onPressed: _refreshing ? null : _handleRefresh,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Refresh Account'),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  children: virtualAccounts.map((bank) {
                    return Container(
                      key: Key('virtual_account_card_${bank.id}'),
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: context.rs(12)),
                      padding: EdgeInsets.all(context.rs(16)),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.warmBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _buildBankLeading(bank),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bank.bankName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.titleMedium(context),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      bank.accountName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall(
                                        context,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: context.rs(12)),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: context.rs(14),
                              vertical: context.rs(10),
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warmCream,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.warmBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Account Number',
                                        style: AppTextStyles.labelSmall(
                                          context,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _formatAccountNumber(
                                          bank.accountNumber,
                                        ),
                                        style:
                                            AppTextStyles.headlineSmall(
                                              context,
                                              color: AppColors.richMahogany,
                                            ).copyWith(
                                              letterSpacing: 1.1,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  key: Key(
                                    'copy_account_${bank.accountNumber}',
                                  ),
                                  tooltip: 'Copy account number',
                                  onPressed: () => _copyAccountNumber(bank),
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.ctaCopper,
                                    foregroundColor: AppColors.pureWhite,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),

              // Recent Deposits
              if (recentFunding.isNotEmpty) ...[
                SizedBox(height: context.rs(14)),
                Text(
                  'Recent Deposits',
                  style: AppTextStyles.titleSmall(context),
                ),
                SizedBox(height: context.rs(8)),
                Card(
                  child: Column(
                    children: [
                      for (int i = 0; i < recentFunding.length; i++) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: TransactionListTile(
                            transaction: recentFunding[i],
                            onTap: () => showTransactionReceiptSheet(
                              context,
                              recentFunding[i],
                            ),
                          ),
                        ),
                        if (i < recentFunding.length - 1)
                          const Divider(
                            height: 1,
                            color: AppColors.hairlineBorder,
                          ),
                      ],
                    ],
                  ),
                ),
              ],
              SizedBox(height: context.rs(24)),
            ],
          ),
        ),
      ),
    );
  }
}
