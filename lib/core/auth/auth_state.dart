import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/painting.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/constants/app_environment.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/localization/localization_service.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart'
    as pscommunitymobileapp_api_client;
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/token_manager.dart';
import 'package:pscommunitymobileapp/core/module_permission/module_permission.dart';
import 'package:pscommunitymobileapp/features/samaj/controllers/samaj_controller.dart';
import 'package:pscommunitymobileapp/core/widgets/app_drawer.dart';
import 'package:pscommunitymobileapp/features/advertisement/controllers/advertisement_controller.dart';
import 'package:pscommunitymobileapp/features/advertisement/services/ad_screen_config_service.dart';
import 'package:pscommunitymobileapp/features/advertisement/services/advertisement_tracking_service.dart';

class AuthState {
  AuthState(this._tokenManager) {
    _updateAuthStatus();
    ever(_tokenManager.authState, (_) => _updateAuthStatus());
  }

  final TokenManager _tokenManager;
  final RxBool isAuthenticated = false.obs;
  bool _isLoggingOut = false;

  void _updateAuthStatus() {
    isAuthenticated.value = _tokenManager.hasToken;
  }

  void logout() {
    _revokeTokenCall();
    _tokenManager.clearTokens();
    if (Get.isRegistered<ModulePermissionService>()) {
      Get.find<ModulePermissionService>().clear();
    }
    if (Get.isRegistered<SamajController>()) {
      Get.find<SamajController>().clear();
    }
    if (Get.isRegistered<DrawerUserController>()) {
      Get.delete<DrawerUserController>(force: true);
    }
    if (Get.isRegistered<AdvertisementTrackingService>()) {
      Get.find<AdvertisementTrackingService>().clear();
    }
    if (Get.isRegistered<AdvertisementController>()) {
      Get.find<AdvertisementController>().clear();
    }
    if (Get.isRegistered<AdScreenConfigService>()) {
      Get.find<AdScreenConfigService>().clear();
    }
    final locService = Get.find<LocalizationService>();
    locService.clearLanguages();
    locService.resetToDefaultLocale();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    AppEnvironment.resetToDefault();
  }

  Future<void> _revokeTokenCall() async {
    final token = _tokenManager.refreshToken;
    if (token != null && token.isNotEmpty) {
      try {
        if (Get.isRegistered<pscommunitymobileapp_api_client.ApiClient>()) {
          final apiClient =
              Get.find<pscommunitymobileapp_api_client.ApiClient>();
          try {
            final deviceUniqueId = _tokenManager.authState.value.deviceUniqueId;
            final queryParams =
                deviceUniqueId != null && deviceUniqueId.isNotEmpty
                ? '?tokenUniqueId=$deviceUniqueId'
                : '';

            await apiClient
                .post(
                  '/api/v1/auth/member-revoke-token$queryParams',
                  data: '"$token"',
                )
                .timeout(const Duration(seconds: 5));
          } catch (e, stack) {
            CrashReporter.recordError(
              e,
              stack,
              reason: 'AuthState._revokeTokenCall: API revoke token failed',
            );
          }
        }
      } catch (e, stack) {
        CrashReporter.recordError(
          e,
          stack,
          reason: 'AuthState._revokeTokenCall: failed',
        );
      }
    }

    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'AuthState._revokeTokenCall: deleteToken failed',
      );
    }
  }

  Future<void> logoutAndRedirect() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    try {
      await _revokeTokenCall();
      await _tokenManager.clearTokens();
      if (Get.isRegistered<ModulePermissionService>()) {
        await Get.find<ModulePermissionService>().clear();
      }
      if (Get.isRegistered<SamajController>()) {
        Get.find<SamajController>().clear();
      }
      if (Get.isRegistered<DrawerUserController>()) {
        Get.delete<DrawerUserController>(force: true);
      }
      if (Get.isRegistered<AdvertisementTrackingService>()) {
        Get.find<AdvertisementTrackingService>().clear();
      }
      if (Get.isRegistered<AdvertisementController>()) {
        Get.find<AdvertisementController>().clear();
      }
      if (Get.isRegistered<AdScreenConfigService>()) {
        await Get.find<AdScreenConfigService>().clear();
      }
      final locService = Get.find<LocalizationService>();
      locService.clearLanguages();
      await locService.resetToDefaultLocale();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      AppEnvironment.resetToDefault();
      if (Get.currentRoute != AppRouter.login) {
        await Get.offAllNamed<void>(AppRouter.login);
      }
    } finally {
      _isLoggingOut = false;
    }
  }

  Future<void> deleteAccountAndRedirect() async {
    final memberId = _tokenManager.memberId;
    if (memberId != null) {
      if (Get.isRegistered<pscommunitymobileapp_api_client.ApiClient>()) {
        final apiClient = Get.find<pscommunitymobileapp_api_client.ApiClient>();
        try {
          await apiClient.post('/api/v1/member/active-inactive/$memberId');
        } catch (e, stack) {
          CrashReporter.recordError(
            e,
            stack,
            reason:
                'AuthState.deleteAccountAndRedirect: active-inactive API failed for memberId: $memberId',
          );
        }
      }
    }
    await logoutAndRedirect();
  }
}
