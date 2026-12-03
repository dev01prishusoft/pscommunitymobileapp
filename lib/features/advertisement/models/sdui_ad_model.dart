import 'package:flutter/material.dart';
import 'sdui_node.dart';

/// Where within a screen an ad should be rendered based on `rectangle.placement`.
enum SduiAdPosition {
  top,
  bottom,
  list,
  any;

  static SduiAdPosition fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'top':
        return SduiAdPosition.top;
      case 'bottom':
        return SduiAdPosition.bottom;
      case 'list':
      case 'in-list':
      case 'in_list':
      case 'feed':
        return SduiAdPosition.list;
      default:
        return SduiAdPosition.any;
    }
  }
}

/// Parses `#RRGGBB` or `#AARRGGBB` hex strings safely.
Color? parseSduiColor(String? hex) {
  if (hex == null) return null;
  var clean = hex.trim().replaceAll('#', '');
  if (clean.length == 6) {
    clean = 'FF$clean';
  }
  if (clean.length != 8) return null;
  final intVal = int.tryParse(clean, radix: 16);
  return intVal != null ? Color(intVal) : null;
}

@immutable
class SduiAdTracking {
  final String? impressionUrl;
  final String? clickUrl;
  final String? trackingToken;

  const SduiAdTracking({
    this.impressionUrl,
    this.clickUrl,
    this.trackingToken,
  });

  factory SduiAdTracking.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return const SduiAdTracking();
    return SduiAdTracking(
      impressionUrl: json['impressionUrl']?.toString(),
      clickUrl: json['clickUrl']?.toString(),
      trackingToken: json['trackingToken']?.toString(),
    );
  }
}

/// Pure Server-Driven UI advertisement model.
/// The entire UI layout is described by [root] ([SduiNode] tree).
@immutable
class SduiAdModel {
  final String adId;
  final String placementCode;
  final SduiAdPosition displayPosition;
  final int schemaVersion;
  final SduiNode root;
  final SduiAdTracking tracking;
  final Map<String, dynamic> rawJson;

  const SduiAdModel({
    required this.adId,
    required this.placementCode,
    this.displayPosition = SduiAdPosition.any,
    this.schemaVersion = 1,
    required this.root,
    this.tracking = const SduiAdTracking(),
    this.rawJson = const {},
  });

  /// Supports:
  /// - `{ id, placementCode, sdui: { schemaVersion, root: { ... } } }`
  /// - `{ id, placementCode, root: { ... } }`
  /// - `{ id, placementCode, sdui: { type: "container", ... } }`
  factory SduiAdModel.fromJson(Map<String, dynamic> json) {
    final sduiNode = json['sdui'] is Map<String, dynamic>
        ? json['sdui'] as Map<String, dynamic>
        : json;

    final dynamic rawRoot = sduiNode['root'] ??
        (sduiNode.containsKey('type') ? sduiNode : json['root']);

    final rawVersion = sduiNode['schemaVersion'] ?? json['schemaVersion'];
    final schemaVersion = rawVersion is int
        ? rawVersion
        : int.tryParse(rawVersion?.toString() ?? '') ?? 1;

    return SduiAdModel(
      adId: (json['adId'] ?? json['id'] ?? sduiNode['adId'] ?? '').toString(),
      placementCode:
          (json['placementCode'] ?? sduiNode['placementCode'] ?? 'general')
              .toString()
              .trim()
              .toLowerCase(),
      schemaVersion: schemaVersion,
      root: SduiNode.fromJson(rawRoot),
      tracking: SduiAdTracking.fromJson(
        sduiNode['tracking'] ?? json['tracking'],
      ),
      rawJson: json,
    );
  }
}
