import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../history/presentation/history_screen.dart';
import '../providers/demo_wallet_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _showDemoFundSheet(BuildContext context, WidgetRef ref) {
    const presetAmounts = [1000, 2500, 5000, 10000];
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
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Demo Wallet Top-Up',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: DynovasColors.charcoal,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Add simulated balance to test purchases offline. ${ApiConfig.demoBannerMessage}',
                  style: TextStyle(
                    fontSize: 13,
                    color: DynovasColors.charcoalMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: presetAmounts.map((amount) {
                    return ActionChip(
                      label: Text(
                        '+ ${DynovasFormatters.ngn(amount)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: DynovasColors.royalBlue,
                        ),
                      ),
                      backgroundColor: DynovasColors.surfaceTint,
                      side: BorderSide(
                        color: DynovasColors.royalBlue.withValues(alpha: 0.25),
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
    final recentTx = wallet.transactions.take(4).toList();

    return Scaffold(
      backgroundColor: DynovasColors.scaffoldBackground,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset(
                          'assets/images/dynovas_data_logo.png',
                          height: 36,
                          fit: BoxFit.contain,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: DynovasColors.brandGreen.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: DynovasColors.brandGreen.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 8,
                                color: DynovasColors.brandGreen,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Preview v1.0',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: DynovasColors.brandGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Hero Wallet Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: DynovasColors.brandGradient,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: DynovasColors.royalBlue.withValues(
                              alpha: 0.25,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Flexible(
                                      child: Text(
                                        'Wallet Balance (Preview)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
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
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          wallet.balanceHidden
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                          color: Colors.white70,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Text(
                                  'NGN',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            wallet.balanceHidden
                                ? '₦ ••••••'
                                : DynovasFormatters.ngn(wallet.balanceNgn),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Tri-color subtle divider
                          Container(
                            height: 3,
                            width: 96,
                            decoration: BoxDecoration(
                              gradient: DynovasColors.spectrumGradient,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () =>
                                      _showDemoFundSheet(context, ref),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: DynovasColors.royalBlue,
                                    minimumSize: const Size.fromHeight(44),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    size: 18,
                                  ),
                                  label: const Text('Add Funds'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.go('/history'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: Colors.white.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                    minimumSize: const Size.fromHeight(44),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.history_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('History'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    const DemoModeBanner(
                      title: 'Interactive Preview Shell',
                      message:
                          'Explore plans and test top-up flows offline. ${ApiConfig.demoBannerMessage}',
                    ),

                    const SizedBox(height: 22),
                    const Text(
                      'Quick Services',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: DynovasColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 12),

                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            mainAxisExtent: 136,
                          ),
                      children: [
                        _QuickServiceTile(
                          title: 'Buy Data',
                          subtitle: 'MTN, Airtel, Glo, 9mobile',
                          icon: Icons.wifi_tethering_rounded,
                          color: DynovasColors.royalBlue,
                          onTap: () => context.push('/buy-data'),
                        ),
                        _QuickServiceTile(
                          title: 'Buy Airtime',
                          subtitle: 'Instant VTU recharge',
                          icon: Icons.phone_android_rounded,
                          color: DynovasColors.brandGreen,
                          onTap: () => context.push('/buy-airtime'),
                        ),
                        _QuickServiceTile(
                          title: 'Cable TV',
                          subtitle: 'DStv, GOtv, Startimes',
                          icon: Icons.tv_rounded,
                          color: DynovasColors.skyCyan,
                          onTap: () => context.push('/cable-tv'),
                        ),
                        _QuickServiceTile(
                          title: 'Electricity',
                          subtitle: 'Prepaid & Postpaid bills',
                          icon: Icons.bolt_rounded,
                          color: DynovasColors.goldenAmber,
                          onTap: () => context.push('/electricity'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Recent Activity',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: DynovasColors.charcoal,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/history'),
                          child: const Text(
                            'See All',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: DynovasColors.royalBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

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
                                  color: DynovasColors.borderSubtle,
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

class _QuickServiceTile extends StatelessWidget {
  const _QuickServiceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DynovasColors.surfaceWhite,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DynovasColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: DynovasColors.charcoalMuted.withValues(alpha: 0.7),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: DynovasColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: DynovasColors.charcoalMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
