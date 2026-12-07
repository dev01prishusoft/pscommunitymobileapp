/// Server-driven placement configuration for a specific screen route.
class SduiSlotConfig {
  final bool enabled;
  final String? placementCode;
  final int interval;

  const SduiSlotConfig({
    this.enabled = false,
    this.placementCode,
    this.interval = 4,
  });

  factory SduiSlotConfig.fromJson(dynamic json, {int defaultInterval = 4}) {
    if (json is! Map<String, dynamic>) return const SduiSlotConfig();
    final rawEnabled = json['enabled'] ?? json['isEnabled'] ?? json['active'];
    final enabled = rawEnabled == true ||
        rawEnabled == 1 ||
        rawEnabled?.toString().toLowerCase() == 'true';

    final rawInterval = json['interval'] ?? json['every'];
    int parsedInterval = defaultInterval;
    if (rawInterval is int && rawInterval > 0) {
      parsedInterval = rawInterval;
    } else if (rawInterval != null) {
      parsedInterval = int.tryParse(rawInterval.toString()) ?? defaultInterval;
    }

    final code = (json['placementCode'] ?? json['placement'])?.toString().trim();
    return SduiSlotConfig(
      enabled: enabled,
      placementCode: (code == null || code.isEmpty) ? null : code.toLowerCase(),
      interval: parsedInterval,
    );
  }
}

class SduiScreenPlacementConfig {
  final String route;
  final SduiSlotConfig topBanner;
  final SduiSlotConfig bottomBanner;
  final SduiSlotConfig inList;

  const SduiScreenPlacementConfig({
    required this.route,
    this.topBanner = const SduiSlotConfig(),
    this.bottomBanner = const SduiSlotConfig(),
    this.inList = const SduiSlotConfig(),
  });

  factory SduiScreenPlacementConfig.fromJson(Map<String, dynamic> json) {
    final route = normalizeRoute(json['route']?.toString() ?? '');
    return SduiScreenPlacementConfig(
      route: route,
      topBanner: SduiSlotConfig.fromJson(json['topBanner']),
      bottomBanner: SduiSlotConfig.fromJson(json['bottomBanner']),
      inList: SduiSlotConfig.fromJson(json['inList'], defaultInterval: 3),
    );
  }

  static String normalizeRoute(String route) {
    var trimmed = route.trim().toLowerCase();
    if (trimmed.isEmpty) return '';
    if (!trimmed.startsWith('/')) trimmed = '/$trimmed';
    if (trimmed.length > 1 && trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
