import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import 'mock_data.dart';

class CatalogState {
  const CatalogState({
    required this.dataPlans,
    required this.cablePlans,
    required this.loadedFromBackend,
    this.loading = false,
  });

  final List<DataPlan> dataPlans;
  final List<UtilityPlan> cablePlans;
  final bool loadedFromBackend;
  final bool loading;

  CatalogState copyWith({
    List<DataPlan>? dataPlans,
    List<UtilityPlan>? cablePlans,
    bool? loadedFromBackend,
    bool? loading,
  }) {
    return CatalogState(
      dataPlans: dataPlans ?? this.dataPlans,
      cablePlans: cablePlans ?? this.cablePlans,
      loadedFromBackend: loadedFromBackend ?? this.loadedFromBackend,
      loading: loading ?? this.loading,
    );
  }
}

class CatalogNotifier extends StateNotifier<CatalogState> {
  CatalogNotifier(this._api)
    : super(
        const CatalogState(
          dataPlans: MockData.dataPlans,
          cablePlans: MockData.cablePlans,
          loadedFromBackend: false,
        ),
      );

  final ApiClient _api;

  static TelecomNetwork? _parseNetwork(String code) {
    switch (code.trim().toUpperCase()) {
      case 'MTN':
        return TelecomNetwork.mtn;
      case 'AIRTEL':
        return TelecomNetwork.airtel;
      case 'GLO':
        return TelecomNetwork.glo;
      case '9MOBILE':
        return TelecomNetwork.nineMobile;
      default:
        return null;
    }
  }

  static CableProvider? _parseCable(String code) {
    switch (code.trim().toUpperCase()) {
      case 'DSTV':
        return CableProvider.dstv;
      case 'GOTV':
        return CableProvider.gotv;
      case 'STARTIMES':
        return CableProvider.startimes;
      default:
        return null;
    }
  }

  /// Fetches live data & cable plan catalog from `GET /api/v1/catalog`.
  Future<void> syncFromBackend() async {
    if (_api.useMockMode) return;
    if (state.loading) return;
    state = state.copyWith(loading: true);
    try {
      final res = await _api.get('/catalog', auth: false);
      final data = res['data'] as Map<String, dynamic>;

      final parsedDataPlans = <DataPlan>[];
      final rawData = data['dataPlans'];
      if (rawData is List) {
        for (final item in rawData) {
          if (item is Map<String, dynamic>) {
            final net = _parseNetwork((item['providerCode'] ?? '').toString());
            if (net == null) continue;
            final priceRaw = item['priceNgn'];
            parsedDataPlans.add(
              DataPlan(
                id: (item['id'] ?? '').toString(),
                network: net,
                category: (item['category'] ?? 'SME').toString(),
                volume: (item['volume'] ?? item['name'] ?? '').toString(),
                validity: (item['duration'] ?? '30 Days').toString(),
                priceNgn: priceRaw is num ? priceRaw.round() : 0,
                badge: item['badge']?.toString(),
              ),
            );
          }
        }
      }

      final parsedCablePlans = <UtilityPlan>[];
      final rawCable = data['cablePlans'];
      if (rawCable is List) {
        for (final item in rawCable) {
          if (item is Map<String, dynamic>) {
            final provider = _parseCable(
              (item['providerCode'] ?? '').toString(),
            );
            if (provider == null) continue;
            final priceRaw = item['priceNgn'];
            parsedCablePlans.add(
              UtilityPlan(
                id: (item['id'] ?? '').toString(),
                apiPlanId: (item['apiPlanId'] ?? '').toString(),
                cableProvider: provider,
                provider: provider.label,
                name: (item['name'] ?? '').toString(),
                priceNgn: priceRaw is num ? priceRaw.round() : 0,
                duration: (item['duration'] ?? '1 Month').toString(),
                badge: item['badge']?.toString(),
              ),
            );
          }
        }
      }

      state = state.copyWith(
        dataPlans: parsedDataPlans.isNotEmpty
            ? parsedDataPlans
            : state.dataPlans,
        cablePlans: parsedCablePlans.isNotEmpty
            ? parsedCablePlans
            : state.cablePlans,
        loadedFromBackend: true,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }
}

final catalogProvider = StateNotifierProvider<CatalogNotifier, CatalogState>(
  (ref) => CatalogNotifier(ref.read(apiClientProvider)),
);
