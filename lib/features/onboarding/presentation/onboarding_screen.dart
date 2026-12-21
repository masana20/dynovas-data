import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../providers/onboarding_provider.dart';

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.tag,
    required this.title,
    required this.description,
    required this.icon,
    required this.primaryAccent,
    required this.secondaryAccent,
    required this.highlights,
  });

  final String tag;
  final String title;
  final String description;
  final IconData icon;
  final Color primaryAccent;
  final Color secondaryAccent;
  final List<String> highlights;
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      tag: 'INSTANT TOP-UP',
      title: 'Instant Mobile Data & Airtime Top-Up',
      description:
          'Stay connected across MTN, Airtel, Glo, and 9mobile with affordable SME, Corporate, and Direct data bundles delivered in seconds.',
      icon: Icons.wifi_tethering_rounded,
      primaryAccent: AppColors.richMahogany,
      secondaryAccent: AppColors.ctaCopper,
      highlights: ['MTN', 'Airtel', 'Glo', '9mobile'],
    ),
    _OnboardingSlideData(
      tag: 'SMART WALLET',
      title: 'Fast, Secure Wallet & Utility Payments',
      description:
          'Manage your balance with automated virtual accounts and settle Cable TV, NEPA Electricity, and Exam PINs without queues or stress.',
      icon: Icons.account_balance_wallet_rounded,
      primaryAccent: AppColors.burntCopper,
      secondaryAccent: AppColors.warmCaramel,
      highlights: ['Cable TV', 'Electricity', 'Exam PINs'],
    ),
    _OnboardingSlideData(
      tag: 'BIOMETRIC SECURITY',
      title: 'Reliable 24/7 Delivery & Protected Wallet',
      description:
          'Sign in with Fingerprint, Touch ID, or Face ID, confirm every purchase with your 4-digit PIN, and track clear instant receipts.',
      icon: Icons.verified_user_rounded,
      primaryAccent: AppColors.darkChocolate,
      secondaryAccent: AppColors.ctaCopper,
      highlights: ['Biometric Login', '4-Digit PIN', 'Instant Receipts'],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    await ref.read(onboardingRepositoryProvider).markCompleted();
    if (!mounted) return;
    context.go('/login');
  }

  void _nextSlide() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.warmSurfaceTint,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with logo & skip button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset(
                    'assets/images/dynovas_data_logo_compact.png',
                    height: context.rs(36),
                    fit: BoxFit.contain,
                  ),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: Text(
                      'Skip',
                      style: AppTextStyles.labelLarge(
                        context,
                        color: AppColors.richMahogany,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Slides
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  return _OnboardingSlideView(data: _slides[index]);
                },
              ),
            ),

            // Bottom indicator + CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: active ? 28 : 8,
                        decoration: BoxDecoration(
                          color: active
                              ? _slides[_currentPage].primaryAccent
                              : AppColors.warmBorder,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _nextSlide,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(isLast ? 'Get Started' : 'Next'),
                        const SizedBox(width: 8),
                        Icon(
                          isLast
                              ? Icons.arrow_forward_rounded
                              : Icons.chevron_right_rounded,
                          size: 20,
                        ),
                      ],
                    ),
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

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({required this.data});

  final _OnboardingSlideData data;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Branded illustration card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  data.primaryAccent.withValues(alpha: 0.13),
                  data.secondaryAccent.withValues(alpha: 0.08),
                  Colors.white,
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: data.primaryAccent.withValues(alpha: 0.18),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [data.primaryAccent, data.secondaryAccent],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: data.primaryAccent.withValues(alpha: 0.28),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(data.icon, color: Colors.white, size: 46),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: data.highlights.map((chip) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: data.primaryAccent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        chip,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: data.primaryAccent,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: data.primaryAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              data.tag,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: data.primaryAccent,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineMedium(context),
          ),
          const SizedBox(height: 12),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium(
              context,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
