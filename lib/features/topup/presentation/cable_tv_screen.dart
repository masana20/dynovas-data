import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/catalog_provider.dart';
import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/cable_badge.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../home/providers/demo_wallet_provider.dart';

/// BankAura-compatible Cable TV subscription screen for DStv, GOtv, and StarTimes.
///
/// Mandatory VTU/BankAura fields collected:
/// 1. `cablename` (`CableProvider.apiId`: 1=GOtv, 2=DStv, 3=StarTimes)
/// 2. `smart_card_number` (Smartcard / IUC number + customer name verification)
/// 3. `cableplan` (selected bouquet plan ID)
/// 4. `phone` (customer phone number for receipt / notification)
class CableTvScreen extends ConsumerStatefulWidget {
  const CableTvScreen({super.key, this.initialProvider});

  final String? initialProvider;

  @override
  ConsumerState<CableTvScreen> createState() => _CableTvScreenState();
}

class _CableTvScreenState extends ConsumerState<CableTvScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _cardController = TextEditingController();
  final _phoneController = TextEditingController();

  late CableProvider _selectedProvider;
  String? _selectedPlanId;
  String? _verifiedCustomerName;
  String? _verifiedCardNumber;
  bool _submitting = false;
  DemoTransaction? _lastConfirmation;

  @override
  void initState() {
    super.initState();
    _selectedProvider = CableProvider.fromQuery(widget.initialProvider);
    _selectFirstPlanFor(_selectedProvider);
    Future.microtask(
      () => ref.read(catalogProvider.notifier).syncFromBackend(),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _cardController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  List<UtilityPlan> get _plansForProvider => ref
      .read(catalogProvider)
      .cablePlans
      .where((p) => p.cableProvider == _selectedProvider)
      .toList();

  UtilityPlan? get _selectedPlan {
    final plans = _plansForProvider;
    if (plans.isEmpty) return null;
    for (final p in plans) {
      if (p.id == _selectedPlanId) return p;
    }
    return plans.first;
  }

  void _selectFirstPlanFor(CableProvider provider) {
    final plans = ref
        .read(catalogProvider)
        .cablePlans
        .where((p) => p.cableProvider == provider);
    _selectedPlanId = plans.isNotEmpty ? plans.first.id : null;
  }

  Future<void> _verifySmartcard() async {
    FocusScope.of(context).unfocus();
    final card = _cardController.text.trim();
    if (card.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Enter a valid 10–11 digit ${_selectedProvider.cardLabel} first.',
          ),
        ),
      );
      return;
    }

    try {
      final info = await ref
          .read(demoWalletProvider.notifier)
          .verifyCable(provider: _selectedProvider, smartcardNumber: card);
      if (!mounted) return;
      setState(() {
        _verifiedCardNumber = card;
        _verifiedCustomerName = info.customerName;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _submitCableOrder() async {
    FocusScope.of(context).unfocus();
    if (_submitting || !_formKey.currentState!.validate()) return;
    final plan = _selectedPlan;
    if (plan == null) return;

    final card = _cardController.text.trim();
    if (_verifiedCardNumber != card) {
      await _verifySmartcard();
      if (!mounted) return;
    }

    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: plan.name,
      recipient: '${_selectedProvider.label} • $card',
      amountNgn: plan.priceNgn,
    );
    if (authCred == null || !mounted) return;

    final phone = DynovasFormatters.normalizePhone(_phoneController.text);
    setState(() => _submitting = true);
    try {
      final tx = await ref
          .read(demoWalletProvider.notifier)
          .purchaseCable(
            plan: plan,
            smartcardNumber: card,
            customerPhone: phone,
            customerName: _verifiedCustomerName,
            authCred: authCred,
          );

      if (!mounted) return;
      setState(() => _lastConfirmation = tx);

      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${tx.status}: ${plan.name} for $card (${tx.reference}).',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(catalogProvider);
    final plans = _plansForProvider;
    final selectedPlan = _selectedPlan;
    final wallet = ref.watch(demoWalletProvider);
    final isVerified =
        _verifiedCustomerName != null &&
        _verifiedCardNumber == _cardController.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Cable TV Subscription')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            controller: _scrollController,
            padding: context.pagePadding,
            children: [
              if (_lastConfirmation != null) ...[
                DemoModeBanner(
                  isConfirmation: true,
                  title:
                      'Preview Payment Recorded (${_lastConfirmation!.reference})',
                  message:
                      '${_lastConfirmation!.title} (${DynovasFormatters.ngn(_lastConfirmation!.amountNgn)}) '
                      'for ${_lastConfirmation!.recipient}. ${ApiConfig.demoBannerMessage}',
                ),
                SizedBox(height: context.rs(16)),
              ] else ...[
                const DemoModeBanner(
                  title: 'Cable TV Preview (BankAura Ready)',
                  message: ApiConfig.demoBannerMessage,
                ),
                SizedBox(height: context.rs(16)),
              ],

              // 1. Select Cable Provider (cablename)
              Text(
                '1. Select Cable Provider',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              CableSelectorRow(
                selected: _selectedProvider,
                onSelected: (provider) {
                  setState(() {
                    _selectedProvider = provider;
                    _verifiedCustomerName = null;
                    _verifiedCardNumber = null;
                    _selectFirstPlanFor(provider);
                  });
                },
              ),
              SizedBox(height: context.rs(20)),

              // 2. Smartcard / IUC Number + Verify (smart_card_number -> validateiuc)
              Text(
                '2. ${_selectedProvider.cardLabel}',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              TextFormField(
                controller: _cardController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                onChanged: (_) {
                  if (_verifiedCardNumber != null) {
                    setState(() {
                      _verifiedCardNumber = null;
                      _verifiedCustomerName = null;
                    });
                  }
                },
                validator: (v) {
                  if (v == null || v.trim().length < 10) {
                    return 'Enter a valid 10–12 digit ${_selectedProvider.cardLabel}';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  hintText: 'e.g. ${_selectedProvider.sampleCardNumber}',
                  prefixIcon: const Icon(
                    Icons.credit_card_rounded,
                    color: AppColors.richMahogany,
                  ),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () {
                          _cardController.text =
                              _selectedProvider.sampleCardNumber;
                          _verifySmartcard();
                        },
                        child: Text(
                          'Sample',
                          style: AppTextStyles.labelMedium(
                            context,
                            color: AppColors.richMahogany,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: context.rs(10)),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _verifySmartcard,
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size.fromHeight(context.rs(44)),
                      ),
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: Text('Verify ${_selectedProvider.cardLabel}'),
                    ),
                  ),
                ],
              ),
              if (isVerified) ...[
                SizedBox(height: context.rs(10)),
                Container(
                  padding: EdgeInsets.all(context.rs(12)),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F4E4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Customer Verified (Preview)',
                              style: AppTextStyles.labelMedium(
                                context,
                                color: AppColors.success,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '$_verifiedCustomerName • $_verifiedCardNumber',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall(
                                context,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: context.rs(20)),

              // 3. Choose Bouquet / Plan (cableplan)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '3. Choose ${_selectedProvider.label} Package',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${plans.length} packages',
                    style: AppTextStyles.labelMedium(context),
                  ),
                ],
              ),
              SizedBox(height: context.rs(10)),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: plans.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: context.rs(10),
                  mainAxisSpacing: context.rs(10),
                  mainAxisExtent: context.rs(122),
                ),
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  final isSelected = selectedPlan?.id == plan.id;
                  return InkWell(
                    onTap: () => setState(() => _selectedPlanId = plan.id),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: EdgeInsets.all(context.rs(12)),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.warmContainer.withValues(alpha: 0.72)
                            : AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.richMahogany
                              : AppColors.warmBorder,
                          width: isSelected ? 1.8 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  plan.duration,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelSmall(context),
                                ),
                              ),
                              if (plan.badge != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warmCaramel.withValues(
                                      alpha: 0.22,
                                    ),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    plan.badge!,
                                    style: AppTextStyles.badge(
                                      context,
                                      color: AppColors.darkChocolate,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.titleSmall(context),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                DynovasFormatters.ngn(plan.priceNgn),
                                style: AppTextStyles.price(
                                  context,
                                  baseSize: 15,
                                  color: AppColors.ctaCopper,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: context.rs(20)),

              // 4. Customer Phone Number (mandatory for receipt / SMS alerts)
              Text(
                '4. Customer Phone Number',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                  LengthLimitingTextInputFormatter(15),
                ],
                validator: DynovasFormatters.validateNigerianPhone,
                decoration: InputDecoration(
                  hintText: 'e.g. 08031234567',
                  helperText:
                      'Used for subscription receipt & SMS confirmation',
                  prefixIcon: const Icon(
                    Icons.phone_rounded,
                    color: AppColors.richMahogany,
                  ),
                  suffixIcon: TextButton(
                    onPressed: () {
                      _phoneController.text = '08031234567';
                    },
                    child: Text(
                      'Sample',
                      style: AppTextStyles.labelMedium(
                        context,
                        color: AppColors.richMahogany,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              SizedBox(height: context.rs(20)),

              // Summary Card
              if (selectedPlan != null)
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(14)),
                    child: Row(
                      children: [
                        CableCircleAvatar(
                          provider: _selectedProvider,
                          size: 40,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selectedPlan.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.titleSmall(context),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Demo Wallet: ${DynovasFormatters.ngn(wallet.balanceNgn)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelMedium(context),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DynovasFormatters.ngn(selectedPlan.priceNgn),
                          style: AppTextStyles.price(
                            context,
                            baseSize: 17,
                            color: AppColors.richMahogany,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              SizedBox(height: context.rs(16)),
              FilledButton.icon(
                onPressed: _submitCableOrder,
                icon: const Icon(Icons.tv_rounded, size: 20),
                label: Text(
                  selectedPlan == null
                      ? 'Continue'
                      : 'Test Cable Payment (${DynovasFormatters.ngn(selectedPlan.priceNgn)})',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
