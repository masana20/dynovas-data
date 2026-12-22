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
import '../../../shared/widgets/bottom_sheet_picker.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../../shared/widgets/network_badge.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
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
  String _selectedDataType = 'SME';
  String? _selectedPlanId;
  bool _submitting = false;
  DemoTransaction? _lastConfirmation;

  @override
  void initState() {
    super.initState();
    _syncDataTypeAndPlan(_selectedNetwork);
    Future.microtask(
      () => ref.read(catalogProvider.notifier).syncFromBackend(),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  List<DataPlan> get _allDataPlans => ref.read(catalogProvider).dataPlans;

  List<String> _availableDataTypes(TelecomNetwork network) {
    final seen = <String>[];
    for (final plan in _allDataPlans) {
      if (plan.network == network && !seen.contains(plan.category)) {
        seen.add(plan.category);
      }
    }
    return seen;
  }

  List<DataPlan> get _plansForSelection => _allDataPlans
      .where(
        (p) => p.network == _selectedNetwork && p.category == _selectedDataType,
      )
      .toList();

  DataPlan? get _selectedPlan {
    final plans = _plansForSelection;
    if (plans.isEmpty) return null;
    for (final plan in plans) {
      if (plan.id == _selectedPlanId) return plan;
    }
    return plans.first;
  }

  String _dataTypeSubtitle(String type) {
    switch (type) {
      case 'SME':
        return 'Best value wholesale data bundles • 30 days';
      case 'Corporate Gifting':
        return 'Fast, reliable corporate-routed data plans';
      case 'Direct Gifting':
        return 'Official carrier gifting bundles';
      default:
        return 'Available data bundles for ${_selectedNetwork.label}';
    }
  }

  int _planCountForType(String type) {
    return _allDataPlans
        .where((p) => p.network == _selectedNetwork && p.category == type)
        .length;
  }

  void _syncDataTypeAndPlan(TelecomNetwork network, {String? preferredType}) {
    final types = _availableDataTypes(network);
    if (preferredType != null && types.contains(preferredType)) {
      _selectedDataType = preferredType;
    } else if (!types.contains(_selectedDataType) && types.isNotEmpty) {
      _selectedDataType = types.first;
    }
    final plans = _allDataPlans.where(
      (p) => p.network == network && p.category == _selectedDataType,
    );
    _selectedPlanId = plans.isNotEmpty ? plans.first.id : null;
  }

  Future<void> _submitPreviewOrder() async {
    FocusScope.of(context).unfocus();
    if (_submitting || !_formKey.currentState!.validate()) return;
    final plan = _selectedPlan;
    if (plan == null) return;

    final phone = DynovasFormatters.normalizePhone(_phoneController.text);
    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: '${plan.network.label} ${plan.volume} ${plan.category} Data',
      recipient: phone,
      amountNgn: plan.priceNgn,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final tx = await ref
          .read(demoWalletProvider.notifier)
          .purchaseData(plan: plan, phone: phone, authCred: authCred);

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
            '${tx.status}: ${plan.network.label} ${plan.volume} (${plan.category}) for $phone (${tx.reference}).',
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
    final dataTypes = _availableDataTypes(_selectedNetwork);
    final plans = _plansForSelection;
    final selectedPlan = _selectedPlan;
    final wallet = ref.watch(demoWalletProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Buy Mobile Data')),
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
                      'Preview Order Recorded (${_lastConfirmation!.reference})',
                  message:
                      '${_lastConfirmation!.title} to ${_lastConfirmation!.recipient} '
                      '(${DynovasFormatters.ngn(_lastConfirmation!.amountNgn)}). '
                      '${ApiConfig.demoBannerMessage}',
                ),
                SizedBox(height: context.rs(16)),
              ] else ...[
                const DemoModeBanner(
                  title: 'Data Top-Up Preview',
                  message: ApiConfig.demoBannerMessage,
                ),
                SizedBox(height: context.rs(16)),
              ],

              // 1. Select Network
              Text(
                '1. Select Network',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              NetworkSelectorRow(
                selected: _selectedNetwork,
                onSelected: (network) {
                  setState(() {
                    _selectedNetwork = network;
                    _syncDataTypeAndPlan(network);
                  });
                },
              ),
              SizedBox(height: context.rs(20)),

              // 2. Recipient Phone Number
              Text(
                '2. Recipient Phone Number',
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
                      '${_selectedNetwork.label} prefixes: ${_selectedNetwork.samplePrefixes}',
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

              // 3. Select Data Type (Bottom Sheet Selector)
              Text(
                '3. Select Data Type',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              BottomSheetPickerField<String>(
                key: const Key('data_type_picker_field'),
                value: _selectedDataType,
                sheetTitle: 'Select ${_selectedNetwork.label} Data Type',
                sheetSubtitle:
                    'Choose the bundle type to see available data plans.',
                hintText: 'Choose data type',
                prefixIcon: Icons.layers_rounded,
                options: dataTypes.map((type) {
                  final count = _planCountForType(type);
                  return BottomSheetOption<String>(
                    value: type,
                    title: type,
                    subtitle: _dataTypeSubtitle(type),
                    badge: '$count ${count == 1 ? 'plan' : 'plans'}',
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _syncDataTypeAndPlan(
                      _selectedNetwork,
                      preferredType: value,
                    );
                  });
                },
              ),
              SizedBox(height: context.rs(20)),

              // 4. Choose Data Plan
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '4. Choose Data Plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${plans.length} plans',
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
                  mainAxisExtent: context.rs(130),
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
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warmCream,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    plan.category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.badge(
                                      context,
                                      color: AppColors.richMahogany,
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
                                      color: AppColors.warmCaramel.withValues(
                                        alpha: 0.22,
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      plan.badge!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.badge(
                                        context,
                                        color: AppColors.darkChocolate,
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
                                style: AppTextStyles.headlineSmall(context),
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
                                      style: AppTextStyles.labelSmall(context),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DynovasFormatters.ngn(plan.priceNgn),
                                    style: AppTextStyles.price(
                                      context,
                                      baseSize: 13.5,
                                      color: AppColors.ctaCopper,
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

              SizedBox(height: context.rs(20)),

              if (selectedPlan != null)
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(14)),
                    child: Row(
                      children: [
                        NetworkCircleAvatar(
                          network: selectedPlan.network,
                          size: 40,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${selectedPlan.network.label} • ${selectedPlan.volume} (${selectedPlan.category})',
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
