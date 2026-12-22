import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../../shared/widgets/network_badge.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../home/providers/demo_wallet_provider.dart';

class BuyAirtimeScreen extends ConsumerStatefulWidget {
  const BuyAirtimeScreen({super.key});

  @override
  ConsumerState<BuyAirtimeScreen> createState() => _BuyAirtimeScreenState();
}

class _BuyAirtimeScreenState extends ConsumerState<BuyAirtimeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController(text: '500');
  TelecomNetwork _selectedNetwork = TelecomNetwork.mtn;
  int _selectedPreset = 500;
  bool _submitting = false;
  DemoTransaction? _lastConfirmation;

  @override
  void dispose() {
    _scrollController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  String _sampleNumberFor(TelecomNetwork network) {
    switch (network) {
      case TelecomNetwork.mtn:
        return '08031234567';
      case TelecomNetwork.airtel:
        return '08029876543';
      case TelecomNetwork.glo:
        return '08054443322';
      case TelecomNetwork.nineMobile:
        return '08097776655';
    }
  }

  void _selectPreset(int amount) {
    setState(() {
      _selectedPreset = amount;
      _amountController.text = amount.toString();
    });
  }

  Future<void> _submitPreviewAirtime() async {
    FocusScope.of(context).unfocus();
    if (_submitting || !_formKey.currentState!.validate()) return;

    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    final phone = DynovasFormatters.normalizePhone(_phoneController.text);

    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: '${_selectedNetwork.label} Airtime Top-Up',
      recipient: phone,
      amountNgn: amount,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final tx = await ref
          .read(demoWalletProvider.notifier)
          .purchaseAirtime(
            network: _selectedNetwork,
            phone: phone,
            amountNgn: amount,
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
            '${tx.status}: ${_selectedNetwork.label} ${DynovasFormatters.ngn(amount)} airtime for $phone (${tx.reference}).',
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
    final wallet = ref.watch(demoWalletProvider);
    final currentAmount = int.tryParse(_amountController.text.trim()) ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Buy Airtime')),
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
                  title: 'Airtime Top-Up Preview',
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
                onSelected: (network) =>
                    setState(() => _selectedNetwork = network),
              ),
              SizedBox(height: context.rs(20)),

              // 2. Recipient Phone Number
              Text('2. Phone Number', style: AppTextStyles.titleSmall(context)),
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
                  hintText: 'e.g. ${_sampleNumberFor(_selectedNetwork)}',
                  helperText:
                      '${_selectedNetwork.label} prefixes: ${_selectedNetwork.samplePrefixes}',
                  prefixIcon: const Icon(
                    Icons.phone_android_rounded,
                    color: AppColors.richMahogany,
                  ),
                  suffixIcon: TextButton(
                    onPressed: () {
                      _phoneController.text = _sampleNumberFor(
                        _selectedNetwork,
                      );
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

              // 3. Amount
              Text('3. Amount (₦)', style: AppTextStyles.titleSmall(context)),
              SizedBox(height: context.rs(10)),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: MockData.airtimePresets.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: context.rs(10),
                  mainAxisSpacing: context.rs(10),
                  mainAxisExtent: context.rs(54),
                ),
                itemBuilder: (context, index) {
                  final preset = MockData.airtimePresets[index];
                  final active = _selectedPreset == preset;
                  return InkWell(
                    onTap: () => _selectPreset(preset),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.richMahogany
                            : AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active
                              ? AppColors.richMahogany
                              : AppColors.warmBorder,
                          width: active ? 1.8 : 1,
                        ),
                      ),
                      child: Text(
                        DynovasFormatters.ngn(preset),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.price(
                          context,
                          baseSize: 14,
                          color: active
                              ? AppColors.pureWhite
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: context.rs(14)),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (val) {
                  final parsed = int.tryParse(val) ?? 0;
                  setState(() => _selectedPreset = parsed);
                },
                validator: (val) {
                  final parsed = int.tryParse(val ?? '');
                  if (parsed == null || parsed < 50) {
                    return 'Enter an amount of at least ₦50';
                  }
                  if (parsed > 50000) {
                    return 'Maximum preview top-up is ₦50,000';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Custom Amount (NGN)',
                  hintText: 'Enter amount (₦50 – ₦50,000)',
                  prefixText: '₦ ',
                  prefixStyle: AppTextStyles.titleMedium(
                    context,
                    color: AppColors.richMahogany,
                  ),
                ),
              ),
              SizedBox(height: context.rs(20)),

              // Order Summary Card
              Card(
                child: Padding(
                  padding: EdgeInsets.all(context.rs(14)),
                  child: Row(
                    children: [
                      NetworkCircleAvatar(network: _selectedNetwork, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_selectedNetwork.label} VTU Airtime',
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
                        DynovasFormatters.ngn(currentAmount),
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
                onPressed: _submitPreviewAirtime,
                icon: const Icon(Icons.send_rounded, size: 19),
                label: Text(
                  currentAmount > 0
                      ? 'Test Airtime Top-Up (${DynovasFormatters.ngn(currentAmount)})'
                      : 'Test Airtime Top-Up',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
