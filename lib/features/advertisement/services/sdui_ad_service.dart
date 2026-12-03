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

  /// Canonical mapping from AppRouter routes to backend `allowedPlacementCodes`.
  static const Map<String, String> defaultRoutePlacementMap = {
    '/added-members': 'add-members',
    '/advertisement-list': 'advertisement-list',
    '/event-details': 'event-detail',
    '/events': 'event-list',
    '/find-member': 'find-member',
    '/library-items': 'library-detail',
    '/library': 'library-list',
    '/marriage': 'matrimonial-directory',
    '/family-areas': 'member-directory',
    '/notifications': 'notifications',
    '/occupation-directory': 'occupation-directory',
    '/payment-history': 'payment-history',
    '/samaj-sansthas': 'samaj-sansatha',
  };

  static const Map<String, String> _placementAliases = {
    'marriage': 'matrimonial-directory',
    'events': 'event-list',
    'event-details': 'event-detail',
    'added-members': 'add-members',
    'samaj-sansthas': 'samaj-sansatha',
    'library': 'library-list',
    'library-items': 'library-detail',
    'family-areas': 'member-directory',
  };

  static String normalizePlacementCode(String code) {
    final clean = code.trim().toLowerCase();
    return _placementAliases[clean] ?? clean;
  }

  static String? defaultPlacementForRoute(String? route) {
    if (route == null || route.trim().isEmpty) return null;
    final normalized = SduiScreenPlacementConfig.normalizeRoute(route);
    return defaultRoutePlacementMap[normalized];
  }

  SduiScreenPlacementConfig? getConfigForRoute(String? route) {
    if (route == null || route.trim().isEmpty) return _screenConfigs['*'];
    final normalized = SduiScreenPlacementConfig.normalizeRoute(route);
    return _screenConfigs[normalized] ?? _screenConfigs['*'];
  }

  SduiScreenPlacementConfig? getExactConfigForRoute(String? route) {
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
    if (!forceRefresh && _adsByPlacement.containsKey(code)) {
      return;
    }
    if (_inFlightPlacements.contains(code)) {
      return;
    }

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
}
