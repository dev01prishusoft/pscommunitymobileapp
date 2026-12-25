import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pscommunitymobileapp/core/localization/localization_service.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/features/advertisement/widgets/sdui_ad_scaffold.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/utils/token_manager.dart';
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/utils/app_formatters.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/app_validators.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_date_picker.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_dropdown.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_text_field.dart';
import 'package:pscommunitymobileapp/core/widgets/app_snackbar.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_time_picker.dart';
import 'package:pscommunitymobileapp/core/widgets/app_image_picker.dart';
import 'package:pscommunitymobileapp/core/widgets/app_location_autocomplete.dart';
import 'package:pscommunitymobileapp/core/widgets/app_primary_button.dart';
import 'package:pscommunitymobileapp/core/widgets/profile_update_status_badge.dart';
import 'package:pscommunitymobileapp/core/widgets/responsive_containers.dart';
import 'package:pscommunitymobileapp/core/models/member.dart';
import 'package:pscommunitymobileapp/core/models/profile_update_status.dart';
import 'package:pscommunitymobileapp/features/member/controllers/profile_form_controller.dart';
import 'package:pscommunitymobileapp/features/member/widgets/profile_addresses_step_section.dart';
import 'package:pscommunitymobileapp/features/member/widgets/profile_education_step_section.dart';
import 'package:pscommunitymobileapp/features/member/widgets/profile_work_step_section.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final String _controllerTag;
  late final ProfileFormController controller;
  final ScrollController _scrollController = ScrollController();
  final ScrollController _headerScrollController = ScrollController();
  final List<GlobalKey> _stepKeys = List.generate(7, (index) => GlobalKey());
  late final PageController _pageController;
  int _currentStep = 0;
  bool _isLoading = true;

  String get _nativeLangSuffix {
    if (!Get.isRegistered<LocalizationService>()) return '';
    final langs = Get.find<LocalizationService>().languages;
    if (langs.length <= 1) return '';
    final hasNonEn = langs.any(
      (l) => !l.code.toLowerCase().startsWith('en'),
    );
    if (!hasNonEn) return '';
    return ' (${LK.nativeLangName.tr})';
  }

  @override
  void initState() {
    super.initState();
    _controllerTag = UniqueKey().toString();
    controller = Get.put(ProfileFormController(), tag: _controllerTag);
    _pageController = PageController(initialPage: _currentStep);
    _loadMemberData();
  }

  Future<void> _loadMemberData({bool showLoader = true}) async {
    final tokenManager = Get.find<TokenManager>();
    final memberId = tokenManager.memberId;
    if (memberId == null) return;

    try {
      final apiClient = Get.find<ApiClient>();
      final response = await apiClient.getParsed<Member>(
        '/api/v1/member/$memberId',
        fromJsonT: (json) => Member.fromJson(json as Map<String, dynamic>),
      );

      final member = response.dataOrNull?.data;
      if (member != null) {
        controller.loadFromMember(member);
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason:
            'EditProfilePage._loadMemberProfile failed for member $memberId',
      );
    } finally {
      if (showLoader && mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _headerScrollController.dispose();
    _pageController.dispose();
    Get.delete<ProfileFormController>(tag: _controllerTag);
    super.dispose();
  }

  void _animateToStep(int index) {
    _pageController.jumpToPage(index);
  }

  static const int _workStep = 5;
  static const int _commentStep = 6;
  bool _isFinishing = false;

  Future<void> _saveAndContinue(bool hasChanges) async {
    if (_isFinishing) return;
    if (_currentStep == 0 || _currentStep == 2 || _currentStep == 3) {
      final valid = controller.formKey.currentState?.validate() ?? true;
      if (!valid) return;
    }
    if (_currentStep == 3 && controller.addresses.isEmpty) {
      controller.showListErrors.value = true;
      return;
    }
    if (hasChanges) {
      final success = await controller.submitForm(
        successMessage: LK.editProfileRequestSent.tr,
        navigateBack: false,
        syncAddresses: _currentStep == 3,
      );
      if (!success || !mounted) return;
      if (_currentStep == 0) {
        await _loadMemberData(showLoader: false);
      }
    }

    if (_currentStep < _workStep) {
      _animateToStep(_currentStep + 1);
      return;
    }

    // Comment step is only needed when changes were sent for approval.
    if (controller.isPendingApproval.value) {
      _animateToStep(_commentStep);
      return;
    }

    await _finish(delay: hasChanges);
  }

  Future<void> _submitComment() async {
    if (_isFinishing) return;
    final success = await controller.submitEditRequestComment(
      controller.currentMember?.memberId,
    );
    if (!success || !mounted) return;

    PSDelightToastBar(
      snackbarDuration: const Duration(seconds: 3),
      builder: (context) => ToastCard(
        title: LK.success.tr,
        subtitle: LK.editProfileRequestSent.tr,
      ),
    ).show();
    await _finish(delay: true);
  }

  Future<void> _finish({required bool delay}) async {
    _isFinishing = true;
    if (delay) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    }
    await Get.offAllNamed<void>(AppRouter.home);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: Platform.isAndroid,
      child: SduiAdScaffold(
        route: AppRouter.editProfile,
        appBar: AppBar(
          title: Text(LK.editProfile.tr),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ResponsiveFormContainer(
                child: Form(
                  key: controller.formKey,
                  child: Column(
                    children: [
                      _buildStepProgressIndicator(),
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          onPageChanged: (index) {
                            setState(() {
                              _currentStep = index;
                            });
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              final context = _stepKeys[index].currentContext;
                              if (context != null &&
                                  _headerScrollController.hasClients) {
                                Scrollable.ensureVisible(
                                  context,
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOut,
                                  alignment: 0.5,
                                );
                              }
                            });
                          },
                          children: [
                            KeepAliveStepWrapper(child: _buildStepPersonal()),
                            KeepAliveStepWrapper(child: _buildStepContact()),
                            KeepAliveStepWrapper(child: _buildStepFamily()),
                            KeepAliveStepWrapper(child: _buildStepAddresses()),
                            KeepAliveStepWrapper(child: _buildStepEducation()),
                            KeepAliveStepWrapper(child: _buildStepWork()),
                            KeepAliveStepWrapper(
                              child: _buildStepReviewSubmit(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        bottomNavigationBar: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 16.w),
          decoration: BoxDecoration(
            color: AppColors.white,
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Row(
            children: [
              if (_currentStep > 0)
                TextButton.icon(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppColors.primary,
                  ),
                  onPressed: () {
                    _animateToStep(_currentStep - 1);
                  },
                  label: Text(
                    LK.back.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (_currentStep > 0) Spacer(),
              Expanded(
                child: Obx(() {
                  final hasChanges = controller.hasChanges;
                  final isFormLoading = controller.isFormLoading;

                  final isCommentStep = _currentStep == _commentStep;

                  return AppPrimaryButton(
                    text: isCommentStep ? LK.submit.tr : LK.nextAndSave.tr,
                    height: 50.h,
                    onPressed: isCommentStep
                        ? _submitComment
                        : () => _saveAndContinue(hasChanges),
                    isLoading: isFormLoading,
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepProgressIndicator() {
    return Obx(() {
      final steps = [
        {'title': LK.personal.tr, 'icon': Icons.person_outline},
        {'title': LK.contactVerify.tr, 'icon': Icons.contact_phone_outlined},
        {'title': LK.familyParents.tr, 'icon': Icons.family_restroom_outlined},
        {
          'title': '${LK.addressesTab.tr} (${controller.addresses.length})',
          'icon': Icons.location_on_outlined,
        },
        {
          'title': '${LK.educationTab.tr} (${controller.educationList.length})',
          'icon': Icons.school_outlined,
        },
        {'title': LK.workHistory.tr, 'icon': Icons.work_outline},
        if (controller.isPendingApproval.value)
          {'title': LK.editRequestComment.tr, 'icon': Icons.comment_outlined},
      ];

      return Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
          border: Border(
            bottom: BorderSide(
              color: AppColors.grey.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
        ),
        child: SingleChildScrollView(
          controller: _headerScrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List.generate(steps.length, (index) {
              final step = steps[index];
              final isActive = _currentStep == index;
              final isCompleted = _currentStep > index;

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    key: _stepKeys[index],
                    onTap: () => _animateToStep(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primary
                            : isCompleted
                            ? AppColors.primary.withValues(alpha: 0.08)
                            : AppColors.grey.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isActive
                              ? AppColors.primary
                              : isCompleted
                              ? AppColors.primary.withValues(alpha: 0.25)
                              : AppColors.grey.withValues(alpha: 0.15),
                          width: 1,
                        ),
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.2,
                                  ),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isCompleted
                                ? Icons.check_circle
                                : (step['icon'] as IconData),
                            size: 15,
                            color: isActive
                                ? AppColors.white
                                : isCompleted
                                ? AppColors.primary
                                : AppColors.grey,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            step['title'] as String,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: isActive
                                  ? AppColors.white
                                  : isCompleted
                                  ? AppColors.primary
                                  : AppColors.grey,
                              fontWeight: isActive
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (index < steps.length - 1)
                    Container(
                      width: 20,
                      height: 1.5,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      color: isCompleted
                          ? AppColors.primary
                          : AppColors.grey.withValues(alpha: 0.2),
                    ),
                ],
              );
            }),
          ),
        ),
      );
    });
  }

  Widget _buildStepPersonal() {
    return SingleChildScrollView(
      controller: _scrollController,
      padding: AppSpacing.pM,
      child: Column(
        children: [
          _buildProfilePhotoSection(),
          AppSpacing.vM,
          Container(
            padding: AppSpacing.pL,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    AppSpacing.hM,
                    Text(LK.personal.tr, style: AppTextStyles.headlineSmall),
                  ],
                ),
                const Divider(height: 24),
                Obx(
                  () => AppFormDropdown<String>(
                    enableSearch: true,
                    value:
                        controller.personalInfo.nativePlaceList.contains(
                          controller.personalInfo.nativePlace.value,
                        )
                        ? controller.personalInfo.nativePlace.value
                        : null,
                    items: controller.personalInfo.nativePlaceList
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        controller.personalInfo.nativePlace.value = v ?? '',
                    label: LK.Native_Place.tr,
                    isRequired: controller.isNativePlaceRequired.value,
                    updateStatus: controller.getUpdateStatus(
                      'NativePlaceId',
                      idMap: controller.personalInfo.nativePlaceIdMap,
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.firstNameCtrl,
                    label: '${LK.firstName.tr}$_nativeLangSuffix',
                    isRequired: true,
                    originalValue: controller.currentMember?.firstName ?? '',
                    prefixIcon: const Icon(Icons.person_outline),
                    maxLength: 100,
                    updateStatus: controller.getUpdateStatus('FirstName'),
                  ),
                ),
                AppSpacing.vM,
                _buildFieldPair(
                  Obx(
                    () => AppFormTextField(
                      controller: controller.middleNameCtrl,
                      label: '${LK.middleName.tr}$_nativeLangSuffix',
                      isRequired: true,
                      originalValue: controller.currentMember?.middleName ?? '',
                      prefixIcon: const Icon(Icons.person_outline),
                      maxLength: 100,
                      updateStatus: controller.getUpdateStatus('MiddleName'),
                    ),
                  ),
                  Obx(
                    () => AppFormTextField(
                      controller: controller.lastNameCtrl,
                      label: '${LK.lastName.tr}$_nativeLangSuffix',
                      isRequired: true,
                      originalValue: controller.currentMember?.lastName ?? '',
                      prefixIcon: const Icon(Icons.person_outline),
                      maxLength: 100,
                      updateStatus: controller.getUpdateStatus('LastName'),
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.firstNameEnCtrl,
                    label: LK.firstNameEnglish.tr,
                    isRequired: true,
                    originalValue:
                        controller.currentMember?.firstNameEnglish ?? '',
                    prefixIcon: const Icon(Icons.language),
                    maxLength: 100,
                    updateStatus: controller.getUpdateStatus(
                      'FirstNameEnglish',
                    ),
                  ),
                ),
                AppSpacing.vM,
                _buildFieldPair(
                  Obx(
                    () => AppFormTextField(
                      controller: controller.middleNameEnCtrl,
                      label: LK.Middle_Name_English.tr,
                      isRequired: true,
                      originalValue:
                          controller.currentMember?.middleNameEnglish ?? '',
                      prefixIcon: const Icon(Icons.language),
                      maxLength: 100,
                      updateStatus: controller.getUpdateStatus(
                        'MiddleNameEnglish',
                      ),
                    ),
                  ),
                  Obx(
                    () => AppFormTextField(
                      controller: controller.lastNameEnCtrl,
                      label: LK.lastNameEnglish.tr,
                      isRequired: true,
                      originalValue:
                          controller.currentMember?.lastNameEnglish ?? '',
                      prefixIcon: const Icon(Icons.language),
                      maxLength: 100,
                      updateStatus: controller.getUpdateStatus(
                        'LastNameEnglish',
                      ),
                    ),
                  ),
                ),
                AppSpacing.vM,
                _buildFieldPair(
                  Obx(
                    () => AppFormDatePicker(
                      controller: controller.dobCtrl,
                      label: LK.birthDate.tr,
                      originalValue:
                          controller.currentMember?.dateOfBirth ?? '',
                      lastDate: DateTime.now(),
                      updateStatus: controller.getUpdateStatus('DateOfBirth'),
                    ),
                  ),
                  Obx(
                    () => AppFormTimePicker(
                      controller: controller.tobCtrl,
                      label: LK.birthTime.tr,
                      updateStatus: controller.getUpdateStatus(
                        'DateOfBirthTime',
                      ),
                    ),
                  ),
                ),
                _buildCheckbox(
                  LK.showDateOfBirthAndTime.tr,
                  controller.showDobAndTime,
                ),
                AppSpacing.vM,
                Obx(
                  () => AppLocationAutoComplete(
                    prefixIcon: Icon(Iconsax.location_copy),
                    controller: controller.bornPlaceCtrl,
                    label: LK.BornPlace.tr,
                    isRequired: true,
                    onLocationSelected: (location, lat, lng) {
                      if (controller.bornPlaceCtrl.text != location) {
                        controller.bornPlaceCtrl.text = location;
                      }
                      controller.bornPlaceLat.value = lat;
                      controller.bornPlaceLng.value = lng;
                    },
                    updateStatus: controller.getUpdateStatus('BornPlace'),
                  ),
                ),
                AppSpacing.vM,
                _buildFieldPair(
                  Obx(
                    () => AppFormDropdown<String>(
                      enableSearch: false,
                      value:
                          controller.genderList.contains(
                            controller.gender.value,
                          )
                          ? controller.gender.value
                          : null,
                      items:
                          (controller.genderList.isEmpty
                                  ? controller.defaultGenders
                                  : controller.genderList)
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e.tr),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => controller.gender.value = v!,
                      label: LK.gender.tr,
                      isRequired: true,
                      originalValue: controller.currentMember?.genderName ?? '',
                      updateStatus: controller.getUpdateStatus(
                        'GenderId',
                        idMap: controller.personalInfo.genderIdMap,
                      ),
                    ),
                  ),
                  Obx(
                    () => AppFormDropdown<String>(
                      enableSearch: false,
                      value:
                          controller.maritalStatusList.contains(
                            controller.maritalStatus.value,
                          )
                          ? controller.maritalStatus.value
                          : null,
                      items:
                          (controller.maritalStatusList.isEmpty
                                  ? controller.defaultMaritalStatuses
                                  : controller.maritalStatusList)
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e.tr),
                                ),
                              )
                              .toList(),
                      onChanged: (v) {
                        controller.maritalStatus.value = v!;
                        if (controller.isMaritalStatusMarried) {
                          controller.openToMarriage.value = false;
                        }
                      },
                      label: LK.maritalStatusLabel.tr,
                      isRequired: true,
                      originalValue:
                          controller.currentMember?.maritalStatusName ?? '',
                      updateStatus: controller.getUpdateStatus(
                        'MaritalStatusId',
                        idMap: controller.personalInfo.maritalStatusIdMap,
                      ),
                    ),
                  ),
                ),
                _buildFieldPair(
                  Obx(
                    () => AppFormDropdown<String>(
                      value:
                          controller.bloodGroupList.contains(
                            controller.bloodGroup.value,
                          )
                          ? controller.bloodGroup.value
                          : null,
                      items:
                          (controller.bloodGroupList.isEmpty
                                  ? controller.defaultBloodGroups
                                  : controller.bloodGroupList)
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => controller.bloodGroup.value = v!,
                      label: LK.bloodGroup.tr,
                      updateStatus: controller.getUpdateStatus(
                        'BloodGroupId',
                        idMap: controller.personalInfo.bloodGroupIdMap,
                      ),
                    ),
                  ),
                  Obx(
                    () => AppFormDropdown<String>(
                      value: (controller.signList.isEmpty
                              ? controller.defaultSigns
                              : controller.signList)
                          .contains(controller.sign.value)
                          ? controller.sign.value
                          : null,
                      items:
                          (controller.signList.isEmpty
                                  ? controller.defaultSigns
                                  : controller.signList)
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => controller.sign.value = v!,
                      label: LK.sign.tr,
                      updateStatus: controller.getUpdateStatus(
                        'signId',
                        idMap: controller.personalInfo.signIdMap,
                      ),
                    ),
                  ),
                ),
                _buildFieldPair(
                  Obx(
                    () => AppFormTextField(
                      controller: controller.weightCtrl,
                      label: LK.weightKg.tr,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [DecimalAutoInsertFormatter()],
                      prefixIcon: const Icon(Icons.monitor_weight_outlined),
                      maxLength: 6,
                      validator: (val) {
                        final gtZeroErr = AppValidators.optionalGreaterThanZero(
                          val,
                          errorMessage: LK.val_weight_gt_zero.tr,
                        );
                        if (gtZeroErr != null) return gtZeroErr;
                        if (val != null && val.isNotEmpty) {
                          if (val.replaceAll('.', '').length > 5) {
                            return LK.val_max_5_digits_allowed.tr;
                          }
                        }
                        return null;
                      },
                      updateStatus: controller.getUpdateStatus('Weight'),
                    ),
                  ),
                  Obx(
                    () => AppFormTextField(
                      controller: controller.heightCtrl,
                      label: controller.heightLabel,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [DecimalAutoInsertFormatter()],
                      prefixIcon: const Icon(Icons.height),
                      maxLength: 6,
                      validator: (val) {
                        final gtZeroErr = AppValidators.optionalGreaterThanZero(
                          val,
                          errorMessage: LK.val_height_gt_zero.tr,
                        );
                        if (gtZeroErr != null) return gtZeroErr;
                        if (val != null && val.isNotEmpty) {
                          if (val.replaceAll('.', '').length > 5) {
                            return LK.val_max_5_digits_allowed.tr;
                          }
                        }
                        return null;
                      },
                      updateStatus: controller.getUpdateStatus('Height'),
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _buildCheckbox(
                          LK.memberIsDemised.tr,
                          controller.isDemised,
                          updateStatus: controller.getUpdateStatus('IsDemised'),
                        ),
                      ),
                      if (controller.isDemised.value) ...[
                        AppSpacing.hM,
                        Expanded(
                          child: AppFormDatePicker(
                            controller: controller.demisedDateCtrl,
                            label: LK.demisedDate.tr,
                            dateFormat: 'dd/MM/yyyy',
                            lastDate: DateTime.now(),
                            updateStatus: controller.getUpdateStatus(
                              'DemisedDate',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContact() {
    return SingleChildScrollView(
      padding: AppSpacing.pM,
      child: Column(
        children: [
          Container(
            padding: AppSpacing.pL,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.contact_phone_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    AppSpacing.hM,
                    Text(
                      LK.contactVerify.tr,
                      style: AppTextStyles.headlineSmall,
                    ),
                  ],
                ),
                const Divider(height: 24),
                Obx(
                  () => AppFormTextField(
                    controller: controller.mobileCtrl,
                    label: LK.mobileNo.tr,
                    isRequired: true,
                    originalValue: controller.currentMember?.mobileNo ?? '',
                    readOnly: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    prefixIcon: const Icon(Iconsax.call_copy),
                    maxLength: 10,
                    updateStatus: controller.getUpdateStatus('MobileNo'),
                  ),
                ),
                _buildCheckbox(
                  LK.showMobileNumber.tr,
                  controller.showMobileNumber,
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.secondaryMobileCtrl,
                    label: LK.secondaryMobileLabel.tr,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    prefixIcon: const Icon(Iconsax.mobile_copy),
                    maxLength: 10,
                    validator: (v) {
                      if (v == controller.currentMember?.secondaryMobile)
                        return null;
                      return AppValidators.optionalMobile(v);
                    },
                    updateStatus: controller.getUpdateStatus('SecondaryMobile'),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.emailCtrl,
                    label: LK.email.tr,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(Icons.email_outlined),
                    maxLength: 200,
                    validator: (v) {
                      if (v == controller.currentMember?.emailAddress)
                        return null;
                      return AppValidators.optionalEmail(v);
                    },
                    updateStatus: controller.getUpdateStatus('EmailAddress'),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.entryPersonMobileCtrl,
                    label: LK.entryPersonMobile.tr,
                    prefixIcon: const Icon(Iconsax.call_incoming_copy),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 10,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      return AppValidators.optionalMobile(v);
                    },
                    updateStatus: controller.getUpdateStatus(
                      'EntryPersonMobileNo',
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.emergencyNameCtrl,
                    label: LK.emergencyContactNameLabel.tr,
                    prefixIcon: const Icon(Iconsax.user_add_copy),
                    maxLength: 100,
                    updateStatus: controller.getUpdateStatus(
                      'EmergencyContactName',
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.emergencyNoCtrl,
                    label: LK.emergencyContact.tr,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    prefixIcon: const Icon(Icons.emergency_outlined),
                    maxLength: 10,
                    validator: (v) {
                      if (v == controller.currentMember?.emergencyContactNo)
                        return null;
                      return AppValidators.optionalMobile(v);
                    },
                    updateStatus: controller.getUpdateStatus(
                      'EmergencyContactNo',
                    ),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.vM,
          Container(
            padding: AppSpacing.pL,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.share_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    AppSpacing.hM,
                    Text(LK.socialMedia.tr, style: AppTextStyles.headlineSmall),
                  ],
                ),
                const Divider(height: 24),
                Obx(
                  () => AppFormTextField(
                    controller: controller.facebookCtrl,
                    label: LK.facebook.tr,
                    prefixIcon: const Icon(
                      Iconsax.facebook,
                      color: AppColors.blue,
                    ),
                    maxLength: 300,
                    validator: (v) {
                      if (v == controller.currentMember?.facebookUrl)
                        return null;
                      return AppValidators.url(v);
                    },
                    updateStatus: controller.getUpdateStatus('FacebookUrl'),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.whatsappCtrl,
                    label: LK.whatsapp.tr,
                    prefixIcon: const Icon(
                      Iconsax.whatsapp,
                      color: AppColors.green,
                    ),
                    maxLength: 300,
                    validator: (v) {
                      if (v == controller.currentMember?.whatsappUrl)
                        return null;
                      return AppValidators.url(v);
                    },
                    updateStatus:
                        controller.getUpdateStatus('OfficialWhatsappUrl') ??
                        controller.getUpdateStatus('WhatsappUrl'),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.instagramCtrl,
                    label: LK.instagram.tr,
                    prefixIcon: const Icon(
                      Iconsax.instagram_copy,
                      color: AppColors.pink,
                    ),
                    maxLength: 300,
                    validator: (v) {
                      if (v == controller.currentMember?.instagramUrl)
                        return null;
                      return AppValidators.url(v);
                    },
                    updateStatus: controller.getUpdateStatus('InstagramUrl'),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.twitterCtrl,
                    label: LK.twitterX.tr,
                    prefixIcon: const Icon(Iconsax.close_square),
                    maxLength: 300,
                    validator: (v) {
                      if (v == controller.currentMember?.twitterUrl)
                        return null;
                      return AppValidators.url(v);
                    },
                    updateStatus: controller.getUpdateStatus('TwitterUrl'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepFamily() {
    return SingleChildScrollView(
      padding: AppSpacing.pM,
      child: Container(
        padding: AppSpacing.pL,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.family_restroom_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                AppSpacing.hM,
                Text(LK.familyParents.tr, style: AppTextStyles.headlineSmall),
              ],
            ),
            const Divider(height: 24),
            Obx(
              () => controller.personalInfo.isFamilyHead.value
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: AppFormDropdown<int>(
                        value:
                            controller.familyMemberList.any(
                              (e) =>
                                  e.memberId ==
                                  controller.selectedFamilyMemberId.value,
                            )
                            ? controller.selectedFamilyMemberId.value
                            : null,
                        items: controller.familyMemberList
                            .map(
                              (e) => DropdownMenuItem<int>(
                                value: e.memberId,
                                child: Text(e.fullName ?? ''),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          controller.selectedFamilyMemberId.value = v;
                        },
                        label: LK.familyMember.tr,
                        hint: LK.selectFamilyMember.tr,
                        isRequired: true,
                      ),
                    ),
            ),
            IgnorePointer(
              child: Opacity(
                opacity: 0.6,
                child: _buildCheckbox(
                  LK.memberIsFamilyHead.tr,
                  controller.personalInfo.isFamilyHead,
                ),
              ),
            ),
            AppSpacing.vM,
            Obx(
              () => controller.personalInfo.isFamilyHead.value
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: IgnorePointer(
                        child: AppFormTextField(
                          maxLength: 100,
                          controller: TextEditingController(
                            text: controller
                                .personalInfo
                                .relatedToMemberName
                                .value,
                          ),
                          label: '${LK.family.tr} *',
                          readOnly: true,
                        ),
                      ),
                    ),
            ),
            Obx(
              () => AppFormDropdown<String>(
                value:
                    controller.relationList.contains(controller.relation.value)
                    ? controller.relation.value
                    : null,
                items:
                    (controller.relationList.isEmpty
                            ? controller.defaultRelations
                            : controller.relationList)
                        .map(
                          (e) => DropdownMenuItem(value: e, child: Text(e.tr)),
                        )
                        .toList(),
                onChanged: null,
                label: LK.relation.tr,
                updateStatus: controller.getUpdateStatus(
                  'RelationTypeId',
                  idMap: controller.personalInfo.relationIdMap,
                ),
              ),
            ),
            AppSpacing.vM,
            Obx(
              () => AppFormTextField(
                controller: controller.motherFatherNameCtrl,
                label: LK.motherFatherName.tr,
                prefixIcon: const Icon(Icons.people_outline),
                maxLength: 100,
                updateStatus: controller.getUpdateStatus('MotherFatherName'),
              ),
            ),
            AppSpacing.vM,
            _buildFieldPair(
              Obx(
                () => AppFormDropdown<String>(
                  value: controller.gotraList.contains(controller.gotra.value)
                      ? controller.gotra.value
                      : null,
                  items: controller.gotraList
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) controller.gotra.value = v;
                  },
                  label: LK.gotraLabel.tr,
                  updateStatus: controller.getUpdateStatus(
                    'GotraId',
                    idMap: controller.personalInfo.gotraIdMap,
                  ),
                ),
              ),
              Obx(
                () => AppFormDropdown<String>(
                  value:
                      controller.mothersGotraList.contains(
                        controller.mothersGotra.value,
                      )
                      ? controller.mothersGotra.value
                      : null,
                  items: controller.mothersGotraList
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) controller.mothersGotra.value = v;
                  },
                  label: LK.mothersGotra.tr,
                  updateStatus: controller.getUpdateStatus(
                    'MotherGotraId',
                    idMap: controller.personalInfo.mothersGotraIdMap,
                  ),
                ),
              ),
            ),
            Obx(() {
              final stateList = controller.workStateList;
              return AppFormDropdown<String>(
                value:
                    stateList.contains(
                      controller.personalInfo.motherState.value,
                    )
                    ? controller.personalInfo.motherState.value
                    : null,
                items: stateList
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(
                          e,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    controller.personalInfo.motherState.value = v;
                    controller.personalInfo.motherDistrict.value = '';
                    controller.personalInfo.motherTaluka.value = '';
                    controller.personalInfo.motherArea.value = '';
                  }
                },
                label: LK.mothersState.tr,
                updateStatus: controller.getUpdateStatus(
                  'MotherStateId',
                  idMap: controller.workInfo.globalStateIdMap,
                ),
              );
            }),
            AppSpacing.vM,
            Obx(() {
              final districtList = controller.getAddressDistricts(
                controller.personalInfo.motherState.value,
              );
              return AppFormDropdown<String>(
                value:
                    districtList.contains(
                      controller.personalInfo.motherDistrict.value,
                    )
                    ? controller.personalInfo.motherDistrict.value
                    : null,
                isRequired: controller.personalInfo.motherState.value.isNotEmpty,
                requiredErrorMessage: LK.mothersDistrictRequired.tr,
                items: districtList
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(
                          e,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    controller.personalInfo.motherDistrict.value = v;
                    controller.personalInfo.motherTaluka.value = '';
                    controller.personalInfo.motherArea.value = '';
                  }
                },
                label: LK.mothersDistrict.tr,
                updateStatus: controller.getUpdateStatus(
                  'MotherDistrictId',
                  idMap: controller.workInfo.globalDistrictIdMap,
                ),
              );
            }),
            AppSpacing.vM,
            Obx(() {
              final talukaList = controller.getAddressTalukas(
                controller.personalInfo.motherDistrict.value,
              );
              final motherTalukaVal =
                  controller.personalInfo.motherTaluka.value;
              final displayTalukaList =
                  (motherTalukaVal.isNotEmpty &&
                      !talukaList.contains(motherTalukaVal))
                  ? [motherTalukaVal, ...talukaList]
                  : talukaList;
              return AppFormDropdown<String>(
                value:
                    motherTalukaVal.isNotEmpty ? motherTalukaVal
                    : null,
                isRequired: controller.personalInfo.motherState.value.isNotEmpty,
                requiredErrorMessage: LK.mothersTalukaRequired.tr,
                items: displayTalukaList
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(
                          e,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    controller.personalInfo.motherTaluka.value = v;
                    controller.personalInfo.motherArea.value = '';
                  }
                },
                label: LK.mothersTaluka.tr,
                updateStatus: controller.getUpdateStatus(
                  'MotherTalukaId',
                  idMap: controller.workInfo.globalTalukaIdMap,
                ),
              );
            }),
            AppSpacing.vM,
            Obx(() {
              final areaList = controller.getAddressAreas(
                controller.personalInfo.motherTaluka.value,
              );
              final motherAreaVal = controller.personalInfo.motherArea.value;
              final displayAreaList =
                  (motherAreaVal.isNotEmpty &&
                      !areaList.contains(motherAreaVal))
                  ? [motherAreaVal, ...areaList]
                  : areaList;
              return AppFormDropdown<String>(
                value:
                    motherAreaVal.isNotEmpty ? motherAreaVal
                    : null,
                isRequired: controller.personalInfo.motherState.value.isNotEmpty,
                requiredErrorMessage:
                    LK.mothersAreaRequiredWhenStateSelected.tr,
                items: displayAreaList
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(
                          e,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    controller.personalInfo.motherArea.value = v;
                  }
                },
                label: LK.mothersArea.tr,
                updateStatus: controller.getUpdateStatus(
                  'MotherAreaId',
                  idMap: controller.workInfo.globalAreaIdMap,
                ),
              );
            }),
            Obx(() {
              if (!controller.isMarriedFemale) {
                return const SizedBox.shrink();
              }
              final stateList = controller.workStateList;
              final fatherStateVal = controller.personalInfo.fatherState.value;
              final displayStateList =
                  (fatherStateVal.isNotEmpty &&
                      !stateList.contains(fatherStateVal))
                  ? [fatherStateVal, ...stateList]
                  : stateList;
              final districtList = controller.getAddressDistricts(
                fatherStateVal,
              );
              final fatherDistrictVal =
                  controller.personalInfo.fatherDistrict.value;
              final displayDistrictList =
                  (fatherDistrictVal.isNotEmpty &&
                      !districtList.contains(fatherDistrictVal))
                  ? [fatherDistrictVal, ...districtList]
                  : districtList;
              final talukaList = controller.getAddressTalukas(
                fatherDistrictVal,
              );
              final fatherTalukaVal =
                  controller.personalInfo.fatherTaluka.value;
              final displayTalukaList =
                  (fatherTalukaVal.isNotEmpty &&
                      !talukaList.contains(fatherTalukaVal))
                  ? [fatherTalukaVal, ...talukaList]
                  : talukaList;
              final areaList = controller.getAddressAreas(fatherTalukaVal);
              final fatherAreaVal = controller.personalInfo.fatherArea.value;
              final displayAreaList =
                  (fatherAreaVal.isNotEmpty &&
                      !areaList.contains(fatherAreaVal))
                  ? [fatherAreaVal, ...areaList]
                  : areaList;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSpacing.vM,
                  AppFormTextField(
                    controller: controller.fatherNameCtrl,
                    label: LK.fatherName.tr,
                    prefixIcon: const Icon(Icons.person_outline),
                    maxLength: 100,
                    updateStatus: controller.getUpdateStatus('FatherName'),
                  ),
                  AppSpacing.vM,
                  AppFormDropdown<String>(
                    value: fatherStateVal.isNotEmpty ? fatherStateVal : null,
                    isRequired: false,
                    items: displayStateList
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        controller.personalInfo.fatherState.value = v;
                        controller.personalInfo.fatherDistrict.value = '';
                        controller.personalInfo.fatherTaluka.value = '';
                        controller.personalInfo.fatherArea.value = '';
                        controller.getAddressDistricts(v);
                      }
                    },
                    label: LK.fathersState.tr,
                    updateStatus: controller.getUpdateStatus(
                      'FatherStateId',
                      idMap: controller.workInfo.workStateIdMap,
                    ),
                  ),
                  AppSpacing.vM,
                  AppFormDropdown<String>(
                    value: displayDistrictList.contains(fatherDistrictVal)
                        ? fatherDistrictVal
                        : null,
                    isRequired: fatherStateVal.isNotEmpty,
                    requiredErrorMessage: LK.selectFathersDistrict.tr,
                    items: displayDistrictList
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        controller.personalInfo.fatherDistrict.value = v;
                        controller.personalInfo.fatherTaluka.value = '';
                        controller.personalInfo.fatherArea.value = '';
                        controller.getAddressTalukas(v);
                      }
                    },
                    label: LK.fathersDistrict.tr,
                    updateStatus: controller.getUpdateStatus(
                      'FatherDistrictId',
                      idMap: controller.workInfo.globalDistrictIdMap,
                    ),
                  ),
                  AppSpacing.vM,
                  AppFormDropdown<String>(
                    value: fatherTalukaVal.isNotEmpty ? fatherTalukaVal : null,
                    isRequired: fatherStateVal.isNotEmpty,
                    requiredErrorMessage: LK.selectFathersTaluka.tr,
                    items: displayTalukaList
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        controller.personalInfo.fatherTaluka.value = v;
                        controller.personalInfo.fatherArea.value = '';
                        controller.getAddressAreas(v);
                      }
                    },
                    label: LK.fathersTaluka.tr,
                    updateStatus: controller.getUpdateStatus(
                      'FatherTalukaId',
                      idMap: controller.workInfo.globalTalukaIdMap,
                    ),
                  ),
                  AppSpacing.vM,
                  AppFormDropdown<String>(
                    value: fatherAreaVal.isNotEmpty ? fatherAreaVal : null,
                    isRequired: fatherStateVal.isNotEmpty,
                    requiredErrorMessage: LK.selectFathersArea.tr,
                    items: displayAreaList
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        controller.personalInfo.fatherArea.value = v;
                      }
                    },
                    label: LK.fathersArea.tr,
                    updateStatus: controller.getUpdateStatus(
                      'FatherAreaId',
                      idMap: controller.workInfo.globalAreaIdMap,
                    ),
                  ),
                ],
              );
            }),
            AppSpacing.vM,
            Obx(() {
              final isMarried = controller.isMaritalStatusMarried;
              return _buildCheckbox(
                LK.lookingForMarriage.tr,
                controller.openToMarriage,
                enabled: !isMarried,
                updateStatus:
                    controller.getUpdateStatus('IsLookingforMarriage') ??
                    controller.getUpdateStatus('LookingforMarriage') ??
                    controller.getUpdateStatus('IsLookingForMarriage'),
              );
            }),
            Obx(() {
              if (controller.personalInfo.isFamilyHead.value) {
                return const SizedBox.shrink();
              }
              return _buildSameAsHeadAddressCheckbox();
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStepAddresses() {
    return Obx(
      () => ProfileAddressesStepSection(
        controller: controller,
        getUpdateStatus: controller.getUpdateStatus,
        isSameAsFamilyHead: controller.sameAsFamilyHeadAddress.value,
      ),
    );
  }

  Widget _buildStepEducation() {
    return ProfileEducationStepSection(
      controller: controller,
      getUpdateStatus: controller.getUpdateStatus,
    );
  }

  Widget _buildStepWork() {
    return ProfileWorkStepSection(
      controller: controller,
      getUpdateStatus: controller.getUpdateStatus,
    );
  }

  Widget _buildStepReviewSubmit() {
    return SingleChildScrollView(
      padding: AppSpacing.pM,
      child: Column(
        children: [
          Container(
            padding: AppSpacing.pL,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.comment_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    AppSpacing.hM,
                    Text(
                      LK.editRequestComment.tr,
                      style: AppTextStyles.headlineSmall,
                    ),
                  ],
                ),
                const Divider(height: 24),
                AppFormTextField(
                  controller: controller.editRequestCommentCtrl,
                  label: LK.editRequestComment.tr,
                  maxLines: 4,
                  maxLength: 500,
                ),
              ],
            ),
          ),
          AppSpacing.vM,
          Container(
            padding: AppSpacing.pL,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.05),
                  AppColors.secondary.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: AppColors.primary, size: 24),
                AppSpacing.hL,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LK.reviewAndSaveChanges.tr,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      AppSpacing.vS,
                      Text(
                        LK.reviewAndSaveChangesDesc.tr,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldPair(Widget child1, Widget child2) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: child1),
          AppSpacing.hM,
          Expanded(child: child2),
        ],
      ),
    );
  }

  Widget _buildProfilePhotoSection() {
    return Container(
      padding: EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: AppColors.grey.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LK.profilePhoto.tr,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Obx(() {
                final file = controller.profileImage.value;
                final profileUrl =
                    controller.currentMember?.profilePhotoFullUrl;
                final isRemoved = controller.personalInfo.isPhotoRemoved.value;
                final hasImage =
                    file != null ||
                    (!isRemoved && profileUrl != null && profileUrl.isNotEmpty);

                if (!hasImage) return const SizedBox.shrink();

                return TextButton.icon(
                  onPressed: () {
                    Get.dialog<void>(
                      Dialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                        elevation: 6,
                        backgroundColor: AppColors.white,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20.w,
                            vertical: 24.h,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: EdgeInsets.all(16.w),
                                decoration: BoxDecoration(
                                  color: AppColors.red.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.delete_forever_rounded,
                                  color: AppColors.red,
                                  size: 36.sp,
                                ),
                              ),
                              SizedBox(height: 20.h),
                              Text(
                                LK.removePhoto.tr,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: AppColors.black,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 10.h),
                              Text(
                                LK.removePhotoConfirm.tr,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.grey,
                                  height: 1.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 24.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => Get.back<void>(),
                                      style: OutlinedButton.styleFrom(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 12.h,
                                        ),
                                        side: BorderSide(
                                          color: AppColors.grey.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12.r,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        LK.cancel.tr,
                                        style: AppTextStyles.labelLarge
                                            .copyWith(
                                              color: AppColors.black,
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: AppPrimaryButton(
                                      text: LK.yes.tr,
                                      height: 48.h,
                                      color: AppColors.red,
                                      onPressed: () {
                                        Get.back<void>();
                                        controller.removePhoto();
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.delete_outline,
                    size: 14,
                    color: AppColors.red,
                  ),
                  label: Text(
                    LK.removePhoto.tr,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 10,
                      color: AppColors.red,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 0,
                    ),
                    backgroundColor: AppColors.red.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              }),
            ],
          ),
          AppSpacing.vM,
          Center(
            child: Obx(() {
              final file = controller.profileImage.value;
              final profileUrl = controller.currentMember?.profilePhotoFullUrl;
              final isRemoved = controller.personalInfo.isPhotoRemoved.value;
              final showNetworkImage =
                  !isRemoved && profileUrl != null && profileUrl.isNotEmpty;

              return AppImagePicker(
                imageFile: file,
                imageUrl: showNetworkImage ? profileUrl : null,
                onPickImage: controller.pickProfilePhoto,
              );
            }),
          ),
          Obx(() {
            final status = controller.getUpdateStatus('ProfilePhotoPath');
            if (status != null) {
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ProfileUpdateStatusBadge(
                  status: status,
                  showValue: false,
                ),
              );
            }
            return const SizedBox.shrink();
          }),
          AppSpacing.vL,
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller.memberNoCtrl,
            builder: (context, value, child) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.badge_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          LK.memberNo.tr.toUpperCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primary.withValues(alpha: 0.6),
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value.text,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCheckbox(
    String label,
    RxBool value, {
    bool enabled = true,
    ProfileUpdateStatus? updateStatus,
  }) {
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: enabled ? 1.0 : 0.5,
            child: InkWell(
              onTap: enabled ? () => value.value = !value.value : null,
              child: Row(
                children: [
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      value: value.value,
                      onChanged: enabled ? (v) => value.value = v! : null,
                      activeColor: AppColors.primary,
                    ),
                  ),
                  AppSpacing.hS,
                  Expanded(child: Text(label, style: AppTextStyles.titleSmall)),
                ],
              ),
            ),
          ),
          if (updateStatus != null)
            ProfileUpdateStatusBadge(status: updateStatus),
        ],
      ),
    );
  }

  Widget _buildSameAsHeadAddressCheckbox() {
    return Obx(() {
      final isChecked = controller.sameAsFamilyHeadAddress.value;
      final isLoading = controller.isLoadingHeadAddress.value;
      final updateStatus =
          controller.getUpdateStatus('IssameAddressasMyFamilyHeadAddress') ??
          controller.getUpdateStatus('IsSameAddressAsMyFamilyHeadAddress');

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: isLoading ? 0.5 : 1.0,
            child: InkWell(
              onTap: isLoading
                  ? null
                  : () => controller.toggleSameAsFamilyHeadAddress(!isChecked),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: isChecked,
                        onChanged: isLoading
                            ? null
                            : (v) => controller.toggleSameAsFamilyHeadAddress(
                                v ?? false,
                              ),
                        activeColor: AppColors.primary,
                      ),
                    ),
                    AppSpacing.hS,
                    Expanded(
                      child: Text(
                        LK.useFamilyHeadsAddress.tr,
                        style: AppTextStyles.titleSmall,
                      ),
                    ),
                    if (isLoading)
                      SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (updateStatus != null)
            ProfileUpdateStatusBadge(status: updateStatus),
        ],
      );
    });
  }
}

class KeepAliveStepWrapper extends StatefulWidget {
  final Widget child;
  const KeepAliveStepWrapper({super.key, required this.child});

  @override
  State<KeepAliveStepWrapper> createState() => _KeepAliveStepWrapperState();
}

class _KeepAliveStepWrapperState extends State<KeepAliveStepWrapper>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
