import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:get/get.dart';
import '../models/sdui_ad_model.dart';
import '../models/sdui_screen_config.dart';
import 'sdui_ad_repository.dart';

/// Central GetX service for pure Atomic SDUI ads:
/// - Placement ad fetching & caching
/// - Screen placement config lookup
/// - Impression/click deduplicated tracking
/// - Live Preview overrides (preview any SDUI JSON tree on any screen)
class SduiAdService extends GetxService {
  final SduiAdRepository _repository;

  SduiAdService(this._repository);

  static SduiAdService get to => Get.find<SduiAdService>();

  final RxMap<String, List<SduiAdModel>> _adsByPlacement =
      <String, List<SduiAdModel>>{}.obs;
  final RxMap<String, SduiScreenPlacementConfig> _screenConfigs =
      <String, SduiScreenPlacementConfig>{}.obs;
  final RxMap<String, SduiAdModel> previewOverrides =
      <String, SduiAdModel>{}.obs;

  final Set<String> _trackedImpressions = <String>{};
  final Set<String> _inFlightPlacements = <String>{};

  Future<void> init() async {
    await refreshScreenConfigs();
  }

  Future<void> refreshScreenConfigs() async {
    final configs = await _repository.fetchScreenConfigs();
    if (configs.isNotEmpty) {
      _screenConfigs.assignAll(configs);
    }
  }

  SduiScreenPlacementConfig? getConfigForRoute(String? route) {
    if (route == null || route.trim().isEmpty) return null;
    final normalized = SduiScreenPlacementConfig.normalizeRoute(route);
    return _screenConfigs[normalized];
  }

  Future<void> fetchAdsForPlacement(
    String placementCode, {
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    final code = placementCode.trim().toLowerCase();
    if (code.isEmpty) return;
    if (!forceRefresh && _adsByPlacement.containsKey(code)) return;
    if (_inFlightPlacements.contains(code)) return;

    _inFlightPlacements.add(code);
    try {
      final ads = await _repository.fetchAdsByPlacement(code, limit: limit);
      _adsByPlacement[code] = ads;
    } finally {
      _inFlightPlacements.remove(code);
    }
  }

  /// Returns preview ad if active for [placementCode], otherwise live/mock ads.
  List<SduiAdModel> getAdsForPlacement(String placementCode) {
    final code = placementCode.trim().toLowerCase();
    final preview = previewOverrides[code];
    if (preview != null) return [preview];
    return _adsByPlacement[code] ?? const [];
  }

  bool isPreviewActive(String placementCode) {
    return previewOverrides.containsKey(placementCode.trim().toLowerCase());
  }

  void setPreviewOverride(String placementCode, SduiAdModel ad) {
    final code = placementCode.trim().toLowerCase();
    previewOverrides[code] = ad;
  }

  void clearPreviewOverride(String placementCode) {
    previewOverrides.remove(placementCode.trim().toLowerCase());
  }

  void clearAllPreviews() {
    previewOverrides.clear();
  }

  void trackImpression(SduiAdModel ad) {
    if (isPreviewActive(ad.placementCode)) return;
    final key = '${ad.adId}_${ad.placementCode}';
    if (_trackedImpressions.contains(key)) return;
    _trackedImpressions.add(key);
    _repository.trackEvent(eventType: 'impression', ad: ad);
  }

  void trackClick(SduiAdModel ad, {String source = 'card'}) {
    if (isPreviewActive(ad.placementCode)) return;
    _repository.trackEvent(eventType: 'click', ad: ad, source: source);
  }

  void clearSession() {
    _adsByPlacement.clear();
    _trackedImpressions.clear();
    previewOverrides.clear();
  }

  /// Loads all sample SDUI JSON trees from `assets/config/sdui_ads_mock.json`
  /// for the Preview & Playground page.
  static Future<List<SduiAdModel>> loadMockSamples() async {
    try {
      final raw = await rootBundle.loadString('assets/config/sdui_ads_mock.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final placements = decoded['placements'];
      if (placements is! Map<String, dynamic>) return const [];

      final seenIds = <String>{};
      final result = <SduiAdModel>[];
      for (final entry in placements.entries) {
        if (entry.value is! List) continue;
        for (final item in (entry.value as List).whereType<Map<String, dynamic>>()) {
          final model = SduiAdModel.fromJson(item);
          if (seenIds.add(model.adId)) {
            result.add(model);
          }
        }
      }
      return result;
    } catch (_) {
      return const [];
    }
  }
}
