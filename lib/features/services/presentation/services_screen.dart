import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';

class _ServiceDirectoryItem {
  const _ServiceDirectoryItem({
    required this.title,
    required this.description,
    required this.route,
    required this.watermarkIcon,
    this.badge,
  });

  final String title;
  final String description;
  final String route;
  final IconData watermarkIcon;
  final String? badge;
}

/// Clean full-width Services directory matching our refined fintech visual system.
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  static const List<_ServiceDirectoryItem> _items = [
    _ServiceDirectoryItem(
      title: 'Buy Mobile Data',
      description:
          'Purchase SME, Corporate & Direct data plans across MTN, Airtel, Glo and 9mobile.',
      route: '/buy-data',
      watermarkIcon: Icons.public_rounded,
    ),
    _ServiceDirectoryItem(
      title: 'Buy Airtime',
      description:
          'Instant VTU airtime recharge to any Nigerian phone number from your mobile wallet.',
      route: '/buy-airtime',
      watermarkIcon: Icons.smartphone_rounded,
    ),
    _ServiceDirectoryItem(
      title: 'Cable TV Bills',
      description:
          'Conveniently renew DStv, GOtv and StarTimes subscriptions with instant verification.',
      route: '/cable-tv',
      watermarkIcon: Icons.live_tv_rounded,
    ),
    _ServiceDirectoryItem(
      title: 'Electricity (NEPA)',
      description:
          'Pay prepaid and postpaid bills across all 11 Nigerian DisCos with instant tokens.',
      route: '/electricity',
      watermarkIcon: Icons.bolt_rounded,
    ),
    _ServiceDirectoryItem(
      title: 'Exam e-PINs',
      description:
          'Conveniently generate WAEC, NECO, NABTEB, NBAIS and JAMB result checker PINs.',
      route: '/exam-pin',
      watermarkIcon: Icons.dialpad_rounded,
    ),
    _ServiceDirectoryItem(
      title: 'Smile, Kirani & Alpha',
      description:
          'Kirani voice calling minutes, Smile 4G LTE / SmileVoice data & Alpha Caller plans.',
      route: '/voice-bundles',
      watermarkIcon: Icons.phone_in_talk_rounded,
      badge: 'New',
    ),
    _ServiceDirectoryItem(
      title: 'Verify Identity',
      description:
          'Instant NIN & BVN verification, CAC, TIN, Driver\'s Licence & official PDF slips.',
      route: '/verify-identity',
      watermarkIcon: Icons.verified_user_rounded,
      badge: 'New',
    ),
    _ServiceDirectoryItem(
      title: 'Wallet Operations',
      description:
          'Fund your Dynovas wallet via dedicated virtual bank accounts or online checkout.',
      route: '/fund-wallet',
      watermarkIcon: Icons.account_balance_wallet_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  context.rs(16),
                  context.rs(14),
                  context.rs(16),
                  context.rs(14),
                ),
                child: Text(
                  'Services',
                  style: AppTextStyles.headlineMedium(context),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                0,
                context.rs(16),
                context.rs(24),
              ),
              sliver: SliverList.separated(
                itemCount: _items.length,
                separatorBuilder: (_, _) => SizedBox(height: context.rs(12)),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return _ServiceDirectoryCard(
                    item: item,
                    onTap: () => context.push(item.route),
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

class _ServiceDirectoryCard extends StatelessWidget {
  const _ServiceDirectoryCard({required this.item, required this.onTap});

  final _ServiceDirectoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          height: context.rs(110),
          decoration: BoxDecoration(
            gradient: AppColors.serviceCardGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              // Subtle right-side geometric watermark icon
              Positioned(
                right: -12,
                bottom: -14,
                child: Icon(
                  item.watermarkIcon,
                  size: context.rs(104),
                  color: AppColors.burntCopper.withValues(alpha: 0.11),
                ),
              ),
              if (item.badge != null)
                Positioned(
                  top: 10,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.ctaCopper,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      item.badge!,
                      style: AppTextStyles.badge(
                        context,
                        color: AppColors.pureWhite,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  context.rs(16),
                  context.rs(16),
                  context.rs(84),
                  context.rs(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium(
                        context,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: context.rs(5)),
                    Text(
                      item.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall(
                        context,
                        color: const Color(0xFF3F342E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
