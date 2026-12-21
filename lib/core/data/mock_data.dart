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

enum TransactionCategory { data, airtime, cable, electricity, funding }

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

class MockData {
  MockData._();

  static const int initialDemoBalanceNgn = 12500;

  static const List<int> airtimePresets = [100, 200, 500, 1000, 2000, 5000];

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
        status: 'Preview',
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
        status: 'Preview',
        reference: 'DYN-20261220-002',
      ),
      DemoTransaction(
        id: 'tx_003',
        title: 'Wallet Demo Credit',
        recipient: 'Dynovas Wallet',
        provider: 'Bank Transfer',
        amountNgn: 15000,
        category: TransactionCategory.funding,
        timestamp: now.subtract(const Duration(days: 1, hours: 3)),
        status: 'Preview',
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
        status: 'Preview',
        reference: 'DYN-20261218-004',
      ),
    ];
  }
}
