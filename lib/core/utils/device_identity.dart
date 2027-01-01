import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/secure_storage_service.dart';
import 'package:pscommunitymobileapp/core/utils/uuid_generator.dart';

/// Immutable snapshot of the current device's non-hardware audit metadata.
class DeviceInfoData {
  const DeviceInfoData({
    required this.deviceId,
    required this.deviceModel,
    required this.platform,
    required this.osVersion,
    required this.appVersion,
  });

  final String deviceId;
  final String deviceModel;
  final String platform;
  final String osVersion;
  final String appVersion;
}

/// Manages the persistent random device ID and non-sensitive device metadata
/// (model, platform, OS version, app version) for activity audit headers.
///
/// Never collects hardware identifiers (IMEI, serial number, advertising ID),
/// contacts, or location.
class DeviceIdentity {
  DeviceIdentity(
    this._storage, {
    DeviceInfoPlugin? deviceInfoPlugin,
    Future<PackageInfo> Function()? packageInfoLoader,
    String Function()? uuidGenerator,
  }) : _deviceInfoPlugin = deviceInfoPlugin ?? DeviceInfoPlugin(),
       _packageInfoLoader = packageInfoLoader ?? PackageInfo.fromPlatform,
       _uuidGenerator = uuidGenerator ?? generateUuidV4;

  static const String storageKey = 'audit_device_id';
  static const String unknownValue = 'unknown';

  final SecureStorageService _storage;
  final DeviceInfoPlugin _deviceInfoPlugin;
  final Future<PackageInfo> Function() _packageInfoLoader;
  final String Function() _uuidGenerator;

  String? _cachedDeviceId;
  Future<String>? _inFlightDeviceId;
  DeviceInfoData? _cachedInfo;
  Future<DeviceInfoData>? _inFlightInfo;

  /// Returns the persisted random device ID, creating and storing it once if
  /// absent. Logout does not clear this key.
  Future<String> getOrCreateDeviceId() {
    final cached = _cachedDeviceId;
    if (cached != null && cached.isNotEmpty) {
      return Future<String>.value(cached);
    }
    return _inFlightDeviceId ??= _loadOrCreateDeviceId().whenComplete(() {
      _inFlightDeviceId = null;
    });
  }

  Future<String> _loadOrCreateDeviceId() async {
    try {
      final existing = await _storage.read(storageKey);
      if (existing != null && existing.trim().isNotEmpty) {
        _cachedDeviceId = existing.trim();
        return _cachedDeviceId!;
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'DeviceIdentity.read failed',
      );
    }

    final created = _uuidGenerator();
    _cachedDeviceId = created;
    try {
      await _storage.write(storageKey, created);
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'DeviceIdentity.write failed',
      );
    }
    return created;
  }

  /// Returns cached device metadata, reading it once from the platform plugins.
  /// Any plugin failure safely falls back to `'unknown'` and never throws.
  Future<DeviceInfoData> getDeviceInfo() {
    final cached = _cachedInfo;
    if (cached != null) {
      return Future<DeviceInfoData>.value(cached);
    }
    return _inFlightInfo ??= _loadDeviceInfo().whenComplete(() {
      _inFlightInfo = null;
    });
  }

  Future<DeviceInfoData> _loadDeviceInfo() async {
    final results = await Future.wait<dynamic>([
      getOrCreateDeviceId(),
      _readPlatformModelAndOs(),
      _readAppVersion(),
    ]);

    final deviceId = results[0] as String;
    final platformDetails = results[1] as ({String platform, String model, String os});
    final appVersion = results[2] as String;

    final data = DeviceInfoData(
      deviceId: deviceId,
      deviceModel: platformDetails.model,
      platform: platformDetails.platform,
      osVersion: platformDetails.os,
      appVersion: appVersion,
    );
    _cachedInfo = data;
    return data;
  }

  String _currentPlatformName() {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      default:
        return unknownValue;
    }
  }

  Future<({String platform, String model, String os})>
  _readPlatformModelAndOs() async {
    final platform = _currentPlatformName();
    try {
      if (kIsWeb) {
        final web = await _deviceInfoPlugin.webBrowserInfo;
        final browser = web.browserName.name.trim();
        final os = (web.platform ?? '').trim();
        return (
          platform: platform,
          model: browser.isNotEmpty ? browser : unknownValue,
          os: os.isNotEmpty ? os : unknownValue,
        );
      }

      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final android = await _deviceInfoPlugin.androidInfo;
          final manufacturer = android.manufacturer.trim();
          final rawModel = android.model.trim();
          final combinedModel = _combineManufacturerAndModel(
            manufacturer,
            rawModel,
          );
          final release = android.version.release.trim();
          return (
            platform: platform,
            model: combinedModel.isNotEmpty ? combinedModel : unknownValue,
            os: release.isNotEmpty ? release : unknownValue,
          );
        case TargetPlatform.iOS:
          final ios = await _deviceInfoPlugin.iosInfo;
          final machine = ios.utsname.machine.trim();
          final fallbackModel = ios.model.trim();
          final model = machine.isNotEmpty ? machine : fallbackModel;
          final sysVer = ios.systemVersion.trim();
          return (
            platform: platform,
            model: model.isNotEmpty ? model : unknownValue,
            os: sysVer.isNotEmpty ? sysVer : unknownValue,
          );
        default:
          return (platform: platform, model: unknownValue, os: unknownValue);
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'DeviceIdentity._readPlatformModelAndOs failed',
      );
      return (platform: platform, model: unknownValue, os: unknownValue);
    }
  }

  static String _combineManufacturerAndModel(String manufacturer, String model) {
    if (manufacturer.isEmpty) return model;
    if (model.isEmpty) return manufacturer;
    if (model.toLowerCase().startsWith(manufacturer.toLowerCase())) {
      return model;
    }
    return '$manufacturer $model';
  }

  Future<String> _readAppVersion() async {
    try {
      final info = await _packageInfoLoader();
      final ver = info.version.trim();
      return ver.isNotEmpty ? ver : unknownValue;
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'DeviceIdentity._readAppVersion failed',
      );
      return unknownValue;
    }
  }
}
