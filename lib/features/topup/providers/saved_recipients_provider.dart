import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/utils/formatters.dart';
import '../../home/providers/demo_wallet_provider.dart';

class SavedRecipient {
  const SavedRecipient({
    required this.phone,
    required this.networkCode,
    required this.lastService,
    required this.lastUsedAt,
    this.label,
    this.useCount = 1,
  });

  final String phone;
  final String networkCode;
  final String lastService;
  final DateTime lastUsedAt;
  final String? label;
  final int useCount;

  TelecomNetwork get network {
    final upper = networkCode.toUpperCase();
    for (final n in TelecomNetwork.values) {
      if (n.code == upper) return n;
    }
    return detectNigerianNetwork(phone) ?? TelecomNetwork.mtn;
  }

  String? get cleanLabel {
    final v = label?.trim();
    return (v != null && v.isNotEmpty) ? v : null;
  }

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'networkCode': networkCode,
    'lastService': lastService,
    'lastUsedAt': lastUsedAt.toIso8601String(),
    if (cleanLabel != null) 'label': cleanLabel,
    'useCount': useCount,
  };

  factory SavedRecipient.fromJson(Map<String, dynamic> json) {
    final rawPhone = (json['phone'] ?? '').toString();
    final local = DynovasFormatters.toLocalNigerianPhone(rawPhone);
    final rawNet = (json['networkCode'] ?? '').toString().toUpperCase();
    final parsedDate =
        DateTime.tryParse((json['lastUsedAt'] ?? '').toString()) ??
        DateTime.now();
    return SavedRecipient(
      phone: local,
      networkCode: rawNet.isNotEmpty
          ? rawNet
          : (detectNigerianNetwork(local)?.code ?? TelecomNetwork.mtn.code),
      lastService: (json['lastService'] ?? 'Data').toString(),
      lastUsedAt: parsedDate,
      label: json['label']?.toString(),
      useCount: int.tryParse((json['useCount'] ?? '1').toString()) ?? 1,
    );
  }
}

/// Detects the Nigerian mobile network from an 11-digit or +234 phone prefix.
TelecomNetwork? detectNigerianNetwork(String rawPhone) {
  final local = DynovasFormatters.toLocalNigerianPhone(rawPhone);
  if (local.length < 4 || !local.startsWith('0')) return null;

  if (local.length >= 5) {
    final p5 = local.substring(0, 5);
    if (p5 == '07025' || p5 == '07026') return TelecomNetwork.mtn;
  }

  final p4 = local.substring(0, 4);
  const mtnPrefixes = {
    '0703',
    '0704',
    '0706',
    '0803',
    '0806',
    '0810',
    '0813',
    '0814',
    '0816',
    '0903',
    '0906',
    '0913',
    '0916',
  };
  const airtelPrefixes = {
    '0701',
    '0708',
    '0802',
    '0808',
    '0812',
    '0901',
    '0902',
    '0904',
    '0907',
    '0911',
    '0912',
  };
  const gloPrefixes = {'0705', '0805', '0807', '0811', '0815', '0905', '0915'};
  const nineMobilePrefixes = {'0809', '0817', '0818', '0908', '0909'};

  if (mtnPrefixes.contains(p4)) return TelecomNetwork.mtn;
  if (airtelPrefixes.contains(p4)) return TelecomNetwork.airtel;
  if (gloPrefixes.contains(p4)) return TelecomNetwork.glo;
  if (nineMobilePrefixes.contains(p4)) return TelecomNetwork.nineMobile;
  return null;
}

TelecomNetwork? _networkFromProviderName(String provider, String phone) {
  final p = provider.toUpperCase();
  if (p.contains('MTN')) return TelecomNetwork.mtn;
  if (p.contains('AIRTEL')) return TelecomNetwork.airtel;
  if (p.contains('GLO')) return TelecomNetwork.glo;
  if (p.contains('9MOBILE') || p.contains('ETISALAT')) {
    return TelecomNetwork.nineMobile;
  }
  return detectNigerianNetwork(phone);
}

class SavedRecipientsNotifier extends StateNotifier<List<SavedRecipient>> {
  SavedRecipientsNotifier(this._ref) : super(const []) {
    _hydrate();
  }

  static const _storageKey = 'dynovas_saved_recipients_v1';
  static const _maxRecipients = 30;

  final Ref _ref;
  bool _hydrated = false;

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      final loaded = <SavedRecipient>[];
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final rec = SavedRecipient.fromJson(
                Map<String, dynamic>.from(item),
              );
              if (rec.phone.length == 11) {
                loaded.add(rec);
              }
            }
          }
        }
      }

      // Merge any recipients from recent Data & Airtime transactions so
      // returning users immediately see previously topped-up numbers.
      final merged = _mergeFromTransactions(
        loaded,
        _ref.read(demoWalletProvider).transactions,
      );
      _hydrated = true;
      if (mounted) {
        state = merged;
      }
      if (merged.length != loaded.length) {
        await _persist(merged);
      }
    } catch (_) {
      _hydrated = true;
    }
  }

  /// Merges past Data/Airtime transaction numbers without overwriting locally
  /// saved labels or more recent timestamps.
  void syncFromTransactions(List<DemoTransaction> txs) {
    if (!_hydrated || txs.isEmpty) return;
    final merged = _mergeFromTransactions(state, txs);
    if (merged.length != state.length) {
      state = merged;
      _persist(merged);
    }
  }

  List<SavedRecipient> _mergeFromTransactions(
    List<SavedRecipient> existing,
    List<DemoTransaction> txs,
  ) {
    final map = <String, SavedRecipient>{for (final r in existing) r.phone: r};
    for (final tx in txs) {
      if (tx.category != TransactionCategory.data &&
          tx.category != TransactionCategory.airtime) {
        continue;
      }
      final local = DynovasFormatters.toLocalNigerianPhone(tx.recipient);
      if (local.length != 11 || !local.startsWith('0')) continue;
      if (map.containsKey(local)) continue;
      final net =
          _networkFromProviderName(tx.provider, local) ?? TelecomNetwork.mtn;
      map[local] = SavedRecipient(
        phone: local,
        networkCode: net.code,
        lastService: tx.category == TransactionCategory.airtime
            ? 'Airtime'
            : 'Data',
        lastUsedAt: tx.timestamp,
        useCount: 1,
      );
    }
    final list = map.values.toList()
      ..sort((a, b) => b.lastUsedAt.compareTo(a.lastUsedAt));
    return list.take(_maxRecipients).toList();
  }

  Future<void> recordUsage({
    required String phone,
    required TelecomNetwork network,
    required String serviceLabel,
    String? label,
  }) async {
    final local = DynovasFormatters.toLocalNigerianPhone(phone);
    if (local.length != 11 || !local.startsWith('0')) return;

    final existingIdx = state.indexWhere((r) => r.phone == local);
    final prev = existingIdx >= 0 ? state[existingIdx] : null;
    final cleanLabel = (label != null && label.trim().isNotEmpty)
        ? label.trim()
        : prev?.cleanLabel;

    final updated = SavedRecipient(
      phone: local,
      networkCode: network.code,
      lastService: serviceLabel,
      lastUsedAt: DateTime.now(),
      label: cleanLabel,
      useCount: (prev?.useCount ?? 0) + 1,
    );

    final next = [
      updated,
      ...state.where((r) => r.phone != local),
    ].take(_maxRecipients).toList();

    state = next;
    await _persist(next);
  }

  Future<void> removeRecipient(String phone) async {
    final local = DynovasFormatters.toLocalNigerianPhone(phone);
    final next = state.where((r) => r.phone != local).toList();
    state = next;
    await _persist(next);
  }

  Future<void> clearAll() async {
    state = const [];
    await _persist(const []);
  }

  Future<void> _persist(List<SavedRecipient> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Ignore local storage errors gracefully.
    }
  }
}

final savedRecipientsProvider =
    StateNotifierProvider<SavedRecipientsNotifier, List<SavedRecipient>>((ref) {
      final notifier = SavedRecipientsNotifier(ref);
      ref.listen<DemoWalletState>(demoWalletProvider, (prev, next) {
        if (next.transactions.isNotEmpty) {
          notifier.syncFromTransactions(next.transactions);
        }
      });
      return notifier;
    });
