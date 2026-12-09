import 'dart:convert';
import '../models/sdui_ad_model.dart';
import '../models/sdui_node.dart';
import '../models/sdui_screen_config.dart';

/// Normalized output from any backend or local SDUI payload format.
class NormalizedSduiBundle {
  final Map<String, SduiScreenPlacementConfig> screenConfigs;
  final Map<String, List<SduiAdModel>> adsByPlacement;

  const NormalizedSduiBundle({
    this.screenConfigs = const {},
    this.adsByPlacement = const {},
  });
}

/// Production-grade Schema Adapter (Anti-Corruption Layer).
///
/// Accepts ANY supported JSON shape from backend or local mock files:
/// 1. Standard multi-placement bundle: `{ "screenConfigs": [...], "placements": {...} }`
/// 2. Canvas Editor JSON: `{ "canvas": {...}, "rectangle": {...}, "elements": [...], "details": {...} }`
/// 3. Single or List of `SduiAdModel` / Canvas objects
///
/// Normalizes everything into a unified [NormalizedSduiBundle] for [SduiNodeRenderer].
class SduiPayloadNormalizer {
  SduiPayloadNormalizer._();

  static NormalizedSduiBundle normalize(
    dynamic raw, {
    String? fallbackPlacement,
  }) {
    final screenConfigs = <String, SduiScreenPlacementConfig>{};
    final adsByPlacement = <String, List<SduiAdModel>>{};

    void addAd(SduiAdModel ad) {
      final code = ad.placementCode.trim().toLowerCase();
      adsByPlacement.putIfAbsent(code, () => <SduiAdModel>[]).add(ad);
    }

    if (raw is List) {
      for (final item in raw.whereType<Map<String, dynamic>>()) {
        if (item.containsKey('route') &&
            (item.containsKey('topBanner') ||
                item.containsKey('bottomBanner') ||
                item.containsKey('inList'))) {
          final cfg = SduiScreenPlacementConfig.fromJson(item);
          if (cfg.route.isNotEmpty) {
            screenConfigs[cfg.route] = cfg;
          }
        } else {
          addAd(normalizeSingleAd(item, fallbackPlacement: fallbackPlacement));
        }
      }
      _ensureDefaultScreenConfigs(screenConfigs, adsByPlacement);
      return NormalizedSduiBundle(
        screenConfigs: screenConfigs,
        adsByPlacement: adsByPlacement,
      );
    }

    if (raw is! Map<String, dynamic>) {
      return const NormalizedSduiBundle();
    }

    // Case 0: `{ "screens": { "/home": {...} } }` or `{ "screens": [...] }`
    if (raw.containsKey('screens')) {
      final rawScreens = raw['screens'];
      if (rawScreens is Map<String, dynamic>) {
        for (final entry in rawScreens.entries) {
          if (entry.value is Map<String, dynamic>) {
            final cfgMap = Map<String, dynamic>.from(entry.value as Map);
            cfgMap.putIfAbsent('route', () => entry.key);
            final cfg = SduiScreenPlacementConfig.fromJson(cfgMap);
            if (cfg.route.isNotEmpty) {
              screenConfigs[cfg.route] = cfg;
            }
          }
        }
      } else if (rawScreens is List) {
        for (final item in rawScreens.whereType<Map<String, dynamic>>()) {
          final cfg = SduiScreenPlacementConfig.fromJson(item);
          if (cfg.route.isNotEmpty) {
            screenConfigs[cfg.route] = cfg;
          }
        }
      }
      return NormalizedSduiBundle(
        screenConfigs: screenConfigs,
        adsByPlacement: adsByPlacement,
      );
    }

    // Case 1: Standard bundle with `screenConfigs` / `placements`
    if (raw.containsKey('placements') || raw.containsKey('screenConfigs')) {
      final rawConfigs = raw['screenConfigs'];
      if (rawConfigs is List) {
        for (final item in rawConfigs.whereType<Map<String, dynamic>>()) {
          final cfg = SduiScreenPlacementConfig.fromJson(item);
          if (cfg.route.isNotEmpty) {
            screenConfigs[cfg.route] = cfg;
          }
        }
      }

      final rawPlacements = raw['placements'];
      if (rawPlacements is Map<String, dynamic>) {
        for (final entry in rawPlacements.entries) {
          final code = entry.key.trim().toLowerCase();
          if (entry.value is List) {
            for (final item
                in (entry.value as List).whereType<Map<String, dynamic>>()) {
              final ad = normalizeSingleAd(item, fallbackPlacement: code);
              addAd(ad);
            }
          }
        }
      }

      _ensureDefaultScreenConfigs(screenConfigs, adsByPlacement);
      return NormalizedSduiBundle(
        screenConfigs: screenConfigs,
        adsByPlacement: adsByPlacement,
      );
    }

    // Case 2: Single Canvas JSON, designJson ad, or single SDUI Ad object
    if (_isCanvasPayload(raw) ||
        raw.containsKey('designJson') ||
        raw.containsKey('sdui') ||
        raw.containsKey('root') ||
        raw.containsKey('type')) {
      addAd(normalizeSingleAd(raw, fallbackPlacement: fallbackPlacement));
      _ensureDefaultScreenConfigs(screenConfigs, adsByPlacement);
      return NormalizedSduiBundle(
        screenConfigs: screenConfigs,
        adsByPlacement: adsByPlacement,
      );
    }

    // Case 3: Envelope `{ "data": ... }`
    if (raw['data'] != null) {
      return normalize(raw['data'], fallbackPlacement: fallbackPlacement);
    }

    return const NormalizedSduiBundle();
  }

  static bool _isCanvasPayload(Map<String, dynamic> json) {
    return json.containsKey('rectangle') && json.containsKey('elements');
  }

  /// Normalizes a single ad JSON (either `designJson.phone`, Canvas format, or Standard SDUI format).
  static SduiAdModel normalizeSingleAd(
    Map<String, dynamic> json, {
    String? fallbackPlacement,
  }) {
    if (json.containsKey('designJson') && json['designJson'] != null) {
      final phoneMap = _extractDesignPhone(json['designJson']);
      if (phoneMap != null) {
        final merged = <String, dynamic>{
          ...phoneMap,
          if (json['id'] != null) 'id': json['id'],
          if (json['placement'] != null) 'placementCode': json['placement'],
          if (json['placementCode'] != null)
            'placementCode': json['placementCode'],
          if (json['trackingToken'] != null || json['tracking'] != null)
            'tracking': <String, dynamic>{
              if (json['tracking'] is Map)
                ...Map<String, dynamic>.from(json['tracking'] as Map),
              if (json['trackingToken'] != null)
                'trackingToken': json['trackingToken'],
            },
        };
        if (_isCanvasPayload(merged)) {
          return _fromCanvasJson(
            merged,
            fallbackPlacement:
                (merged['placementCode']?.toString() ?? fallbackPlacement),
          );
        }
        return SduiAdModel.fromJson(merged);
      }
    }

    if (_isCanvasPayload(json)) {
      return _fromCanvasJson(json, fallbackPlacement: fallbackPlacement);
    }
    final model = SduiAdModel.fromJson(json);
    if (fallbackPlacement != null &&
        (json['placementCode'] == null &&
            (json['sdui'] is! Map || json['sdui']['placementCode'] == null))) {
      return SduiAdModel(
        adId: model.adId,
        placementCode: fallbackPlacement.trim().toLowerCase(),
        schemaVersion: model.schemaVersion,
        root: model.root,
        tracking: model.tracking,
        rawJson: json,
      );
    }
    return model;
  }

  static String _mapCanvasPlacement(String? raw, {String? fallback}) {
    final p = raw?.trim().toLowerCase() ?? '';
    if (p.isEmpty) return fallback ?? 'home-bottom';
    switch (p) {
      case 'bottom':
        return 'home-bottom';
      case 'top':
        return 'home-top';
      case 'feed':
      case 'list':
      case 'in_list':
      case 'in-list':
        return 'home-feed';
      default:
        return p;
    }
  }

  static SduiAdModel _fromCanvasJson(
    Map<String, dynamic> json, {
    String? fallbackPlacement,
  }) {
    final rect = json['rectangle'] is Map<String, dynamic>
        ? json['rectangle'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final elements = json['elements'] is List
        ? (json['elements'] as List).whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    final details = json['details'] is Map<String, dynamic>
        ? json['details'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rectX = _toDouble(rect['x']) ?? 0;
    final rectY = _toDouble(rect['y']) ?? 0;
    final rectW = _toDouble(rect['width']) ?? 362;
    final rectH = _toDouble(rect['height']) ?? 195;
    final rectRadius = _toDouble(rect['radius']) ?? 16;
    final rectFill = rect['fill']?.toString() ?? '#FFFFFF';
    final explicitCode = json['placementCode']?.toString().trim().toLowerCase();
    final placementCode = (explicitCode != null && explicitCode.isNotEmpty)
        ? explicitCode
        : ((fallbackPlacement != null && fallbackPlacement.trim().isNotEmpty)
              ? fallbackPlacement.trim().toLowerCase()
              : _mapCanvasPlacement(rect['placement']?.toString()));

    // Card tap action from `rectangle.destination` + `details`
    final destination = rect['destination']?.toString().trim().toLowerCase();
    final hasMainDetails = _hasDetailsContent(details);
    final firstBtn = elements.firstWhere(
      (e) => e['type']?.toString().toLowerCase() == 'button',
      orElse: () => const <String, dynamic>{},
    );
    final rawCardUrl =
        rect['destinationUrl']?.toString().trim().isNotEmpty == true
        ? rect['destinationUrl']?.toString().trim()
        : (rect['url']?.toString().trim().isNotEmpty == true
              ? rect['url']?.toString().trim()
              : firstBtn['url']?.toString().trim());
    final validCardUrl =
        (rawCardUrl != null && rawCardUrl.isNotEmpty && rawCardUrl != 'https://')
        ? rawCardUrl
        : null;

    Map<String, dynamic>? cardAction;
    if (destination == 'in-app-detail' || destination == 'in_app_detail') {
      if (hasMainDetails) {
        cardAction = {
          'type': 'in_app_detail',
          'title': details['title']?.toString() ?? 'Offer details',
          'message': details['information']?.toString() ?? '',
          'params': {
            if (details['media'] is List) 'media': details['media'],
            if (firstBtn['url'] != null) 'ctaUrl': firstBtn['url'],
            if (firstBtn['text'] != null) 'ctaText': firstBtn['text'],
          },
        };
      }
    } else if ((destination == 'external-browser' ||
            destination == 'external_browser' ||
            destination == 'external') &&
        validCardUrl != null) {
      cardAction = {
        'type': 'external_url',
        'url': validCardUrl,
      };
    } else if (validCardUrl != null &&
        (destination == 'in-app-browser' ||
            destination == 'in-app' ||
            destination == 'in_app_webview' ||
            rect['url'] != null)) {
      cardAction = {
        'type': 'in_app_webview',
        'url': validCardUrl,
      };
    }

    final normalizedChildren = <Map<String, dynamic>>[];
    for (final el in elements) {
      final elType = (el['type'] ?? '').toString().trim().toLowerCase();
      final elX = (_toDouble(el['x']) ?? rectX) - rectX;
      final elY = (_toDouble(el['y']) ?? rectY) - rectY;
      final elW = _toDouble(el['width']) ?? 100;
      final elH = _toDouble(el['height']) ?? 40;

      Map<String, dynamic>? inner;
      switch (elType) {
        case 'color':
        case 'shape':
        case 'rect':
          final shapeName = el['shape']?.toString().trim().toLowerCase();
          inner = {
            'type': 'container',
            if (shapeName != null && shapeName.isNotEmpty) 'shape': shapeName,
            'color': el['fill'] ?? el['color'] ?? '#FFFFFF',
            'borderRadius': shapeName == 'circle'
                ? (elW / 2)
                : (shapeName == 'pill' || shapeName == 'capsule')
                ? (_toDouble(el['radius']) ?? (elH / 2))
                : (_toDouble(el['radius']) ?? 0),
            'borderColor': el['borderColor'] ?? el['stroke'],
            'borderWidth': _toDouble(el['borderWidth']) ?? 0,
            'borderStyle': el['borderStyle']?.toString().trim().toLowerCase(),
            'opacity': el['opacity'] ?? 100,
          };
          break;

        case 'image':
          inner = {
            'type': 'image',
            'url': (el['src'] ?? el['url'] ?? '').toString(),
            'borderRadius': _toDouble(el['radius']) ?? 0,
            'fit': el['fit']?.toString() ?? 'cover',
            'width': 'infinity',
            'height': elH,
          };
          break;

        case 'video':
          inner = {
            'type': 'video',
            'url': (el['src'] ?? el['url'] ?? '').toString(),
            'thumbnailUrl': el['thumbnailUrl']?.toString(),
            'borderRadius': _toDouble(el['radius']) ?? 0,
            'aspectRatio': elH > 0 ? (elW / elH) : 1.0,
            'fit': el['fit']?.toString() ?? 'cover',
            'align': el['align']?.toString() ?? 'center',
            'valign': el['valign']?.toString() ?? 'middle',
            'autoPlay': el['autoplay'] ?? el['autoPlay'] ?? true,
            'mutedByDefault': el['muted'] ?? el['mutedByDefault'] ?? true,
            'showTimer': el['showDuration'] ?? el['showTimer'] ?? true,
            'durationText': el['durationText']?.toString(),
            'showMuteToggle': el['showMuteToggle'] ?? true,
          };
          break;

        case 'text':
          inner = {
            'type': 'text',
            'value': (el['text'] ?? el['value'] ?? '').toString(),
            'fontSize': _toDouble(el['size'] ?? el['fontSize']) ?? 14,
            'fontFamily': el['family']?.toString(),
            'color': el['color']?.toString() ?? '#1A1A1A',
            'fontWeight': el['bold'] == true ? 'bold' : 'normal',
            'italic': el['italic'] == true,
            'underline': el['underline'] == true,
            'textAlign': el['align']?.toString() ?? 'left',
            'valign': el['valign']?.toString() ?? 'top',
          };
          break;

        case 'button':
          final btnUrl = el['url']?.toString();
          final btnActionType = el['action']?.toString() ?? 'in_app_webview';
          final btnDetails = el['details'] is Map
              ? Map<String, dynamic>.from(el['details'] as Map)
              : null;
          final hasBtnDetails = _hasDetailsContent(btnDetails);

          Map<String, dynamic>? btnOnTap;
          if (btnActionType.toLowerCase() == 'details') {
            if (hasBtnDetails) {
              btnOnTap = {
                'type': 'in_app_detail',
                'title': btnDetails!['title']?.toString() ?? 'Offer details',
                'message': btnDetails['information']?.toString() ?? '',
                'params': {
                  if (btnDetails['media'] is List) 'media': btnDetails['media'],
                  if (btnUrl != null && btnUrl.isNotEmpty) 'ctaUrl': btnUrl,
                  if (el['text'] != null) 'ctaText': el['text'],
                },
              };
            } else {
              btnOnTap = cardAction;
            }
          } else if (btnUrl != null &&
              btnUrl.trim().isNotEmpty &&
              btnUrl.trim() != 'https://') {
            final linkTarget =
                el['linkTarget']?.toString().trim().toLowerCase() ?? '';
            String resolvedActionType = btnActionType;
            if (linkTarget == 'external' ||
                linkTarget == 'external_url' ||
                linkTarget == 'external-browser') {
              resolvedActionType = 'external_url';
            } else if (linkTarget == 'in-app' ||
                linkTarget == 'in_app' ||
                linkTarget == 'in-app-browser' ||
                linkTarget == 'in_app_webview') {
              resolvedActionType = 'in_app_webview';
            }
            btnOnTap = {
              'type': resolvedActionType,
              'url': btnUrl.trim(),
              'title': el['text']?.toString(),
            };
          }
          inner = {
            'type': 'button',
            'text': (el['text'] ?? 'Learn More').toString(),
            'fontSize': _toDouble(el['size'] ?? el['fontSize']) ?? 13,
            'fontFamily': el['family']?.toString(),
            'fontWeight': el['bold'] == true ? 'bold' : 'semibold',
            'italic': el['italic'] == true,
            'underline': el['underline'] == true,
            'textColor': el['color']?.toString() ?? '#FFFFFF',
            'backgroundColor': el['fill']?.toString() ?? '#111111',
            'borderRadius': _toDouble(el['radius']) ?? 10,
            'style': el['btnSize']?.toString() == 'compact'
                ? 'compact_pill'
                : 'filled_pill',
            'align': el['align']?.toString() ?? 'center',
            'fullWidth': true,
            if (btnOnTap != null) 'onTap': btnOnTap,
          };
          break;
      }

      if (inner != null) {
        normalizedChildren.add({
          'type': 'canvas_item',
          'x': elX,
          'y': elY,
          'width': elW,
          'height': elH,
          'child': inner,
        });
      }
    }

    final rootJson = <String, dynamic>{
      'type': 'canvas_box',
      'baseWidth': rectW,
      'baseHeight': rectH,
      'borderRadius': rectRadius,
      'backgroundColor': rectFill,
      'margin': {'horizontal': 0, 'vertical': 4},
      if (cardAction != null) 'onTap': cardAction,
      'children': normalizedChildren,
    };

    final tracking = json['tracking'] is Map
        ? SduiAdTracking.fromJson(json['tracking'])
        : SduiAdTracking(
            trackingToken: json['trackingToken']?.toString(),
            impressionUrl: json['impressionUrl']?.toString(),
            clickUrl: json['clickUrl']?.toString(),
          );

    return SduiAdModel(
      adId: (json['id'] ?? rect['id'] ?? 'canvas_ad_${placementCode}').toString(),
      placementCode: placementCode,
      displayPosition: SduiAdPosition.fromString(rect['placement']?.toString()),
      schemaVersion: 1,
      root: SduiNode.fromJson(rootJson),
      tracking: tracking,
      rawJson: json,
    );
  }

  /// Auto-enables `/home` and wildcard `*` list slots when ads exist for
  /// `home-top`, `home-bottom`, or `home-feed` and no explicit `screenConfigs`
  /// were provided in the JSON.
  static void _ensureDefaultScreenConfigs(
    Map<String, SduiScreenPlacementConfig> screenConfigs,
    Map<String, List<SduiAdModel>> adsByPlacement,
  ) {
    final hasTop = (adsByPlacement['home-top'] ?? const []).isNotEmpty;
    final hasBottom = (adsByPlacement['home-bottom'] ?? const []).isNotEmpty;
    final hasFeed = (adsByPlacement['home-feed'] ?? const []).isNotEmpty;

    if (!screenConfigs.containsKey('/home') && (hasTop || hasBottom || hasFeed)) {
      screenConfigs['/home'] = SduiScreenPlacementConfig(
        route: '/home',
        topBanner: SduiSlotConfig(enabled: hasTop, placementCode: 'home-top'),
        bottomBanner:
            SduiSlotConfig(enabled: hasBottom, placementCode: 'home-bottom'),
        inList: SduiSlotConfig(
          enabled: hasFeed,
          placementCode: 'home-feed',
          interval: 3,
        ),
      );
    }

    if (!screenConfigs.containsKey('*') && hasFeed) {
      screenConfigs['*'] = SduiScreenPlacementConfig(
        route: '*',
        inList: const SduiSlotConfig(
          enabled: true,
          placementCode: 'home-feed',
          interval: 3,
        ),
      );
    }
  }

  static Map<String, dynamic>? _extractDesignPhone(dynamic raw) {
    dynamic decoded = raw;
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      try {
        decoded = jsonDecode(trimmed);
      } catch (_) {
        return null;
      }
    }
    if (decoded is! Map) return null;
    final map = Map<String, dynamic>.from(decoded);
    final phone = map['phone'];
    if (phone is Map) {
      final phoneMap = Map<String, dynamic>.from(phone);
      if (phoneMap['details'] == null && map['details'] != null) {
        phoneMap['details'] = map['details'];
      }
      return phoneMap;
    }
    if (phone is String && phone.trim().isNotEmpty) {
      try {
        final phoneDecoded = jsonDecode(phone);
        if (phoneDecoded is Map) {
          final phoneMap = Map<String, dynamic>.from(phoneDecoded);
          if (phoneMap['details'] == null && map['details'] != null) {
            phoneMap['details'] = map['details'];
          }
          return phoneMap;
        }
      } catch (_) {}
    }
    if (_isCanvasPayload(map) ||
        map.containsKey('root') ||
        map.containsKey('sdui')) {
      return map;
    }
    return null;
  }

  static bool _hasDetailsContent(Map<String, dynamic>? details) {
    if (details == null) return false;
    final hasTitle = details['title']?.toString().trim().isNotEmpty ?? false;
    final hasInfo =
        details['information']?.toString().trim().isNotEmpty ?? false;
    final hasMedia =
        details['media'] is List && (details['media'] as List).isNotEmpty;
    return hasTitle || hasInfo || hasMedia;
  }

  static double? _toDouble(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
}
