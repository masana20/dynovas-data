import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/bottom_sheet_picker.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../home/providers/demo_wallet_provider.dart';

/// BankAura-compatible Electricity (NEPA) bill payment screen.
///
/// Mandatory VTU/BankAura fields collected:
/// 1. `disco_name` (`ElectricityDisco.apiId`: 1=IKEDC .. 11=YEDC)
/// 2. `MeterType` (`MeterType.apiId`: 1=Prepaid, 2=Postpaid)
/// 3. `meter_number` (10–13 digit meter number + `validatemeter` verification)
/// 4. `amount` (Amount in NGN, minimum ₦500)
/// 5. `Customer_Phone` (11-digit Nigerian phone for SMS token & receipt)
class ElectricityScreen extends ConsumerStatefulWidget {
  const ElectricityScreen({super.key});

  @override
  ConsumerState<ElectricityScreen> createState() => _ElectricityScreenState();
}

class _ElectricityScreenState extends ConsumerState<ElectricityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _meterController = TextEditingController();
  final _amountController = TextEditingController(text: '5000');
  final _phoneController = TextEditingController();

  ElectricityDisco _selectedDisco = ElectricityDisco.kedco;
  MeterType _meterType = MeterType.prepaid;
  int _selectedPreset = 5000;

  String? _verifiedMeterNumber;
  String? _verifiedCustomerName;
  String? _verifiedAddress;
  bool _submitting = false;
  DemoTransaction? _lastConfirmation;
  String? _lastPreviewToken;

  @override
  void dispose() {
    _scrollController.dispose();
    _meterController.dispose();
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _clearVerification() {
    _verifiedMeterNumber = null;
    _verifiedCustomerName = null;
    _verifiedAddress = null;
  }

  void _selectPreset(int amount) {
    setState(() {
      _selectedPreset = amount;
      _amountController.text = amount.toString();
    });
  }

  Future<void> _verifyMeter() async {
    FocusScope.of(context).unfocus();
    final meter = _meterController.text.trim();
    if (meter.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 10–13 digit meter number first.'),
        ),
      );
      return;
    }

    try {
      final info = await ref
          .read(demoWalletProvider.notifier)
          .verifyMeter(
            disco: _selectedDisco,
            meterNumber: meter,
            meterType: _meterType,
          );
      if (!mounted) return;
      setState(() {
        _verifiedMeterNumber = meter;
        _verifiedCustomerName = info.customerName;
        _verifiedAddress = info.address;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _submitElectricityOrder() async {
    FocusScope.of(context).unfocus();
    if (_submitting || !_formKey.currentState!.validate()) return;

    final meter = _meterController.text.trim();
    if (_verifiedMeterNumber != meter) {
      await _verifyMeter();
      if (!mounted) return;
    }

    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    final phone = DynovasFormatters.normalizePhone(_phoneController.text);

    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: '${_selectedDisco.code} ${_meterType.label} Electricity',
      recipient: 'Meter $meter',
      amountNgn: amount,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final tx = await ref
          .read(demoWalletProvider.notifier)
          .purchaseElectricity(
            disco: _selectedDisco,
            meterNumber: meter,
            meterType: _meterType,
            amountNgn: amount,
            customerPhone: phone,
            customerName: _verifiedCustomerName,
            authCred: authCred,
          );

      if (!mounted) return;
      final serverToken = tx.meta['token']?.toString();
      setState(() {
        _lastConfirmation = tx;
        _lastPreviewToken = _meterType == MeterType.prepaid
            ? (serverToken != null && serverToken.isNotEmpty
                  ? serverToken
                  : '4829-1054-7392-6180-3421')
            : null;
      });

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
            '${tx.status}: ${_selectedDisco.code} ${DynovasFormatters.ngn(amount)} for meter $meter (${tx.reference}).',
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

  Widget _buildDiscoLeading(ElectricityDisco disco) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: disco.accentColor.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(
          color: disco.accentColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Text(
        disco.code.length > 4 ? disco.code.substring(0, 4) : disco.code,
        maxLines: 1,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: disco.accentColor,
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final currentAmount = int.tryParse(_amountController.text.trim()) ?? 0;
    final isVerified =
        _verifiedCustomerName != null &&
        _verifiedMeterNumber == _meterController.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Pay Electricity (NEPA)')),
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
                      '${_lastPreviewToken != null ? '• Sample Token: $_lastPreviewToken. ' : ''}'
                      '${ApiConfig.demoBannerMessage}',
                ),
                SizedBox(height: context.rs(16)),
              ] else ...[
                const DemoModeBanner(
                  title: 'Electricity Bill Preview (BankAura Ready)',
                  message: ApiConfig.demoBannerMessage,
                ),
                SizedBox(height: context.rs(16)),
              ],

              // 1. Select Electricity DisCo (disco_name — Searchable BottomSheet)
              Text(
                '1. Electricity Distribution Company (DisCo)',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              BottomSheetPickerField<ElectricityDisco>(
                key: const Key('electricity_disco_picker'),
                value: _selectedDisco,
                sheetTitle: 'Select Electricity DisCo',
                sheetSubtitle:
                    'Choose your NEPA / electricity distribution company.',
                hintText: 'Choose distribution company',
                enableSearch: true,
                searchHint:
                    'Search DisCo or state (e.g. KEDCO, Kano, Ikeja)...',
                options: ElectricityDisco.values
                    .map(
                      (disco) => BottomSheetOption<ElectricityDisco>(
                        value: disco,
                        title: '${disco.code} — ${disco.name}',
                        subtitle: disco.coverage,
                        leading: _buildDiscoLeading(disco),
                      ),
                    )
                    .toList(),
                onChanged: (disco) {
                  setState(() {
                    _selectedDisco = disco;
                    _clearVerification();
                  });
                },
              ),
              SizedBox(height: context.rs(20)),

              // 2. Select Meter Type (MeterType — BottomSheet)
              Text(
                '2. Select Meter Type',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              BottomSheetPickerField<MeterType>(
                key: const Key('electricity_meter_type_picker'),
                value: _meterType,
                sheetTitle: 'Select Meter Type',
                sheetSubtitle:
                    'Choose Prepaid for instant token or Postpaid for monthly bill.',
                prefixIcon: Icons.electric_meter_rounded,
                options: MeterType.values
                    .map(
                      (type) => BottomSheetOption<MeterType>(
                        value: type,
                        title: type.title,
                        subtitle: type.subtitle,
                        badge: type.badge,
                      ),
                    )
                    .toList(),
                onChanged: (type) {
                  setState(() {
                    _meterType = type;
                    _clearVerification();
                  });
                },
              ),
              SizedBox(height: context.rs(20)),

              // 3. Meter Number + Verify (meter_number -> validatemeter)
              Text(
                '3. ${_meterType.label} Meter Number',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              TextFormField(
                controller: _meterController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(13),
                ],
                onChanged: (_) {
                  if (_verifiedMeterNumber != null) {
                    setState(_clearVerification);
                  }
                },
                validator: (v) {
                  if (v == null || v.trim().length < 10) {
                    return 'Enter a valid 10–13 digit meter number';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  hintText: 'e.g. ${_selectedDisco.sampleMeterNumber}',
                  prefixIcon: const Icon(
                    Icons.electric_meter_rounded,
                    color: AppColors.richMahogany,
                  ),
                  suffixIcon: TextButton(
                    onPressed: () {
                      _meterController.text = _selectedDisco.sampleMeterNumber;
                      _verifyMeter();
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
              SizedBox(height: context.rs(10)),
              OutlinedButton.icon(
                onPressed: _verifyMeter,
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.fromHeight(context.rs(44)),
                ),
                icon: const Icon(Icons.verified_user_outlined, size: 18),
                label: Text('Verify ${_selectedDisco.code} Meter'),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.success,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Meter Verified (Preview)',
                              style: AppTextStyles.labelMedium(
                                context,
                                color: AppColors.success,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$_verifiedCustomerName • $_verifiedMeterNumber',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall(
                                context,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (_verifiedAddress != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                _verifiedAddress!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelSmall(context),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: context.rs(20)),

              // 4. Amount (amount)
              Text('4. Amount (₦)', style: AppTextStyles.titleSmall(context)),
              SizedBox(height: context.rs(10)),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: MockData.electricityPresets.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: context.rs(10),
                  mainAxisSpacing: context.rs(10),
                  mainAxisExtent: context.rs(52),
                ),
                itemBuilder: (context, index) {
                  final preset = MockData.electricityPresets[index];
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
                          baseSize: 13.5,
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
                  setState(() => _selectedPreset = int.tryParse(val) ?? 0);
                },
                validator: (v) {
                  final amount = int.tryParse(v ?? '');
                  if (amount == null || amount < 500) {
                    return 'Minimum electricity payment is ₦500';
                  }
                  if (amount > 250000) {
                    return 'Maximum preview payment is ₦250,000';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Custom Amount (NGN)',
                  hintText: 'Enter amount (₦500 – ₦250,000)',
                  prefixText: '₦ ',
                  prefixStyle: AppTextStyles.titleMedium(
                    context,
                    color: AppColors.richMahogany,
                  ),
                ),
              ),
              SizedBox(height: context.rs(20)),

              // 5. Customer Phone Number (Customer_Phone — mandatory for SMS token)
              Text(
                '5. Customer Phone Number',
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
                      'Used to deliver your ${_meterType.label.toLowerCase()} token & receipt via SMS',
                  prefixIcon: const Icon(
                    Icons.phone_rounded,
                    color: AppColors.richMahogany,
                  ),
                  suffixIcon: TextButton(
                    key: const Key('electricity_phone_sample'),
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
              Card(
                child: Padding(
                  padding: EdgeInsets.all(context.rs(14)),
                  child: Row(
                    children: [
                      _buildDiscoLeading(_selectedDisco),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_selectedDisco.code} • ${_meterType.label}',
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
                onPressed: _submitElectricityOrder,
                icon: const Icon(Icons.bolt_rounded, size: 20),
                label: Text(
                  currentAmount > 0
                      ? 'Test Electricity Payment (${DynovasFormatters.ngn(currentAmount)})'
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
