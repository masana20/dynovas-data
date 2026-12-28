import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

enum IdentitySampleKind {
  premiumSlip(
    'premium_slip',
    'Premium Slip',
    'Plastic ID-card style (Front & Back + QR)',
  ),
  standardSlip(
    'standard_slip',
    'Standard Slip',
    'Improved compact slip (Photo + QR)',
  ),
  regularSlip('regular_slip', 'Regular Slip', 'Classic long NIMC table layout'),
  report(
    'report',
    'KYC Report',
    'A4 Verification Report (BVN / CAC / TIN / IDs)',
  );

  const IdentitySampleKind(this.code, this.label, this.subtitle);

  final String code;
  final String label;
  final String subtitle;

  static IdentitySampleKind fromSlipType(String raw) {
    for (final k in values) {
      if (k.code == raw) return k;
    }
    return IdentitySampleKind.report;
  }
}

Future<void> showIdentitySlipSampleSheet(
  BuildContext context, {
  required String initialSlipType,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _IdentitySlipSampleSheet(
      initialKind: IdentitySampleKind.fromSlipType(initialSlipType),
    ),
  );
}

class _IdentitySlipSampleSheet extends StatefulWidget {
  const _IdentitySlipSampleSheet({required this.initialKind});

  final IdentitySampleKind initialKind;

  @override
  State<_IdentitySlipSampleSheet> createState() =>
      _IdentitySlipSampleSheetState();
}

class _IdentitySlipSampleSheetState extends State<_IdentitySlipSampleSheet> {
  late IdentitySampleKind _kind = widget.initialKind;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.hairlineBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.visibility_outlined,
                    color: AppColors.ctaCopper,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sample Output Preview',
                          style: AppTextStyles.titleMedium(context),
                        ),
                        Text(
                          'Illustrative layout — live PDF uses official verified records',
                          style: AppTextStyles.bodySmall(context),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: IdentitySampleKind.values.map((k) {
                    final selected = _kind == k;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('sample_tab_${k.code}'),
                        label: Text(k.label),
                        selected: selected,
                        selectedColor: AppColors.deepEspresso,
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.pureWhite
                              : AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _kind = k),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softCopperTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE8C5A8)),
                ),
                child: Text(
                  _kind.subtitle,
                  style: AppTextStyles.labelMedium(
                    context,
                    color: AppColors.deepEspresso,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Watermarked Preview Canvas
              Container(
                key: Key('sample_preview_canvas_${_kind.code}'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    switch (_kind) {
                      IdentitySampleKind.premiumSlip => _buildPremiumCard(),
                      IdentitySampleKind.standardSlip => _buildStandardCard(),
                      IdentitySampleKind.regularSlip => _buildRegularCard(),
                      IdentitySampleKind.report => _buildReportCard(),
                    },
                    IgnorePointer(
                      child: Transform.rotate(
                        angle: -0.28,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.red.withValues(alpha: 0.28),
                              width: 2.5,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'SAMPLE ONLY',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3.5,
                              color: Colors.red.withValues(alpha: 0.28),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Got it — Close Preview'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumCard() {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF4FBF6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF0B6E3D).withValues(alpha: 0.35),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                color: const Color(0xFF0B6E3D),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FEDERAL REPUBLIC OF NIGERIA',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            'DIGITAL NIN SLIP (PREMIUM)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'FRONT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 66,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_rounded, color: Colors.black45),
                          Text(
                            'PHOTO',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: Colors.black45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SURNAME',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            'IBRAHIM',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'GIVEN NAMES',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            'MUSA SANI',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'DOB: 12 MAY 1994  •  SEX: M',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.black26),
                      ),
                      child: const Icon(Icons.qr_code_2_rounded, size: 38),
                    ),
                  ],
                ),
              ),
              Container(
                color: const Color(0xFF0B6E3D).withValues(alpha: 0.1),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'NATIONAL ID NUMBER',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B6E3D),
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      '0000 000 0000',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: Color(0xFF0B6E3D),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFF0B6E3D).withValues(alpha: 0.35),
            ),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Text(
                  'Back Card Included — Ready to cut & laminate as plastic ID card.',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(width: 8),
              Text(
                'BACK',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0B6E3D),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStandardCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black26),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: const Color(0xFFF0FDF4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'IMPROVED STANDARD NIN SLIP',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B6E3D),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'STANDARD',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0B6E3D),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 62,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.black26),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.black45,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '0000 000 0000',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'IBRAHIM MUSA SANI',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'DOB: 12-05-1994 • MALE',
                        style: TextStyle(fontSize: 10, color: Colors.black87),
                      ),
                      Text(
                        'Tracking ID: 0A1B2C3D4E5F',
                        style: TextStyle(fontSize: 9, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.qr_code_2_rounded, size: 42),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegularCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black45),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFFF3F4F6),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            child: const Text(
              'NATIONAL IDENTITY MANAGEMENT SYSTEM — REGULAR SLIP',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800),
            ),
          ),
          const Divider(height: 1, color: Colors.black38),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tracking ID: 0A1B2C3D4E5F',
                        style: TextStyle(fontSize: 10),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'NIN: 00000000000',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Name: IBRAHIM MUSA SANI (M)',
                        style: TextStyle(fontSize: 10),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Address: KANO MUNICIPAL, KANO',
                        style: TextStyle(fontSize: 9.5, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 52,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    border: Border.all(color: Colors.black26),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.person_rounded, color: Colors.black45),
                      Text('PHOTO', style: TextStyle(fontSize: 8)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hairlineBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: AppColors.deepEspresso,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        color: AppColors.warmCaramel,
                        size: 16,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'VERIFICATION REPORT (PDF)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'VERIFIED',
                  style: TextStyle(
                    color: Color(0xFF86EFAC),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                const Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.softCopperTint,
                      child: Icon(
                        Icons.person_rounded,
                        color: AppColors.ctaCopper,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MUSA SANI IBRAHIM',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'BVN / CAC / TIN / Licence / VIN • Official PDF',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Status', style: TextStyle(fontSize: 10)),
                          Text(
                            'MATCH / VERIFIED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B6E3D),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('ID / Ref', style: TextStyle(fontSize: 10)),
                          Text(
                            '22100000000',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Output', style: TextStyle(fontSize: 10)),
                          Text(
                            'Downloadable A4 PDF',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ctaCopper,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
