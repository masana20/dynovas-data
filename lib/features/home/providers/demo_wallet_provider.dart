import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/models/app_notification.dart';
import '../../notifications/providers/notifications_provider.dart';

class DemoWalletState {
  const DemoWalletState({
    required this.balanceNgn,
    required this.balanceHidden,
    required this.transactions,
    this.virtualAccounts = const [],
    this.loading = false,
  });

  final int balanceNgn;
  final bool balanceHidden;
  final List<DemoTransaction> transactions;
  final List<VirtualBankAccount> virtualAccounts;
  final bool loading;

  List<VirtualBankAccount> get effectiveVirtualAccounts => virtualAccounts;

  DemoWalletState copyWith({
    int? balanceNgn,
    bool? balanceHidden,
    List<DemoTransaction>? transactions,
    List<VirtualBankAccount>? virtualAccounts,
    bool? loading,
  }) {
    return DemoWalletState(
      balanceNgn: balanceNgn ?? this.balanceNgn,
      balanceHidden: balanceHidden ?? this.balanceHidden,
      transactions: transactions ?? this.transactions,
      virtualAccounts: virtualAccounts ?? this.virtualAccounts,
      loading: loading ?? this.loading,
    );
  }
}

class CableVerifyInfo {
  const CableVerifyInfo({
    required this.customerName,
    this.currentBouquet,
    this.dueDate,
  });

  final String customerName;
  final String? currentBouquet;
  final String? dueDate;
}

class MeterVerifyInfo {
  const MeterVerifyInfo({
    required this.customerName,
    required this.address,
    required this.meterType,
  });

  final String customerName;
  final String address;
  final String meterType;
}

class DataFallbackOption {
  const DataFallbackOption({
    required this.provider,
    required this.planId,
    required this.planName,
    required this.originalPriceNgn,
    required this.fallbackPriceNgn,
    required this.message,
  });

  final String provider;
  final String planId;
  final String planName;
  final double originalPriceNgn;
  final double fallbackPriceNgn;
  final String message;

  static DataFallbackOption? fromJson(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    if (raw['available'] != true) return null;
    final fbPrice = (raw['fallbackPriceNgn'] as num?)?.toDouble() ?? 0;
    if (fbPrice <= 0) return null;
    return DataFallbackOption(
      provider: (raw['provider'] ?? 'bankaura').toString(),
      planId: (raw['planId'] ?? '').toString(),
      planName: (raw['planName'] ?? 'Data Plan').toString(),
      originalPriceNgn: (raw['originalPriceNgn'] as num?)?.toDouble() ?? 0,
      fallbackPriceNgn: fbPrice,
      message:
          (raw['message'] ??
                  'This cheaper option is not available right now. Would you like to buy via our alternative route at ₦${fbPrice.toStringAsFixed(0)} instead?')
              .toString(),
    );
  }
}

class DemoWalletNotifier extends StateNotifier<DemoWalletState> {
  DemoWalletNotifier(this._ref, this._api)
    : super(
        DemoWalletState(
          balanceNgn: _api.useMockMode ? MockData.initialDemoBalanceNgn : 0,
          balanceHidden: false,
          transactions: _api.useMockMode
              ? MockData.initialTransactions()
              : const [],
          virtualAccounts: _api.useMockMode
              ? MockData.virtualAccounts
              : const [],
        ),
      );

  final Ref _ref;
  final ApiClient _api;
  int _seq = 100;

  bool get isLiveApi => !_api.useMockMode;

  String _makeIdempotencyKey(String prefix) {
    _seq += 1;
    return 'mob_${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_seq';
  }

  Map<String, String> _authHeaders(
    TransactionAuthCredential cred,
    String idempotencyKey,
  ) {
    return {
      'Idempotency-Key': idempotencyKey,
      if (cred.biometricToken != null && cred.biometricToken!.isNotEmpty)
        'x-biometric-token': cred.biometricToken!,
    };
  }

  Map<String, dynamic> _authBody(TransactionAuthCredential cred) {
    if (cred.pin != null && cred.pin!.length == 4) {
      return {'transactionPin': cred.pin};
    }
    return const {};
  }

  NotificationCategory _mapNotifCategory(TransactionCategory category) {
    switch (category) {
      case TransactionCategory.data:
        return NotificationCategory.data;
      case TransactionCategory.airtime:
        return NotificationCategory.airtime;
      case TransactionCategory.cable:
        return NotificationCategory.cable;
      case TransactionCategory.electricity:
        return NotificationCategory.electricity;
      case TransactionCategory.exam:
        return NotificationCategory.exam;
      case TransactionCategory.identity:
        return NotificationCategory.security;
      case TransactionCategory.funding:
        return NotificationCategory.wallet;
    }
  }

  void toggleBalanceVisibility() {
    state = state.copyWith(balanceHidden: !state.balanceHidden);
  }

  /// Hydrates real wallet balance, dedicated virtual accounts, and transactions
  /// from `GET /wallet` and `GET /transactions`.
  Future<void> syncFromBackend() async {
    if (!isLiveApi) return;
    if (!_ref.read(authProvider).isAuthenticated) return;

    state = state.copyWith(loading: true);
    try {
      final results = await Future.wait([
        _api.get('/wallet'),
        _api.get('/transactions', query: {'limit': '50'}),
      ]);

      final walletData = results[0]['data'] as Map<String, dynamic>;
      final txData = results[1]['data'] as Map<String, dynamic>;

      final balanceRaw = walletData['balanceNgn'];
      final balanceNgn = balanceRaw is num ? balanceRaw.round() : 0;

      final liveUser = AuthUser.fromApiJson({
        'virtualAccounts': walletData['virtualAccounts'],
      });

      final rawTxList = txData['transactions'];
      final transactions = <DemoTransaction>[];
      if (rawTxList is List) {
        for (final item in rawTxList) {
          if (item is Map<String, dynamic>) {
            transactions.add(DemoTransaction.fromApiJson(item));
          }
        }
      }

      state = state.copyWith(
        balanceNgn: balanceNgn,
        virtualAccounts: liveUser.virtualAccounts,
        transactions: transactions,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }

  DemoTransaction _applyBackendTxResult(Map<String, dynamic> res) {
    final data = res['data'] as Map<String, dynamic>;
    final tx = DemoTransaction.fromApiJson(
      data['transaction'] as Map<String, dynamic>,
    );
    final balRaw = data['walletBalanceNgn'];
    final newBalance = balRaw is num ? balRaw.round() : state.balanceNgn;

    final updatedList = [
      tx,
      ...state.transactions.where((item) => item.id != tx.id),
    ];
    state = state.copyWith(balanceNgn: newBalance, transactions: updatedList);

    // Refresh server notifications inbox asynchronously
    _ref.read(notificationsProvider.notifier).syncFromBackend();
    return tx;
  }

  Future<DemoTransaction> fundWalletPreview({
    required int amountNgn,
    required String title,
    required String provider,
    required String gateway,
  }) async {
    if (!isLiveApi) {
      return recordDemoFunding(amountNgn, title: title, provider: provider);
    }

    final res = await _api.post(
      '/wallet/fund/preview',
      body: {
        'amountNgn': amountNgn,
        'provider': provider,
        'gateway': gateway,
        'idempotencyKey': _makeIdempotencyKey('fund'),
      },
    );
    return _applyBackendTxResult(res);
  }

  Future<({DemoTransaction transaction, DataFallbackOption? fallbackOption})>
  purchaseDataWithFallback({
    required DataPlan plan,
    required String phone,
    required TransactionAuthCredential authCred,
    bool useFallbackProvider = false,
  }) async {
    if (!isLiveApi) {
      final tx = recordDemoPurchase(
        title: '${plan.network.label} ${plan.volume} ${plan.category} Data',
        recipient: phone,
        provider: plan.network.label,
        amountNgn: plan.priceNgn,
        category: TransactionCategory.data,
      );
      return (transaction: tx, fallbackOption: null);
    }

    final idemKey = _makeIdempotencyKey(
      useFallbackProvider ? 'datafb' : 'data',
    );
    final res = await _api.post(
      '/vtu/data',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {
        'planId': plan.id,
        'phone': phone,
        'portedNumber': true,
        if (useFallbackProvider) 'useFallbackProvider': true,
        ..._authBody(authCred),
      },
    );
    final data = res['data'] as Map<String, dynamic>?;
    final fallbackOption = DataFallbackOption.fromJson(data?['fallbackOption']);
    final tx = _applyBackendTxResult(res);
    return (transaction: tx, fallbackOption: fallbackOption);
  }

  Future<DemoTransaction> purchaseData({
    required DataPlan plan,
    required String phone,
    required TransactionAuthCredential authCred,
    bool useFallbackProvider = false,
  }) async {
    final res = await purchaseDataWithFallback(
      plan: plan,
      phone: phone,
      authCred: authCred,
      useFallbackProvider: useFallbackProvider,
    );
    return res.transaction;
  }

  Future<DemoTransaction> purchaseAirtime({
    required TelecomNetwork network,
    required String phone,
    required int amountNgn,
    required TransactionAuthCredential authCred,
  }) async {
    if (!isLiveApi) {
      return recordDemoPurchase(
        title: '${network.label} Airtime Top-Up',
        recipient: phone,
        provider: network.label,
        amountNgn: amountNgn,
        category: TransactionCategory.airtime,
      );
    }

    final idemKey = _makeIdempotencyKey('airtime');
    final res = await _api.post(
      '/vtu/airtime',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {
        'network': network.code,
        'phone': phone,
        'amountNgn': amountNgn,
        'portedNumber': true,
        ..._authBody(authCred),
      },
    );
    return _applyBackendTxResult(res);
  }

  Future<DemoTransaction> purchaseVoiceBundle({
    required String planId,
    required String planName,
    required String providerCode,
    required int priceNgn,
    required String phone,
    String accountType = 'PhoneNumber',
    required TransactionAuthCredential authCred,
  }) async {
    if (!isLiveApi) {
      return recordDemoPurchase(
        title: planName,
        recipient: phone,
        provider: providerCode,
        amountNgn: priceNgn,
        category: providerCode == 'SMILE'
            ? TransactionCategory.data
            : TransactionCategory.airtime,
      );
    }

    final idemKey = _makeIdempotencyKey('vb');
    final res = await _api.post(
      '/vtu/voice-bundle',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {
        'planId': planId,
        'phone': phone,
        if (providerCode == 'SMILE') 'accountType': accountType,
        ..._authBody(authCred),
      },
    );
    return _applyBackendTxResult(res);
  }

  Future<DemoTransaction> purchaseVirtualSim({
    required String planId,
    required String planName,
    required String providerCode,
    required int priceNgn,
    required TransactionAuthCredential authCred,
  }) async {
    if (!isLiveApi) {
      return recordDemoPurchase(
        title: planName,
        recipient: 'Virtual SIM',
        provider: providerCode,
        amountNgn: priceNgn,
        category: TransactionCategory.data,
      );
    }

    final idemKey = _makeIdempotencyKey('vsim');
    final res = await _api.post(
      '/vtu/virtual-sim',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {'planId': planId, ..._authBody(authCred)},
    );
    return _applyBackendTxResult(res);
  }

  Future<DemoTransaction> purchaseRatelCaller({
    required String phone,
    required int amountNgn,
    required TransactionAuthCredential authCred,
  }) async {
    if (!isLiveApi) {
      return recordDemoPurchase(
        title: 'Ratel Caller ₦$amountNgn',
        recipient: phone,
        provider: 'RATEL',
        amountNgn: amountNgn,
        category: TransactionCategory.airtime,
      );
    }

    final idemKey = _makeIdempotencyKey('ratel');
    final res = await _api.post(
      '/vtu/ratel-caller',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {'phone': phone, 'amountNgn': amountNgn, ..._authBody(authCred)},
    );
    return _applyBackendTxResult(res);
  }

  Future<CableVerifyInfo> verifyCable({
    required CableProvider provider,
    required String smartcardNumber,
  }) async {
    if (!isLiveApi) {
      return CableVerifyInfo(
        customerName: 'Dynovas Preview Subscriber (${provider.label})',
      );
    }
    final res = await _api.post(
      '/vtu/cable/verify',
      body: {'provider': provider.code, 'smartcardNumber': smartcardNumber},
    );
    final data = res['data'] as Map<String, dynamic>;
    return CableVerifyInfo(
      customerName: (data['customerName'] ?? 'Verified Subscriber').toString(),
      currentBouquet: data['currentBouquet']?.toString(),
      dueDate: data['dueDate']?.toString(),
    );
  }

  Future<DemoTransaction> purchaseCable({
    required UtilityPlan plan,
    required String smartcardNumber,
    required String customerPhone,
    String? customerName,
    required TransactionAuthCredential authCred,
  }) async {
    if (!isLiveApi) {
      return recordDemoPurchase(
        title: plan.name,
        recipient: '${plan.cableProvider.label} • $smartcardNumber',
        provider: plan.cableProvider.label,
        amountNgn: plan.priceNgn,
        category: TransactionCategory.cable,
      );
    }

    final idemKey = _makeIdempotencyKey('cable');
    final res = await _api.post(
      '/vtu/cable',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {
        'planId': plan.id,
        'smartcardNumber': smartcardNumber,
        'customerPhone': customerPhone,
        if (customerName != null && customerName.isNotEmpty)
          'customerName': customerName,
        ..._authBody(authCred),
      },
    );
    return _applyBackendTxResult(res);
  }

  Future<MeterVerifyInfo> verifyMeter({
    required ElectricityDisco disco,
    required String meterNumber,
    required MeterType meterType,
  }) async {
    if (!isLiveApi) {
      return MeterVerifyInfo(
        customerName: 'Dynovas Preview Customer (${disco.code})',
        address: '${disco.coverage} • ${meterType.label}',
        meterType: meterType.label,
      );
    }

    final res = await _api.post(
      '/vtu/electricity/verify',
      body: {
        'discoCode': disco.code,
        'meterNumber': meterNumber,
        'meterType': meterType == MeterType.prepaid ? 'PREPAID' : 'POSTPAID',
      },
    );
    final data = res['data'] as Map<String, dynamic>;
    return MeterVerifyInfo(
      customerName: (data['customerName'] ?? 'Verified Meter').toString(),
      address: (data['address'] ?? disco.coverage).toString(),
      meterType: (data['meterType'] ?? meterType.label).toString(),
    );
  }

  Future<DemoTransaction> purchaseElectricity({
    required ElectricityDisco disco,
    required String meterNumber,
    required MeterType meterType,
    required int amountNgn,
    required String customerPhone,
    String? customerName,
    required TransactionAuthCredential authCred,
  }) async {
    if (!isLiveApi) {
      return recordDemoPurchase(
        title: '${disco.code} ${meterType.label} Electricity',
        recipient: 'Meter $meterNumber • $customerPhone',
        provider: disco.code,
        amountNgn: amountNgn,
        category: TransactionCategory.electricity,
      );
    }

    final idemKey = _makeIdempotencyKey('power');
    final res = await _api.post(
      '/vtu/electricity',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {
        'discoCode': disco.code,
        'meterNumber': meterNumber,
        'meterType': meterType == MeterType.prepaid ? 'PREPAID' : 'POSTPAID',
        'amountNgn': amountNgn,
        'customerPhone': customerPhone,
        if (customerName != null && customerName.isNotEmpty)
          'customerName': customerName,
        ..._authBody(authCred),
      },
    );
    return _applyBackendTxResult(res);
  }

  Future<String> verifyJambProfile(String profileCode) async {
    if (!isLiveApi) {
      return 'Dynovas Preview Candidate (UTME)';
    }
    final res = await _api.post(
      '/vtu/exam/verify-jamb',
      body: {'profileCode': profileCode},
    );
    final data = res['data'] as Map<String, dynamic>;
    return (data['candidateName'] ?? 'Verified JAMB Candidate').toString();
  }

  Future<DemoTransaction> purchaseExamPin({
    required ExamBody exam,
    required int quantity,
    String? profileCode,
    required TransactionAuthCredential authCred,
  }) async {
    final qtyLabel = quantity == 1 ? '1 PIN' : '$quantity PINs';
    final recipient = exam.requiresProfileCode
        ? 'Profile ${profileCode ?? ''}'
        : '${exam.code} • $qtyLabel';

    if (!isLiveApi) {
      return recordDemoPurchase(
        title: '${exam.title} ($qtyLabel)',
        recipient: recipient,
        provider: exam.code,
        amountNgn: exam.unitPriceNgn * quantity,
        category: TransactionCategory.exam,
      );
    }

    final idemKey = _makeIdempotencyKey('exam');
    final res = await _api.post(
      '/vtu/exam',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {
        'examCode': exam.code,
        'quantity': quantity,
        if (profileCode != null && profileCode.trim().length == 10)
          'profileCode': profileCode.trim(),
        ..._authBody(authCred),
      },
    );
    return _applyBackendTxResult(res);
  }

  /// Calls `POST /identity/verify` (or returns a preview verification in mock mode)
  /// and returns the raw `data` envelope containing `transaction`, `verification`,
  /// `availableSlips`, and `walletBalanceNgn`.
  Future<Map<String, dynamic>> verifyIdentity({
    required String planId,
    required String serviceName,
    required String providerCode,
    required int priceNgn,
    required String identifier,
    String? firstname,
    String? lastname,
    String? dob,
    required String reason,
    required TransactionAuthCredential authCred,
  }) async {
    if (!isLiveApi) {
      final tx = recordDemoPurchase(
        title: serviceName,
        recipient: identifier,
        provider: providerCode,
        amountNgn: priceNgn,
        category: TransactionCategory.identity,
      );
      final isNin = providerCode.toUpperCase() == 'NIN';
      return {
        'transaction': tx,
        'verification': <String, dynamic>{
          'id': 9001,
          'status': 'verified',
          'nin': isNin ? identifier : null,
          'bvn': providerCode.toUpperCase() == 'BVN' ? identifier : null,
          'firstname': (firstname != null && firstname.trim().isNotEmpty)
              ? firstname.trim().toUpperCase()
              : 'AUWAL',
          'lastname': (lastname != null && lastname.trim().isNotEmpty)
              ? lastname.trim().toUpperCase()
              : 'SADIQ',
          'birthdate': (dob != null && dob.trim().isNotEmpty)
              ? dob.trim()
              : '1994-05-12',
          'gender': 'Male',
          'state_of_origin': 'Kano',
        }..removeWhere((_, v) => v == null),
        'availableSlips': isNin
            ? [
                {'code': 'regular_slip', 'label': 'Regular NIN Slip (PDF)'},
                {'code': 'standard_slip', 'label': 'Standard NIN Slip (PDF)'},
                {'code': 'premium_slip', 'label': 'Premium NIN Slip (PDF)'},
              ]
            : [
                {'code': 'report', 'label': 'Verification Report (PDF)'},
              ],
        'walletBalanceNgn': state.balanceNgn,
      };
    }

    final idemKey = _makeIdempotencyKey('idv');
    final res = await _api.post(
      '/identity/verify',
      extraHeaders: _authHeaders(authCred, idemKey),
      body: {
        'planId': planId,
        'identifier': identifier.trim(),
        if (firstname != null && firstname.trim().isNotEmpty)
          'firstname': firstname.trim(),
        if (lastname != null && lastname.trim().isNotEmpty)
          'lastname': lastname.trim(),
        if (dob != null && dob.trim().isNotEmpty) 'dob': dob.trim(),
        'consentObtained': true,
        'consentMethod': 'online_checkbox',
        'reason': reason,
        ..._authBody(authCred),
      },
    );

    final tx = _applyBackendTxResult(res);
    final data = Map<String, dynamic>.from(res['data'] as Map);
    data['transaction'] = tx;
    return data;
  }

  DemoTransaction recordDemoPurchase({
    required String title,
    required String recipient,
    required String provider,
    required int amountNgn,
    required TransactionCategory category,
  }) {
    _seq += 1;
    final now = DateTime.now();
    final tx = DemoTransaction(
      id: 'tx_demo_$_seq',
      title: title,
      recipient: recipient,
      provider: provider,
      amountNgn: amountNgn,
      category: category,
      timestamp: now,
      status: 'Successful',
      reference:
          'DYN-DEMO-${now.millisecondsSinceEpoch.toString().substring(7)}',
    );
    final updatedBalance = (state.balanceNgn - amountNgn).clamp(0, 999999999);
    state = state.copyWith(
      balanceNgn: updatedBalance,
      transactions: [tx, ...state.transactions],
    );
    _ref
        .read(notificationsProvider.notifier)
        .sendPushAndRecord(
          title: '$title Successful',
          body:
              '${DynovasFormatters.ngn(amountNgn)} for $recipient (${tx.reference}). Tap to view receipt.',
          category: _mapNotifCategory(category),
          target: NotificationRouteTarget(
            route: '/transactions',
            transactionId: tx.id,
          ),
        );
    return tx;
  }

  DemoTransaction recordDemoFunding(
    int amountNgn, {
    String title = 'Wallet Funding (Preview)',
    String provider = 'Preview Credit',
  }) {
    _seq += 1;
    final now = DateTime.now();
    final tx = DemoTransaction(
      id: 'tx_fund_$_seq',
      title: title,
      recipient: 'Dynovas Wallet',
      provider: provider,
      amountNgn: amountNgn,
      category: TransactionCategory.funding,
      timestamp: now,
      status: 'Successful',
      reference:
          'DYN-FUND-${now.millisecondsSinceEpoch.toString().substring(7)}',
    );
    state = state.copyWith(
      balanceNgn: state.balanceNgn + amountNgn,
      transactions: [tx, ...state.transactions],
    );
    _ref
        .read(notificationsProvider.notifier)
        .sendPushAndRecord(
          title: 'Wallet Credited (${DynovasFormatters.ngn(amountNgn)})',
          body: '$title via $provider. Tap to view receipt.',
          category: NotificationCategory.wallet,
          target: NotificationRouteTarget(
            route: '/transactions',
            transactionId: tx.id,
          ),
        );
    return tx;
  }

  void resetDemoData() {
    state = DemoWalletState(
      balanceNgn: _api.useMockMode ? MockData.initialDemoBalanceNgn : 0,
      balanceHidden: false,
      transactions: _api.useMockMode
          ? MockData.initialTransactions()
          : const [],
    );
  }
}

final demoWalletProvider =
    StateNotifierProvider<DemoWalletNotifier, DemoWalletState>(
      (ref) => DemoWalletNotifier(ref, ref.read(apiClientProvider)),
    );
