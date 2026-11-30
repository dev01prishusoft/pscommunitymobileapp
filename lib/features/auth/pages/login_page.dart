import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pscommunitymobileapp/core/constants/app_environment.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/widgets/app_inline_error.dart';
import 'package:pscommunitymobileapp/core/widgets/app_primary_button.dart';
import 'package:pscommunitymobileapp/core/widgets/app_text_field.dart';
import 'package:pscommunitymobileapp/core/widgets/app_webview_page.dart';
import 'package:pscommunitymobileapp/features/auth/controllers/login_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginController _controller;

  final formKey = GlobalKey<FormState>();
  final mobileController = TextEditingController();
  final passwordController = TextEditingController();
  Timer? _longPressTimer;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(LoginController(Get.find()));
  }

  @override
  void dispose() {
    _longPressTimer?.cancel();
    mobileController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _startLongPressTimer() {
    _longPressTimer?.cancel();
    _longPressTimer = Timer(const Duration(seconds: 5), _applyCustomBaseUrl);
  }

  void _cancelLongPressTimer() {
    _longPressTimer?.cancel();
  }

  void _applyCustomBaseUrl() {
    _cancelLongPressTimer();
    final customUrl = "https://communityapi.prishusoft.com:5055";
    AppEnvironment.updateCustomUrls(customUrl: customUrl);
    HapticFeedback.vibrate();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                LK.byContinuingYouAgree.tr,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => Get.to<void>(
                      () => AppWebViewPage(
                        title: LK.privacyPolicy.tr,
                        url: AppEnvironment.I.privacyPolicyUrl,
                      ),
                    ),
                    child: Text(
                      LK.privacyPolicy.tr,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '  •  ',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.to<void>(
                      () => AppWebViewPage(
                        title: LK.termsAndConditions.tr,
                        url: AppEnvironment.I.termsAndConditionsUrl,
                      ),
                    ),
                    child: Text(
                      LK.termsAndConditions.tr,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.pagePadding,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPressDown: (_) => _startLongPressTimer(),
                  onLongPressStart: (_) {},
                  onLongPressEnd: (_) => _cancelLongPressTimer(),
                  onLongPressCancel: _cancelLongPressTimer,
                  onSecondaryLongPressDown: (_) => _startLongPressTimer(),
                  onSecondaryLongPressStart: (_) {},
                  onSecondaryLongPressEnd: (_) => _cancelLongPressTimer(),
                  onSecondaryLongPressCancel: _cancelLongPressTimer,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: 160.h),
                    child: Image.asset(
                      'assets/images/banner_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                AppSpacing.vXxl,
                Card(
                  color: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Form(
                    key: formKey,
                    child:
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              LK.welcomeBack.tr,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.displaySmall.copyWith(
                                color: AppColors.black,
                                letterSpacing: 0.5,
                              ),
                            ),
                            AppSpacing.vS,
                            Text(
                              LK.loginSubtitle.tr,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.grey,
                              ),
                            ),
                            AppSpacing.vXxxl,
                            AppTextField(
                              label: LK.mobileNumber.tr,
                              controller: mobileController,
                              hint: LK.mobileHint.tr,
                              icon: Iconsax.mobile_copy,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(10),
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: _controller.validateMobile,
                            ),
                            AppSpacing.vXl,
                            Obx(
                              () => AppTextField(
                                label: LK.password.tr,
                                controller: passwordController,
                                hint: LK.passwordHint.tr,
                                icon: Iconsax.lock_circle_copy,
                                obscureText: _controller.obscurePassword.value,
                                suffixIcon: IconButton(
                                  onPressed:
                                      _controller.togglePasswordVisibility,
                                  icon: Icon(
                                    _controller.obscurePassword.value
                                        ? Iconsax.eye_copy
                                        : Iconsax.eye_slash_copy,
                                    color: AppColors.grey,
                                    size: 20.sp,
                                  ),
                                ),
                                validator: _controller.validatePassword,
                              ),
                            ),
                            AppSpacing.vXxxl,
                            Obx(
                              () => AppPrimaryButton(
                                text: LK.signIn.tr,
                                onPressed: () => _controller.submit(
                                  formKey: formKey,
                                  mobile: mobileController.text,
                                  password: passwordController.text,
                                ),
                                isLoading: _controller.isFormLoading,
                              ),
                            ),
                            Obx(() {
                              final error = _controller.formError.value;
                              if (error == null) return SizedBox.shrink();
                              return Column(
                                children: [
                                  AppSpacing.vL,
                                  AppInlineError(message: error),
                                ],
                              );
                            }),
                          ],
                        ).paddingSymmetric(
                          horizontal: AppSpacing.xxxl,
                          vertical: 30.h,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
