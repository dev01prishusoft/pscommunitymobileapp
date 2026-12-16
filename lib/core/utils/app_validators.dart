import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';

class AppValidators {
  static final RegExp _mobileRegex = RegExp(r'^[0-9]{10}$');
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9.!#$%&'
    "'"
    r'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$',
  );

  static String? required(String? value, {String? customMessage}) {
    if (value == null || value.trim().isEmpty) {
      return customMessage ?? LK.fieldRequired.tr;
    }
    return null;
  }

  static String? mobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return LK.pleaseEnterMobile.tr;
    }
    if (!_mobileRegex.hasMatch(value.trim())) {
      return LK.pleaseEnterValidMobile.tr;
    }
    return null;
  }

  static String? optionalMobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    if (!_mobileRegex.hasMatch(value.trim())) {
      return LK.pleaseEnterValidMobile.tr;
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return LK.pleaseEnterEmail.tr;
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return LK.pleaseEnterValidEmail.tr;
    }
    return null;
  }

  static String? optionalEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return LK.pleaseEnterValidEmail.tr;
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return LK.pleaseEnterPassword.tr;
    }
    return null;
  }

  static String? complexPassword(String? value) {
    if (value == null || value.isEmpty) {
      return LK.pleaseEnterPassword.tr;
    }
    if (value.length < 8) {
      return LK.passwordMinLength.tr;
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return LK.passwordLowercase.tr;
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return LK.passwordUppercase.tr;
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return LK.passwordNumber.tr;
    }
    if (!RegExp(r'[!@#\$&*~]').hasMatch(value)) {
      return LK.passwordSpecialChar.tr;
    }
    return null;
  }

  static String? otp(String? value) {
    if (value == null || value.trim().isEmpty) {
      return LK.pleaseEnterOTP.tr;
    }
    if (value.length < 4) {
      return LK.pleaseEnterValidOTP.tr;
    }
    return null;
  }

  static final RegExp _hostRegex = RegExp(
    r'^([a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}$',
  );

  static String? url(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final trimmed = value.trim();
    final uri = Uri.tryParse(
      trimmed.contains('://') ? trimmed : 'https://$trimmed',
    );
    if (uri == null || uri.host.isEmpty) {
      return LK.pleaseEnterValidURL.tr;
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return LK.pleaseEnterValidURL.tr;
    }
    if (!_hostRegex.hasMatch(uri.host)) {
      return LK.pleaseEnterValidURL.tr;
    }
    return null;
  }

  /// Allows empty/null values, but requires a valid number strictly greater than 0 when provided.
  static String? optionalGreaterThanZero(String? value, {String? fieldName}) {
    if (value == null || value.trim().isEmpty) return null;
    final numVal = double.tryParse(value.trim());
    if (numVal == null || numVal <= 0) {
      return fieldName != null
          ? '$fieldName must be greater than 0'
          : 'Value must be greater than 0';
    }
    return null;
  }
}
