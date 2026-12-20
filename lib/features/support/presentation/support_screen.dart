import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            // Brand card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/images/dynovas_data_logo.png',
                      height: 54,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Fast Mobile Data, Airtime & Utility Payments',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: DynovasColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'By ${ApiConfig.companyName} • Version 1.0.0+1',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: DynovasColors.charcoalMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            const DemoModeBanner(
              title: 'Closed Testing Preview Build',
              message:
                  'This preview release allows testers to evaluate navigation, branding, and top-up screens offline. ${ApiConfig.demoBannerMessage}',
            ),
            const SizedBox(height: 20),

            const Text(
              'Help & Contact',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: DynovasColors.charcoal,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.email_outlined,
                      color: DynovasColors.royalBlue,
                    ),
                    title: const Text(
                      'Support Email',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(ApiConfig.supportEmail),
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
                  const Divider(height: 1, color: DynovasColors.borderSubtle),
                  ListTile(
                    leading: const Icon(
                      Icons.access_time_rounded,
                      color: DynovasColors.brandGreen,
                    ),
                    title: const Text(
                      'Service Availability',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Automated 24/7 delivery once live backend is connected',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Frequently Asked Questions',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: DynovasColors.charcoal,
              ),
            ),
            const SizedBox(height: 10),
            const Card(
              child: Column(
                children: [
                  ExpansionTile(
                    title: Text(
                      'Are purchases in this build charged?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      Text(
                        'No. This preview build runs strictly on local mock data so testers can evaluate the interface safely. No real funds are charged.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: DynovasColors.charcoalMuted,
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 1, color: DynovasColors.borderSubtle),
                  ExpansionTile(
                    title: Text(
                      'Which networks are supported?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      Text(
                        'Dynovas Data supports MTN, Airtel, Glo, and 9mobile for data and airtime, along with DStv, GOtv, Startimes, and major electricity DisCos.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: DynovasColors.charcoalMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Tester Tools',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: DynovasColors.charcoal,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.slideshow_rounded,
                      color: DynovasColors.skyCyan,
                    ),
                    title: const Text(
                      'Replay Onboarding',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Review the 3-slide welcome flow'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await ref.read(onboardingRepositoryProvider).reset();
                      if (!context.mounted) return;
                      context.go('/onboarding');
                    },
                  ),
                  const Divider(height: 1, color: DynovasColors.borderSubtle),
                  ListTile(
                    leading: const Icon(
                      Icons.refresh_rounded,
                      color: DynovasColors.goldenAmber,
                    ),
                    title: const Text(
                      'Reset Demo Wallet & History',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Restore initial preview sample data'),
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
