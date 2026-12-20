import 'package:flutter/material.dart';

enum TelecomNetwork {
  mtn(
    code: 'MTN',
    label: 'MTN',
    accentColor: Color(0xFFFFC107),
    foregroundColor: Color(0xFF1F1D00),
    samplePrefixes: '0803, 0806, 0813, 0903',
  ),
  airtel(
    code: 'AIRTEL',
    label: 'Airtel',
    accentColor: Color(0xFFE53935),
    foregroundColor: Colors.white,
    samplePrefixes: '0802, 0808, 0812, 0902',
  ),
  glo(
    code: 'GLO',
    label: 'Glo',
    accentColor: Color(0xFF2E7D32),
    foregroundColor: Colors.white,
    samplePrefixes: '0805, 0807, 0815, 0905',
  ),
  nineMobile(
    code: '9MOBILE',
    label: '9mobile',
    accentColor: Color(0xFF00695C),
    foregroundColor: Colors.white,
    samplePrefixes: '0809, 0817, 0818, 0909',
  );

  const TelecomNetwork({
    required this.code,
    required this.label,
    required this.accentColor,
    required this.foregroundColor,
    required this.samplePrefixes,
  });

  final String code;
  final String label;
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

class UtilityPlan {
  const UtilityPlan({
    required this.id,
    required this.provider,
    required this.name,
    required this.priceNgn,
    required this.duration,
  });

  final String id;
  final String provider;
  final String name;
  final int priceNgn;
  final String duration;
}

class MockData {
  MockData._();

  static const int initialDemoBalanceNgn = 12500;

  static const List<int> airtimePresets = [100, 200, 500, 1000, 2000, 5000];

  static const List<DataPlan> dataPlans = [
    // MTN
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
    DataPlan(
      id: 'mtn_10gb_cg',
      network: TelecomNetwork.mtn,
      category: 'Corporate',
      volume: '10 GB',
      validity: '30 Days',
      priceNgn: 2850,
    ),
    DataPlan(
      id: 'mtn_15gb_direct',
      network: TelecomNetwork.mtn,
      category: 'Direct',
      volume: '15 GB',
      validity: '30 Days',
      priceNgn: 4900,
    ),

    // Airtel
    DataPlan(
      id: 'airtel_500mb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate',
      volume: '500 MB',
      validity: '30 Days',
      priceNgn: 160,
    ),
    DataPlan(
      id: 'airtel_1gb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 290,
      badge: 'Popular',
    ),
    DataPlan(
      id: 'airtel_2gb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate',
      volume: '2 GB',
      validity: '30 Days',
      priceNgn: 575,
    ),
    DataPlan(
      id: 'airtel_5gb_cg',
      network: TelecomNetwork.airtel,
      category: 'Corporate',
      volume: '5 GB',
      validity: '30 Days',
      priceNgn: 1420,
      badge: 'Best Value',
    ),
    DataPlan(
      id: 'airtel_10gb_direct',
      network: TelecomNetwork.airtel,
      category: 'Direct',
      volume: '10 GB',
      validity: '30 Days',
      priceNgn: 3100,
    ),

    // Glo
    DataPlan(
      id: 'glo_1gb_cg',
      network: TelecomNetwork.glo,
      category: 'Corporate',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 270,
      badge: 'Popular',
    ),
    DataPlan(
      id: 'glo_2gb_cg',
      network: TelecomNetwork.glo,
      category: 'Corporate',
      volume: '2 GB',
      validity: '30 Days',
      priceNgn: 540,
    ),
    DataPlan(
      id: 'glo_5gb_cg',
      network: TelecomNetwork.glo,
      category: 'Corporate',
      volume: '5 GB',
      validity: '30 Days',
      priceNgn: 1350,
      badge: 'Best Value',
    ),
    DataPlan(
      id: 'glo_10gb_direct',
      network: TelecomNetwork.glo,
      category: 'Direct',
      volume: '10 GB',
      validity: '30 Days',
      priceNgn: 2650,
    ),

    // 9mobile
    DataPlan(
      id: '9mobile_1gb_cg',
      network: TelecomNetwork.nineMobile,
      category: 'Corporate',
      volume: '1 GB',
      validity: '30 Days',
      priceNgn: 240,
      badge: 'Popular',
    ),
    DataPlan(
      id: '9mobile_2gb_cg',
      network: TelecomNetwork.nineMobile,
      category: 'Corporate',
      volume: '2 GB',
      validity: '30 Days',
      priceNgn: 480,
    ),
    DataPlan(
      id: '9mobile_5gb_cg',
      network: TelecomNetwork.nineMobile,
      category: 'Corporate',
      volume: '5 GB',
      validity: '30 Days',
      priceNgn: 1200,
    ),
  ];

  static const List<UtilityPlan> cablePlans = [
    UtilityPlan(
      id: 'dstv_padi',
      provider: 'DStv',
      name: 'DStv Padi',
      priceNgn: 3600,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'dstv_yanga',
      provider: 'DStv',
      name: 'DStv Yanga',
      priceNgn: 5100,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'gotv_jolli',
      provider: 'GOtv',
      name: 'GOtv Jolli',
      priceNgn: 4850,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'gotv_max',
      provider: 'GOtv',
      name: 'GOtv Max',
      priceNgn: 7200,
      duration: '1 Month',
    ),
    UtilityPlan(
      id: 'startimes_basic',
      provider: 'Startimes',
      name: 'Startimes Basic',
      priceNgn: 3300,
      duration: '1 Month',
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
