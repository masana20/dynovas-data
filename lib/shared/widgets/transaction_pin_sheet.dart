import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../features/auth/providers/auth_provider.dart';

/// Carries either the user's entered 4-digit PIN or their OS-verified stored
/// biometric transaction token for backend purchase authorization.
class TransactionAuthCredential {
  const TransactionAuthCredential.pin(this.pin) : biometricToken = null;
  const TransactionAuthCredential.biometric(this.biometricToken) : pin = null;

  final String? pin;
  final String? biometricToken;
}

/// Authorizes a transaction cleanly and returns a [TransactionAuthCredential]
/// ready to send to the backend API (or `null` if cancelled).
Future<TransactionAuthCredential?> showTransactionAuthSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String title,
  required String recipient,
  required int amountNgn,
}) async {
  final auth = ref.read(authProvider);
  final isLiveApi = !ref.read(apiClientProvider).useMockMode;
  String? fallbackNotice;

  if (auth.biometricForTransactions) {
    final bioResult = await ref
        .read(authProvider.notifier)
        .authorizeTransactionWithBiometrics(
          summary: '$title (${DynovasFormatters.ngn(amountNgn)})',
        );
    if (bioResult.success) {
      if (!isLiveApi) {
        return const TransactionAuthCredential.biometric('mock_bio_token');
      }
      final storedBioToken = await ref
          .read(authProvider.notifier)
          .getStoredBiometricToken();
      if (storedBioToken != null && storedBioToken.isNotEmpty) {
        return TransactionAuthCredential.biometric(storedBioToken);
      }
      fallbackNotice =
          'Re-enable biometrics in Settings → Security or enter your 4-digit PIN.';
    } else {
      if (!context.mounted) return null;
      fallbackNotice =
          bioResult.message ?? 'Use your 4-digit Transaction PIN instead.';
    }
  }

  if (!context.mounted) return null;
  return showModalBottomSheet<TransactionAuthCredential>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _TransactionPinSheetBody(
      title: title,
      recipient: recipient,
      amountNgn: amountNgn,
      initialError: fallbackNotice,
    ),
  );
}

/// Backwards-compatible boolean wrapper around [showTransactionAuthSheet].
Future<bool> showTransactionPinSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String title,
  required String recipient,
  required int amountNgn,
}) async {
  final cred = await showTransactionAuthSheet(
    context: context,
    ref: ref,
    title: title,
    recipient: recipient,
    amountNgn: amountNgn,
  );
  return cred != null;
}

/// Prompts the user to set or change their 4-digit Transaction PIN.
Future<bool> showSetTransactionPinSheet({
  required BuildContext context,
  String? currentPassword,
  String? currentPin,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SetTransactionPinSheetBody(
      currentPassword: currentPassword,
      currentPin: currentPin,
    ),
  );
  return result == true;
}

class _TransactionPinSheetBody extends ConsumerStatefulWidget {
  const _TransactionPinSheetBody({
    required this.title,
    required this.recipient,
    required this.amountNgn,
    this.initialError,
  });

  final String title;
  final String recipient;
  final int amountNgn;
  final String? initialError;

  @override
  ConsumerState<_TransactionPinSheetBody> createState() =>
      _TransactionPinSheetBodyState();
}

class _TransactionPinSheetBodyState
    extends ConsumerState<_TransactionPinSheetBody> {
  String _pin = '';
  String? _errorText;
  bool _checkingBiometrics = false;

  @override
  void initState() {
    super.initState();
    _errorText = widget.initialError;
  }

  void _onDigitTap(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += digit;
      _errorText = null;
    });

    if (_pin.length == 4) {
      final isLiveApi = !ref.read(apiClientProvider).useMockMode;
      if (isLiveApi) {
        // Server verifies bcrypt PIN + enforces 5-attempt lockout
        Navigator.of(context).pop(TransactionAuthCredential.pin(_pin));
        return;
      }
      final ok = ref.read(authProvider.notifier).verifyTransactionPin(_pin);
      if (ok) {
        Navigator.of(context).pop(TransactionAuthCredential.pin(_pin));
      } else {
        setState(() {
          _pin = '';
          _errorText = 'Incorrect Transaction PIN. Please try again.';
        });
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorText = null;
    });
  }

  Future<void> _onBiometricTap() async {
    if (_checkingBiometrics) return;
    setState(() {
      _checkingBiometrics = true;
      _errorText = null;
    });
    try {
      final result = await ref
          .read(authProvider.notifier)
          .authorizeTransactionWithBiometrics(
            summary:
                '${widget.title} (${DynovasFormatters.ngn(widget.amountNgn)})',
          );
      if (!mounted) return;
      if (result.success) {
        final isLiveApi = !ref.read(apiClientProvider).useMockMode;
        if (!isLiveApi) {
          Navigator.of(
            context,
          ).pop(const TransactionAuthCredential.biometric('mock_bio_token'));
          return;
        }
        final bioToken = await ref
            .read(authProvider.notifier)
            .getStoredBiometricToken();
        if (!mounted) return;
        if (bioToken != null && bioToken.isNotEmpty) {
          Navigator.of(
            context,
          ).pop(TransactionAuthCredential.biometric(bioToken));
        } else {
          setState(
            () => _errorText =
                'Biometric key not registered on this device. Enter your 4-digit PIN.',
          );
        }
      } else {
        setState(() => _errorText = result.message);
      }
    } finally {
      if (mounted) setState(() => _checkingBiometrics = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final biometric = auth.biometricAvailability;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.rs(20),
          context.rs(12),
          context.rs(20),
          context.rs(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.warmBorder,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            SizedBox(height: context.rs(14)),

            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Enter Transaction PIN',
                        style: AppTextStyles.titleLarge(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Authorize this transaction securely',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(null),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            SizedBox(height: context.rs(12)),

            // Transaction Summary Strip
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(context.rs(12)),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.warmBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleSmall(context),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.recipient,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSmall(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    DynovasFormatters.ngn(widget.amountNgn),
                    style: AppTextStyles.price(
                      context,
                      baseSize: 16,
                      color: AppColors.richMahogany,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(18)),

            // 4 PIN Dots
            _PinDotsRow(length: _pin.length, hasError: _errorText != null),

            if (_errorText != null) ...[
              SizedBox(height: context.rs(10)),
              Text(
                _errorText!,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelMedium(
                  context,
                  color: AppColors.error,
                ),
              ),
            ] else if (!auth.hasCustomPin &&
                ref.read(apiClientProvider).useMockMode) ...[
              SizedBox(height: context.rs(8)),
              Text(
                'Default preview PIN: ${AuthState.defaultPreviewPin} (change anytime in Profile)',
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall(context),
              ),
            ],

            SizedBox(height: context.rs(18)),

            // Custom Numeric Keypad
            _PinNumericKeypad(
              onDigitTap: _onDigitTap,
              onBackspace: _onBackspace,
              showBiometricKey:
                  auth.biometricEnabled || auth.biometricForTransactions,
              biometricIcon: biometric.icon,
              onBiometricTap: _onBiometricTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _SetTransactionPinSheetBody extends ConsumerStatefulWidget {
  const _SetTransactionPinSheetBody({this.currentPassword, this.currentPin});

  final String? currentPassword;
  final String? currentPin;

  @override
  ConsumerState<_SetTransactionPinSheetBody> createState() =>
      _SetTransactionPinSheetBodyState();
}

class _SetTransactionPinSheetBodyState
    extends ConsumerState<_SetTransactionPinSheetBody> {
  String _firstPin = '';
  String _currentPin = '';
  bool _confirmStep = false;
  bool _saving = false;
  String? _errorText;

  Future<void> _onDigitTap(String digit) async {
    if (_saving || _currentPin.length >= 4) return;
    setState(() {
      _currentPin += digit;
      _errorText = null;
    });

    if (_currentPin.length == 4) {
      if (!_confirmStep) {
        setState(() {
          _firstPin = _currentPin;
          _currentPin = '';
          _confirmStep = true;
        });
      } else {
        if (_currentPin == _firstPin) {
          setState(() => _saving = true);
          try {
            await ref
                .read(authProvider.notifier)
                .updateTransactionPin(
                  _currentPin,
                  currentPassword: widget.currentPassword,
                  currentPin: widget.currentPin,
                );
            if (!mounted) return;
            Navigator.of(context).pop(true);
          } on ApiException catch (e) {
            if (!mounted) return;
            setState(() {
              _saving = false;
              _firstPin = '';
              _currentPin = '';
              _confirmStep = false;
              _errorText = e.message;
            });
          }
        } else {
          setState(() {
            _firstPin = '';
            _currentPin = '';
            _confirmStep = false;
            _errorText = 'PINs did not match. Start again.';
          });
        }
      }
    }
  }

  void _onBackspace() {
    if (_currentPin.isEmpty) return;
    setState(() {
      _currentPin = _currentPin.substring(0, _currentPin.length - 1);
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.rs(20),
          context.rs(12),
          context.rs(20),
          context.rs(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.warmBorder,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            SizedBox(height: context.rs(14)),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _confirmStep
                            ? 'Confirm New PIN'
                            : 'Set 4-Digit Transaction PIN',
                        style: AppTextStyles.titleLarge(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _confirmStep
                            ? 'Re-enter your 4-digit PIN to confirm'
                            : 'Choose a 4-digit PIN to protect every purchase',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(null),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            SizedBox(height: context.rs(20)),
            _PinDotsRow(
              length: _currentPin.length,
              hasError: _errorText != null,
            ),
            if (_errorText != null) ...[
              SizedBox(height: context.rs(10)),
              Text(
                _errorText!,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelMedium(
                  context,
                  color: AppColors.error,
                ),
              ),
            ],
            SizedBox(height: context.rs(20)),
            _PinNumericKeypad(
              onDigitTap: _onDigitTap,
              onBackspace: _onBackspace,
              showBiometricKey: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _PinDotsRow extends StatelessWidget {
  const _PinDotsRow({required this.length, required this.hasError});

  final int length;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (idx) {
        final filled = idx < length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: context.rs(52),
          height: context.rs(52),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled
                ? AppColors.warmContainer.withValues(alpha: 0.75)
                : AppColors.warmCream,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError
                  ? AppColors.error
                  : (filled ? AppColors.richMahogany : AppColors.warmBorder),
              width: filled || hasError ? 1.8 : 1.2,
            ),
          ),
          child: AnimatedScale(
            scale: filled ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 120),
            child: Container(
              width: 14,
              height: 14,
              decoration: const BoxDecoration(
                color: AppColors.richMahogany,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _PinNumericKeypad extends StatelessWidget {
  const _PinNumericKeypad({
    required this.onDigitTap,
    required this.onBackspace,
    required this.showBiometricKey,
    this.biometricIcon,
    this.onBiometricTap,
  });

  final ValueChanged<String> onDigitTap;
  final VoidCallback onBackspace;
  final bool showBiometricKey;
  final IconData? biometricIcon;
  final VoidCallback? onBiometricTap;

  Widget _buildKey(
    BuildContext context, {
    required Widget child,
    required VoidCallback? onTap,
    Key? key,
    Color? fillColor,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Material(
          color: fillColor ?? AppColors.warmCream,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: context.rs(54),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }

  Widget _digit(BuildContext context, String d) {
    return _buildKey(
      context,
      key: Key('pin_key_$d'),
      onTap: () => onDigitTap(d),
      child: Text(d, style: AppTextStyles.headlineSmall(context)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            _digit(context, '1'),
            _digit(context, '2'),
            _digit(context, '3'),
          ],
        ),
        Row(
          children: [
            _digit(context, '4'),
            _digit(context, '5'),
            _digit(context, '6'),
          ],
        ),
        Row(
          children: [
            _digit(context, '7'),
            _digit(context, '8'),
            _digit(context, '9'),
          ],
        ),
        Row(
          children: [
            if (showBiometricKey && onBiometricTap != null)
              _buildKey(
                context,
                key: const Key('pin_key_biometric'),
                fillColor: AppColors.warmContainer,
                onTap: onBiometricTap,
                child: Icon(
                  biometricIcon ?? Icons.fingerprint_rounded,
                  color: AppColors.richMahogany,
                  size: 26,
                ),
              )
            else
              const Expanded(child: SizedBox.shrink()),
            _digit(context, '0'),
            _buildKey(
              context,
              key: const Key('pin_key_backspace'),
              onTap: onBackspace,
              child: const Icon(
                Icons.backspace_outlined,
                color: AppColors.textPrimary,
                size: 22,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
