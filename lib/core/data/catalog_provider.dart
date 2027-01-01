import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import 'mock_data.dart';

class VoiceBundlePlan {
  const VoiceBundlePlan({
    required this.id,
    required this.providerCode,
    required this.category,
    required this.name,
    required this.duration,
    required this.priceNgn,
  });

  final String id;
  final String providerCode; // SMILE, KIRANI, ALPHA
  final String category;
  final String name;
  final String duration;
  final int priceNgn;
}

class PromoBannerItem {
  const PromoBannerItem({
    required this.id,
    required this.headline,
    required this.subtitle,
    required this.ctaLabel,
    required this.actionType,
    required this.actionValue,
    this.imageUrl,
    this.iconName = 'campaign',
    this.gradientStart = '#250D01',
    this.gradientEnd = '#762B01',
  });

  final String id;
  final String headline;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String actionType; // 'route' | 'whatsapp' | 'url'
  final String actionValue;
  final String iconName;
  final String gradientStart;
  final String gradientEnd;
}

class CatalogState {
  const CatalogState({
    required this.dataPlans,
    required this.cablePlans,
    this.voiceBundlePlans = const [],
    this.virtualSimPlans = const [],
    this.promoBanners = const [],
    required this.loadedFromBackend,
    this.loading = false,
  });

  final List<DataPlan> dataPlans;
  final List<UtilityPlan> cablePlans;
  final List<VoiceBundlePlan> voiceBundlePlans;
  final List<VoiceBundlePlan> virtualSimPlans;
  final List<PromoBannerItem> promoBanners;
  final bool loadedFromBackend;
  final bool loading;

  CatalogState copyWith({
    List<DataPlan>? dataPlans,
    List<UtilityPlan>? cablePlans,
    List<VoiceBundlePlan>? voiceBundlePlans,
    List<VoiceBundlePlan>? virtualSimPlans,
    List<PromoBannerItem>? promoBanners,
    bool? loadedFromBackend,
    bool? loading,
  }) {
    return CatalogState(
      dataPlans: dataPlans ?? this.dataPlans,
      cablePlans: cablePlans ?? this.cablePlans,
      voiceBundlePlans: voiceBundlePlans ?? this.voiceBundlePlans,
      virtualSimPlans: virtualSimPlans ?? this.virtualSimPlans,
      promoBanners: promoBanners ?? this.promoBanners,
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

      final parsedBanners = <PromoBannerItem>[];
      final rawBanners = data['promoBanners'];
      if (rawBanners is List) {
        for (final item in rawBanners) {
          if (item is Map<String, dynamic>) {
            final actionVal = (item['actionValue'] ?? '').toString().trim();
            if (actionVal.isEmpty) continue;
            final img = item['imageUrl']?.toString().trim();
            parsedBanners.add(
              PromoBannerItem(
                id: (item['id'] ?? '').toString(),
                headline: (item['headline'] ?? '').toString(),
                subtitle: (item['subtitle'] ?? '').toString(),
                ctaLabel: (item['ctaLabel'] ?? '').toString(),
                imageUrl: (img != null && img.isNotEmpty) ? img : null,
                actionType: (item['actionType'] ?? 'route').toString(),
                actionValue: actionVal,
                iconName: (item['iconName'] ?? 'campaign').toString(),
                gradientStart: (item['gradientStart'] ?? '#250D01').toString(),
                gradientEnd: (item['gradientEnd'] ?? '#762B01').toString(),
              ),
            );
          }
        }
      }

      final parsedVoiceBundles = <VoiceBundlePlan>[];
      final rawVoice = data['voiceBundlePlans'];
      if (rawVoice is List) {
        for (final item in rawVoice) {
          if (item is Map<String, dynamic>) {
            final priceRaw = item['priceNgn'];
            parsedVoiceBundles.add(
              VoiceBundlePlan(
                id: (item['id'] ?? '').toString(),
                providerCode: (item['providerCode'] ?? 'KIRANI')
                    .toString()
                    .toUpperCase(),
                category: (item['category'] ?? 'Voice & Internet').toString(),
                name: (item['name'] ?? '').toString(),
                duration: (item['duration'] ?? '30 Days').toString(),
                priceNgn: priceRaw is num ? priceRaw.round() : 0,
              ),
            );
          }
        }
      }

      final parsedVirtualSims = <VoiceBundlePlan>[];
      final rawSims = data['virtualSimPlans'];
      if (rawSims is List) {
        for (final item in rawSims) {
          if (item is Map<String, dynamic>) {
            final priceRaw = item['priceNgn'];
            parsedVirtualSims.add(
              VoiceBundlePlan(
                id: (item['id'] ?? '').toString(),
                providerCode: (item['providerCode'] ?? 'RATEL')
                    .toString()
                    .toUpperCase(),
                category: (item['volume'] ?? item['category'] ?? 'Virtual SIM')
                    .toString(),
                name: (item['name'] ?? '').toString(),
                duration: (item['duration'] ?? 'Instant Delivery').toString(),
                priceNgn: priceRaw is num ? priceRaw.round() : 0,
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
        voiceBundlePlans: parsedVoiceBundles,
        virtualSimPlans: parsedVirtualSims,
        promoBanners: parsedBanners,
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
