import 'dart:convert';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/auth/auth_state.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/secure_storage_service.dart';
import 'package:pscommunitymobileapp/core/utils/token_manager.dart';
import '../models/ad_screen_config.dart';

class AdScreenConfigService extends GetxService {
  final ApiClient? _apiClient;
  final SecureStorageService? _storageService;
  final TokenManager? _tokenManager;
  final AuthState? _authState;
  static const String _storageKey = 'ad_screen_config_cache';

  final Rx<AdGlobalConfig> config = AdGlobalConfig.defaults().obs;
  final RxBool isLoading = false.obs;

  AdScreenConfigService([
    this._apiClient,
    this._storageService,
    this._tokenManager,
    this._authState,
  ]);

  static AdScreenConfigService get to {
    if (Get.isRegistered<AdScreenConfigService>()) {
      return Get.find<AdScreenConfigService>();
    }
    final client = Get.isRegistered<ApiClient>() ? Get.find<ApiClient>() : null;
    final storage = Get.isRegistered<SecureStorageService>()
        ? Get.find<SecureStorageService>()
        : null;
    final tokenManager = Get.isRegistered<TokenManager>()
        ? Get.find<TokenManager>()
        : null;
    final authState = Get.isRegistered<AuthState>()
        ? Get.find<AuthState>()
        : null;
    final service = AdScreenConfigService(
      client,
      storage,
      tokenManager,
      authState,
    );
    Get.put(service, permanent: true);
    return service;
  }

  bool get isLoggedIn {
    if (_authState != null) {
      return _authState.isAuthenticated.value;
    }
    if (Get.isRegistered<AuthState>()) {
      return Get.find<AuthState>().isAuthenticated.value;
    }
    if (_tokenManager != null) {
      return _tokenManager.hasToken;
    }
    if (Get.isRegistered<TokenManager>()) {
      return Get.find<TokenManager>().hasToken;
    }
    return false;
  }

  Future<void> init() async {
    await _loadFromCache();
    _listenToAuthChanges();
    if (isLoggedIn) {
      await fetchScreenConfig();
    }
  }

  void _listenToAuthChanges() {
    try {
      final auth =
          _authState ??
          (Get.isRegistered<AuthState>() ? Get.find<AuthState>() : null);
      if (auth != null) {
        ever<bool>(auth.isAuthenticated, (authenticated) {
          if (authenticated) {
            fetchScreenConfig();
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _loadFromCache() async {
    try {
      final storage = _storageService ??
          (Get.isRegistered<SecureStorageService>()
              ? Get.find<SecureStorageService>()
              : null);
      if (storage != null) {
        final cachedJson = await storage.read(_storageKey);
        if (cachedJson != null && cachedJson.isNotEmpty) {
          final Map<String, dynamic> map = jsonDecode(cachedJson);
          config.value = AdGlobalConfig.fromJson(map);
        }
      }
    } catch (_) {
      // Non-fatal: fallback to defaults
    }
  }

  Future<void> clear() async {
    config.value = AdGlobalConfig.defaults();
    isLoading.value = false;
    try {
      final storage =
          _storageService ??
          (Get.isRegistered<SecureStorageService>()
              ? Get.find<SecureStorageService>()
              : null);
      if (storage != null) {
        await storage.delete(_storageKey);
      }
    } catch (_) {}
  }

  Future<void> fetchScreenConfig() async {
    if (!isLoggedIn) return;

    final client = _apiClient ??
        (Get.isRegistered<ApiClient>() ? Get.find<ApiClient>() : null);
    if (client == null) return;

    isLoading.value = true;
    try {
      final response = await client.get(ApiEndpoints.advertisementScreenConfig);
      if (response.statusCode == 200 && response.data != null) {
        dynamic data = response.data;

        // Unpack nested response if wrapped in data or result
        if (data is Map<String, dynamic>) {
          if (data['data'] != null) {
            data = data['data'];
          } else if (data['result'] != null) {
            data = data['result'];
          }
        }

        AdGlobalConfig? parsed;
        if (data is Map<String, dynamic>) {
          parsed = AdGlobalConfig.fromJson(data);
        } else if (data is List) {
          parsed = AdGlobalConfig.fromList(data);
        }

        if (parsed != null) {
          config.value = parsed;
          // Persist to storage for offline/instant startup
          try {
            final storage = _storageService ??
                (Get.isRegistered<SecureStorageService>()
                    ? Get.find<SecureStorageService>()
                    : null);
            if (storage != null) {
              await storage.write(_storageKey, jsonEncode(parsed.toJson()));
            }
          } catch (_) {}
        }
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason:
            'AdScreenConfigService.fetchScreenConfig failed (using cached config)',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Normalizes route string to ensure leading slash, no trailing slashes, no query/fragments, and lowercase.
  static String normalizeRoute(String? route) {
    if (route == null || route.trim().isEmpty) return '';
    var cleaned = route.trim().toLowerCase();

    // Strip query parameters (?key=value)
    if (cleaned.contains('?')) {
      cleaned = cleaned.substring(0, cleaned.indexOf('?'));
    }
    // Strip URL fragments (#anchor)
    if (cleaned.contains('#')) {
      cleaned = cleaned.substring(0, cleaned.indexOf('#'));
    }

    cleaned = cleaned.trim();
    if (!cleaned.startsWith('/')) {
      cleaned = '/$cleaned';
    }
    while (cleaned.length > 1 && cleaned.endsWith('/')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    return cleaned;
  }

  /// Retrieves screen configuration for a given route with smart fallback matching.
  AdScreenConfig? getConfigForRoute(String? route) {
    final normalized = normalizeRoute(route);
    if (normalized.isEmpty) return null;

    // 1. Direct match (e.g. '/events')
    final direct = config.value.screens[normalized];
    if (direct != null) return direct;

    // 2. Bare route match without leading slash (e.g. 'events')
    final bare =
        normalized.startsWith('/') ? normalized.substring(1) : normalized;
    final bareMatch = config.value.screens[bare];
    if (bareMatch != null) return bareMatch;

    // 3. Prefix/parent matching (e.g. '/events/123' -> matches '/events' config)
    for (final entry in config.value.screens.entries) {
      final pattern = entry.key;
      if (pattern.isNotEmpty &&
          pattern != '/' &&
          normalized.startsWith('$pattern/')) {
        return entry.value;
      }
    }

    return null;
  }

  /// True if a top banner should be displayed on this screen route.
  bool shouldShowTopBanner(String? route) {
    if (!config.value.isGloballyEnabled) return false;
    final screenConfig = getConfigForRoute(route);
    return screenConfig?.topBanner.enabled ?? false;
  }

  /// True if a bottom banner should be displayed on this screen route.
  bool shouldShowBottomBanner(String? route) {
    if (!config.value.isGloballyEnabled) return false;
    final screenConfig = getConfigForRoute(route);
    return screenConfig?.bottomBanner.enabled ?? false;
  }

  /// Returns placement code for the top banner, falling back to '{route}-top'.
  String getTopPlacementCode(String? route) {
    final screenConfig = getConfigForRoute(route);
    final customCode = screenConfig?.topBanner.placementCode;
    if (customCode != null && customCode.isNotEmpty) {
      return customCode;
    }
    final clean = normalizeRoute(route).replaceAll('/', '');
    return clean.isEmpty ? 'top-banner' : '$clean-top';
  }

  /// Returns placement code for the bottom banner, falling back to '{route}-bottom'.
  String getBottomPlacementCode(String? route) {
    final screenConfig = getConfigForRoute(route);
    final customCode = screenConfig?.bottomBanner.placementCode;
    if (customCode != null && customCode.isNotEmpty) {
      return customCode;
    }
    final clean = normalizeRoute(route).replaceAll('/', '');
    return clean.isEmpty ? 'bottom-banner' : '$clean-bottom';
  }

  /// Returns in-list ad settings for a given route.
  AdInListConfig? getInListConfig(String? route) {
    if (!config.value.isGloballyEnabled) return null;
    final screenConfig = getConfigForRoute(route);
    if (screenConfig?.inList.enabled == true) {
      return screenConfig!.inList;
    }
    return null;
  }
}
