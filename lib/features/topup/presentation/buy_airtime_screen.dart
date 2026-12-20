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
  DemoTransaction? _lastConfirmation;

  @override
  void dispose() {
    _scrollController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _selectPreset(int amount) {
    setState(() {
      _selectedPreset = amount;
      _amountController.text = amount.toString();
    });
  }

  void _submitPreviewAirtime() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    final phone = DynovasFormatters.normalizePhone(_phoneController.text);

    final tx = ref
        .read(demoWalletProvider.notifier)
        .recordDemoPurchase(
          title: '${_selectedNetwork.label} Airtime Top-Up',
          recipient: phone,
          provider: _selectedNetwork.label,
          amountNgn: amount,
          category: TransactionCategory.airtime,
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
          'Preview recorded: ${_selectedNetwork.label} ${DynovasFormatters.ngn(amount)} airtime for $phone. ${ApiConfig.demoBannerMessage}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Buy Airtime')),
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
                  title: 'Airtime Top-Up Preview',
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
                onSelected: (network) =>
                    setState(() => _selectedNetwork = network),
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
                  hintText: 'e.g. 08029876543',
                  helperText:
                      '${_selectedNetwork.label} prefixes: ${_selectedNetwork.samplePrefixes}',
                  prefixIcon: const Icon(
                    Icons.phone_android_rounded,
                    color: DynovasColors.brandGreen,
                  ),
                  suffixIcon: TextButton(
                    onPressed: () {
                      _phoneController.text = '08029876543';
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

              const Text(
                '3. Select or Enter Amount (₦)',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: DynovasColors.charcoal,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MockData.airtimePresets.map((preset) {
                  final active = _selectedPreset == preset;
                  return ChoiceChip(
                    label: Text(
                      DynovasFormatters.ngn(preset),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : DynovasColors.charcoal,
                      ),
                    ),
                    selected: active,
                    selectedColor: DynovasColors.brandGreen,
                    backgroundColor: DynovasColors.surfaceWhite,
                    side: BorderSide(
                      color: active
                          ? DynovasColors.brandGreen
                          : DynovasColors.borderSubtle,
                    ),
                    onSelected: (_) => _selectPreset(preset),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (val) {
                  final parsed = int.tryParse(val);
                  if (parsed != null) {
                    setState(() => _selectedPreset = parsed);
                  }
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
                decoration: const InputDecoration(
                  labelText: 'Amount (NGN)',
                  prefixText: '₦ ',
                  prefixStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: DynovasColors.charcoal,
                  ),
                ),
              ),
              const SizedBox(height: 20),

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
                            '${_selectedNetwork.label} VTU Airtime',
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
                        DynovasFormatters.ngn(
                          int.tryParse(_amountController.text) ?? 0,
                        ),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: DynovasColors.brandGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submitPreviewAirtime,
                style: FilledButton.styleFrom(
                  backgroundColor: DynovasColors.brandGreen,
                ),
                icon: const Icon(Icons.send_rounded, size: 19),
                label: const Text('Test Airtime Top-Up'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
