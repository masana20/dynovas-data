import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/demo_wallet_provider.dart';

/// KYC Upgrade screen allowing users to select NIN or BVN from a dropdown
/// and submit their 11-digit ID to unlock additional dedicated bank accounts.
class KycUpgradeScreen extends ConsumerStatefulWidget {
  const KycUpgradeScreen({super.key});

  @override
  ConsumerState<KycUpgradeScreen> createState() => _KycUpgradeScreenState();
}

class _KycUpgradeScreenState extends ConsumerState<KycUpgradeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idNumberController = TextEditingController();

  String _selectedIdType = 'nin';
  bool _submitting = false;

  @override
  void dispose() {
    _idNumberController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(authProvider.notifier)
          .upgradeKyc(
            idType: _selectedIdType,
            idNumber: _idNumberController.text.trim(),
          );
      if (!mounted) return;

      if (result.success) {
        await ref.read(demoWalletProvider.notifier).syncFromBackend();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pushReplacement('/fund-wallet');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final isVerified = user?.isKycVerified ?? false;
    final idLabel = _selectedIdType == 'bvn' ? 'BVN' : 'NIN';

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Upgrade KYC')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: context.pagePadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info Header Banner
                Container(
                  padding: EdgeInsets.all(context.rs(16)),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8ED),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFF59E0B,
                          ).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.verified_user_rounded,
                          color: Color(0xFFB45309),
                          size: 22,
                        ),
                      ),
                      SizedBox(width: context.rs(12)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isVerified
                                  ? 'KYC Verified (${(user?.kycIdType ?? 'ID').toUpperCase()} ••••${user?.kycIdLast4 ?? ''})'
                                  : 'Unlock More Bank Accounts',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF78350F),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isVerified
                                  ? 'Your identity is verified. You can update your NIN/BVN below to sync additional bank accounts.'
                                  : 'Verify your NIN or BVN to unlock multiple dedicated virtual bank accounts for faster, instant wallet funding.',
                              style: const TextStyle(
                                fontSize: 12.2,
                                height: 1.38,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: context.rs(20)),

                // Form Card
                Container(
                  padding: EdgeInsets.all(context.rs(16)),
                  decoration: BoxDecoration(
                    color: AppColors.pureWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.hairlineBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select ID Type',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: context.rs(8)),
                      DropdownButtonFormField<String>(
                        key: const Key('kyc_id_type_dropdown'),
                        initialValue: _selectedIdType,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.warmCream,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.hairlineBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.hairlineBorder,
                            ),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'nin',
                            child: Text(
                              'NIN (National Identification Number)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'bvn',
                            child: Text(
                              'BVN (Bank Verification Number)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: _submitting
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedIdType = val);
                                }
                              },
                      ),

                      SizedBox(height: context.rs(16)),

                      Text(
                        'Enter 11-Digit $idLabel Number',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: context.rs(8)),
                      TextFormField(
                        key: const Key('kyc_id_number_field'),
                        controller: _idNumberController,
                        enabled: !_submitting,
                        keyboardType: TextInputType.number,
                        maxLength: 11,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                        ],
                        decoration: InputDecoration(
                          hintText: 'e.g. 12345678901',
                          counterText: '',
                          prefixIcon: const Icon(
                            Icons.badge_outlined,
                            color: AppColors.textMuted,
                          ),
                          filled: true,
                          fillColor: AppColors.warmCream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.hairlineBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.hairlineBorder,
                            ),
                          ),
                        ),
                        validator: (value) {
                          final digits = (value ?? '').trim();
                          if (digits.isEmpty) {
                            return 'Please enter your $idLabel number.';
                          }
                          if (digits.length != 11) {
                            return '$idLabel number must be exactly 11 digits.';
                          }
                          return null;
                        },
                      ),

                      SizedBox(height: context.rs(12)),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Your ID is kept secure and used strictly to verify your identity and generate additional virtual bank accounts.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: context.rs(20)),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton(
                          key: const Key('kyc_submit_button'),
                          onPressed: _submitting ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.richMahogany,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Verify & Upgrade KYC',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (isVerified) ...[
                  SizedBox(height: context.rs(14)),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/fund-wallet'),
                    icon: const Icon(Icons.account_balance_rounded, size: 18),
                    label: const Text('View My Bank Accounts'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
