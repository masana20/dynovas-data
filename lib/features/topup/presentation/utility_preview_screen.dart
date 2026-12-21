import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../home/providers/demo_wallet_provider.dart';

enum UtilityServiceType { cableTv, electricity }

class UtilityPreviewScreen extends ConsumerStatefulWidget {
  const UtilityPreviewScreen({
    super.key,
    required this.serviceType,
    this.initialProvider,
  });

  final UtilityServiceType serviceType;
  final String? initialProvider;

  @override
  ConsumerState<UtilityPreviewScreen> createState() =>
      _UtilityPreviewScreenState();
}

class _UtilityPreviewScreenState extends ConsumerState<UtilityPreviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _accountController = TextEditingController();
  final _amountController = TextEditingController(text: '5000');

  late UtilityPlan _selectedCablePlan;
  late String _selectedDisco;
  String _meterType = 'Prepaid';
  DemoTransaction? _lastConfirmation;

  bool get _isCable => widget.serviceType == UtilityServiceType.cableTv;

  @override
  void initState() {
    super.initState();
    final providerFilter = widget.initialProvider?.toLowerCase();
    _selectedCablePlan = providerFilter == null
        ? MockData.cablePlans.first
        : MockData.cablePlans.firstWhere(
            (p) => p.provider.toLowerCase() == providerFilter,
            orElse: () => MockData.cablePlans.first,
          );
    _selectedDisco = MockData.electricityDiscos.first;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _accountController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _submitPreview() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final account = _accountController.text.trim();
    final tx = _isCable
        ? ref
              .read(demoWalletProvider.notifier)
              .recordDemoPurchase(
                title: _selectedCablePlan.name,
                recipient: 'IUC $account',
                provider: _selectedCablePlan.provider,
                amountNgn: _selectedCablePlan.priceNgn,
                category: TransactionCategory.cable,
              )
        : ref
              .read(demoWalletProvider.notifier)
              .recordDemoPurchase(
                title: '${_selectedDisco.split(' ').first} $_meterType Token',
                recipient: 'Meter $account',
                provider: _selectedDisco.split(' ').first,
                amountNgn: int.tryParse(_amountController.text.trim()) ?? 5000,
                category: TransactionCategory.electricity,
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
          'Preview recorded: ${tx.title}. ${ApiConfig.demoBannerMessage}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isCable ? 'Cable TV Subscription' : 'Electricity Bill'),
      ),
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
                      'Preview Payment Recorded (${_lastConfirmation!.reference})',
                  message:
                      '${_lastConfirmation!.title} (${DynovasFormatters.ngn(_lastConfirmation!.amountNgn)}). '
                      '${ApiConfig.demoBannerMessage}',
                ),
                const SizedBox(height: 16),
              ] else ...[
                DemoModeBanner(
                  title: _isCable
                      ? 'Cable TV Preview'
                      : 'Electricity Payment Preview',
                  message: ApiConfig.demoBannerMessage,
                ),
                const SizedBox(height: 16),
              ],
              if (_isCable) ...[
                const Text(
                  '1. Choose Package',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: DynovasColors.charcoal,
                  ),
                ),
                const SizedBox(height: 10),
                ...MockData.cablePlans.map((plan) {
                  final selected = plan.id == _selectedCablePlan.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () => setState(() => _selectedCablePlan = plan),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: selected
                              ? DynovasColors.skyCyan.withValues(alpha: 0.10)
                              : DynovasColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? DynovasColors.skyCyan
                                : DynovasColors.borderSubtle,
                            width: selected ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plan.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                    color: DynovasColors.charcoal,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${plan.provider} • ${plan.duration}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: DynovasColors.charcoalMuted,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              DynovasFormatters.ngn(plan.priceNgn),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: DynovasColors.royalBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _accountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  validator: (v) {
                    if (v == null || v.trim().length < 10) {
                      return 'Enter a valid 10–12 digit Smartcard / IUC number';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Smartcard / IUC Number',
                    hintText: 'e.g. 7024189021',
                    prefixIcon: const Icon(
                      Icons.tv_rounded,
                      color: DynovasColors.skyCyan,
                    ),
                    suffixIcon: TextButton(
                      onPressed: () => _accountController.text = '7024189021',
                      child: const Text('Sample'),
                    ),
                  ),
                ),
              ] else ...[
                const Text(
                  '1. Distribution Company (DisCo)',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: DynovasColors.charcoal,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _selectedDisco,
                  items: MockData.electricityDiscos
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedDisco = v);
                  },
                ),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Prepaid', label: Text('Prepaid')),
                    ButtonSegment(value: 'Postpaid', label: Text('Postpaid')),
                  ],
                  selected: {_meterType},
                  onSelectionChanged: (sel) =>
                      setState(() => _meterType = sel.first),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _accountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(13),
                  ],
                  validator: (v) {
                    if (v == null || v.trim().length < 10) {
                      return 'Enter a valid 10–13 digit meter number';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Meter Number',
                    hintText: 'e.g. 45012398761',
                    prefixIcon: const Icon(
                      Icons.electric_meter_rounded,
                      color: DynovasColors.goldenAmber,
                    ),
                    suffixIcon: TextButton(
                      onPressed: () => _accountController.text = '45012398761',
                      child: const Text('Sample'),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (v) {
                    final amount = int.tryParse(v ?? '');
                    if (amount == null || amount < 500) {
                      return 'Minimum preview amount is ₦500';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Amount (NGN)',
                    prefixText: '₦ ',
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _submitPreview,
                icon: Icon(
                  _isCable ? Icons.tv_rounded : Icons.bolt_rounded,
                  size: 20,
                ),
                label: Text(
                  _isCable
                      ? 'Test Cable Subscription (${DynovasFormatters.ngn(_selectedCablePlan.priceNgn)})'
                      : 'Test Electricity Payment',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
