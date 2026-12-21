import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../home/providers/demo_wallet_provider.dart';
import '../../onboarding/providers/onboarding_provider.dart';

class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support & About')),
      body: SafeArea(
        child: ListView(
          padding: context.pagePadding,
          children: [
            // Brand card
            Card(
              child: Padding(
                padding: EdgeInsets.all(context.rs(20)),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/images/dynovas_data_logo.png',
                      height: context.rs(54),
                      fit: BoxFit.contain,
                    ),
                    SizedBox(height: context.rs(12)),
                    Text(
                      'Fast Mobile Data, Airtime & Utility Payments',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleSmall(context),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'By ${ApiConfig.companyName} • Version 1.0.0',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelSmall(context),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: context.rs(14)),

            const DemoModeBanner(
              title: 'Closed Testing Preview Build',
              message:
                  'This preview release allows testers to evaluate navigation, branding, security, and top-up screens offline. ${ApiConfig.demoBannerMessage}',
            ),
            SizedBox(height: context.rs(20)),

            Text('Help & Contact', style: AppTextStyles.titleMedium(context)),
            SizedBox(height: context.rs(10)),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.email_outlined,
                      color: AppColors.richMahogany,
                    ),
                    title: Text(
                      'Support Email',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      ApiConfig.supportEmail,
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.copy_rounded, size: 18),
                    onTap: () {
                      Clipboard.setData(
                        const ClipboardData(text: ApiConfig.supportEmail),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Support email copied to clipboard.'),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ListTile(
                    leading: const Icon(
                      Icons.access_time_rounded,
                      color: AppColors.ctaCopper,
                    ),
                    title: Text(
                      'Service Availability',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      'Automated 24/7 delivery once live backend is connected',
                      style: AppTextStyles.bodySmall(context),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(20)),

            Text(
              'Frequently Asked Questions',
              style: AppTextStyles.titleMedium(context),
            ),
            SizedBox(height: context.rs(10)),
            Card(
              child: Column(
                children: [
                  ExpansionTile(
                    title: Text(
                      'Are purchases in this build charged?',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      Text(
                        'No. This preview build runs strictly on local mock data so testers can evaluate the interface safely. No real funds are charged.',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ExpansionTile(
                    title: Text(
                      'Which services are supported?',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      Text(
                        'Dynovas Data supports MTN, Airtel, Glo, and 9mobile data & airtime, DStv, GOtv & StarTimes Cable TV, all 11 Nigerian Electricity DisCos, and WAEC, NECO, NABTEB & JAMB Exam PINs.',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ExpansionTile(
                    title: Text(
                      'How do I secure my wallet?',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      Text(
                        'Every purchase requires your 4-digit Transaction PIN or Fingerprint / Touch ID / Face ID. You can manage both anytime in Profile → Security & Sign-In.',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(20)),

            Text('Tester Tools', style: AppTextStyles.titleMedium(context)),
            SizedBox(height: context.rs(10)),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.slideshow_rounded,
                      color: AppColors.richMahogany,
                    ),
                    title: Text(
                      'Replay Onboarding',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      'Review the 3-slide welcome flow',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await ref.read(onboardingRepositoryProvider).reset();
                      if (!context.mounted) return;
                      context.go('/onboarding');
                    },
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ListTile(
                    leading: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.ctaCopper,
                    ),
                    title: Text(
                      'Reset Demo Wallet & History',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      'Restore initial preview sample data',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      ref.read(demoWalletProvider.notifier).resetDemoData();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Demo balance and history restored.'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
