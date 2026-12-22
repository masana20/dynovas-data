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
import '../../../shared/widgets/exam_badge.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../home/providers/demo_wallet_provider.dart';

class _GeneratedExamPin {
  const _GeneratedExamPin({required this.pin, required this.serial});

  final String pin;
  final String serial;
}

/// BankAura-compatible Exam PIN / Result Checker screen (`POST /api/epin`).
///
/// Mandatory VTU/BankAura fields collected:
/// 1. `exam_name` (`WAEC`, `NECO`, `NABTEB`, `JAMB`)
/// 2. `quantity` (`1`–`5`, auto-calculates total amount)
/// 3. Conditional JAMB fields: 10-digit `profile_code` + candidate phone number
class ExamPinScreen extends ConsumerStatefulWidget {
  const ExamPinScreen({super.key});

  @override
  ConsumerState<ExamPinScreen> createState() => _ExamPinScreenState();
}

class _ExamPinScreenState extends ConsumerState<ExamPinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _profileCodeController = TextEditingController();
  final _phoneController = TextEditingController();

  ExamBody _selectedExam = ExamBody.waec;
  int _quantity = 1;

  String? _verifiedProfileCode;
  String? _verifiedCandidateName;
  bool _submitting = false;
  DemoTransaction? _lastConfirmation;
  List<_GeneratedExamPin> _generatedPins = const [];

  static const List<int> _quantities = [1, 2, 3, 4, 5];

  int get _totalAmountNgn => _selectedExam.unitPriceNgn * _quantity;

  @override
  void dispose() {
    _scrollController.dispose();
    _profileCodeController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _clearProfileVerification() {
    _verifiedProfileCode = null;
    _verifiedCandidateName = null;
  }

  Future<void> _verifyProfileCode() async {
    FocusScope.of(context).unfocus();
    final code = _profileCodeController.text.trim();
    if (code.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 10-digit JAMB Profile Code first.'),
        ),
      );
      return;
    }

    try {
      final candidateName = await ref
          .read(demoWalletProvider.notifier)
          .verifyJambProfile(code);
      if (!mounted) return;
      setState(() {
        _verifiedProfileCode = code;
        _verifiedCandidateName = candidateName;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  List<_GeneratedExamPin> _createPreviewPins(ExamBody exam, int qty) {
    return List.generate(qty, (idx) {
      final n = idx + 1;
      switch (exam) {
        case ExamBody.waec:
          return _GeneratedExamPin(
            pin: '4920-8173-625$n',
            serial: 'WRN26081940$n',
          );
        case ExamBody.neco:
          return _GeneratedExamPin(
            pin: '8391-0472-519$n',
            serial: 'NECO-26-0041$n',
          );
        case ExamBody.nabteb:
          return _GeneratedExamPin(
            pin: '6142-9085-371$n',
            serial: 'NAB2601948$n',
          );
        case ExamBody.nbais:
          return _GeneratedExamPin(
            pin: '7530-2841-906$n',
            serial: 'NBAIS-26-081$n',
          );
        case ExamBody.jamb:
          return _GeneratedExamPin(
            pin: '9048-1527-6381-420$n',
            serial: 'JMB-${_profileCodeController.text.trim()}',
          );
      }
    });
  }

  Future<void> _submitExamOrder() async {
    FocusScope.of(context).unfocus();
    if (_submitting || !_formKey.currentState!.validate()) return;

    if (_selectedExam.requiresProfileCode) {
      final code = _profileCodeController.text.trim();
      if (_verifiedProfileCode != code) {
        await _verifyProfileCode();
        if (!mounted) return;
      }
    }

    final qtyLabel = _quantity == 1 ? '1 PIN' : '$_quantity PINs';
    final recipient = _selectedExam.requiresProfileCode
        ? 'Profile ${_profileCodeController.text.trim()}'
        : '${_selectedExam.code} • $qtyLabel';

    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: '${_selectedExam.title} ($qtyLabel)',
      recipient: recipient,
      amountNgn: _totalAmountNgn,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final tx = await ref
          .read(demoWalletProvider.notifier)
          .purchaseExamPin(
            exam: _selectedExam,
            quantity: _quantity,
            profileCode: _selectedExam.requiresProfileCode
                ? _profileCodeController.text.trim()
                : null,
            authCred: authCred,
          );

      if (!mounted) return;
      final serverPinsRaw = tx.meta['pins'];
      final parsedPins = <_GeneratedExamPin>[];
      if (serverPinsRaw is List) {
        for (final entry in serverPinsRaw) {
          if (entry is Map) {
            parsedPins.add(
              _GeneratedExamPin(
                pin: (entry['pin'] ?? '').toString(),
                serial: (entry['serial'] ?? '').toString(),
              ),
            );
          }
        }
      }
      final pins = parsedPins.isNotEmpty
          ? parsedPins
          : _createPreviewPins(_selectedExam, _quantity);

      setState(() {
        _lastConfirmation = tx;
        _generatedPins = pins;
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
            '${tx.status}: ${_selectedExam.code} ($qtyLabel) — ${tx.reference}.',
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

  Widget _buildExamLeading(ExamBody exam) {
    return ExamCircleAvatar(exam: exam, size: 42);
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final isProfileVerified =
        _verifiedCandidateName != null &&
        _verifiedProfileCode == _profileCodeController.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Exam PINs & Tokens')),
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
                      'Preview PIN Generated (${_lastConfirmation!.reference})',
                  message:
                      '${_lastConfirmation!.title} (${DynovasFormatters.ngn(_lastConfirmation!.amountNgn)}). '
                      '${ApiConfig.demoBannerMessage}',
                ),
                SizedBox(height: context.rs(12)),
                if (_generatedPins.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(context.rs(14)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Generated Preview PIN${_generatedPins.length > 1 ? 's' : ''}',
                            style: AppTextStyles.titleSmall(
                              context,
                              color: AppColors.richMahogany,
                            ),
                          ),
                          SizedBox(height: context.rs(8)),
                          ..._generatedPins.asMap().entries.map((entry) {
                            final idx = entry.key + 1;
                            final item = entry.value;
                            return Container(
                              margin: EdgeInsets.only(
                                bottom: idx == _generatedPins.length ? 0 : 8,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rs(12),
                                vertical: context.rs(10),
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warmCream,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.warmBorder),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'PIN #$idx: ${item.pin}',
                                          style: AppTextStyles.titleSmall(
                                            context,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Serial: ${item.serial} (Preview)',
                                          style: AppTextStyles.labelSmall(
                                            context,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Copy PIN',
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(
                                          text:
                                              'PIN: ${item.pin} | Serial: ${item.serial}',
                                        ),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Preview PIN copied to clipboard.',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.copy_rounded,
                                      color: AppColors.richMahogany,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                SizedBox(height: context.rs(16)),
              ] else ...[
                const DemoModeBanner(
                  title: 'Exam PIN Preview (BankAura Ready)',
                  message: ApiConfig.demoBannerMessage,
                ),
                SizedBox(height: context.rs(16)),
              ],

              // 1. Select Exam Body (exam_name — BottomSheet)
              Text(
                '1. Select Exam Body',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(10)),
              BottomSheetPickerField<ExamBody>(
                key: const Key('exam_body_picker'),
                value: _selectedExam,
                sheetTitle: 'Select Exam Body',
                sheetSubtitle:
                    'Choose the result checker or exam e-PIN to purchase.',
                hintText: 'Choose exam body',
                options: ExamBody.values
                    .map(
                      (exam) => BottomSheetOption<ExamBody>(
                        value: exam,
                        title: exam.title,
                        subtitle: exam.subtitle,
                        badge: exam.badge,
                        trailingText: DynovasFormatters.ngn(exam.unitPriceNgn),
                        leading: _buildExamLeading(exam),
                      ),
                    )
                    .toList(),
                onChanged: (exam) {
                  setState(() {
                    _selectedExam = exam;
                    if (exam.requiresProfileCode) {
                      _quantity = 1;
                    }
                    _clearProfileVerification();
                  });
                },
              ),
              SizedBox(height: context.rs(20)),

              // 2. Select Quantity (quantity — BottomSheet)
              Text('2. Quantity', style: AppTextStyles.titleSmall(context)),
              SizedBox(height: context.rs(10)),
              BottomSheetPickerField<int>(
                key: const Key('exam_quantity_picker'),
                value: _quantity,
                sheetTitle: 'Select Quantity',
                sheetSubtitle: _selectedExam.requiresProfileCode
                    ? 'JAMB e-PIN is issued per candidate profile code (1 PIN).'
                    : 'Choose how many ${_selectedExam.code} PINs to buy.',
                prefixIcon: Icons.confirmation_number_rounded,
                options: (_selectedExam.requiresProfileCode ? [1] : _quantities)
                    .map(
                      (qty) => BottomSheetOption<int>(
                        value: qty,
                        title: qty == 1 ? '1 PIN' : '$qty PINs',
                        subtitle:
                            '${DynovasFormatters.ngn(_selectedExam.unitPriceNgn)} per PIN',
                        trailingText: DynovasFormatters.ngn(
                          _selectedExam.unitPriceNgn * qty,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (qty) => setState(() => _quantity = qty),
              ),
              SizedBox(height: context.rs(20)),

              // Conditional Step 3 & 4 for JAMB only
              if (_selectedExam.requiresProfileCode) ...[
                Text(
                  '3. JAMB Profile Code (10 Digits)',
                  style: AppTextStyles.titleSmall(context),
                ),
                SizedBox(height: context.rs(10)),
                TextFormField(
                  key: const Key('jamb_profile_code_field'),
                  controller: _profileCodeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  onChanged: (_) {
                    if (_verifiedProfileCode != null) {
                      setState(_clearProfileVerification);
                    }
                  },
                  validator: (v) {
                    if (v == null || v.trim().length != 10) {
                      return 'Enter a valid 10-digit JAMB Profile Code';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'e.g. 4928173645',
                    helperText:
                        'Dial *55019*1*NIN# to get your JAMB Profile Code',
                    prefixIcon: const Icon(
                      Icons.badge_rounded,
                      color: AppColors.richMahogany,
                    ),
                    suffixIcon: TextButton(
                      key: const Key('jamb_profile_sample'),
                      onPressed: () {
                        _profileCodeController.text = '4928173645';
                        _verifyProfileCode();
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
                  onPressed: _verifyProfileCode,
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.fromHeight(context.rs(44)),
                  ),
                  icon: const Icon(Icons.verified_user_outlined, size: 18),
                  label: const Text('Verify Profile Code'),
                ),
                if (isProfileVerified) ...[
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
                                'Profile Verified (Preview)',
                                style: AppTextStyles.labelMedium(
                                  context,
                                  color: AppColors.success,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                              Text(
                                '$_verifiedCandidateName • $_verifiedProfileCode',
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

                Text(
                  '4. Candidate Phone Number',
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
                    helperText: 'Phone number linked to the JAMB profile',
                    prefixIcon: const Icon(
                      Icons.phone_rounded,
                      color: AppColors.richMahogany,
                    ),
                    suffixIcon: TextButton(
                      key: const Key('jamb_phone_sample'),
                      onPressed: () => _phoneController.text = '08031234567',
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
              ],

              // Auto-calculated Total Summary Card
              Card(
                child: Padding(
                  padding: EdgeInsets.all(context.rs(14)),
                  child: Row(
                    children: [
                      _buildExamLeading(_selectedExam),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_selectedExam.title} × $_quantity',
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
                        DynovasFormatters.ngn(_totalAmountNgn),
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
                onPressed: _submitExamOrder,
                icon: const Icon(Icons.school_rounded, size: 20),
                label: Text(
                  'Test Exam PIN Purchase (${DynovasFormatters.ngn(_totalAmountNgn)})',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
