import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../../shared/widgets/network_badge.dart';
import '../../home/providers/demo_wallet_provider.dart';

class BuyDataScreen extends ConsumerStatefulWidget {
  const BuyDataScreen({super.key});

  @override
  ConsumerState<BuyDataScreen> createState() => _BuyDataScreenState();
}

class _BuyDataScreenState extends ConsumerState<BuyDataScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _phoneController = TextEditingController();
  TelecomNetwork _selectedNetwork = TelecomNetwork.mtn;
  String? _selectedPlanId;
  DemoTransaction? _lastConfirmation;

  @override
  void initState() {
    super.initState();
    _selectFirstPlanFor(_selectedNetwork);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  List<DataPlan> get _plansForSelectedNetwork =>
      MockData.dataPlans.where((p) => p.network == _selectedNetwork).toList();

  DataPlan? get _selectedPlan {
    final plans = _plansForSelectedNetwork;
    if (plans.isEmpty) return null;
    for (final plan in plans) {
      if (plan.id == _selectedPlanId) return plan;
    }
    return plans.first;
  }

  void _selectFirstPlanFor(TelecomNetwork network) {
    final plans = MockData.dataPlans.where((p) => p.network == network);
    _selectedPlanId = plans.isNotEmpty ? plans.first.id : null;
  }

  void _submitPreviewOrder() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final plan = _selectedPlan;
    if (plan == null) return;

    final phone = DynovasFormatters.normalizePhone(_phoneController.text);
    final tx = ref
        .read(demoWalletProvider.notifier)
        .recordDemoPurchase(
          title: '${plan.network.label} ${plan.volume} ${plan.category} Data',
          recipient: phone,
          provider: plan.network.label,
          amountNgn: plan.priceNgn,
          category: TransactionCategory.data,
        );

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
          'Preview recorded: ${plan.network.label} ${plan.volume} for $phone. ${ApiConfig.demoBannerMessage}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plans = _plansForSelectedNetwork;
    final selectedPlan = _selectedPlan;
    final wallet = ref.watch(demoWalletProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Buy Mobile Data')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              if (_lastConfirmation != null) ...[
                DemoModeBanner(
                  isConfirmation: true,
                  title:
                      'Preview Order Recorded (${_lastConfirmation!.reference})',
                  message:
                      '${_lastConfirmation!.title} to ${_lastConfirmation!.recipient} '
                      '(${DynovasFormatters.ngn(_lastConfirmation!.amountNgn)}). '
                      '${ApiConfig.demoBannerMessage}',
                ),
                const SizedBox(height: 16),
              ] else ...[
                const DemoModeBanner(
                  title: 'Data Top-Up Preview',
                  message: ApiConfig.demoBannerMessage,
                ),
                const SizedBox(height: 16),
              ],

              const Text(
                '1. Select Network',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: DynovasColors.charcoal,
                ),
              ),
              const SizedBox(height: 10),
              NetworkSelectorRow(
                selected: _selectedNetwork,
                onSelected: (network) {
                  setState(() {
                    _selectedNetwork = network;
                    _selectFirstPlanFor(network);
                  });
                },
              ),
              const SizedBox(height: 20),

              const Text(
                '2. Recipient Phone Number',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: DynovasColors.charcoal,
                ),
              ),
              const SizedBox(height: 10),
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
                      '${_selectedNetwork.label} prefixes: ${_selectedNetwork.samplePrefixes}',
                  prefixIcon: const Icon(
                    Icons.phone_rounded,
                    color: DynovasColors.royalBlue,
                  ),
                  suffixIcon: TextButton(
                    onPressed: () {
                      _phoneController.text = '08031234567';
                    },
                    child: const Text(
                      'Sample',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      '3. Choose Data Plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: DynovasColors.charcoal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${plans.length} plans',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: DynovasColors.charcoalMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: plans.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 130,
                ),
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  final isSelected = selectedPlan?.id == plan.id;
                  return InkWell(
                    onTap: () => setState(() => _selectedPlanId = plan.id),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? DynovasColors.royalBlue.withValues(alpha: 0.08)
                            : DynovasColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? DynovasColors.royalBlue
                              : DynovasColors.borderSubtle,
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
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: DynovasColors.surfaceTint,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    plan.category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: DynovasColors.royalBlue,
                                    ),
                                  ),
                                ),
                              ),
                              if (plan.badge != null) ...[
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: DynovasColors.goldenAmber
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      plan.badge!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF8A5E08),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan.volume,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: DynovasColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      plan.validity,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: DynovasColors.charcoalMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DynovasFormatters.ngn(plan.priceNgn),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: DynovasColors.brandGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 22),

              if (selectedPlan != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${selectedPlan.network.label} • ${selectedPlan.volume}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: DynovasColors.charcoal,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Demo Wallet: ${DynovasFormatters.ngn(wallet.balanceNgn)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: DynovasColors.charcoalMuted,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          DynovasFormatters.ngn(selectedPlan.priceNgn),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: DynovasColors.royalBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submitPreviewOrder,
                icon: const Icon(Icons.bolt_rounded, size: 20),
                label: Text(
                  selectedPlan == null
                      ? 'Continue'
                      : 'Test Data Purchase (${DynovasFormatters.ngn(selectedPlan.priceNgn)})',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
