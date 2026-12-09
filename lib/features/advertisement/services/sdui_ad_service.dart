import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pscommunitymobileapp/core/models/ads_screen_config_model.dart';
import '../models/advertisement_tracking_event.dart';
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
  final Rxn<AdsScreenConfigModel> screenConfigResponse =
      Rxn<AdsScreenConfigModel>();
  final RxMap<String, Screens> _screensByRoute = <String, Screens>{}.obs;
  final RxMap<String, SduiScreenPlacementConfig> _screenConfigs =
      <String, SduiScreenPlacementConfig>{}.obs;
  final RxMap<String, SduiAdModel> previewOverrides =
      <String, SduiAdModel>{}.obs;

  final Set<String> _trackedImpressions = <String>{};
  final Set<String> _inFlightPlacements = <String>{};
  final List<AdvertisementTrackingEvent> _eventQueue =
      <AdvertisementTrackingEvent>[];

  late String _sessionId = _generateUuidV4();
  int _sessionEpoch = 0;
  String? _appVersion;
  Timer? _flushTimer;
  bool _isFlushing = false;

  Future<void> init() async {
    _initPackageInfo();
    _startPeriodicFlush();
    await refreshScreenConfigs();
  }

  Future<void> _initPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      _appVersion = '${info.version}+${info.buildNumber}';
    } catch (_) {
      _appVersion = '1.0.0';
    }
  }

  String get _platformName {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.android:
      default:
        return 'android';
    }
  }

  static String _generateUuidV4() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  void _startPeriodicFlush() {
    _flushTimer?.cancel();
    _flushTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      flushEvents();
    });
  }

  void _enqueueEvent(AdvertisementTrackingEvent event) {
    _eventQueue.add(event);
    if (_eventQueue.length >= 50) {
      unawaited(flushEvents());
    }
  }

  Future<void> flushEvents() async {
    if (_isFlushing || _eventQueue.isEmpty) return;
    _isFlushing = true;
    try {
      final batch = List<AdvertisementTrackingEvent>.from(_eventQueue.take(50));
      final ok = await _repository.trackBatchEvents(batch);
      if (ok) {
        _eventQueue.removeRange(0, batch.length);
      }
    } catch (_) {
      // Retry in next flush cycle
    } finally {
      _isFlushing = false;
    }
  }

  Future<void> refreshScreenConfigs() async {
    final epoch = _sessionEpoch;
    final model = await _repository.fetchScreenConfigs();
    if (epoch != _sessionEpoch) return;
    screenConfigResponse.value = model;

    final map = <String, Screens>{};
    final legacyMap = <String, SduiScreenPlacementConfig>{};
    final screens = model?.data?.screens ?? const <Screens>[];
    for (final s in screens) {
      final normRoute = SduiScreenPlacementConfig.normalizeRoute(
        s.route ?? '',
      );
      if (normRoute.isEmpty) continue;
      map[normRoute] = s;
      legacyMap[normRoute] = SduiScreenPlacementConfig(
        route: normRoute,
        topBanner: SduiSlotConfig(
          enabled: s.topBanner?.enabled == true,
          placementCode: s.topBanner?.placementCode,
        ),
        bottomBanner: SduiSlotConfig(
          enabled: s.bottomBanner?.enabled == true,
          placementCode: s.bottomBanner?.placementCode,
        ),
        inList: SduiSlotConfig(
          enabled: s.inList?.enabled == true,
          placementCode: s.inList?.placementCode,
          interval: s.inList?.interval ?? 3,
        ),
      );
    }
    _screensByRoute.assignAll(map);
    _screenConfigs.assignAll(legacyMap);
  }

  bool get isAdsGloballyEnabled =>
      screenConfigResponse.value?.data?.isGloballyEnabled ?? false;

  int get defaultInListInterval =>
      screenConfigResponse.value?.data?.defaultInListInterval ?? 3;

  Screens? getScreenConfig(String? route) {
    if (route == null || route.trim().isEmpty) return null;
    final normalized = SduiScreenPlacementConfig.normalizeRoute(route);
    return _screensByRoute[normalized];
  }

  TopBanner? getEnabledTopBanner(String? route) {
    if (!isAdsGloballyEnabled) return null;
    final screen = getScreenConfig(route);
    final banner = screen?.topBanner;
    if (banner == null || banner.enabled != true) return null;
    if (banner.placementCode == null || banner.placementCode!.trim().isEmpty) {
      return null;
    }
    return banner;
  }

  TopBanner? getEnabledBottomBanner(String? route) {
    if (!isAdsGloballyEnabled) return null;
    final screen = getScreenConfig(route);
    final banner = screen?.bottomBanner;
    if (banner == null || banner.enabled != true) return null;
    if (banner.placementCode == null || banner.placementCode!.trim().isEmpty) {
      return null;
    }
    return banner;
  }

  InList? getEnabledInList(String? route) {
    if (!isAdsGloballyEnabled) return null;
    final screen = getScreenConfig(route);
    final inList = screen?.inList;
    if (inList == null || inList.enabled != true) return null;
    if (inList.placementCode == null || inList.placementCode!.trim().isEmpty) {
      return null;
    }
    return inList;
  }

  String? getAnyEnabledPlacementCode(String? route) {
    final inList = getEnabledInList(route);
    if (inList != null) return inList.placementCode;
    final top = getEnabledTopBanner(route);
    if (top != null) return top.placementCode;
    final bottom = getEnabledBottomBanner(route);
    if (bottom != null) return bottom.placementCode;
    return null;
  }

  /// Canonical mapping from AppRouter routes to backend `allowedPlacementCodes`.
  static const Map<String, String> defaultRoutePlacementMap = {
    '/added-members': 'add-members',
    '/advertisement-list': 'advertisement-list',
    '/event-details': 'event-details',
    '/events': 'event-list',
    '/find-member': 'find-member',
    '/library-items': 'library-detail',
    '/library': 'library-list',
    '/marriage': 'matrimonial-directory',
    '/family-areas': 'family-areas',
    '/notifications': 'notifications',
    '/occupation-directory': 'occupation-directory',
    '/payment-history': 'payment-history',
    '/samaj-sansthas': 'samaj-sansatha',
  };

  static const Map<String, String> _placementAliases = {
    'marriage': 'matrimonial-directory',
    'events': 'event-list',
    'event-details': 'event-details',
    'added-members': 'add-members',
    'samaj-sansthas': 'samaj-sansatha',
    'library': 'library-list',
    'library-items': 'library-detail',
    'family-areas': 'family-areas',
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

    final epoch = _sessionEpoch;
    _inFlightPlacements.add(code);
    try {
      final ads = await _repository.fetchAdsByPlacement(code, limit: limit);
      if (epoch == _sessionEpoch) {
        _adsByPlacement[code] = ads;
      }
    } finally {
      _inFlightPlacements.remove(code);
    }
  }

  /// Convenience wrapper for [RefreshIndicator.onRefresh] callbacks across
  /// the app: refreshes screen-config + placement ads for [route].
  static Future<void> refreshRouteIfRegistered(
    String? route, {
    List<String> extraPlacements = const [],
  }) async {
    if (!Get.isRegistered<SduiAdService>()) return;
    await SduiAdService.to.refreshAdsForRoute(
      route,
      extraPlacements: extraPlacements,
    );
  }

  Future<void> refreshAdsForRoute(
    String? route, {
    List<String> extraPlacements = const [],
  }) async {
    await refreshScreenConfigs();
    final placements = <String>{};
    if (route != null && route.trim().isNotEmpty) {
      final top = getEnabledTopBanner(route)?.placementCode;
      final bottom = getEnabledBottomBanner(route)?.placementCode;
      final inList = getEnabledInList(route)?.placementCode;
      final fallback = defaultPlacementForRoute(route);
      for (final p in [top, bottom, inList, fallback]) {
        if (p != null && p.trim().isNotEmpty) {
          placements.add(p.trim().toLowerCase());
        }
      }
    }
    for (final p in extraPlacements) {
      if (p.trim().isNotEmpty) {
        placements.add(p.trim().toLowerCase());
      }
    }
    if (placements.isEmpty) {
      placements.addAll(_adsByPlacement.keys);
    }
    if (placements.isEmpty) return;
    await Future.wait(
      placements.map((p) => fetchAdsForPlacement(p, forceRefresh: true)),
    );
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
    final token = ad.tracking.trackingToken?.trim();
    if (token == null || token.isEmpty) return;
    final adId = int.tryParse(ad.adId) ?? 0;
    if (adId <= 0) return;

    final key = '${ad.adId}_${ad.placementCode}_$_sessionId';
    if (_trackedImpressions.contains(key)) return;
    _trackedImpressions.add(key);

    _enqueueEvent(
      AdvertisementTrackingEvent(
        clientEventId: _generateUuidV4(),
        advertisementId: adId,
        placement: ad.placementCode,
        type: 'impression',
        occurredAtUtc: DateTime.now().toUtc(),
        sessionId: _sessionId,
        devicePlatform: _platformName,
        appVersion: _appVersion,
        trackingToken: token,
      ),
    );
  }

  void trackClick(SduiAdModel ad, {String source = 'card'}) {
    if (isPreviewActive(ad.placementCode)) return;
    final token = ad.tracking.trackingToken?.trim();
    if (token == null || token.isEmpty) return;
    final adId = int.tryParse(ad.adId) ?? 0;
    if (adId <= 0) return;

    _enqueueEvent(
      AdvertisementTrackingEvent(
        clientEventId: _generateUuidV4(),
        advertisementId: adId,
        placement: ad.placementCode,
        type: 'click',
        occurredAtUtc: DateTime.now().toUtc(),
        sessionId: _sessionId,
        devicePlatform: _platformName,
        appVersion: _appVersion,
        trackingToken: token,
        metadata: jsonEncode({'action': source}),
      ),
    );
    unawaited(flushEvents());
  }

  void clearSession() {
    _sessionEpoch++;
    _sessionId = _generateUuidV4();
    _adsByPlacement.clear();
    screenConfigResponse.value = null;
    _screensByRoute.clear();
    _screenConfigs.clear();
    _trackedImpressions.clear();
    _inFlightPlacements.clear();
    _eventQueue.clear();
    previewOverrides.clear();
    _isFlushing = false;
  }

  @override
  void onClose() {
    _flushTimer?.cancel();
    _eventQueue.clear();
    super.onClose();
  }
}
