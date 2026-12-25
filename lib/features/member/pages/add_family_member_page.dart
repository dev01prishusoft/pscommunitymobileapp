import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pscommunitymobileapp/core/localization/localization_service.dart';
import 'package:pscommunitymobileapp/core/models/profile_update_status.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/utils/app_formatters.dart';
import 'package:pscommunitymobileapp/core/utils/app_validators.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_date_picker.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_dropdown.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_text_field.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_time_picker.dart';
import 'package:pscommunitymobileapp/core/widgets/app_image_picker.dart';
import 'package:pscommunitymobileapp/core/widgets/app_location_autocomplete.dart';
import 'package:pscommunitymobileapp/core/widgets/app_primary_button.dart';
import 'package:pscommunitymobileapp/core/widgets/app_snackbar.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/widgets/profile_update_status_badge.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/features/advertisement/widgets/sdui_ad_scaffold.dart';
import 'package:pscommunitymobileapp/core/widgets/responsive_containers.dart';
import 'package:pscommunitymobileapp/features/member/controllers/add_family_member_controller.dart';

class AddFamilyMemberPage extends StatefulWidget {
  const AddFamilyMemberPage({super.key});

  @override
  State<AddFamilyMemberPage> createState() => _AddFamilyMemberPageState();
}

class _AddFamilyMemberPageState extends State<AddFamilyMemberPage> {
  late final AddFamilyMemberController controller;
  final ScrollController _scrollController = ScrollController();
  final ScrollController _addressScrollController = ScrollController();
  final ScrollController _educationScrollController = ScrollController();
  final ScrollController _headerScrollController = ScrollController();
  static const int _workStep = 5;
  static const int _commentStep = 6;
  final List<GlobalKey> _stepKeys = List.generate(7, (index) => GlobalKey());
  final List<GlobalKey<FormState>> _stepFormKeys = List.generate(
    7,
    (index) => GlobalKey<FormState>(),
  );
  late final PageController _pageController;
  int _currentStep = 0;
  late String controllerTag;
  bool _isEditMode = false;
  bool _isLoadingMember = false;
  bool _isFinishing = false;

  String get _nativeLangSuffix {
    if (!Get.isRegistered<LocalizationService>()) return '';
    final langs = Get.find<LocalizationService>().languages;
    if (langs.length <= 1) return '';
    final hasNonEn = langs.any((l) => !l.code.toLowerCase().startsWith('en'));
    if (!hasNonEn) return '';
    return ' (${LK.nativeLangName.tr})';
  }

  @override
  void initState() {
    super.initState();
    controllerTag = UniqueKey().toString();
    controller = Get.put(AddFamilyMemberController(), tag: controllerTag);
    final args = Get.arguments;
    final editMemberId =
        args is Map<String, dynamic> ? args['memberId'] as int? : null;
    if (editMemberId != null) {
      _isEditMode = true;
      _isLoadingMember = true;
      _loadMemberForEdit(editMemberId);
    } else {
      controller.markAsAddMode();
    }
    _pageController = PageController(initialPage: _currentStep);
  }

  Future<void> _loadMemberForEdit(int memberId) async {
    final loaded = await controller.loadMemberForEdit(memberId);
    if (!mounted) return;
    if (!loaded) {
      PSDelightToastBar(
        snackbarDuration: const Duration(seconds: 3),
        builder: (context) => ToastCard(
          title: LK.error.tr,
          subtitle: LK.unexpectedError.tr,
          isErrorMessage: true,
        ),
      ).show();
      Get.back<void>();
      return;
    }
    setState(() {
      _isLoadingMember = false;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _addressScrollController.dispose();
    _educationScrollController.dispose();
    _headerScrollController.dispose();
    _pageController.dispose();
    Get.delete<AddFamilyMemberController>(tag: controllerTag);
    super.dispose();
  }

  void _animateToStep(int index) {
    if (index < _currentStep) {
      _pageController.jumpToPage(index);
      return;
    }

    for (int i = _currentStep; i < index; i++) {
      final stepFormState = _stepFormKeys[i].currentState;
      if (stepFormState == null) {
        if (i != _currentStep) {
          _pageController.jumpToPage(i);
        }
        return;
      }

      final isValid = stepFormState.validate();
      if (!isValid) {
        if (i != _currentStep) {
          _pageController.jumpToPage(i);
        }
        return;
      }
    }

    _pageController.jumpToPage(index);
  }

  Future<void> _onNextPressed(bool hasChanges) async {
    if (_isFinishing) return;
    final isLastStep = _currentStep == _workStep;
    final isValid =
        _stepFormKeys[_currentStep].currentState?.validate() ?? !isLastStep;
    if (!isValid) return;

    if (_currentStep == 3 && controller.addresses.isEmpty) {
      controller.showListErrors.value = true;
      return;
    }

    if (!_isEditMode) {
      if (isLastStep) {
        controller.submitForm(successMessage: LK.memberAddedSuccessfully.tr);
      } else {
        _animateToStep(_currentStep + 1);
      }
      return;
    }

    if (hasChanges) {
      final success = await controller.updateMember(
        successMessage: LK.memberUpdatedSuccessfully.tr,
        navigateBack: false,
        syncAddresses: _currentStep == 3,
      );
      if (!success || !mounted) return;
      if (_currentStep == 0 && controller.editingMemberId != null) {
        await controller.loadMemberForEdit(controller.editingMemberId!);
      }
    }

    if (!isLastStep) {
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
      controller.editingMemberId,
    );
    if (!success || !mounted) return;

    PSDelightToastBar(
      snackbarDuration: const Duration(seconds: 3),
      builder: (context) => ToastCard(
        title: LK.success.tr,
        subtitle: LK.memberUpdatedSuccessfully.tr,
      ),
    ).show();
    await _finish(delay: true);
  }

  Future<void> _finish({required bool delay}) async {
    _isFinishing = true;
    if (delay) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    }
    if (mounted) Get.back<dynamic>(result: true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: Platform.isAndroid,
      child: SduiAdScaffold(
        route: AppRouter.addFamilyMember,
        appBar: AppBar(
          title: Text(
            _isEditMode ? LK.editFamilyMember.tr : LK.addFamilyMember.tr,
          ),
        ),
        body: _isLoadingMember
            ? const Center(child: CircularProgressIndicator())
            : ResponsiveFormContainer(
          child: Form(
            key: controller.formKey,
            autovalidateMode: AutovalidateMode.disabled,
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
                      KeepAliveStepWrapper(
                        child: Form(
                          key: _stepFormKeys[0],
                          child: _buildStepPersonal(),
                        ),
                      ),
                      KeepAliveStepWrapper(
                        child: Form(
                          key: _stepFormKeys[1],
                          child: _buildStepContact(),
                        ),
                      ),
                      KeepAliveStepWrapper(
                        child: Form(
                          key: _stepFormKeys[2],
                          child: _buildStepFamily(),
                        ),
                      ),
                      KeepAliveStepWrapper(
                        child: Form(
                          key: _stepFormKeys[3],
                          child: _buildStepAddresses(),
                        ),
                      ),
                      KeepAliveStepWrapper(
                        child: Form(
                          key: _stepFormKeys[4],
                          child: _buildStepEducation(),
                        ),
                      ),
                      KeepAliveStepWrapper(
                        child: Form(
                          key: _stepFormKeys[5],
                          child: _buildStepWork(),
                        ),
                      ),
                      if (_isEditMode)
                        KeepAliveStepWrapper(
                          child: Form(
                            key: _stepFormKeys[_commentStep],
                            child: _buildStepEditRequestComment(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _isLoadingMember
            ? null
            : Container(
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
                  final isFormLoading = controller.isFormLoading;
                  final hasChanges = _isEditMode && controller.hasChanges;
                  final isCommentStep = _currentStep == _commentStep;
                  final text = isCommentStep
                      ? LK.submit.tr
                      : _currentStep == _workStep
                      ? LK.saveChanges.tr
                      : LK.nextAndSave.tr;

                  return AppPrimaryButton(
                    text: text,
                    height: 50.h,
                    onPressed: isCommentStep
                        ? _submitComment
                        : () => _onNextPressed(hasChanges),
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
        if (_isEditMode && controller.isPendingApproval.value)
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
                      prefixIcon: const Icon(Icons.person_outline),
                      maxLength: 100,
                      updateStatus: controller.getUpdateStatus('LastName'),
                    ),
                  ),
                ),
                Obx(
                  () => AppFormTextField(
                    controller: controller.firstNameEnCtrl,
                    label: LK.firstNameEnglish.tr,
                    isRequired: true,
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
                      prefixIcon: const Icon(Icons.language),
                      maxLength: 100,
                      updateStatus: controller.getUpdateStatus(
                        'LastNameEnglish',
                      ),
                    ),
                  ),
                ),
                _buildFieldPair(
                  Obx(
                    () => AppFormDatePicker(
                      controller: controller.dobCtrl,
                      label: LK.birthDate.tr,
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
                if (_isEditMode)
                  Obx(
                    () => _buildCheckbox(
                      LK.showDateOfBirthAndTime.tr,
                      controller.showDobAndTime,
                    ),
                  ),
                Obx(
                  () => AppLocationAutoComplete(
                    prefixIcon: const Icon(Iconsax.location_copy),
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
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    prefixIcon: const Icon(Iconsax.call_copy),
                    maxLength: 10,
                    validator: AppValidators.optionalMobile,
                    updateStatus: controller.getUpdateStatus('MobileNo'),
                  ),
                ),
                if (_isEditMode)
                  Obx(
                    () => _buildCheckbox(
                      LK.showMobileNumber.tr,
                      controller.showMobileNumber,
                    ),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          LK.OptionalMobileNo.tr,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 12,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.secondaryMobileCtrl,
                    label: LK.secondaryMobileLabel.tr,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    prefixIcon: const Icon(Iconsax.mobile_copy),
                    maxLength: 10,
                    validator: AppValidators.optionalMobile,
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
                    validator: AppValidators.optionalEmail,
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
                    validator: AppValidators.optionalMobile,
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
                    validator: AppValidators.optionalMobile,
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
                AppFormTextField(
                  controller: controller.facebookCtrl,
                  label: LK.facebook.tr,
                  prefixIcon: const Icon(
                    Iconsax.facebook,
                    color: AppColors.blue,
                  ),
                  maxLength: 300,
                  validator: AppValidators.url,
                  updateStatus: controller.getUpdateStatus('FacebookUrl'),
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
                    validator: AppValidators.url,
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
                    validator: AppValidators.url,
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
                    validator: AppValidators.url,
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
              () => AppFormDropdown<int>(
                value:
                    controller.familyMemberList.any(
                      (e) =>
                          e.memberId == controller.selectedFamilyMemberId.value,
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
            AppSpacing.vM,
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
                onChanged: (v) => controller.relation.value = v!,
                label: LK.relation.tr,
                isRequired: true,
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

  void _addAddressAndScroll() {
    controller.addAddress();
    // Wait for the new address widgets to be laid out, then scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_addressScrollController.hasClients) {
        _addressScrollController.animateTo(
          _addressScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildStepAddresses() {
    return SingleChildScrollView(
      controller: _addressScrollController,
      padding: AppSpacing.pM,
      child: Obx(() {
        final isSameAsHead = controller.sameAsFamilyHeadAddress.value;
        if (controller.addresses.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 48,
                    color: AppColors.grey.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    LK.noAddressesYet.tr,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.grey,
                    ),
                  ),
                  if (controller.showListErrors.value) ...[
                    const SizedBox(height: 8),
                    Text(
                      LK.addressRequiredError.tr,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.red,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (!isSameAsHead) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _addAddressAndScroll,
                      icon: const Icon(Icons.add),
                      label: Text(LK.addAddress.tr),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSameAsHead)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.09),
                      AppColors.primary.withValues(alpha: 0.03),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.home_work_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        LK.headAddressReadOnlyNote.tr,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${controller.addresses.length} ${LK.addressesTab.tr}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.grey,
                  ),
                ),
                if (!isSameAsHead)
                  TextButton.icon(
                  onPressed: _addAddressAndScroll,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(LK.addAddress.tr),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(
              controller.addresses.length,
              (index) => _buildAddressItem(index),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildAddressItem(int index) {
    final addr = controller.addresses[index];
    final isSameAsHead = controller.sameAsFamilyHeadAddress.value;

    final fieldsWidget = IgnorePointer(
      ignoring: isSameAsHead,
      child: Opacity(
        opacity: isSameAsHead ? 0.6 : 1.0,
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          final typeList = controller.addressTypeList;
          return AppFormDropdown<String>(
            value: typeList.contains(addr.type) ? addr.type : null,
            items: typeList
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Text(
                      e.tr,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                addr.type = v;
                controller.addresses.refresh();
              }
            },
            label: LK.addressType.tr,
            isRequired: true,
            requiredErrorMessage: LK.addressTypeRequired.tr,
            updateStatus: addr.isPrimary
                ? controller.getUpdateStatus(
                    'AddressTypeId',
                    idMap: controller.contactInfo.addressTypeIdMap,
                  )
                : null,
          );
        }),
        AppSpacing.vM,
        Obx(() {
          final stateList = controller.workStateList;
          return AppFormDropdown<String>(
            value: stateList.contains(addr.state) ? addr.state : null,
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
                addr.state = v;
                addr.stateId =
                    controller.workInfo.globalStateIdMap[v] ??
                    controller.workInfo.workStateIdMap[v];
                addr.district = '';
                addr.districtId = null;
                addr.taluka = '';
                addr.talukaId = null;
                addr.area = '';
                addr.areaId = null;
                controller.addresses.refresh();
              }
            },
            label: LK.state.tr,
            isRequired: true,
            requiredErrorMessage: LK.stateRequired.tr,
            updateStatus: addr.isPrimary
                ? controller.getUpdateStatus(
                    'StateId',
                    idMap: controller.workInfo.globalStateIdMap,
                  )
                : null,
          );
        }),
        AppSpacing.vM,
        Obx(() {
          final districtList = controller.getAddressDistricts(addr.state);
          return AppFormDropdown<String>(
            value: districtList.contains(addr.district) ? addr.district : null,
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
                addr.district = v;
                addr.districtId =
                    controller.workInfo.globalDistrictIdMap[v] ??
                    controller.workInfo.workDistrictIdMap[v];
                addr.taluka = '';
                addr.talukaId = null;
                addr.area = '';
                addr.areaId = null;
                controller.addresses.refresh();
              }
            },
            label: LK.district.tr,
            isRequired: true,
            requiredErrorMessage: LK.districtRequired.tr,
            updateStatus: addr.isPrimary
                ? controller.getUpdateStatus(
                    'DistrictId',
                    idMap: controller.workInfo.globalDistrictIdMap,
                  )
                : null,
          );
        }),
        AppSpacing.vM,
        Obx(() {
          final talukaList = controller.getAddressTalukas(addr.district);
          final displayTalukaList =
              (addr.taluka.isNotEmpty && !talukaList.contains(addr.taluka))
              ? [addr.taluka, ...talukaList]
              : talukaList;
          return AppFormDropdown<String>(
            enableAdd: true,
            value: addr.taluka.isNotEmpty ? addr.taluka : null,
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
                addr.taluka = v;
                addr.talukaId =
                    controller.workInfo.globalTalukaIdMap[v] ??
                    controller.workInfo.workTalukaIdMap[v] ??
                    0;
                addr.area = '';
                addr.areaId = null;
                controller.addresses.refresh();
              }
            },
            label: LK.taluka.tr,
            isRequired: true,
            requiredErrorMessage: LK.talukaRequired.tr,
            updateStatus: addr.isPrimary
                ? controller.getUpdateStatus(
                    'TalukaId',
                    idMap: controller.workInfo.globalTalukaIdMap,
                  )
                : null,
          );
        }),
        AppSpacing.vM,
        Obx(() {
          final areaList = controller.getAddressAreas(addr.taluka);
          final displayAreaList =
              (addr.area.isNotEmpty && !areaList.contains(addr.area))
              ? [addr.area, ...areaList]
              : areaList;
          return AppFormDropdown<String>(
            enableAdd: true,
            value: addr.area.isNotEmpty ? addr.area : null,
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
                addr.area = v;
                addr.areaId =
                    controller.workInfo.globalAreaIdMap[v] ??
                    controller.workInfo.workAreaIdMap[v] ??
                    0;
                controller.addresses.refresh();
              }
            },
            label: LK.area.tr,
            isRequired: true,
            requiredErrorMessage: LK.areaRequired.tr,
            updateStatus: addr.isPrimary
                ? controller.getUpdateStatus(
                    'AreaId',
                    idMap: controller.workInfo.globalAreaIdMap,
                  )
                : null,
          );
        }),
        AppSpacing.vM,
        AppFormTextField(
          key: ValueKey('pincode_$index'),
          initialValue: addr.pincode,
          label: LK.pincode.tr,
          prefixIcon: const Icon(Icons.pin_drop_outlined),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 6,
          onChanged: (v) {
            addr.pincode = v;
            controller.addresses.refresh();
          },
          updateStatus: addr.isPrimary
              ? controller.getUpdateStatus('Pincode')
              : null,
        ),
        AppSpacing.vM,
        AppFormTextField(
          key: ValueKey('line1_$index'),
          initialValue: addr.line1,
          label: LK.addressLine1.tr,
          isRequired: true,
          prefixIcon: const Icon(Icons.location_on_outlined),
          maxLength: 300,
          keyboardType: TextInputType.multiline,
          maxLines: 5,
          minLines: 3,
          onChanged: (v) {
            addr.line1 = v;
            controller.addresses.refresh();
          },
          updateStatus: addr.isPrimary
              ? controller.getUpdateStatus('AddressLine1')
              : null,
        ),
        AppSpacing.vM,
        AppFormTextField(
          key: ValueKey('line2_$index'),
          initialValue: addr.line2,
          label: LK.addressLine2.tr,
          prefixIcon: const Icon(Icons.location_on_outlined),
          maxLength: 300,
          keyboardType: TextInputType.multiline,
          maxLines: 5,
          minLines: 3,
          onChanged: (v) {
            addr.line2 = v;
            controller.addresses.refresh();
          },
          updateStatus: addr.isPrimary
              ? controller.getUpdateStatus('AddressLine2')
              : null,
        ),
        AppSpacing.vM,
        AppFormTextField(
          key: ValueKey('landmark_$index'),
          initialValue: addr.landmark,
          label: LK.landmarkLabel.tr,
          prefixIcon: const Icon(Icons.location_city_outlined),
          maxLength: 200,
          onChanged: (v) {
            addr.landmark = v;
            controller.addresses.refresh();
          },
          updateStatus: addr.isPrimary
              ? controller.getUpdateStatus('Landmark')
              : null,
        ),
        AppSpacing.vM,
        InkWell(
          onTap: () {
            if (addr.isPrimary) return;
            for (var a in controller.addresses) {
              a.isPrimary = false;
            }
            addr.isPrimary = true;
            controller.addresses.refresh();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: addr.isPrimary,
                    onChanged: (v) {
                      final newValue = v ?? false;
                      if (!newValue) return;
                      for (var a in controller.addresses) {
                        a.isPrimary = false;
                      }
                      addr.isPrimary = true;
                      controller.addresses.refresh();
                    },
                    activeColor: AppColors.primary,
                  ),
                ),
                AppSpacing.hS,
                Text(LK.isPrimary.tr, style: AppTextStyles.titleSmall),
              ],
            ),
          ),
        ),
      ],
        ),
      ),
    );

    if (!addr.isPrimary) {
      return Container(
        margin: EdgeInsets.only(bottom: AppSpacing.l),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Theme(
          data: Theme.of(
            Get.context!,
          ).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            controlAffinity: ListTileControlAffinity.leading,
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.primary,
            title: Text(
              '${LK.address.tr} #${index + 1}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primary,
              ),
            ),
            trailing: isSameAsHead
                ? null
                : IconButton(
                    onPressed: () => controller.removeAddress(index),
                    icon: Icon(
                      Icons.delete_outline,
                      color: AppColors.red,
                      size: 20,
                    ),
                  ),
            childrenPadding: EdgeInsets.all(AppSpacing.m).copyWith(top: 0),
            children: [fieldsWidget],
          ),
        ),
      );
    }

    return Container(
      margin: EdgeInsets.only(bottom: AppSpacing.l),
      padding: AppSpacing.pM,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${LK.address.tr} #${index + 1} (${LK.primary.tr})',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
              if (!isSameAsHead)
              IconButton(
                onPressed: () => controller.removeAddress(index),
                icon: Icon(
                  Icons.delete_outline,
                  color: AppColors.red,
                  size: 20,
                ),
              ),
            ],
          ),
          fieldsWidget,
        ],
      ),
    );
  }

  void _addEducationAndScroll() {
    controller.addEducation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_educationScrollController.hasClients) {
        _educationScrollController.animateTo(
          _educationScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildStepEducation() {
    return SingleChildScrollView(
      controller: _educationScrollController,
      padding: AppSpacing.pM,
      child: Obx(() {
        if (controller.educationList.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.school_outlined,
                    size: 48,
                    color: AppColors.grey.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    LK.noEducationRecordsYet.tr,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _addEducationAndScroll,
                    icon: const Icon(Icons.add),
                    label: Text(LK.addEducation.tr),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${controller.educationList.length} ${LK.educationTab.tr}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.grey,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addEducationAndScroll,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(LK.addEducation.tr),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(
              controller.educationList.length,
              (index) => _buildEducationItem(index),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildEducationItem(int index) {
    final edu = controller.educationList[index];
    final isHighest = edu.isHighest;
    final isNew = edu.isNew;
    return Container(
      margin: EdgeInsets.only(bottom: AppSpacing.l),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(Get.context!).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          controlAffinity: ListTileControlAffinity.leading,
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.primary,
          initiallyExpanded: isHighest,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: 16,
          ),
          title: Text(
            '${LK.educationTab.tr} #${index + 1}${isHighest ? ' (${LK.highest.tr})' : ''}',
            style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary),
          ),
          trailing: IconButton(
            onPressed: () => controller.removeEducation(index),
            icon: Icon(Icons.delete_outline, color: AppColors.red, size: 20),
          ),
          children: [
            Obx(
              () => AppFormDropdown<String>(
                value:
                    (controller.qualificationList.isEmpty
                            ? controller.defaultQualifications
                            : controller.qualificationList)
                        .contains(edu.qualification)
                    ? edu.qualification
                    : null,
                items:
                    (controller.qualificationList.isEmpty
                            ? controller.defaultQualifications
                            : controller.qualificationList)
                        .toSet()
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
                    edu.qualification = v;
                    controller.educationList.refresh();
                  }
                },
                label: LK.qualificationLabel.tr,
                updateStatus: (isHighest && !isNew)
                    ? controller.getUpdateStatus(
                        'EducationalQualificationId',
                        idMap: controller.contactInfo.educationIdMap,
                      )
                    : null,
              ),
            ),
            AppSpacing.vM,
            AppFormTextField(
              initialValue: edu.institute,
              label: LK.instituteNameLabel.tr,
              prefixIcon: const Icon(Icons.school_outlined),
              maxLength: 300,
              onChanged: (v) {
                edu.institute = v;
                controller.educationList.refresh();
              },
              updateStatus: (isHighest && !isNew)
                  ? controller.getUpdateStatus('InstitutionName')
                  : null,
            ),
            AppSpacing.vM,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppFormTextField(
                    initialValue: edu.passingYear,
                    label: LK.passingYearLabel.tr,
                    prefixIcon: const Icon(Iconsax.calendar_copy),
                    hint: 'YYYY',
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 4,
                    validator: (v) {
                      if (v == null || v.isEmpty) return null;
                      final gtZeroErr = AppValidators.optionalGreaterThanZero(
                        v,
                        errorMessage: LK.val_passing_year_gt_zero.tr,
                      );
                      if (gtZeroErr != null) return gtZeroErr;
                      if (v.length != 4) {
                        return LK.val_passing_year_4_digits.tr;
                      }
                      final year = int.tryParse(v);
                      if (year != null) {
                        final currentYear = DateTime.now().year;
                        if (year > currentYear) {
                          return LK.val_passing_year_gt_current.tr;
                        }

                        final dobStr = controller.dobCtrl.text;
                        if (dobStr.isNotEmpty) {
                          try {
                            DateTime? dobDate;
                            if (dobStr.contains('-') &&
                                dobStr.split('-')[0].length == 2) {
                              final parts = dobStr.split('-');
                              dobDate = DateTime(
                                int.parse(parts[2]),
                                int.parse(parts[1]),
                                int.parse(parts[0]),
                              );
                            } else {
                              dobDate = DateTime.tryParse(dobStr);
                            }

                            if (dobDate != null && year < dobDate.year) {
                              return LK.val_passing_year_before_dob.tr;
                            }
                          } catch (e, stack) {
                            CrashReporter.recordError(
                              e,
                              stack,
                              reason:
                                  'AddFamilyMemberPage passing year date parse failed',
                            );
                          }
                        }
                      }
                      return null;
                    },
                    onChanged: (v) {
                      edu.passingYear = v;
                      controller.educationList.refresh();
                    },
                    updateStatus: (isHighest && !isNew)
                        ? controller.getUpdateStatus('YearOfPassing')
                        : null,
                  ),
                ),
                SizedBox(width: 5.w),
                Expanded(
                  child: AppFormTextField(
                    initialValue: edu.percentage,
                    label: LK.percentageLabel.tr,
                    prefixIcon: const Icon(Iconsax.percentage_circle_copy),
                    hint: '00',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                      TextInputFormatter.withFunction((oldValue, newValue) {
                        if (newValue.text.isEmpty) return newValue;
                        final numVal = double.tryParse(newValue.text);
                        if (numVal != null && numVal > 100) return oldValue;
                        return newValue;
                      }),
                    ],
                    maxLength: 6,
                    validator: (v) {
                      final gtZeroErr = AppValidators.optionalGreaterThanZero(
                        v,
                        errorMessage: LK.val_percentage_gt_zero.tr,
                      );
                      if (gtZeroErr != null) return gtZeroErr;
                      if (v != null && v.isNotEmpty) {
                        final numVal = double.tryParse(v);
                        if (numVal != null && numVal > 100) {
                          return LK.cannotExceed100.tr;
                        }
                      }
                      return null;
                    },
                    onChanged: (v) {
                      edu.percentage = v;
                      controller.educationList.refresh();
                    },
                    updateStatus: (isHighest && !isNew)
                        ? controller.getUpdateStatus('Percentage')
                        : null,
                  ),
                ),
                SizedBox(width: 5.w),
                Expanded(
                  child: AppFormTextField(
                    initialValue: edu.grade,
                    label: LK.grade.tr,
                    prefixIcon: const Icon(Iconsax.medal_copy),
                    maxLength: 10,
                    onChanged: (v) {
                      edu.grade = v;
                      controller.educationList.refresh();
                    },
                    updateStatus: (isHighest && !isNew)
                        ? controller.getUpdateStatus('Grade')
                        : null,
                  ),
                ),
              ],
            ),
            AppSpacing.vM,
            AppFormTextField(
              initialValue: edu.description,
              label: LK.description.tr,
              keyboardType: TextInputType.multiline,
              maxLines: 5,
              minLines: 3,
              maxLength: 500,
              onChanged: (v) {
                edu.description = v;
                controller.educationList.refresh();
              },
              updateStatus: (isHighest && !isNew)
                  ? controller.getUpdateStatus('Description')
                  : null,
            ),
            AppSpacing.vM,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    text: LK.isHighestQualification.tr,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () {
                    if (edu.isHighest) {
                      PSDelightToastBar(
                        snackbarDuration: const Duration(seconds: 3),
                        builder: (context) => ToastCard(
                          title: LK.error.tr,
                          subtitle: LK.atLeastOneHighestQualification.tr,
                          isErrorMessage: true,
                        ),
                      ).show();
                    } else {
                      for (var e in controller.educationList) {
                        e.isHighest = false;
                      }
                      edu.isHighest = true;
                      controller.educationList.refresh();
                    }
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.grey.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          height: 24,
                          width: 24,
                          child: Checkbox(
                            value: edu.isHighest,
                            onChanged: (value) {
                              if (edu.isHighest && value == false) {
                                PSDelightToastBar(
                                  snackbarDuration: const Duration(seconds: 3),
                                  builder: (context) => ToastCard(
                                    title: LK.error.tr,
                                    subtitle:
                                        LK.atLeastOneHighestQualification.tr,
                                    isErrorMessage: true,
                                  ),
                                ).show();
                              } else if (!edu.isHighest && value == true) {
                                for (var e in controller.educationList) {
                                  e.isHighest = false;
                                }
                                edu.isHighest = true;
                                controller.educationList.refresh();
                              }
                            },
                            activeColor: AppColors.primary,
                          ),
                        ),
                        AppSpacing.hS,
                        Expanded(
                          child: Text(
                            LK.isHighestQualification.tr,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepEditRequestComment() {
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
                Icon(Icons.comment_outlined, color: AppColors.primary, size: 20),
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
    );
  }

  Widget _buildStepWork() {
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
                      Icons.account_balance_wallet_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    AppSpacing.hM,
                    Text(LK.assetsLife.tr, style: AppTextStyles.headlineSmall),
                  ],
                ),
                const Divider(height: 24),
                Obx(
                  () => _buildFieldPair(
                    _buildCheckbox(
                      LK.ownLand.tr,
                      controller.personalInfo.ownLand,
                      updateStatus:
                          controller.getUpdateStatus('IsOwnLand') ??
                          controller.getUpdateStatus('OwnLand'),
                    ),
                    _buildCheckbox(
                      LK.ownHouse.tr,
                      controller.personalInfo.ownHouse,
                      updateStatus:
                          controller.getUpdateStatus('IsOwnHouse') ??
                          controller.getUpdateStatus('OwnHouse'),
                    ),
                  ),
                ),
                Obx(
                  () => _buildFieldPair(
                    _buildCheckbox(
                      LK.twoWheeler.tr,
                      controller.personalInfo.twoWheeler,
                      updateStatus:
                          controller.getUpdateStatus('HasTwoWheeler') ??
                          controller.getUpdateStatus('TwoWheeler'),
                    ),
                    _buildCheckbox(
                      LK.fourWheeler.tr,
                      controller.personalInfo.fourWheeler,
                      updateStatus:
                          controller.getUpdateStatus('HasFourWheeler') ??
                          controller.getUpdateStatus('FourWheeler'),
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.personalInfo.monthlyIncomeCtrl,
                    label: LK.monthlyIncomeLabel.tr,
                    prefixIcon: const Icon(Icons.currency_rupee),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    maxLength: 13,
                    validator: (val) => AppValidators.optionalGreaterThanZero(
                      val,
                      errorMessage: LK.val_monthly_income_gt_zero.tr,
                    ),
                    updateStatus: controller.getUpdateStatus('MonthlyIncome'),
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
                      Icons.work_outline,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    AppSpacing.hM,
                    Text(LK.workHistory.tr, style: AppTextStyles.headlineSmall),
                  ],
                ),
                const Divider(height: 24),
                Obx(() {
                  final list = controller.workInfo.occupationTypeList;
                  return AppFormDropdown<String>(
                    value:
                        list.contains(controller.workInfo.occupationType.value)
                        ? controller.workInfo.occupationType.value
                        : null,
                    items: list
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
                      if (v != null)
                        controller.workInfo.occupationType.value = v;
                    },
                    label: LK.occupationType.tr,
                    requiredErrorMessage: LK.occupationTypeRequired.tr,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationTypeId',
                      idMap: controller.workInfo.occupationTypeIdMap,
                    ),
                  );
                }),
                AppSpacing.vM,
                Obx(() {
                  final list = controller.workInfo.occupationList;
                  return AppFormDropdown<String>(
                    value: list.contains(controller.workInfo.occupation.value)
                        ? controller.workInfo.occupation.value
                        : null,
                    items: list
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
                      if (v != null) controller.workInfo.occupation.value = v;
                    },
                    label: LK.occupation.tr,
                    requiredErrorMessage: LK.occupationRequired.tr,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationId',
                      idMap: controller.workInfo.occupationIdMap,
                    ),
                  );
                }),
                AppSpacing.vM,
                Obx(() {
                  final list = controller.workInfo.jobPositionList;
                  return AppFormDropdown<String>(
                    value: list.contains(controller.workInfo.jobPosition.value)
                        ? controller.workInfo.jobPosition.value
                        : null,
                    items: list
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
                      if (v != null) controller.workInfo.jobPosition.value = v;
                    },
                    label: LK.jobPositionLabel.tr,
                    updateStatus: controller.getUpdateStatus(
                      'JobPositionId',
                      idMap: controller.workInfo.jobPositionIdMap,
                    ),
                  );
                }),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.otherOccupationCtrl,
                    label: LK.otherOccupationLabel.tr,
                    prefixIcon: const Icon(Iconsax.personalcard_copy),
                    maxLength: 200,
                    onChanged: (v) =>
                        controller.workInfo.otherOccupation.value = v,
                    updateStatus: controller.getUpdateStatus('OtherOccupation'),
                  ),
                ),
                AppSpacing.vM,
                _buildFieldPair(
                  Obx(
                    () => AppFormTextField(
                      controller: controller.companyNameCtrl,
                      label: LK.companyNameLabel.tr,
                      prefixIcon: const Icon(Iconsax.buildings_copy),
                      maxLength: 200,
                      onChanged: (v) => controller.companyName.value = v,
                      updateStatus: controller.getUpdateStatus('CompanyName'),
                    ),
                  ),
                  Obx(
                    () => AppFormTextField(
                      controller: controller.businessNameCtrl,
                      label: LK.businessName.tr,
                      prefixIcon: const Icon(Iconsax.briefcase_copy),
                      maxLength: 200,
                      onChanged: (v) => controller.businessName.value = v,
                      updateStatus: controller.getUpdateStatus('BusinessName'),
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.occupationDescriptionCtrl,
                    label: LK.occupationDescriptionLabel.tr,
                    keyboardType: TextInputType.multiline,
                    maxLines: 5,
                    minLines: 3,
                    maxLength: 500,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationDescription',
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormDropdown<String>(
                    value:
                        controller.workStateList.contains(
                          controller.workState.value,
                        )
                        ? controller.workState.value
                        : null,
                    items: controller.workStateList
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
                      if (v != null) controller.workState.value = v;
                    },
                    label: LK.state.tr,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationStateId',
                      idMap: controller.workInfo.workStateIdMap,
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormDropdown<String>(
                    value:
                        controller.workDistrictList.contains(
                          controller.workDistrict.value,
                        )
                        ? controller.workDistrict.value
                        : null,
                    items: controller.workDistrictList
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
                      if (v != null) controller.workDistrict.value = v;
                    },
                    label: LK.district.tr,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationDistrictId',
                      idMap: controller.workInfo.workDistrictIdMap,
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () {
                  final workTalukaVal = controller.workTaluka.value;
                  final displayTalukaList =
                      (workTalukaVal.isNotEmpty &&
                          !controller.workTalukaList.contains(workTalukaVal))
                      ? [workTalukaVal, ...controller.workTalukaList]
                      : controller.workTalukaList;
                  return AppFormDropdown<String>(
                    value:
                          workTalukaVal.isNotEmpty ? workTalukaVal : null,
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
                      if (v != null) controller.workTaluka.value = v;
                    },
                    label: LK.taluka.tr,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationTalukaId',
                      idMap: controller.workInfo.workTalukaIdMap,
                    ),
                  );
                },
                ),
                AppSpacing.vM,
                Obx(
                  () {
                  final workAreaVal = controller.workArea.value;
                  final displayAreaList =
                      (workAreaVal.isNotEmpty &&
                          !controller.workAreaList.contains(workAreaVal))
                      ? [workAreaVal, ...controller.workAreaList]
                      : controller.workAreaList;
                  return AppFormDropdown<String>(
                    value:
                          workAreaVal.isNotEmpty ? workAreaVal : null,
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
                      if (v != null) controller.workArea.value = v;
                    },
                    label: LK.area.tr,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationAreaId',
                      idMap: controller.workInfo.workAreaIdMap,
                    ),
                  );
                },
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.workAddressLine1Ctrl,
                    label: LK.occupationAddressLine1Label.tr,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    maxLength: 300,
                    keyboardType: TextInputType.multiline,
                    maxLines: 5,
                    minLines: 3,
                    onChanged: (v) => controller.workAddressLine1.value = v,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationAddressLine1',
                    ),
                  ),
                ),
                AppSpacing.vM,
                Obx(
                  () => AppFormTextField(
                    controller: controller.workAddressLine2Ctrl,
                    label: LK.occupationAddressLine2Label.tr,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    maxLength: 300,
                    keyboardType: TextInputType.multiline,
                    maxLines: 5,
                    minLines: 3,
                    onChanged: (v) => controller.workAddressLine2.value = v,
                    updateStatus: controller.getUpdateStatus(
                      'OccupationAddressLine2',
                    ),
                  ),
                ),
                AppSpacing.vM,
                _buildFieldPair(
                  Obx(
                    () => AppFormTextField(
                      controller: controller.workLandmarkCtrl,
                      label: LK.landmarkLabel.tr,
                      prefixIcon: const Icon(Icons.location_city_outlined),
                      maxLength: 200,
                      onChanged: (v) => controller.workLandmark.value = v,
                      updateStatus: controller.getUpdateStatus(
                        'OccupationLandmark',
                      ),
                    ),
                  ),
                  Obx(
                    () => AppFormTextField(
                      controller: controller.workPincodeCtrl,
                      label: LK.pincode.tr,
                      prefixIcon: const Icon(Icons.pin_drop_outlined),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 6,
                      onChanged: (v) => controller.workPincode.value = v,
                      updateStatus: controller.getUpdateStatus(
                        'OccupationPincode',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
                    (file != null && !isRemoved) ||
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
              final profileUrl = controller.currentMember?.profilePhotoFullUrl;
              final isRemoved = controller.personalInfo.isPhotoRemoved.value;
              final showNetworkImage =
                  !isRemoved && profileUrl != null && profileUrl.isNotEmpty;

              return AppImagePicker(
                imageFile: controller.profileImage.value,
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
          AppSpacing.vM,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(
          opacity: enabled ? 1.0 : 0.5,
          child: InkWell(
            onTap: enabled ? () => value.value = !value.value : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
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
        ),
        if (updateStatus != null)
          ProfileUpdateStatusBadge(status: updateStatus),
      ],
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
