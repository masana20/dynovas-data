import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../history/presentation/history_screen.dart';
import '../providers/demo_wallet_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _showNotificationsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifications',
                  style: AppTextStyles.headlineSmall(context),
                ),
                const SizedBox(height: 12),
                Card(
                  color: AppColors.warmCream,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.richMahogany,
                      child: Icon(
                        Icons.campaign_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Welcome to Dynovas Data Preview',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      'Explore instant data, airtime, and utility payment flows offline. ${ApiConfig.demoBannerMessage}',
                      style: AppTextStyles.bodySmall(context),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(sheetCtx).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDemoFundSheet(BuildContext context, WidgetRef ref) {
    const presetAmounts = [1000, 2500, 5000, 10000];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fund Wallet (Preview)',
                  style: AppTextStyles.headlineSmall(context),
                ),
                const SizedBox(height: 6),
                Text(
                  'Add simulated balance to test purchases offline. ${ApiConfig.demoBannerMessage}',
                  style: AppTextStyles.bodySmall(context),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: presetAmounts.map((amount) {
                    return ActionChip(
                      label: Text(
                        '+ ${DynovasFormatters.ngn(amount)}',
                        style: AppTextStyles.labelLarge(
                          context,
                          color: AppColors.richMahogany,
                        ),
                      ),
                      backgroundColor: AppColors.warmCream,
                      side: BorderSide(
                        color: AppColors.richMahogany.withValues(alpha: 0.25),
                      ),
                      onPressed: () {
                        ref
                            .read(demoWalletProvider.notifier)
                            .recordDemoFunding(amount);
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Added ${DynovasFormatters.ngn(amount)} demo balance. ${ApiConfig.demoBannerMessage}',
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(demoWalletProvider);
    final recentTx = wallet.transactions.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.warmSurfaceTint,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: context.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Header: Dynovas Data logo + Notification Bell
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset(
                          'assets/images/dynovas_data_logo_compact.png',
                          height: context.rs(38),
                          fit: BoxFit.contain,
                        ),
                        IconButton(
                          onPressed: () => _showNotificationsSheet(context),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.pureWhite,
                            side: const BorderSide(color: AppColors.warmBorder),
                          ),
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: AppColors.textPrimary,
                          ),
                          tooltip: 'Notifications',
                        ),
                      ],
                    ),
                    SizedBox(height: context.rs(14)),

                    // 2. Espresso -> Burnt Copper Hero Banner (matching mockup)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(context.rs(18)),
                      decoration: BoxDecoration(
                        gradient: AppColors.heroGradient,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusXl,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.darkChocolate.withValues(
                              alpha: 0.22,
                            ),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Fast. Reliable. Affordable.',
                                  style: AppTextStyles.titleLarge(
                                    context,
                                    color: AppColors.pureWhite,
                                  ),
                                ),
                                SizedBox(height: context.rs(6)),
                                Text(
                                  'Data, Airtime, and Bills all in one place!',
                                  style: AppTextStyles.bodySmall(
                                    context,
                                    color: Colors.white.withValues(alpha: 0.88),
                                  ),
                                ),
                                SizedBox(height: context.rs(10)),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warmCaramel.withValues(
                                      alpha: 0.22,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusPill,
                                    ),
                                    border: Border.all(
                                      color: AppColors.warmCaramel.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'Buy • Pay • Stay Connected',
                                    style: AppTextStyles.badge(
                                      context,
                                      color: AppColors.warmCaramel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: context.rs(12)),
                          Container(
                            width: context.rs(64),
                            height: context.rs(64),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.warmCaramel.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                            ),
                            child: const Icon(
                              Icons.wifi_tethering_rounded,
                              color: AppColors.warmCaramel,
                              size: 34,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.rs(14)),

                    // 3. Wallet Balance Card (matching mockup: icon + balance left, Fund Wallet pill right)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rs(14),
                        vertical: context.rs(14),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.warmBorder),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.darkChocolate.withValues(
                              alpha: 0.05,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: context.rs(44),
                            height: context.rs(44),
                            decoration: BoxDecoration(
                              color: AppColors.warmCream,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: AppColors.richMahogany,
                              size: 24,
                            ),
                          ),
                          SizedBox(width: context.rs(12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Wallet Balance',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.labelSmall(
                                          context,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: () => ref
                                          .read(demoWalletProvider.notifier)
                                          .toggleBalanceVisibility(),
                                      borderRadius: BorderRadius.circular(99),
                                      child: Padding(
                                        padding: const EdgeInsets.all(2),
                                        child: Icon(
                                          wallet.balanceHidden
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                          size: 16,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  wallet.balanceHidden
                                      ? '₦ ••••••'
                                      : DynovasFormatters.ngn(
                                          wallet.balanceNgn,
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.headlineMedium(
                                    context,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: context.rs(8)),
                          FilledButton(
                            onPressed: () => _showDemoFundSheet(context, ref),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.richMahogany,
                              foregroundColor: Colors.white,
                              minimumSize: Size(0, context.rs(42)),
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rs(14),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Fund Wallet',
                              style: AppTextStyles.labelLarge(
                                context,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.rs(14)),

                    // 4. 3x2 Services Grid matching mockup (Buy Data, Buy Airtime, Pay Electricity, Pay DStv, Pay GOtv, Pay Startimes)
                    Container(
                      padding: EdgeInsets.all(context.rs(12)),
                      decoration: BoxDecoration(
                        color: AppColors.warmCream,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                      ),
                      child: GridView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: context.rs(10),
                          mainAxisSpacing: context.rs(10),
                          mainAxisExtent: context.rs(102),
                        ),
                        children: [
                          _ServiceGridTile(
                            label: 'Buy Data',
                            icon: Icons.language_rounded,
                            onTap: () => context.push('/buy-data'),
                          ),
                          _ServiceGridTile(
                            label: 'Buy Airtime',
                            icon: Icons.smartphone_rounded,
                            onTap: () => context.push('/buy-airtime'),
                          ),
                          _ServiceGridTile(
                            label: 'Pay Electricity',
                            icon: Icons.bolt_rounded,
                            onTap: () => context.push('/electricity'),
                          ),
                          _ServiceGridTile(
                            label: 'Pay DStv',
                            icon: Icons.tv_rounded,
                            onTap: () =>
                                context.push('/cable-tv?provider=DStv'),
                          ),
                          _ServiceGridTile(
                            label: 'Pay GOtv',
                            textBadge: 'GOtv',
                            onTap: () =>
                                context.push('/cable-tv?provider=GOtv'),
                          ),
                          _ServiceGridTile(
                            label: 'Pay Startimes',
                            icon: Icons.auto_awesome_rounded,
                            onTap: () =>
                                context.push('/cable-tv?provider=Startimes'),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.rs(14)),

                    // 5. Connect More, Pay Less! Rocket CTA Banner (matching mockup)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => context.push('/buy-data'),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        child: Ink(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.rs(16),
                            vertical: context.rs(15),
                          ),
                          decoration: BoxDecoration(
                            gradient: AppColors.ctaGradient,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusLg,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: context.rs(44),
                                height: context.rs(44),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.rocket_launch_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              SizedBox(width: context.rs(12)),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Connect More, Pay Less!',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.titleMedium(
                                        context,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'With Dynovas Data',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall(
                                        context,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: context.rs(10)),
                              Container(
                                width: context.rs(34),
                                height: context.rs(34),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: AppColors.richMahogany,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(14)),

                    const DemoModeBanner(
                      title: 'Interactive Preview Shell',
                      message:
                          'Test top-ups & bills offline. ${ApiConfig.demoBannerMessage}',
                    ),

                    SizedBox(height: context.rs(18)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Recent Activity',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleLarge(context),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/history'),
                          child: Text(
                            'See All',
                            style: AppTextStyles.labelLarge(
                              context,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.rs(4)),

                    Card(
                      child: Column(
                        children: recentTx.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final tx = entry.value;
                          return Column(
                            children: [
                              TransactionListTile(
                                transaction: tx,
                                onTap: () =>
                                    showTransactionReceiptSheet(context, tx),
                              ),
                              if (idx < recentTx.length - 1)
                                const Divider(
                                  height: 1,
                                  indent: 68,
                                  endIndent: 16,
                                  color: AppColors.warmBorder,
                                ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceGridTile extends StatelessWidget {
  const _ServiceGridTile({
    required this.label,
    required this.onTap,
    this.icon,
    this.textBadge,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final String? textBadge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pureWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(8),
            vertical: context.rs(10),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.warmBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (textBadge != null)
                Text(
                  textBadge!,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: context.sp(18),
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    color: AppColors.richMahogany,
                  ),
                )
              else
                Icon(icon, color: AppColors.richMahogany, size: context.rs(28)),
              SizedBox(height: context.rs(8)),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall(
                  context,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
