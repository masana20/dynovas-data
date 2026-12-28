import 'package:flutter/material.dart';

enum TelecomNetwork {
  mtn(
    code: 'MTN',
    label: 'MTN',
    assetPath: 'assets/icons/networks/mtn_360.png',
    accentColor: Color(0xFFFFCB05),
    foregroundColor: Color(0xFF111111),
    samplePrefixes: '0803, 0806, 0813, 0903',
  ),
  airtel(
    code: 'AIRTEL',
    label: 'Airtel',
    assetPath: 'assets/icons/networks/airtel_360.png',
    accentColor: Color(0xFFE40000),
    foregroundColor: Colors.white,
    samplePrefixes: '0802, 0808, 0812, 0902',
  ),
  glo(
    code: 'GLO',
    label: 'Glo',
    assetPath: 'assets/icons/networks/glo_360.png',
    accentColor: Color(0xFF3AAA35),
    foregroundColor: Colors.white,
    samplePrefixes: '0805, 0807, 0815, 0905',
  ),
  nineMobile(
    code: '9MOBILE',
    label: '9mobile',
    assetPath: 'assets/icons/networks/9mobile_360.png',
    accentColor: Color(0xFF00684B),
    foregroundColor: Colors.white,
    samplePrefixes: '0809, 0817, 0818, 0909',
  );

  const TelecomNetwork({
    required this.code,
    required this.label,
    required this.assetPath,
    required this.accentColor,
    required this.foregroundColor,
    required this.samplePrefixes,
  });

  final String code;
  final String label;
  final String assetPath;
  final Color accentColor;
  final Color foregroundColor;
  final String samplePrefixes;
}

class DataPlan {
  const DataPlan({
    required this.id,
    required this.network,
    required this.category,
    required this.volume,
    required this.validity,
    required this.priceNgn,
    this.badge,
  });

  final String id;
  final TelecomNetwork network;
  final String category;
  final String volume;
  final String validity;
  final int priceNgn;
  final String? badge;
}

enum TransactionCategory {
  data,
  airtime,
  cable,
  electricity,
  exam,
  identity,
  funding,
}

class DemoTransaction {
  const DemoTransaction({
    required this.id,
    required this.title,
    required this.recipient,
    required this.provider,
    required this.amountNgn,
    required this.category,
    required this.timestamp,
    required this.status,
    required this.reference,
    this.statusCode,
    this.balanceAfterNgn,
    this.failureReason,
    this.isCredit,
    this.meta = const {},
  });

  final String id;
  final String title;
  final String recipient;
  final String provider;
  final int amountNgn;
  final TransactionCategory category;
  final DateTime timestamp;
  final String status;
  final String reference;
  final String? statusCode;
  final int? balanceAfterNgn;
  final String? failureReason;
  final bool? isCredit;
  final Map<String, dynamic> meta;

  String get normalizedStatus {
    final raw = (statusCode ?? status).trim().toLowerCase();
    if (raw.contains('refund')) return 'refunded';
    if (raw.contains('pend') || raw.contains('process')) return 'pending';
    if (raw.contains('fail') ||
        raw.contains('error') ||
        raw.contains('declin')) {
      return 'failed';
    }
    return 'successful';
  }

  bool get isCreditTx => isCredit ?? (category == TransactionCategory.funding);

  static TransactionCategory parseCategory(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'data':
        return TransactionCategory.data;
      case 'airtime':
        return TransactionCategory.airtime;
      case 'cable':
        return TransactionCategory.cable;
      case 'electricity':
        return TransactionCategory.electricity;
      case 'exam':
        return TransactionCategory.exam;
      case 'identity':
        return TransactionCategory.identity;
      default:
        return TransactionCategory.funding;
    }
  }

  factory DemoTransaction.fromApiJson(Map<String, dynamic> json) {
    final amountRaw = json['amountNgn'];
    final amountNgn = amountRaw is num ? amountRaw.round() : 0;
    final parsedDate = DateTime.tryParse(json['timestamp']?.toString() ?? '');
    final balAfterKobo = json['balanceAfterKobo'];
    final balAfterNgnRaw = json['balanceAfterNgn'];
    int? balAfterNgn;
    if (balAfterNgnRaw is num) {
      balAfterNgn = balAfterNgnRaw.round();
    } else if (balAfterKobo is num) {
      balAfterNgn = (balAfterKobo / 100).round();
    }
    final typeRaw = (json['type'] ?? '').toString().trim().toLowerCase();
    final cat = parseCategory(json['category']?.toString());
    return DemoTransaction(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Transaction').toString(),
      recipient: (json['recipient'] ?? '').toString(),
      provider: (json['provider'] ?? '').toString(),
      amountNgn: amountNgn,
      category: cat,
      timestamp: parsedDate?.toLocal() ?? DateTime.now(),
      status: (json['status'] ?? 'Successful').toString(),
      statusCode: json['statusCode']?.toString(),
      balanceAfterNgn: balAfterNgn,
      failureReason: json['failureReason']?.toString(),
      isCredit: typeRaw.isNotEmpty
          ? typeRaw == 'credit'
          : cat == TransactionCategory.funding,
      reference: (json['reference'] ?? '').toString(),
      meta: json['meta'] is Map
          ? Map<String, dynamic>.from(json['meta'] as Map)
          : const {},
    );
  }
}

enum CableProvider {
  dstv(
    apiId: '2',
    code: 'DSTV',
    label: 'DStv',
    assetPath: 'assets/icons/cable/dstv_360.png',
    accentColor: Color(0xFF0082C8),
    cardLabel: 'Smartcard Number',
    sampleCardNumber: '7024189021',
  ),
  gotv(
    apiId: '1',
    code: 'GOTV',
    label: 'GOtv',
    assetPath: 'assets/icons/cable/gotv_360.png',
    accentColor: Color(0xFF148A3B),
    cardLabel: 'IUC Number',
    sampleCardNumber: '2019483721',
  ),
  startimes(
    apiId: '3',
    code: 'STARTIMES',
    label: 'StarTimes',
    assetPath: 'assets/icons/cable/startimes_360.png',
    accentColor: Color(0xFFF26C0D),
    cardLabel: 'Smartcard / ICU Number',
    sampleCardNumber: '02145983012',
  );

  const CableProvider({
    required this.apiId,
    required this.code,
    required this.label,
    required this.assetPath,
    required this.accentColor,
    required this.cardLabel,
    required this.sampleCardNumber,
  });

  /// Standard BankAura / Nigerian VTU `cablename` ID (1=GOtv, 2=DStv, 3=StarTimes).
  final String apiId;
  final String code;
  final String label;
  final String assetPath;
  final Color accentColor;
  final String cardLabel;
  final String sampleCardNumber;

  static CableProvider fromQuery(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final p in CableProvider.values) {
      if (p.code.toLowerCase() == normalized ||
          p.label.toLowerCase() == normalized) {
        return p;
      }
    }
    return CableProvider.dstv;
  }
}

class UtilityPlan {
  const UtilityPlan({
    required this.id,
    required this.apiPlanId,
    required this.cableProvider,
    required this.provider,
    required this.name,
    required this.priceNgn,
    required this.duration,
    this.badge,
  });

  final String id;
  final String apiPlanId;
  final CableProvider cableProvider;
  final String provider;
  final String name;
  final int priceNgn;
  final String duration;
  final String? badge;
}

enum MeterType {
  prepaid(
    apiId: '1',
    label: 'Prepaid',
    title: 'Prepaid Meter',
    subtitle: 'Receive instant 20-digit electricity token units',
    badge: 'Instant Token',
  ),
  postpaid(
    apiId: '2',
    label: 'Postpaid',
    title: 'Postpaid Meter',
    subtitle: 'Pay monthly electricity bill balance',
  );

  const MeterType({
    required this.apiId,
    required this.label,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  /// Standard BankAura / Nigerian VTU `MeterType` ID (`1`=Prepaid, `2`=Postpaid).
  final String apiId;
  final String label;
  final String title;
  final String subtitle;
  final String? badge;
}

enum ElectricityDisco {
  kedco(
    apiId: '4',
    code: 'KEDCO',
    name: 'Kano Electric',
    coverage: 'Kano, Katsina & Jigawa',
    accentColor: Color(0xFF0B6E4F),
    sampleMeterNumber: '45012398761',
  ),
  ikedc(
    apiId: '1',
    code: 'IKEDC',
    name: 'Ikeja Electric',
    coverage: 'Lagos Mainland & Ikeja',
    accentColor: Color(0xFFE05A1E),
    sampleMeterNumber: '04192837465',
  ),
  ekedc(
    apiId: '2',
    code: 'EKEDC',
    name: 'Eko Electric',
    coverage: 'Lagos Island, Victoria Island & Apapa',
    accentColor: Color(0xFF1A56A8),
    sampleMeterNumber: '01029384756',
  ),
  aedc(
    apiId: '3',
    code: 'AEDC',
    name: 'Abuja Electric',
    coverage: 'FCT Abuja, Niger, Nasarawa & Kogi',
    accentColor: Color(0xFF1F7A4D),
    sampleMeterNumber: '14290837461',
  ),
  eedc(
    apiId: '5',
    code: 'EEDC',
    name: 'Enugu Electric',
    coverage: 'Abia, Anambra, Ebonyi, Enugu & Imo',
    accentColor: Color(0xFFB83227),
    sampleMeterNumber: '54120983746',
  ),
  phed(
    apiId: '6',
    code: 'PHED',
    name: 'Port Harcourt Electric',
    coverage: 'Rivers, Bayelsa, Akwa Ibom & Cross River',
    accentColor: Color(0xFF136F8A),
    sampleMeterNumber: '62019485732',
  ),
  ibedc(
    apiId: '7',
    code: 'IBEDC',
    name: 'Ibadan Electric',
    coverage: 'Oyo, Ogun, Osun & Kwara',
    accentColor: Color(0xFFD97706),
    sampleMeterNumber: '71029384651',
  ),
  kaedco(
    apiId: '8',
    code: 'KAEDCO',
    name: 'Kaduna Electric',
    coverage: 'Kaduna, Kebbi, Sokoto & Zamfara',
    accentColor: Color(0xFF2E7D32),
    sampleMeterNumber: '83019284756',
  ),
  jed(
    apiId: '9',
    code: 'JED',
    name: 'Jos Electric',
    coverage: 'Plateau, Bauchi, Benue & Gombe',
    accentColor: Color(0xFF7C3AED),
    sampleMeterNumber: '92018374650',
  ),
  bedc(
    apiId: '10',
    code: 'BEDC',
    name: 'Benin Electric',
    coverage: 'Edo, Delta, Ondo & Ekiti',
    accentColor: Color(0xFFC2410C),
    sampleMeterNumber: '45120983741',
  ),
  yedc(
    apiId: '11',
    code: 'YEDC',
    name: 'Yola Electric',
    coverage: 'Adamawa, Borno, Taraba & Yobe',
    accentColor: Color(0xFF0F766E),
    sampleMeterNumber: '31029485762',
  );

  const ElectricityDisco({
    required this.apiId,
    required this.code,
    required this.name,
    required this.coverage,
    required this.accentColor,
    required this.sampleMeterNumber,
  });

  /// Standard BankAura / Nigerian VTU `disco_name` numeric ID.
  final String apiId;
  final String code;
  final String name;
  final String coverage;
  final Color accentColor;
  final String sampleMeterNumber;
}

enum ExamBody {
  waec(
    apiName: 'WAEC',
    code: 'WAEC',
    title: 'WAEC Result Checker',
    subtitle: 'West African Examinations Council scratch card PIN',
    assetPath: 'assets/icons/exams/waec_360.png',
    unitPriceNgn: 3400,
    requiresProfileCode: false,
    accentColor: Color(0xFF133182),
    badge: 'Popular',
  ),
  neco(
    apiName: 'NECO',
    code: 'NECO',
    title: 'NECO Result Token',
    subtitle: 'National Examinations Council result checker token',
    assetPath: 'assets/icons/exams/neco_360.png',
    unitPriceNgn: 1200,
    requiresProfileCode: false,
    accentColor: Color(0xFF116E39),
  ),
  nabteb(
    apiName: 'NABTEB',
    code: 'NABTEB',
    title: 'NABTEB Result Checker',
    subtitle: 'National Business & Technical Examinations Board PIN',
    assetPath: 'assets/icons/exams/nabteb_360.png',
    unitPriceNgn: 950,
    requiresProfileCode: false,
    accentColor: Color(0xFF1E293B),
  ),
  nbais(
    apiName: 'NBAIS',
    code: 'NBAIS',
    title: 'NBAIS Result Checker',
    subtitle: 'National Board for Arabic & Islamic Studies PIN',
    assetPath: 'assets/icons/exams/nbais_360.png',
    unitPriceNgn: 1000,
    requiresProfileCode: false,
    accentColor: Color(0xFF065F46),
  ),
  jamb(
    apiName: 'JAMB',
    code: 'JAMB',
    title: 'JAMB e-PIN (UTME / DE)',
    subtitle: 'Requires your 10-digit JAMB Profile Code',
    assetPath: 'assets/icons/exams/jamb_360.png',
    unitPriceNgn: 7700,
    requiresProfileCode: true,
    accentColor: Color(0xFF066E3B),
    badge: 'Profile Code',
  );

  const ExamBody({
    required this.apiName,
    required this.code,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.unitPriceNgn,
    required this.requiresProfileCode,
    required this.accentColor,
    this.badge,
  });

  /// Standard BankAura / Nigerian VTU `exam_name` parameter.
  final String apiName;
  final String code;
  final String title;
  final String subtitle;
  final String assetPath;
  final int unitPriceNgn;
  final bool requiresProfileCode;
  final Color accentColor;
  final String? badge;
}

class VirtualBankAccount {
  const VirtualBankAccount({
    required this.id,
    required this.bankName,
    required this.shortCode,
    required this.accountNumber,
    required this.accountName,
    required this.feeNote,
    required this.accentColor,
    this.badge,
  });

  final String id;
  final String bankName;
  final String shortCode;
  final String accountNumber;
  final String accountName;
  final String feeNote;
  final Color accentColor;
  final String? badge;
}

enum FundingGateway {
  monnify(
    code: 'MONNIFY',
    title: 'Monnify Checkout',
    subtitle: 'Instant bank transfer, USSD & debit card',
    feeLabel: '1.5% (capped at ₦50)',
    badge: 'Recommended',
    accentColor: Color(0xFF0E7490),
  ),
  paystack(
    code: 'PAYSTACK',
    title: 'Paystack Card / USSD',
    subtitle: 'Visa, Mastercard, Verve & bank USSD',
    feeLabel: '1.5% + ₦100 (>₦2,500)',
    accentColor: Color(0xFF0284C7),
  ),
  manualTransfer(
    code: 'MANUAL',
    title: 'Manual Bank Deposit',
    subtitle: 'Send to Dynovas corporate account & notify support',
    feeLabel: '₦0 fee (manual review)',
    accentColor: Color(0xFF762B01),
  );

  const FundingGateway({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.feeLabel,
    required this.accentColor,
    this.badge,
  });

  final String code;
  final String title;
  final String subtitle;
  final String feeLabel;
  final Color accentColor;
  final String? badge;

  int previewFeeFor(int amountNgn) {
    if (amountNgn <= 0) return 0;
    switch (this) {
      case FundingGateway.monnify:
        final pct = (amountNgn * 0.015).round();
        return pct > 50 ? 50 : pct;
      case FundingGateway.paystack:
        final pct = (amountNgn * 0.015).round();
        return amountNgn >= 2500 ? pct + 100 : pct;
      case FundingGateway.manualTransfer:
        return 0;
    }
  }
}

class MockData {
  MockData._();

  static const int initialDemoBalanceNgn = 12500;

  static const List<int> airtimePresets = [100, 200, 500, 1000, 2000, 5000];

  static const List<int> fundingPresets = [
    1000,
    2000,
    5000,
    10000,
    25000,
    50000,
  ];

  static const List<VirtualBankAccount> virtualAccounts = [
    VirtualBankAccount(
      id: 'va_moniepoint',
      bankName: 'Moniepoint MFB',
      shortCode: 'MNP',
      accountNumber: '8094217653',
      accountName: 'Dynovas Data / Preview Account',
      feeNote: '₦50 flat settlement fee • Instant auto-credit',
      accentColor: Color(0xFF1D4ED8),
      badge: 'Fastest',
    ),
    VirtualBankAccount(
      id: 'va_wema',
      bankName: 'Wema Bank',
      shortCode: 'WEMA',
      accountNumber: '7821049365',
      accountName: 'Dynovas Data / Preview Account',
      feeNote: '₦50 flat settlement fee • Instant auto-credit',
      accentColor: Color(0xFF7E22CE),
      badge: 'Popular',
    ),
    VirtualBankAccount(
      id: 'va_palmpay',
      bankName: 'PalmPay',
      shortCode: 'PALM',
      accountNumber: '9041827364',
      accountName: 'Dynovas Data / Preview Account',
      feeNote: '1% capped at ₦50 • Instant auto-credit',
      accentColor: Color(0xFF6D28D9),
    ),
    VirtualBankAccount(
      id: 'va_sterling',
      bankName: 'Sterling Bank',
      shortCode: 'STR',
      accountNumber: '8492017356',
      accountName: 'Dynovas Data / Preview Account',
      feeNote: '₦50 flat settlement fee • Instant auto-credit',
      accentColor: Color(0xFFB91C1C),
    ),
  ];

  static const List<int> electricityPresets = [
    1000,
    2000,
    5000,
    10000,
    20000,
    50000,
  ];

  static const List<DataPlan> dataPlans = [
    // MTN — SME
    DataPlan(
      id: 'mtn_500mb_sme',
      network: TelecomNetwork.mtn,
      category: 'SME',
      volume: '500 MB',
      validity: '30 Days',
      priceNgn: 165,
    ),
    DataPlan(
      id: 'mtn_1gb_sme',
      network: TelecomNetwork.mtn,
      category: 'SME',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 295,
      badge: 'Popular',
    ),
    DataPlan(
      id: 'mtn_2gb_sme',
      network: TelecomNetwork.mtn,
      category: 'SME',
      volume: '2 GB',
      validity: '30 Days',
      priceNgn: 580,
    ),
    DataPlan(
      id: 'mtn_5gb_sme',
      network: TelecomNetwork.mtn,
      category: 'SME',
      volume: '5 GB',
      validity: '30 Days',
      priceNgn: 1450,
      badge: 'Best Value',
    ),
    // MTN — Corporate Gifting
    DataPlan(
      id: 'mtn_1gb_cg',
      network: TelecomNetwork.mtn,
      category: 'Corporate Gifting',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 310,
      badge: 'Popular',
    ),
    DataPlan(
      id: 'mtn_3gb_cg',
      network: TelecomNetwork.mtn,
      category: 'Corporate Gifting',
      volume: '3 GB',
      validity: '30 Days',
      priceNgn: 920,
    ),
    DataPlan(
      id: 'mtn_10gb_cg',
      network: TelecomNetwork.mtn,
      category: 'Corporate Gifting',
      volume: '10 GB',
      validity: '30 Days',
      priceNgn: 2850,
      badge: 'Best Value',
    ),
    // MTN — Direct Gifting
    DataPlan(
      id: 'mtn_3_5gb_direct',
      network: TelecomNetwork.mtn,
      category: 'Direct Gifting',
      volume: '3.5 GB',
      validity: '30 Days',
      priceNgn: 1500,
    ),
    DataPlan(
      id: 'mtn_15gb_direct',
      network: TelecomNetwork.mtn,
      category: 'Direct Gifting',
      volume: '15 GB',
      validity: '30 Days',
      priceNgn: 4900,
      badge: 'Popular',
    ),

    // Airtel — Corporate Gifting
    DataPlan(
      id: 'airtel_500mb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate Gifting',
      volume: '500 MB',
      validity: '30 Days',
      priceNgn: 160,
    ),
    DataPlan(
      id: 'airtel_1gb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate Gifting',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 290,
      badge: 'Popular',
    ),
    DataPlan(
      id: 'airtel_2gb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate Gifting',
      volume: '2 GB',
      validity: '30 Days',
      priceNgn: 575,
    ),
    DataPlan(
      id: 'airtel_5gb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate Gifting',
      volume: '5 GB',
      validity: '30 Days',
      priceNgn: 1420,
      badge: 'Best Value',
    ),
    // Airtel — Direct Gifting
    DataPlan(
      id: 'airtel_3gb_direct',
      network: TelecomNetwork.airtel,
      category: 'Direct Gifting',
      volume: '3 GB',
      validity: '30 Days',
      priceNgn: 1450,
    ),
    DataPlan(
      id: 'airtel_10gb_direct',
      network: TelecomNetwork.airtel,
      category: 'Direct Gifting',
      volume: '10 GB',
      validity: '30 Days',
      priceNgn: 3100,
      badge: 'Popular',
    ),

    // Glo — Corporate Gifting
    DataPlan(
      id: 'glo_1gb_cg',
      network: TelecomNetwork.glo,
      category: 'Corporate Gifting',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 270,
      badge: 'Popular',
    ),
    DataPlan(
      id: 'glo_2gb_cg',
      network: TelecomNetwork.glo,
      category: 'Corporate Gifting',
      volume: '2 GB',
      validity: '30 Days',
      priceNgn: 540,
    ),
    DataPlan(
      id: 'glo_5gb_cg',
      network: TelecomNetwork.glo,
      category: 'Corporate Gifting',
      volume: '5 GB',
      validity: '30 Days',
      priceNgn: 1350,
      badge: 'Best Value',
    ),
    // Glo — Direct Gifting
    DataPlan(
      id: 'glo_3_9gb_direct',
      network: TelecomNetwork.glo,
      category: 'Direct Gifting',
      volume: '3.9 GB',
      validity: '30 Days',
      priceNgn: 1000,
    ),
    DataPlan(
      id: 'glo_10gb_direct',
      network: TelecomNetwork.glo,
      category: 'Direct Gifting',
      volume: '10 GB',
      validity: '30 Days',
      priceNgn: 2650,
      badge: 'Popular',
    ),

    // 9mobile — Corporate Gifting
    DataPlan(
      id: '9mobile_1gb_cg',
      network: TelecomNetwork.nineMobile,
      category: 'Corporate Gifting',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 240,
      badge: 'Popular',
    ),
    DataPlan(
      id: '9mobile_2gb_cg',
      network: TelecomNetwork.nineMobile,
      category: 'Corporate Gifting',
      volume: '2 GB',
      validity: '30 Days',
      priceNgn: 480,
    ),
    DataPlan(
      id: '9mobile_5gb_cg',
      network: TelecomNetwork.nineMobile,
      category: 'Corporate Gifting',
      volume: '5 GB',
      validity: '30 Days',
      priceNgn: 1200,
      badge: 'Best Value',
    ),
    // 9mobile — Direct Gifting
    DataPlan(
      id: '9mobile_4_5gb_direct',
      network: TelecomNetwork.nineMobile,
      category: 'Direct Gifting',
      volume: '4.5 GB',
      validity: '30 Days',
      priceNgn: 1950,
    ),
  ];

  static const List<UtilityPlan> cablePlans = [
    // DStv (cablename = 2)
    UtilityPlan(
      id: 'dstv_padi',
      apiPlanId: '20',
      cableProvider: CableProvider.dstv,
      provider: 'DStv',
      name: 'DStv Padi',
      priceNgn: 3600,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'dstv_yanga',
      apiPlanId: '6',
      cableProvider: CableProvider.dstv,
      provider: 'DStv',
      name: 'DStv Yanga',
      priceNgn: 5100,
      duration: '1 Month',
      badge: 'Popular',
    ),
    UtilityPlan(
      id: 'dstv_confam',
      apiPlanId: '19',
      cableProvider: CableProvider.dstv,
      provider: 'DStv',
      name: 'DStv Confam',
      priceNgn: 9300,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'dstv_compact',
      apiPlanId: '7',
      cableProvider: CableProvider.dstv,
      provider: 'DStv',
      name: 'DStv Compact',
      priceNgn: 15700,
      duration: '1 Month',
      badge: 'Best Value',
    ),
    // GOtv (cablename = 1)
    UtilityPlan(
      id: 'gotv_smallie',
      apiPlanId: '34',
      cableProvider: CableProvider.gotv,
      provider: 'GOtv',
      name: 'GOtv Smallie',
      priceNgn: 1575,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'gotv_jinja',
      apiPlanId: '16',
      cableProvider: CableProvider.gotv,
      provider: 'GOtv',
      name: 'GOtv Jinja',
      priceNgn: 3300,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'gotv_jolli',
      apiPlanId: '17',
      cableProvider: CableProvider.gotv,
      provider: 'GOtv',
      name: 'GOtv Jolli',
      priceNgn: 4850,
      duration: '1 Month',
      badge: 'Popular',
    ),
    UtilityPlan(
      id: 'gotv_max',
      apiPlanId: '2',
      cableProvider: CableProvider.gotv,
      provider: 'GOtv',
      name: 'GOtv Max',
      priceNgn: 7200,
      duration: '1 Month',
      badge: 'Best Value',
    ),
    // StarTimes (cablename = 3)
    UtilityPlan(
      id: 'startimes_nova',
      apiPlanId: '14',
      cableProvider: CableProvider.startimes,
      provider: 'StarTimes',
      name: 'Nova Bouquet',
      priceNgn: 1900,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'startimes_basic',
      apiPlanId: '12',
      cableProvider: CableProvider.startimes,
      provider: 'StarTimes',
      name: 'Basic Bouquet',
      priceNgn: 3300,
      duration: '1 Month',
      badge: 'Popular',
    ),
    UtilityPlan(
      id: 'startimes_smart',
      apiPlanId: '13',
      cableProvider: CableProvider.startimes,
      provider: 'StarTimes',
      name: 'Smart Bouquet',
      priceNgn: 4200,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'startimes_classic',
      apiPlanId: '11',
      cableProvider: CableProvider.startimes,
      provider: 'StarTimes',
      name: 'Classic Bouquet',
      priceNgn: 5500,
      duration: '1 Month',
      badge: 'Best Value',
    ),
  ];

  static const List<String> electricityDiscos = [
    'KEDCO (Kano Electric)',
    'IKEDC (Ikeja Electric)',
    'EKEDC (Eko Electric)',
    'AEDC (Abuja Electric)',
    'IBEDC (Ibadan Electric)',
  ];

  static List<DemoTransaction> initialTransactions() {
    final now = DateTime.now();
    return [
      DemoTransaction(
        id: 'tx_001',
        title: 'MTN 2 GB SME Data',
        recipient: '0803 123 4567',
        provider: 'MTN',
        amountNgn: 580,
        category: TransactionCategory.data,
        timestamp: now.subtract(const Duration(hours: 2)),
        status: 'Successful',
        reference: 'DYN-20261220-001',
      ),
      DemoTransaction(
        id: 'tx_002',
        title: 'Airtel Airtime Top-Up',
        recipient: '0802 987 6543',
        provider: 'Airtel',
        amountNgn: 1000,
        category: TransactionCategory.airtime,
        timestamp: now.subtract(const Duration(hours: 9)),
        status: 'Successful',
        reference: 'DYN-20261220-002',
      ),
      DemoTransaction(
        id: 'tx_003',
        title: 'Bank Funding',
        recipient: 'Dynovas Wallet',
        provider: 'Moniepoint MFB',
        amountNgn: 15000,
        category: TransactionCategory.funding,
        timestamp: now.subtract(const Duration(days: 1, hours: 3)),
        status: 'Successful',
        reference: 'DYN-20261219-003',
      ),
      DemoTransaction(
        id: 'tx_004',
        title: 'GOtv Jolli Bouquet',
        recipient: 'IUC 7024189021',
        provider: 'GOtv',
        amountNgn: 4850,
        category: TransactionCategory.cable,
        timestamp: now.subtract(const Duration(days: 2)),
        status: 'Successful',
        reference: 'DYN-20261218-004',
      ),
    ];
  }
}
