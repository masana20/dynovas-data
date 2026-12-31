import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/data/catalog_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/presentation/first_login_security_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../history/presentation/history_screen.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../providers/demo_wallet_provider.dart';

class _PromoSlide {
  const _PromoSlide({
    this.id = '',
    required this.headline,
    required this.subtitle,
    required this.ctaLabel,
    required this.route,
    required this.icon,
    required this.colors,
    this.imageUrl,
    this.actionType = 'route',
  });

  final String id;
  final String headline;
  final String subtitle;
  final String ctaLabel;
  final String route;
  final IconData icon;
  final List<Color> colors;
  final String? imageUrl;
  final String actionType;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _promoController = PageController();
  Timer? _promoTimer;
  int _promoIndex = 0;
  bool _securityPromptOpen = false;

  int _activePromoCount = _promos.length;

  @override
  void initState() {
    super.initState();
    _startPromoAutoSlide();
  }

  void _startPromoAutoSlide() {
    _promoTimer?.cancel();
    _promoTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_promoController.hasClients || _activePromoCount <= 1) {
        return;
      }
      final nextPage = (_promoIndex + 1) % _activePromoCount;
      _promoController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  static Color _parseHexColor(String hex, Color fallback) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }

  static IconData _iconForName(String name) {
    switch (name.toLowerCase()) {
      case 'wifi':
        return Icons.wifi_tethering_rounded;
      case 'bolt':
        return Icons.bolt_rounded;
      case 'school':
        return Icons.school_rounded;
      case 'verified':
        return Icons.verified_user_rounded;
      default:
        return Icons.campaign_rounded;
    }
  }

  Future<void> _handleBannerTap(_PromoSlide slide) async {
    final target = slide.route.trim();
    if (target.isEmpty) return;

    // Fire-and-forget click analytics for live API banners
    if (slide.id.isNotEmpty) {
      final api = ref.read(apiClientProvider);
      if (!api.useMockMode) {
        unawaited(
          api
              .post('/catalog/banners/${slide.id}/click', auth: false)
              .catchError((_) => <String, dynamic>{}),
        );
      }
    }

    if (slide.actionType == 'whatsapp' ||
        slide.actionType == 'url' ||
        target.startsWith('http://') ||
        target.startsWith('https://')) {
      final uri = Uri.tryParse(target);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    }
    if (mounted) {
      context.push(target);
    }
  }

  void _maybeShowFirstLoginSecurityDialog(AuthState auth) {
    if (_securityPromptOpen ||
        !auth.isAuthenticated ||
        !auth.needsFirstLoginSecuritySetup) {
      return;
    }
    _securityPromptOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _securityPromptOpen = false;
        return;
      }
      final current = ref.read(authProvider);
      if (current.isAuthenticated && current.needsFirstLoginSecuritySetup) {
        await showFirstLoginSecurityDialog(context, ref);
      }
      if (mounted) {
        _securityPromptOpen = false;
      }
    });
  }

  static const List<_PromoSlide> _promos = [
    _PromoSlide(
      headline: 'INSTANT DATA &\nAIRTIME TOP-UP.',
      subtitle: 'MTN • Airtel • Glo • 9mobile',
      ctaLabel: 'Buy Data Now',
      route: '/buy-data',
      icon: Icons.wifi_tethering_rounded,
      colors: [Color(0xFF250D01), Color(0xFF762B01)],
    ),
    _PromoSlide(
      headline: 'PAY NEPA & CABLE\nIN SECONDS.',
      subtitle: 'All 11 DisCos • DStv • GOtv • StarTimes',
      ctaLabel: 'Pay Bills Now',
      route: '/electricity',
      icon: Icons.bolt_rounded,
      colors: [Color(0xFF491903), Color(0xFF913D05)],
    ),
    _PromoSlide(
      headline: 'EXAM RESULT\nCHECKER PINS.',
      subtitle: 'WAEC • NECO • NABTEB • JAMB',
      ctaLabel: 'Get Exam PIN',
      route: '/exam-pin',
      icon: Icons.school_rounded,
      colors: [Color(0xFF331202), Color(0xFFA34B12)],
    ),
    _PromoSlide(
      headline: 'VERIFY IDENTITY &\nNIN PDF SLIPS.',
      subtitle: 'NIN • BVN • CAC • TIN • Licence',
      ctaLabel: 'Verify Now',
      route: '/verify-identity',
      icon: Icons.verified_user_rounded,
      colors: [Color(0xFF2B1002), Color(0xFF833404)],
    ),
  ];

  @override
  void dispose() {
    _promoTimer?.cancel();
    _promoController.dispose();
    super.dispose();
  }

  String _initialsFor(String? fullName) {
    final cleaned = (fullName ?? '').trim();
    if (cleaned.isEmpty) return 'DD';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      ref.read(demoWalletProvider.notifier).syncFromBackend(),
      ref.read(notificationsProvider.notifier).syncFromBackend(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final auth = ref.watch(authProvider);
    _maybeShowFirstLoginSecurityDialog(auth);
    final unreadNotifications = ref.watch(notificationsProvider).unreadCount;
    final displayName = auth.user?.fullName ?? 'Dynovas User';
    final initials = _initialsFor(auth.user?.fullName);
    final recentTx = wallet.transactions.take(4).toList();

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: SafeArea(
        child: RefreshIndicator(
          key: const Key('home_refresh_indicator'),
          color: AppColors.ctaCopper,
          onRefresh: _handleRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.rs(16),
                    context.rs(12),
                    context.rs(16),
                    context.rs(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Clean Top Header (Monogram Avatar + Greeting + Help & Bell)
                      Row(
                        children: [
                          InkWell(
                            onTap: () => context.go('/settings'),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              width: context.rs(44),
                              height: context.rs(44),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.pureWhite,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.warmCaramel,
                                  width: 1.8,
                                ),
                              ),
                              child: Text(
                                initials,
                                style: AppTextStyles.titleSmall(
                                  context,
                                  color: AppColors.textPrimary,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          SizedBox(width: context.rs(10)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hi, $displayName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleMedium(context),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.ctaCopper,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'Verified',
                                    style: AppTextStyles.badge(
                                      context,
                                      color: AppColors.pureWhite,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: context.rs(8)),
                          InkWell(
                            onTap: () => context.push('/support'),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Help',
                                    style: AppTextStyles.badge(
                                      context,
                                      color: AppColors.ctaCopper,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  const Icon(
                                    Icons.support_agent_outlined,
                                    color: AppColors.textPrimary,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: context.rs(6)),
                          InkWell(
                            key: const Key('home_notifications_btn'),
                            onTap: () => context.push('/notifications'),
                            borderRadius: BorderRadius.circular(99),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  const Icon(
                                    Icons.notifications_none_rounded,
                                    color: AppColors.textPrimary,
                                    size: 23,
                                  ),
                                  if (unreadNotifications > 0)
                                    Positioned(
                                      right: -3,
                                      top: -3,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 1,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        alignment: Alignment.center,
                                        decoration: const BoxDecoration(
                                          color: AppColors.ctaCopper,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          unreadNotifications > 9
                                              ? '9+'
                                              : '$unreadNotifications',
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.pureWhite,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.rs(14)),

                      // 1b. KYC Upgrade Warning Banner (hidden automatically once verified)
                      if (auth.user != null && !auth.user!.isKycVerified) ...[
                        Material(
                          color: const Color(0xFFFFF8ED),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            key: const Key('home_kyc_upgrade_banner'),
                            onTap: () => context.push('/kyc-upgrade'),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rs(12),
                                vertical: context.rs(11),
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(
                                    0xFFF59E0B,
                                  ).withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFF59E0B,
                                      ).withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.warning_amber_rounded,
                                      color: Color(0xFFB45309),
                                      size: 20,
                                    ),
                                  ),
                                  SizedBox(width: context.rs(10)),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Upgrade KYC to get more bank accounts',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF78350F),
                                          ),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          'Tap to verify your NIN or BVN and unlock multiple account numbers.',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFFB45309),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(14)),
                      ],

                      // 2. Unified Brand Wallet Card (matching clean fintech card)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: AppColors.walletGradient,
                          ),
                          child: Stack(
                            children: [
                              // Subtle decorative geometric watermark
                              Positioned(
                                left: -26,
                                bottom: -36,
                                child: Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: -18,
                                top: -28,
                                child: Container(
                                  width: 92,
                                  height: 92,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.07),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: context.rs(16),
                                  vertical: context.rs(20),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Transaction Balance',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.bodySmall(
                                              context,
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: context.rs(6)),
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  wallet.balanceHidden
                                                      ? '₦ •••••'
                                                      : DynovasFormatters.ngn(
                                                          wallet.balanceNgn,
                                                        ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style:
                                                      AppTextStyles.walletBalance(
                                                        context,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              InkWell(
                                                onTap: () => ref
                                                    .read(
                                                      demoWalletProvider
                                                          .notifier,
                                                    )
                                                    .toggleBalanceVisibility(),
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    3,
                                                  ),
                                                  child: Icon(
                                                    wallet.balanceHidden
                                                        ? Icons
                                                              .visibility_off_outlined
                                                        : Icons
                                                              .visibility_outlined,
                                                    color: Colors.white
                                                        .withValues(alpha: 0.9),
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              InkWell(
                                                key: const Key(
                                                  'home_wallet_refresh_btn',
                                                ),
                                                onTap: wallet.loading
                                                    ? null
                                                    : _handleRefresh,
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    3,
                                                  ),
                                                  child: wallet.loading
                                                      ? const SizedBox(
                                                          width: 15,
                                                          height: 15,
                                                          child:
                                                              CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                        )
                                                      : Icon(
                                                          Icons.refresh_rounded,
                                                          color: Colors.white
                                                              .withValues(
                                                                alpha: 0.9,
                                                              ),
                                                          size: 18,
                                                        ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: context.rs(10)),
                                    Material(
                                      color: AppColors.pureWhite,
                                      borderRadius: BorderRadius.circular(8),
                                      child: InkWell(
                                        onTap: () =>
                                            context.push('/fund-wallet'),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: context.rs(12),
                                            vertical: context.rs(10),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons
                                                    .account_balance_wallet_outlined,
                                                size: 16,
                                                color: AppColors.textPrimary,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Fund Wallet',
                                                style:
                                                    AppTextStyles.labelMedium(
                                                      context,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ).copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: context.rs(22)),

                      // 3. Quick services + See all (4 crisp pastel tiles in 1 row)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Quick services',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleLarge(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => context.go('/services'),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Text(
                                'See all',
                                style: AppTextStyles.labelMedium(
                                  context,
                                  color: AppColors.ctaCopper,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.rs(12)),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _QuickServiceTile(
                              label: 'Buy Data',
                              icon: Icons.wifi_rounded,
                              onTap: () => context.push('/buy-data'),
                            ),
                          ),
                          SizedBox(width: context.rs(10)),
                          Expanded(
                            child: _QuickServiceTile(
                              label: 'Buy Airtime',
                              icon: Icons.phone_android_outlined,
                              onTap: () => context.push('/buy-airtime'),
                            ),
                          ),
                          SizedBox(width: context.rs(10)),
                          Expanded(
                            child: _QuickServiceTile(
                              label: 'Cable TV',
                              icon: Icons.live_tv_outlined,
                              onTap: () => context.push('/cable-tv'),
                            ),
                          ),
                          SizedBox(width: context.rs(10)),
                          Expanded(
                            child: _QuickServiceTile(
                              label: 'Pay Electricity',
                              icon: Icons.bolt_outlined,
                              onTap: () => context.push('/electricity'),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.rs(20)),

                      // 4. Swipeable Promo Banner Carousel (API-driven with offline fallback)
                      Builder(
                        builder: (context) {
                          final apiBanners = ref
                              .watch(catalogProvider)
                              .promoBanners;
                          final slides = apiBanners.isNotEmpty
                              ? apiBanners
                                    .map(
                                      (b) => _PromoSlide(
                                        id: b.id,
                                        headline: b.headline,
                                        subtitle: b.subtitle,
                                        ctaLabel: b.ctaLabel,
                                        route: b.actionValue,
                                        actionType: b.actionType,
                                        imageUrl: b.imageUrl,
                                        icon: _iconForName(b.iconName),
                                        colors: [
                                          _parseHexColor(
                                            b.gradientStart,
                                            const Color(0xFF250D01),
                                          ),
                                          _parseHexColor(
                                            b.gradientEnd,
                                            const Color(0xFF762B01),
                                          ),
                                        ],
                                      ),
                                    )
                                    .toList()
                              : _promos;
                          _activePromoCount = slides.length;
                          final safeIndex = _promoIndex >= slides.length
                              ? 0
                              : _promoIndex;

                          return Column(
                            children: [
                              SizedBox(
                                height: context.rs(140),
                                child: PageView.builder(
                                  controller: _promoController,
                                  itemCount: slides.length,
                                  onPageChanged: (i) =>
                                      setState(() => _promoIndex = i),
                                  itemBuilder: (context, index) {
                                    final slide = slides[index];
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 1,
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                          onTap: () => _handleBannerTap(slide),
                                          child: slide.imageUrl != null
                                              ? Image.network(
                                                  slide.imageUrl!,
                                                  fit: BoxFit.cover,
                                                  width: double.infinity,
                                                  height: double.infinity,
                                                  errorBuilder:
                                                      (
                                                        context,
                                                        error,
                                                        stackTrace,
                                                      ) => Container(
                                                        color: const Color(
                                                          0xFF250D01,
                                                        ),
                                                        alignment:
                                                            Alignment.center,
                                                        child: Text(
                                                          slide
                                                                  .headline
                                                                  .isNotEmpty
                                                              ? slide.headline
                                                              : 'Dynovas Data',
                                                          style:
                                                              const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                        ),
                                                      ),
                                                )
                                              : Ink(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end:
                                                          Alignment.bottomRight,
                                                      colors: slide.colors,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  child: Stack(
                                                    children: [
                                                      Positioned(
                                                        right: -10,
                                                        bottom: -14,
                                                        child: Icon(
                                                          slide.icon,
                                                          size: context.rs(110),
                                                          color: AppColors
                                                              .warmCaramel
                                                              .withValues(
                                                                alpha: 0.16,
                                                              ),
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding:
                                                            EdgeInsets.symmetric(
                                                              horizontal:
                                                                  context.rs(
                                                                    18,
                                                                  ),
                                                              vertical: context
                                                                  .rs(16),
                                                            ),
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .spaceBetween,
                                                          children: [
                                                            Column(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Text(
                                                                  slide
                                                                      .headline,
                                                                  maxLines: 2,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .ellipsis,
                                                                  style:
                                                                      AppTextStyles.headlineSmall(
                                                                        context,
                                                                        color: AppColors
                                                                            .pureWhite,
                                                                      ).copyWith(
                                                                        fontWeight:
                                                                            FontWeight.w700,
                                                                        height:
                                                                            1.18,
                                                                      ),
                                                                ),
                                                                const SizedBox(
                                                                  height: 4,
                                                                ),
                                                                Text(
                                                                  slide
                                                                      .subtitle,
                                                                  maxLines: 1,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .ellipsis,
                                                                  style: AppTextStyles.labelSmall(
                                                                    context,
                                                                    color: Colors
                                                                        .white70,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            if (slide
                                                                .ctaLabel
                                                                .isNotEmpty)
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          12,
                                                                      vertical:
                                                                          5,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color: AppColors
                                                                      .warmCaramel,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        99,
                                                                      ),
                                                                ),
                                                                child: Text(
                                                                  slide
                                                                      .ctaLabel,
                                                                  style:
                                                                      AppTextStyles.labelSmall(
                                                                        context,
                                                                        color: AppColors
                                                                            .deepEspresso,
                                                                      ).copyWith(
                                                                        fontWeight:
                                                                            FontWeight.w600,
                                                                      ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(height: context.rs(10)),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(slides.length, (i) {
                                  final active = i == safeIndex;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    width: active ? 7 : 6,
                                    height: active ? 7 : 6,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? AppColors.ctaCopper
                                          : AppColors.hairlineBorder,
                                      shape: BoxShape.circle,
                                    ),
                                  );
                                }),
                              ),
                            ],
                          );
                        },
                      ),
                      SizedBox(height: context.rs(16)),

                      // 5. Clean White Action Strip (Exam PINs shortcut, matching To-do list row)
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.hairlineBorder),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            onTap: () => context.push('/exam-pin'),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rs(16),
                                vertical: context.rs(15),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Exam PINs',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.titleMedium(context),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'WAEC • NECO • JAMB',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.labelSmall(context),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textPrimary,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: context.rs(22)),

                      // 6. Recent Transactions + See all (Borderless flat rows on white)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Recent Transactions',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleLarge(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => context.go('/transactions'),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Text(
                                'See all',
                                style: AppTextStyles.labelMedium(
                                  context,
                                  color: AppColors.ctaCopper,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.rs(8)),

                      ...recentTx.map(
                        (tx) => TransactionListTile(
                          transaction: tx,
                          onTap: () => showTransactionReceiptSheet(context, tx),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickServiceTile extends StatelessWidget {
  const _QuickServiceTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            height: context.rs(64),
            decoration: BoxDecoration(
              color: AppColors.softCopperTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(
                icon,
                size: context.rs(23),
                color: const Color(0xFF374151),
              ),
            ),
          ),
          SizedBox(height: context.rs(7)),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall(
              context,
              color: const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}
