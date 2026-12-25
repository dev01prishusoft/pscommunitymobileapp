import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/constants/failures.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/token_manager.dart';
import 'package:pscommunitymobileapp/core/utils/form_state_mixin.dart';
import 'package:pscommunitymobileapp/core/utils/app_formatters.dart';
import 'package:pscommunitymobileapp/core/widgets/app_drawer.dart';
import 'package:pscommunitymobileapp/core/widgets/app_snackbar.dart';
import 'package:pscommunitymobileapp/core/models/address_model.dart';
import 'package:pscommunitymobileapp/core/models/education_model.dart';
import 'package:pscommunitymobileapp/core/models/head_member_address_model.dart'
    as head_addr_model;
import 'package:pscommunitymobileapp/core/models/member.dart';
import 'package:pscommunitymobileapp/core/models/profile_update_status.dart';
import 'package:pscommunitymobileapp/core/models/tab_management_model.dart'
    as tab;
import 'package:pscommunitymobileapp/core/models/family_member_dropdown.dart';
import 'package:pscommunitymobileapp/features/member/controllers/contact_controller.dart';
import 'package:pscommunitymobileapp/features/member/controllers/personal_info_controller.dart';
import 'package:pscommunitymobileapp/features/member/controllers/work_info_controller.dart';

class ProfileFormController extends GetxController with FormStateMixin {
  final formKey = GlobalKey<FormState>();
  final showListErrors = false.obs;
  Member? _currentMember;
  final Map<String, String> _initialDropdownValues = {};
  final RxMap<String, ProfileUpdateStatus> fieldStatuses =
      <String, ProfileUpdateStatus>{}.obs;
  final TextEditingController editRequestCommentCtrl = TextEditingController();
  final RxString editRequestComment = ''.obs;

  /// True once a save response says changes were sent for approval; only
  /// then is the edit request comment step shown.
  final RxBool isPendingApproval = false.obs;

  /// True when the TabManagement API indicates `native_place` tab is active,
  /// making the Native Place field required in member forms.
  final RxBool isNativePlaceRequired = false.obs;

  late final PersonalInfoController personalInfo;
  late final ContactController contactInfo;
  late final WorkInfoController workInfo;
  bool _isPopulatingMember = false;

  @override
  void onInit() {
    super.onInit();
    personalInfo = Get.put(PersonalInfoController(), tag: 'personal');
    contactInfo = Get.put(ContactController(), tag: 'contact');
    workInfo = Get.put(WorkInfoController(), tag: 'work');

    editRequestCommentCtrl.addListener(
      () => editRequestComment.value = editRequestCommentCtrl.text,
    );

    everAll([personalInfo.gender, personalInfo.maritalStatus], (_) {
      if (!_isPopulatingMember && !isMarriedFemale) {
        clearFatherDetails();
      }
    });

    loadAllDropdowns();
  }

  @override
  void onClose() {
    Get.delete<PersonalInfoController>(tag: 'personal');
    Get.delete<ContactController>(tag: 'contact');
    Get.delete<WorkInfoController>(tag: 'work');
    editRequestCommentCtrl.dispose();
    super.onClose();
  }

  String generateMemberNo() {
    final now = DateTime.now();
    final year = now.year;
    final ts =
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    return 'PSC-$year-$ts';
  }

  List<String> get defaultGenders => personalInfo.defaultGenders;
  List<String> get defaultMaritalStatuses =>
      personalInfo.defaultMaritalStatuses;
  List<String> get defaultBloodGroups => personalInfo.defaultBloodGroups;
  List<String> get defaultRelations => personalInfo.defaultRelations;
  List<String> get defaultSigns => personalInfo.defaultSigns;
  RxList<String> get genderList => personalInfo.genderList;
  RxList<String> get maritalStatusList => personalInfo.maritalStatusList;
  RxList<String> get bloodGroupList => personalInfo.bloodGroupList;
  RxList<String> get relationList => personalInfo.relationList;
  RxList<String> get signList => personalInfo.signList;
  RxList<String> get gotraList => personalInfo.gotraList;
  RxList<String> get mothersGotraList => personalInfo.mothersGotraList;
  RxString get memberNo => personalInfo.memberNo;
  RxString get firstName => personalInfo.firstName;
  RxString get middleName => personalInfo.middleName;
  RxString get lastName => personalInfo.lastName;
  RxString get firstNameEn => personalInfo.firstNameEn;
  RxString get lastNameEn => personalInfo.lastNameEn;
  RxString get dob => personalInfo.dob;
  RxString get tob => personalInfo.tob;
  RxString get weight => personalInfo.weight;
  RxString get height => personalInfo.height;
  String get heightLabel {
    final ft = cmToFeet(height.value);
    if (ft != null && ft.isNotEmpty) {
      return '${LK.heightCm.tr} • $ft';
    }
    return LK.heightCm.tr;
  }

  RxString get gender => personalInfo.gender;
  RxString get maritalStatus => personalInfo.maritalStatus;

  bool get isMaritalStatusMarried {
    final s = maritalStatus.value.trim().toLowerCase();
    final isUnmarried =
        s.contains('unmarried') ||
        s.contains('અપરિણીત') ||
        s.contains('single') ||
        s.contains('સિંગલ');
    if (isUnmarried) return false;
    return s.contains('married') || s.contains('પરિણીત');
  }

  bool get isGenderFemale {
    final g = gender.value.trim().toLowerCase();
    return g == 'female' || g == 'સ્ત્રી' || g == 'f';
  }

  bool get isMarriedFemale {
    final female = isGenderFemale;
    final married = isMaritalStatusMarried;
    return female && married;
  }

  void clearFatherDetails() {
    personalInfo.fatherName.value = '';
    personalInfo.fatherNameCtrl.clear();
    personalInfo.fatherState.value = '';
    personalInfo.fatherDistrict.value = '';
    personalInfo.fatherTaluka.value = '';
    personalInfo.fatherArea.value = '';
  }

  bool get shouldHideLookingForMarriage {
    if (isMaritalStatusMarried) return true;
    final s = maritalStatus.value.trim().toLowerCase();
    return s.contains('divorced') || s.contains('છૂટાછેડા');
  }

  RxString get bloodGroup => personalInfo.bloodGroup;
  RxString get sign => personalInfo.sign;
  RxBool get isActive => personalInfo.isActive;
  RxBool get isFamilyHead => personalInfo.isFamilyHead;
  RxString get relation => personalInfo.relation;
  RxList<Data> get familyMemberList => personalInfo.familyMemberList;
  Rxn<int> get selectedFamilyMemberId => personalInfo.selectedFamilyMemberId;
  Rxn<int> get selectedMemberId => personalInfo.selectedFamilyMemberId;
  Rxn<int> get memberId => personalInfo.selectedFamilyMemberId;
  RxBool get isLoadingFamilyMembers => personalInfo.isLoadingFamilyMembers;
  RxString get motherName => personalInfo.motherName;
  RxString get motherFatherName => personalInfo.motherFatherName;
  RxString get fatherName => personalInfo.fatherName;
  RxString get gotra => personalInfo.gotra;
  RxString get mothersGotra => personalInfo.mothersGotra;
  RxBool get openToMarriage => personalInfo.openToMarriage;
  RxBool get sameAsFamilyHeadAddress => personalInfo.sameAsFamilyHeadAddress;
  RxBool get showDobAndTime => personalInfo.showDobAndTime;
  RxBool get showMobileNumber => personalInfo.showMobileNumber;
  RxBool get isDemised => personalInfo.isDemised;
  TextEditingController get demisedDateCtrl => personalInfo.demisedDateCtrl;
  final RxBool isLoadingHeadAddress = false.obs;
  RxString get relatedToMemberName => personalInfo.relatedToMemberName;
  RxBool get ownLand => personalInfo.ownLand;
  RxBool get ownHouse => personalInfo.ownHouse;
  RxBool get twoWheeler => personalInfo.twoWheeler;
  RxBool get fourWheeler => personalInfo.fourWheeler;
  RxString get monthlyIncome => personalInfo.monthlyIncome;
  Rx<File?> get profileImage => personalInfo.profileImage;
  RxDouble get uploadProgress => personalInfo.uploadProgress;
  TextEditingController get memberNoCtrl => personalInfo.memberNoCtrl;
  TextEditingController get tobCtrl => personalInfo.tobCtrl;
  TextEditingController get motherNameCtrl => personalInfo.motherNameCtrl;
  TextEditingController get motherFatherNameCtrl =>
      personalInfo.motherFatherNameCtrl;
  TextEditingController get fatherNameCtrl => personalInfo.fatherNameCtrl;
  TextEditingController get firstNameCtrl => personalInfo.firstNameCtrl;
  TextEditingController get middleNameCtrl => personalInfo.middleNameCtrl;
  TextEditingController get lastNameCtrl => personalInfo.lastNameCtrl;
  TextEditingController get firstNameEnCtrl => personalInfo.firstNameEnCtrl;
  TextEditingController get middleNameEnCtrl => personalInfo.middleNameEnCtrl;
  RxString get middleNameEn => personalInfo.middleNameEn;
  RxList<String> get nativePlaceList => personalInfo.nativePlaceList;
  RxString get nativePlace => personalInfo.nativePlace;
  Map<String, int> get nativePlaceIdMap => personalInfo.nativePlaceIdMap;
  TextEditingController get lastNameEnCtrl => personalInfo.lastNameEnCtrl;
  TextEditingController get dobCtrl => personalInfo.dobCtrl;
  TextEditingController get bornPlaceCtrl => personalInfo.bornPlaceCtrl;
  RxDouble get bornPlaceLat => personalInfo.bornPlaceLat;
  RxDouble get bornPlaceLng => personalInfo.bornPlaceLng;
  TextEditingController get heightCtrl => personalInfo.heightCtrl;
  TextEditingController get weightCtrl => personalInfo.weightCtrl;
  TextEditingController get monthlyIncomeCtrl => personalInfo.monthlyIncomeCtrl;

  void pickProfilePhoto() => personalInfo.pickProfilePhoto();
  void removePhoto() => personalInfo.removePhoto();
  List<String> get defaultAddressTypes => contactInfo.defaultAddressTypes;
  List<String> get defaultQualifications => contactInfo.defaultQualifications;
  RxList<String> get addressTypeList => contactInfo.addressTypeList;
  RxList<String> get qualificationList => contactInfo.qualificationList;
  RxString get mobileNo => contactInfo.mobileNo;
  RxBool get mobileVerified => contactInfo.mobileVerified;
  RxString get secondaryMobile => contactInfo.secondaryMobile;
  RxString get email => contactInfo.email;
  RxString get entryPersonMobile => contactInfo.entryPersonMobile;
  RxString get emergencyContactName => contactInfo.emergencyContactName;
  RxString get emergencyContactNo => contactInfo.emergencyContactNo;
  RxString get facebook => contactInfo.facebook;
  RxString get whatsapp => contactInfo.whatsapp;
  RxString get instagram => contactInfo.instagram;
  RxString get twitter => contactInfo.twitter;
  RxList<AddressModel> get addresses => contactInfo.addresses;
  RxList<EducationModel> get educationList => contactInfo.educationList;
  TextEditingController get mobileCtrl => contactInfo.mobileCtrl;
  TextEditingController get secondaryMobileCtrl =>
      contactInfo.secondaryMobileCtrl;
  TextEditingController get emailCtrl => contactInfo.emailCtrl;
  TextEditingController get emergencyNameCtrl => contactInfo.emergencyNameCtrl;
  TextEditingController get emergencyNoCtrl => contactInfo.emergencyNoCtrl;
  TextEditingController get entryPersonMobileCtrl =>
      contactInfo.entryPersonMobileCtrl;
  TextEditingController get facebookCtrl => contactInfo.facebookCtrl;
  TextEditingController get whatsappCtrl => contactInfo.whatsappCtrl;
  TextEditingController get instagramCtrl => contactInfo.instagramCtrl;
  TextEditingController get twitterCtrl => contactInfo.twitterCtrl;

  void addAddress() => contactInfo.addAddress();
  void removeAddress(int index) => contactInfo.removeAddress(index);
  void addEducation() => contactInfo.addEducation();
  void removeEducation(int index) => contactInfo.removeEducation(index);
  List<String> get defaultOccupationTypes => workInfo.defaultOccupationTypes;
  RxList<String> get occupationTypeList => workInfo.occupationTypeList;
  RxList<String> get workStateList => workInfo.workStateList;
  RxList<String> get workDistrictList => workInfo.workDistrictList;
  RxList<String> get workTalukaList => workInfo.workTalukaList;
  RxList<String> get workAreaList => workInfo.workAreaList;
  RxString get occupationType => workInfo.occupationType;
  RxString get occupation => workInfo.occupation;
  RxString get jobPosition => workInfo.jobPosition;
  RxString get otherJobPosition => workInfo.otherJobPosition;
  RxString get otherJobPositionEnglish => workInfo.otherJobPositionEnglish;
  RxString get otherOccupation => workInfo.otherOccupation;
  RxString get companyName => workInfo.companyName;
  RxString get businessName => workInfo.businessName;
  RxString get workMonthlyIncome => workInfo.workMonthlyIncome;
  RxString get occupationDescription => workInfo.occupationDescription;
  RxString get workState => workInfo.workState;
  RxString get workDistrict => workInfo.workDistrict;
  RxString get workTaluka => workInfo.workTaluka;
  RxString get workArea => workInfo.workArea;
  RxString get workAddressLine1 => workInfo.workAddressLine1;
  RxString get workAddressLine2 => workInfo.workAddressLine2;
  RxString get workLandmark => workInfo.workLandmark;
  RxString get workPincode => workInfo.workPincode;
  TextEditingController get companyNameCtrl => workInfo.companyNameCtrl;
  TextEditingController get businessNameCtrl => workInfo.businessNameCtrl;
  TextEditingController get workAddressLine1Ctrl =>
      workInfo.workAddressLine1Ctrl;
  TextEditingController get workAddressLine2Ctrl =>
      workInfo.workAddressLine2Ctrl;
  TextEditingController get workLandmarkCtrl => workInfo.workLandmarkCtrl;
  TextEditingController get workPincodeCtrl => workInfo.workPincodeCtrl;
  TextEditingController get jobPositionCtrl => workInfo.jobPositionCtrl;
  TextEditingController get otherJobPositionCtrl =>
      workInfo.otherJobPositionCtrl;
  TextEditingController get otherJobPositionEnglishCtrl =>
      workInfo.otherJobPositionEnglishCtrl;
  TextEditingController get otherOccupationCtrl => workInfo.otherOccupationCtrl;
  TextEditingController get occupationDescriptionCtrl =>
      workInfo.occupationDescriptionCtrl;

  RxList<String> getAddressDistricts(String stateName) =>
      workInfo.getAddressDistricts(stateName);
  RxList<String> getAddressTalukas(String districtName) =>
      workInfo.getAddressTalukas(districtName);
  RxList<String> getAddressAreas(String talukaName) =>
      workInfo.getAddressAreas(talukaName);

  Member? get currentMember => _currentMember;
  String get initialEducationJson => _initialEducationJson;

  Map<String, dynamic> get changedFormData {
    final formDataMap = <String, dynamic>{};
    if (_currentMember == null) return formDataMap;
    final m = _currentMember!;

    void addIfChanged(String key, dynamic currentValue, dynamic originalValue) {
      if (currentValue != originalValue) {
        if (currentValue is String &&
            currentValue.isEmpty &&
            (originalValue == null ||
                (originalValue is String && originalValue.isEmpty))) {
          return;
        }
        formDataMap[key] = (currentValue is String && currentValue.isEmpty)
            ? '""'
            : currentValue;
      }
    }

    int? getId(
      String? name,
      Map<String, int> idMap, [
      Map<String, int>? fallbackMap,
    ]) {
      if (name == null) return null;
      final trimmed = name.trim();
      if (trimmed.isEmpty) return null;
      if (idMap.containsKey(trimmed)) return idMap[trimmed];
      if (fallbackMap != null && fallbackMap.containsKey(trimmed)) {
        return fallbackMap[trimmed];
      }
      for (final e in idMap.entries) {
        if (e.key.trim().toLowerCase() == trimmed.toLowerCase()) return e.value;
      }
      if (fallbackMap != null) {
        for (final e in fallbackMap.entries) {
          if (e.key.trim().toLowerCase() == trimmed.toLowerCase())
            return e.value;
        }
      }
      return null;
    }

    addIfChanged('FirstName', personalInfo.firstName.value, m.firstName);
    addIfChanged(
      'FirstNameEnglish',
      personalInfo.firstNameEn.value,
      m.firstNameEnglish ?? '',
    );
    addIfChanged(
      'MiddleName',
      personalInfo.middleName.value,
      m.middleName ?? '',
    );
    addIfChanged(
      'MiddleNameEnglish',
      personalInfo.middleNameEn.value,
      m.middleNameEnglish ?? '',
    );
    addIfChanged('LastName', personalInfo.lastName.value, m.lastName);
    addIfChanged(
      'LastNameEnglish',
      personalInfo.lastNameEn.value,
      m.lastNameEnglish ?? '',
    );

    String? formatDob(String? d) {
      if (d == null || d.isEmpty) return null;
      try {
        DateTime dt;
        if (d.contains('-') && d.split('-')[0].length == 2) {
          final parts = d.split('-');
          dt = DateTime(
            int.parse(parts[2]),
            int.parse(parts[1]),
            int.parse(parts[0]),
          );
        } else if (d.contains('/') && d.split('/')[0].length == 2) {
          final parts = d.split('/');
          dt = DateTime(
            int.parse(parts[2]),
            int.parse(parts[1]),
            int.parse(parts[0]),
          );
        } else {
          dt = DateTime.parse(d);
        }
        return dt.toIso8601String().replaceAll('Z', '');
      } catch (_) {
        return d;
      }
    }

    addIfChanged(
      'DateOfBirth',
      formatDob(personalInfo.dob.value),
      formatDob(m.dateOfBirth),
    );
    addIfChanged(
      'DateOfBirthTime',
      personalInfo.tob.value,
      m.dateOfBirthTime ?? '',
    );
    addIfChanged(
      'bornPlace',
      personalInfo.bornPlace.value,
      m.bornPlaceName ?? '',
    );
    addIfChanged(
      'Latitude',
      personalInfo.bornPlaceLat.value,
      m.bornPlaceLatitude ?? 0.0,
    );
    addIfChanged(
      'Longitude',
      personalInfo.bornPlaceLng.value,
      m.bornPlaceLongitude ?? 0.0,
    );

    double? normDouble(double? v) => (v == null || v == 0.0) ? null : v;

    final parsedWeight = normDouble(double.tryParse(personalInfo.weight.value));
    final origWeight = normDouble(m.weight?.toDouble());
    if (parsedWeight != origWeight) {
      formDataMap['Weight'] = parsedWeight ?? 0;
    }

    final parsedHeight = normDouble(double.tryParse(personalInfo.height.value));
    final origHeight = normDouble(m.height?.toDouble());
    if (parsedHeight != origHeight) {
      formDataMap['Height'] = parsedHeight ?? 0;
    }
    void addDropdown(
      String key,
      RxString rxStr,
      Map<String, int> idMap,
      String? originalName, [
      int? originalId,
      Map<String, int>? fallbackIdMap,
    ]) {
      final currentStr = rxStr.value;

      if (!_initialDropdownValues.containsKey(key)) return;

      final initialStr = _initialDropdownValues[key];

      if (currentStr != initialStr) {
        final currentId = getId(
          currentStr,
          idMap,
          fallbackIdMap ??
              (key.toLowerCase().contains('sign')
                  ? PersonalInfoController.defaultSignIdMap
                  : null),
        );
        if (currentId != null) {
          formDataMap[key] = currentId;
        } else if (currentStr.isEmpty &&
            initialStr != null &&
            initialStr.isNotEmpty) {
          formDataMap[key] = null;
        } else {
          formDataMap['_dummy_$key'] = true;
        }
      }
    }

    addDropdown(
      'GenderId',
      personalInfo.gender,
      personalInfo.genderIdMap,
      m.genderName,
    );
    addDropdown(
      'NativePlaceId',
      personalInfo.nativePlace,
      personalInfo.nativePlaceIdMap,
      m.nativePlaceName,
      m.nativePlaceId,
    );
    addDropdown(
      'MaritalStatusId',
      personalInfo.maritalStatus,
      personalInfo.maritalStatusIdMap,
      m.maritalStatusName,
    );
    addDropdown(
      'BloodGroupId',
      personalInfo.bloodGroup,
      personalInfo.bloodGroupIdMap,
      m.bloodGroupName,
    );
    addDropdown(
      'GotraId',
      personalInfo.gotra,
      personalInfo.gotraIdMap,
      m.gotraName,
      m.gotraId,
    );
    addDropdown(
      'MotherGotraId',
      personalInfo.mothersGotra,
      personalInfo.mothersGotraIdMap,
      null,
      m.motherGotraId,
    );
    addDropdown(
      'MotherAreaId',
      personalInfo.motherArea,
      workInfo.globalAreaIdMap,
      m.motherAreaName,
      m.motherAreaId,
    );
    addDropdown(
      'FatherStateId',
      personalInfo.fatherState,
      workInfo.workStateIdMap,
      m.fatherStateName,
      m.fatherStateId,
      workInfo.globalStateIdMap,
    );
    addDropdown(
      'FatherDistrictId',
      personalInfo.fatherDistrict,
      workInfo.globalDistrictIdMap,
      m.fatherDistrictName,
      m.fatherDistrictId,
      workInfo.workDistrictIdMap,
    );
    addDropdown(
      'FatherTalukaId',
      personalInfo.fatherTaluka,
      workInfo.globalTalukaIdMap,
      m.fatherTalukaName,
      m.fatherTalukaId,
      workInfo.workTalukaIdMap,
    );
    addDropdown(
      'FatherAreaId',
      personalInfo.fatherArea,
      workInfo.globalAreaIdMap,
      m.fatherAreaName,
      m.fatherAreaId,
      workInfo.workAreaIdMap,
    );
    addDropdown(
      'signId',
      personalInfo.sign,
      personalInfo.signIdMap,
      m.signName,
      m.signId,
    );
    addDropdown(
      'RelationTypeId',
      personalInfo.relation,
      personalInfo.relationIdMap,
      m.relatedToMemberName,
      m.relationTypeId,
    );

    if (personalInfo.selectedFamilyMemberId.value != null &&
        personalInfo.selectedFamilyMemberId.value != m.relatedToMemberId) {
      formDataMap['RelatedToMemberId'] =
          personalInfo.selectedFamilyMemberId.value;
    }

    addIfChanged(
      'MotherName',
      personalInfo.motherName.value.trim(),
      m.motherName ?? '',
    );
    addIfChanged(
      'MotherFatherName',
      personalInfo.motherFatherName.value,
      m.motherFatherName ?? '',
    );
    addIfChanged(
      'FatherName',
      isMarriedFemale ? personalInfo.fatherName.value.trim() : '',
      m.fatherName ?? '',
    );
    addIfChanged(
      'IsLookingforMarriage',
      personalInfo.openToMarriage.value,
      m.isLookingforMarriage ?? false,
    );
    addIfChanged(
      'IssameAddressasMyFamilyHeadAddress',
      personalInfo.sameAsFamilyHeadAddress.value,
      m.issameAddressasMyFamilyHeadAddress ?? false,
    );
    addIfChanged(
      'showDob',
      personalInfo.showDobAndTime.value,
      m.showDob ?? true,
    );
    addIfChanged(
      'showMobileNumber',
      personalInfo.showMobileNumber.value,
      m.showMobileNumber ?? true,
    );
    addIfChanged('IsDemised', personalInfo.isDemised.value, m.isDemised ?? false);
    addIfChanged(
      'DemisedDate',
      personalInfo.isDemised.value
          ? formatDob(personalInfo.demisedDate.value)
          : null,
      formatDob(m.demisedDate),
    );

    addIfChanged(
      'EntryPersonMobileNo',
      contactInfo.entryPersonMobile.value,
      m.entryPersonMobileNo ?? '',
    );
    addIfChanged('MobileNo', contactInfo.mobileNo.value, m.mobileNo ?? '');
    addIfChanged(
      'SecondaryMobile',
      contactInfo.secondaryMobile.value,
      m.secondaryMobile ?? '',
    );
    addIfChanged('EmailAddress', contactInfo.email.value, m.emailAddress ?? '');
    addIfChanged(
      'EmergencyContactName',
      contactInfo.emergencyContactName.value,
      m.emergencyContactName ?? '',
    );
    addIfChanged(
      'EmergencyContactNo',
      contactInfo.emergencyContactNo.value,
      m.emergencyContactNo ?? '',
    );
    addIfChanged(
      'FacebookUrl',
      contactInfo.facebook.value,
      m.facebookUrl ?? '',
    );
    addIfChanged(
      'WhatsappUrl',
      contactInfo.whatsapp.value,
      m.whatsappUrl ?? '',
    );
    addIfChanged(
      'InstagramUrl',
      contactInfo.instagram.value,
      m.instagramUrl ?? '',
    );
    addIfChanged('TwitterUrl', contactInfo.twitter.value, m.twitterUrl ?? '');

    addDropdown(
      'OccupationTypeId',
      workInfo.occupationType,
      workInfo.occupationTypeIdMap,
      m.occupationTypeName,
    );
    addDropdown(
      'OccupationId',
      workInfo.occupation,
      workInfo.occupationIdMap,
      m.occupationName,
    );
    addDropdown(
      'JobPositionId',
      workInfo.jobPosition,
      workInfo.jobPositionIdMap,
      m.jobPositionName,
    );
    addIfChanged(
      'OtherOccupation',
      workInfo.otherOccupation.value,
      m.otherOccupation ?? '',
    );
    addIfChanged(
      'OtherJobPosition',
      workInfo.otherJobPosition.value,
      m.otherJobPosition ?? '',
    );
    addIfChanged(
      'OtherJobPositionEnglish',
      workInfo.otherJobPositionEnglish.value,
      '',
    );
    addIfChanged(
      'CompanyName',
      workInfo.companyName.value,
      m.companyName ?? '',
    );
    addIfChanged(
      'BusinessName',
      workInfo.businessName.value,
      m.businessName ?? '',
    );
    addIfChanged(
      'MonthlyIncome',
      personalInfo.monthlyIncome.value.isEmpty
          ? 0.0
          : normDouble(double.tryParse(personalInfo.monthlyIncome.value)),
      m.monthlyIncome == null ? 0.0 : normDouble(m.monthlyIncome?.toDouble()),
    );
    addIfChanged(
      'OccupationDescription',
      workInfo.occupationDescription.value,
      m.occupationDescription ?? '',
    );

    addIfChanged('IsOwnLand', personalInfo.ownLand.value, m.isOwnLand ?? false);
    addIfChanged(
      'IsOwnHouse',
      personalInfo.ownHouse.value,
      m.isOwnHouse ?? false,
    );
    addIfChanged(
      'HasTwoWheeler',
      personalInfo.twoWheeler.value,
      m.hasTwoWheeler ?? false,
    );
    addIfChanged(
      'HasFourWheeler',
      personalInfo.fourWheeler.value,
      m.hasFourWheeler ?? false,
    );

    addDropdown(
      'OccupationStateId',
      workInfo.workState,
      workInfo.workStateIdMap,
      m.occupationStateName,
    );
    addDropdown(
      'OccupationDistrictId',
      workInfo.workDistrict,
      workInfo.workDistrictIdMap,
      m.occupationDistrictName,
    );
    addDropdown(
      'OccupationTalukaId',
      workInfo.workTaluka,
      workInfo.workTalukaIdMap,
      m.occupationTalukaName,
    );
    addDropdown(
      'OccupationAreaId',
      workInfo.workArea,
      workInfo.workAreaIdMap,
      m.occupationAreaName,
    );
    addIfChanged(
      'OccupationAddressLine1',
      workInfo.workAddressLine1.value,
      m.occupationAddressLine1 ?? '',
    );
    addIfChanged(
      'OccupationAddressLine2',
      workInfo.workAddressLine2.value,
      m.occupationAddressLine2 ?? '',
    );
    addIfChanged(
      'OccupationLandmark',
      workInfo.workLandmark.value,
      m.occupationLandmark ?? '',
    );
    addIfChanged(
      'OccupationPincode',
      workInfo.workPincode.value,
      m.occupationPincode ?? '',
    );

    final currentEduJson = jsonEncode(
      contactInfo.educationList.map((e) => e.toJson()).toList(),
    );
    if (currentEduJson != _initialEducationJson) {
      final existingEdus = contactInfo.educationList
          .where((e) => !e.isNew)
          .toList();
      if (existingEdus.isNotEmpty) {
        final edu = existingEdus.firstWhere(
          (e) => e.isHighest,
          orElse: () => existingEdus.first,
        );
        Map<String, dynamic>? initialEdu;
        if (_initialEducationJson.isNotEmpty && _initialEducationJson != '[]') {
          final decoded = jsonDecode(_initialEducationJson) as List<dynamic>;
          if (decoded.isNotEmpty) {
            final maps = decoded.cast<Map<String, dynamic>>();
            initialEdu = maps.firstWhere(
              (a) => a['isHighest'] == true,
              orElse: () => maps.first,
            );
          }
        }

        final qualId =
            getId(edu.qualification, contactInfo.educationIdMap) ??
            edu.qualificationId ??
            0;
        final initialQualId = initialEdu?['qualificationId'] as int?;
        if (qualId != initialQualId && qualId != 0)
          formDataMap['EducationalQualificationId'] = qualId;

        void addEdu(
          String key,
          String current,
          String? initial, {
          bool isNumber = false,
        }) {
          if (current != (initial ?? '')) {
            if (current.isEmpty) {
              formDataMap[key] = isNumber ? 0 : '""';
            } else {
              formDataMap[key] = current;
            }
          }
        }

        addEdu(
          'InstitutionName',
          edu.institute,
          initialEdu?['institute'] as String?,
        );
        addEdu(
          'YearOfPassing',
          edu.passingYear,
          initialEdu?['passingYear'] as String?,
          isNumber: true,
        );
        addEdu(
          'Percentage',
          edu.percentage,
          initialEdu?['percentage'] as String?,
          isNumber: true,
        );
        addEdu('Grade', edu.grade, initialEdu?['grade'] as String?);
        addEdu(
          'Description',
          edu.description,
          initialEdu?['description'] as String?,
        );
      }
    }

    final currentAddrJson = jsonEncode(
      contactInfo.addresses.map((e) => e.toJson()).toList(),
    );
    if (currentAddrJson != _initialAddressesJson) {
      if (contactInfo.addresses.isNotEmpty) {
        final addr = contactInfo.addresses.firstWhere(
          (a) => a.isPrimary,
          orElse: () => contactInfo.addresses.first,
        );
        Map<String, dynamic>? initialAddr;
        if (_initialAddressesJson.isNotEmpty && _initialAddressesJson != '[]') {
          final decoded = jsonDecode(_initialAddressesJson) as List<dynamic>;
          if (decoded.isNotEmpty) {
            final maps = decoded.cast<Map<String, dynamic>>();
            initialAddr = maps.firstWhere(
              (a) => a['isPrimary'] == true,
              orElse: () => maps.first,
            );
          }
        }

        final typeId =
            getId(addr.type, contactInfo.addressTypeIdMap) ?? addr.typeId ?? 0;
        final initialTypeId = initialAddr?['typeId'] as int?;
        if (typeId != initialTypeId && typeId != 0)
          formDataMap['AddressTypeId'] = typeId;

        void addAddr(String key, String current, String? initial) {
          if (current != (initial ?? '')) {
            formDataMap[key] = current.isEmpty ? '""' : current;
          }
        }

        addAddr('AddressLine1', addr.line1, initialAddr?['line1'] as String?);
        addAddr('AddressLine2', addr.line2, initialAddr?['line2'] as String?);
        addAddr('Landmark', addr.landmark, initialAddr?['landmark'] as String?);
        addAddr('Pincode', addr.pincode, initialAddr?['pincode'] as String?);

        final rawAreaId =
            getId(addr.area, workInfo.globalAreaIdMap) ?? addr.areaId;
        final areaId = rawAreaId ?? 0;
        final initialAreaId = initialAddr?['areaId'] as int?;
        if (areaId != initialAreaId) formDataMap['AreaId'] = areaId;

        final rawTalukaId =
            getId(addr.taluka, workInfo.globalTalukaIdMap) ?? addr.talukaId;
        final talukaId = rawTalukaId ?? 0;
        final initialTalukaId = initialAddr?['talukaId'] as int?;
        if (talukaId != initialTalukaId) formDataMap['TalukaId'] = talukaId;

        if (rawTalukaId == null || rawTalukaId == 0) {
          addAddr(
            'TalukaName',
            addr.taluka,
            initialAddr?['taluka'] as String? ??
                initialAddr?['talukaName'] as String?,
          );
        }
        if (rawAreaId == null || rawAreaId == 0) {
          addAddr(
            'AreaName',
            addr.area,
            initialAddr?['area'] as String? ??
                initialAddr?['areaName'] as String?,
          );
        }

        final districtId =
            getId(
              addr.district,
              workInfo.globalDistrictIdMap,
              workInfo.workDistrictIdMap,
            ) ??
            addr.districtId ??
            (initialAddr?['districtId'] as int?) ??
            _currentMember?.districtId ??
            0;
        final initialDistrictId = initialAddr?['districtId'] as int?;
        if ((districtId != initialDistrictId && districtId != 0) ||
            ((formDataMap.containsKey('TalukaName') ||
                    formDataMap.containsKey('AreaName') ||
                    formDataMap.containsKey('TalukaId') ||
                    formDataMap.containsKey('AreaId')) &&
                districtId != 0)) {
          formDataMap['DistrictId'] = districtId;
        }

        final stateId =
            getId(
              addr.state,
              workInfo.globalStateIdMap,
              workInfo.workStateIdMap,
            ) ??
            addr.stateId ??
            (initialAddr?['stateId'] as int?) ??
            _currentMember?.stateId ??
            0;
        final initialStateId = initialAddr?['stateId'] as int?;
        if ((stateId != initialStateId && stateId != 0) ||
            ((formDataMap.containsKey('TalukaName') ||
                    formDataMap.containsKey('AreaName') ||
                    formDataMap.containsKey('TalukaId') ||
                    formDataMap.containsKey('AreaId') ||
                    formDataMap.containsKey('DistrictId')) &&
                stateId != 0)) {
          formDataMap['StateId'] = stateId;
        }
      } else {
        formDataMap['AddressTypeId'] = null;
        formDataMap['AddressLine1'] = null;
        formDataMap['AddressLine2'] = null;
        formDataMap['Landmark'] = null;
        formDataMap['Pincode'] = null;
        formDataMap['AreaId'] = null;
        formDataMap['TalukaId'] = null;
        formDataMap['DistrictId'] = null;
        formDataMap['StateId'] = null;
      }
    }

    return formDataMap;
  }

  String get debugChanges {
    final List<String> details = [];
    for (var key in changedFormData.keys) {
      if (key == 'GenderId' || key == 'MaritalStatusId') {
        final current = key == 'GenderId'
            ? personalInfo.gender.value
            : personalInfo.maritalStatus.value;
        final initial = _initialDropdownValues[key];
        details.add('$key("$current" != "$initial")');
      } else {
        details.add(key);
      }
    }
    return details.join(', ');
  }

  bool isAddMode = false;

  String? getInitialDropdownValue(String key) => _initialDropdownValues[key];

  bool get hasChanges {
    if (isAddMode) return true;
    if (_currentMember == null) return false;
    if (personalInfo.profileImage.value != null) return true;
    if (personalInfo.isPhotoRemoved.value) return true;
    final _edu = educationList.toList();
    final _addr = contactInfo.addresses.toList();

    final currentEduJson = jsonEncode(_edu.map((e) => e.toJson()).toList());
    if (currentEduJson != _initialEducationJson) {
      return true;
    }

    final currentAddrJson = jsonEncode(_addr.map((e) => e.toJson()).toList());
    if (currentAddrJson != _initialAddressesJson) {
      return true;
    }

    final map = changedFormData;
    if (map.isNotEmpty) {
      return true;
    }
    return false;
  }

  bool get hasMotherAddressChanged {
    if (_currentMember == null) return true;
    return personalInfo.motherState.value !=
            (_currentMember!.motherStateName ?? '') ||
        personalInfo.motherDistrict.value !=
            (_currentMember!.motherDistrictName ?? '') ||
        personalInfo.motherTaluka.value !=
            (_currentMember!.motherTalukaName ?? '') ||
        personalInfo.motherArea.value != (_currentMember!.motherAreaName ?? '');
  }

  bool get hasWorkAddressChanged {
    if (_currentMember == null) return true;
    return workInfo.workState.value !=
            (_currentMember!.occupationStateName ?? '') ||
        workInfo.workDistrict.value !=
            (_currentMember!.occupationDistrictName ?? '') ||
        workInfo.workTaluka.value !=
            (_currentMember!.occupationTalukaName ?? '') ||
        workInfo.workArea.value != (_currentMember!.occupationAreaName ?? '');
  }

  bool get hasFatherAddressChanged {
    if (_currentMember == null) return true;
    return personalInfo.fatherState.value !=
            (_currentMember!.fatherStateName ?? '') ||
        personalInfo.fatherDistrict.value !=
            (_currentMember!.fatherDistrictName ?? '') ||
        personalInfo.fatherTaluka.value !=
            (_currentMember!.fatherTalukaName ?? '') ||
        personalInfo.fatherArea.value != (_currentMember!.fatherAreaName ?? '');
  }

  bool get hasContactAddressChanged {
    final currentAddrJson = jsonEncode(
      contactInfo.addresses.map((e) => e.toJson()).toList(),
    );
    return currentAddrJson != _initialAddressesJson;
  }

  void loadFromMember(Member m) {
    _isPopulatingMember = true;
    try {
      _currentMember = m;
      personalInfo.loadFromMember(m);
      contactInfo.loadFromMember(m);
      workInfo.loadFromMember(m);

      isMemberLoaded = true;
      _checkAndTakeSnapshot();
    } finally {
      _isPopulatingMember = false;
    }

    final headId = (m.isHead == true)
        ? m.memberId
        : ((m.relatedToMemberId != null && m.relatedToMemberId! > 0)
              ? m.relatedToMemberId
              : ((m.familyId != null && m.familyId! > 0)
                    ? m.familyId
                    : m.memberId));
    fetchFamilyMembers(headMemberId: headId);

    int addressMemberId = m.memberId;
    if (m.issameAddressasMyFamilyHeadAddress == true) {
      if (m.isHead == true) {
        addressMemberId = m.memberId;
      } else if (m.headMemberId != null && m.headMemberId! > 0) {
        addressMemberId = m.headMemberId!;
      } else if (m.familyId != null && m.familyId! > 0) {
        addressMemberId = m.familyId!;
      }
    }
    loadAddresses(addressMemberId);
    loadEducation(m.memberId);
    fetchProfileUpdateStatus();
  }

  Future<void> fetchProfileUpdateStatus() async {
    try {
      final apiClient = Get.find<ApiClient>();
      final response = await apiClient.get(
        '/api/v1/MemberUpdateRequest/profile-status',
      );

      if (response.statusCode == 200 &&
          response.data != null &&
          response.data['succeeded'] == true) {
        final data = response.data['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];

        final newStatuses = <String, ProfileUpdateStatus>{};
        for (var item in items) {
          final status = ProfileUpdateStatus.fromJson(
            item as Map<String, dynamic>,
          );
          newStatuses[status.keyName] = status;
        }

        fieldStatuses.value = newStatuses;
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason:
            'ProfileFormController.fetchProfileUpdateStatus failed for member ${_currentMember?.memberId}',
      );
    }
  }

  ProfileUpdateStatus? getUpdateStatus(
    String keyName, {
    Map<String, int>? idMap,
  }) {
    final _ = fieldStatuses.keys.toList();

    ProfileUpdateStatus? status;
    for (final entry in fieldStatuses.entries) {
      if (entry.key.toLowerCase() == keyName.toLowerCase()) {
        status = entry.value;
        break;
      }
    }
    if (status == null || status.isApproved) return null;

    if (idMap != null && status.newValue != null) {
      final id = int.tryParse(status.newValue!);
      if (id != null) {
        for (final entry in idMap.entries) {
          if (entry.value == id) {
            return ProfileUpdateStatus(
              approvalRequestId: status.approvalRequestId,
              keyName: status.keyName,
              oldValue: status.oldValue,
              newValue: entry.key,
              status: status.status,
              rawJson: status.rawJson,
            );
          }
        }
        final List<Map<String, int>> globalMaps = [];
        if (keyName.contains('State'))
          globalMaps.add(workInfo.globalStateIdMap);
        if (keyName.contains('District'))
          globalMaps.add(workInfo.globalDistrictIdMap);
        if (keyName.contains('Taluka')) {
          globalMaps.add(workInfo.globalTalukaIdMap);
          globalMaps.add(workInfo.workTalukaIdMap);
        }
        if (keyName.contains('Area')) {
          globalMaps.add(workInfo.globalAreaIdMap);
          globalMaps.add(workInfo.workAreaIdMap);
        }

        for (final gMap in globalMaps) {
          for (final entry in gMap.entries) {
            if (entry.value == id) {
              return ProfileUpdateStatus(
                approvalRequestId: status.approvalRequestId,
                keyName: status.keyName,
                oldValue: status.oldValue,
                newValue: entry.key,
                status: status.status,
                rawJson: status.rawJson,
              );
            }
          }
        }
      }
    }
    final lowerKey = keyName.toLowerCase();
    if (lowerKey == 'islookingformarriage' ||
        lowerKey == 'issameaddressasmyfamilyheadaddress' ||
        lowerKey == 'isownland' ||
        lowerKey == 'isownhouse' ||
        lowerKey == 'hastwowheeler' ||
        lowerKey == 'hasfourwheeler') {
      final newValueStr = status.newValue?.toLowerCase() == 'true'
          ? LK.yes.tr
          : LK.no.tr;
      return ProfileUpdateStatus(
        approvalRequestId: status.approvalRequestId,
        keyName: status.keyName,
        oldValue: status.oldValue,
        newValue: newValueStr,
        status: status.status,
        rawJson: status.rawJson,
      );
    }

    if (keyName == 'DateOfBirth' && status.newValue != null) {
      try {
        final dt = DateTime.parse(status.newValue!);
        final formatted =
            '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
        return ProfileUpdateStatus(
          approvalRequestId: status.approvalRequestId,
          keyName: status.keyName,
          oldValue: status.oldValue,
          newValue: formatted,
          status: status.status,
          rawJson: status.rawJson,
        );
      } catch (e, stack) {
        CrashReporter.recordError(
          e,
          stack,
          reason:
              'ProfileFormController._formatStatusValue: DateOfBirth parse failed for ${status.newValue}',
        );
      }
    }
    if (keyName == 'DateOfBirthTime' && status.newValue != null) {
      try {
        final parts = status.newValue!.split(':');
        if (parts.length >= 2) {
          int hour = int.parse(parts[0]);
          final int minute = int.parse(parts[1]);
          final period = hour >= 12 ? 'PM' : 'AM';
          if (hour == 0) {
            hour = 12;
          } else if (hour > 12) {
            hour -= 12;
          }
          final formattedTime =
              '$hour:${minute.toString().padLeft(2, '0')} $period';
          return ProfileUpdateStatus(
            approvalRequestId: status.approvalRequestId,
            keyName: status.keyName,
            oldValue: status.oldValue,
            newValue: formattedTime,
            status: status.status,
            rawJson: status.rawJson,
          );
        }
      } catch (e, stack) {
        CrashReporter.recordError(
          e,
          stack,
          reason:
              'ProfileFormController._formatStatusValue: DateOfBirthTime parse failed for ${status.newValue}',
        );
      }
    }

    return status;
  }

  String _initialEducationJson = '[]';
  String _initialAddressesJson = '[]';
  static String _stripLangSuffix(String s) =>
      s.replaceAll(RegExp(r'\s*\([a-zA-Z]+\)$'), '').trim().toLowerCase();
  static bool _containsIgnoringLang(
    List<String> list,
    String value, {
    int? id,
    Map<String, int>? idMap,
  }) {
    if (list.contains(value)) return true;
    if (id != null && idMap != null) {
      for (final existing in list) {
        if (idMap[existing] == id) return true;
      }
    }
    final norm = _stripLangSuffix(value);
    return list.any((e) => _stripLangSuffix(e) == norm);
  }

  Future<void> loadEducation(int memberId) async {
    try {
      final apiClient = Get.find<ApiClient>();
      final response = await apiClient.get(
        '/api/v1/MemberEducation/mobile/member/$memberId',
      );
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data =
            response.data['data'] as List<dynamic>? ?? [];
        final newEducation = data.map((e) {
          final map = e as Map<String, dynamic>;
          final qualName =
              map['educationalQualificationName']?.toString() ?? '';

          if (qualName.isNotEmpty) {
            final qualId = map['educationalQualificationId'] as int?;
            if (qualId != null) {
              contactInfo.educationIdMap[qualName] = qualId;
            }
            if (!_containsIgnoringLang(
              contactInfo.qualificationList,
              qualName,
            )) {
              contactInfo.qualificationList.add(qualName);
            }
          }

          return EducationModel(
            qualification: qualName,
            qualificationId: map['educationalQualificationId'] as int?,
            institute: map['institutionName']?.toString() ?? '',
            passingYear:
                (map['yearOfPassing']?.toString() == '0' ||
                    map['yearOfPassing']?.toString() == '0.0')
                ? ''
                : (map['yearOfPassing']?.toString() ?? ''),
            percentage:
                (map['percentage']?.toString() == '0' ||
                    map['percentage']?.toString() == '0.0')
                ? ''
                : (map['percentage']?.toString() ?? ''),
            grade: map['grade']?.toString() ?? '',
            description: map['description']?.toString() ?? '',
            isHighest: map['isHighestQualification'] == true,
          );
        }).toList();

        if (newEducation.isNotEmpty) {
          newEducation.sort((a, b) {
            if (a.isHighest && !b.isHighest) return -1;
            if (!a.isHighest && b.isHighest) return 1;
            return 0;
          });
          contactInfo.educationList.value = newEducation;
        }
        _initialEducationJson = jsonEncode(
          contactInfo.educationList.map((e) => e.toJson()).toList(),
        );
        _checkAndTakeSnapshot();
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason:
            'ProfileFormController.loadEducation failed for member $memberId',
      );
    }
  }

  Future<void> loadAddresses(
    int memberId, {
    bool clearIfEmpty = false,
    bool updateSnapshot = true,
  }) async {
    try {
      final ApiClient apiClient = Get.find<ApiClient>();
      final response = await apiClient.get(
        '/api/v1/member-address/mobile/member/$memberId',
      );
      if (response.data != null && response.data['succeeded'] == true) {
        final data = response.data['data'] as List<dynamic>? ?? [];
        final newAddresses = data.map((e) {
          final map = e as Map<String, dynamic>;
          var stateName = map['stateName']?.toString() ?? '';
          var districtName = map['districtName']?.toString() ?? '';
          var talukaName = map['talukaName']?.toString() ?? '';
          var areaName = map['areaName']?.toString() ?? '';

          if (stateName.isNotEmpty) {
            final stateId = map['stateId'] as int?;
            if (stateId != null) {
              String? loc;
              for (final e in workInfo.workStateIdMap.entries) {
                if (e.value == stateId) {
                  loc = e.key;
                  break;
                }
              }
              if (loc != null) stateName = loc;
            }

            if (districtName.isNotEmpty) {
              final districtId = map['districtId'] as int?;
              if (districtId != null) {
                String? loc;
                for (final e in workInfo.globalDistrictIdMap.entries) {
                  if (e.value == districtId) {
                    loc = e.key;
                    break;
                  }
                }
                if (loc != null) districtName = loc;
              }

              if (talukaName.isNotEmpty) {
                final talukaId = map['talukaId'] as int?;
                if (talukaId != null) {
                  String? loc;
                  for (final e in workInfo.globalTalukaIdMap.entries) {
                    if (e.value == talukaId) {
                      loc = e.key;
                      break;
                    }
                  }
                  if (loc != null) talukaName = loc;
                }

                if (areaName.isNotEmpty) {
                  final areaId = map['areaId'] as int?;
                  if (areaId != null) {
                    String? loc;
                    for (final e in workInfo.globalAreaIdMap.entries) {
                      if (e.value == areaId) {
                        loc = e.key;
                        break;
                      }
                    }
                    if (loc != null) areaName = loc;
                  }
                }
              }
            }
          }

          return AddressModel(
            type: map['addressTypeName']?.toString() ?? '',
            typeId: map['addressTypeId'] as int?,
            state: stateName,
            district: districtName,
            taluka: talukaName,
            area: areaName,
            stateId: map['stateId'] as int?,
            districtId: map['districtId'] as int?,
            talukaId: map['talukaId'] as int?,
            areaId: map['areaId'] as int?,
            pincode: map['pincode']?.toString() ?? '',
            line1: map['addressLine1']?.toString() ?? '',
            line2: map['addressLine2']?.toString() ?? '',
            landmark: map['landmark']?.toString() ?? '',
            isPrimary: map['isPrimary'] == true,
          );
        }).toList();
        newAddresses.sort((a, b) {
          if (a.isPrimary && !b.isPrimary) return -1;
          if (!a.isPrimary && b.isPrimary) return 1;
          return 0;
        });

        if (newAddresses.isNotEmpty) {
          contactInfo.addresses.value = newAddresses;
        } else if (clearIfEmpty) {
          contactInfo.addresses.clear();
        }
        if (updateSnapshot) {
          _initialAddressesJson = jsonEncode(
            contactInfo.addresses.map((e) => e.toJson()).toList(),
          );
        }
        final districtFutures = <Future<void>>[];
        final seenStates = <int>{};
        for (final addr in contactInfo.addresses) {
          if (addr.stateId != null &&
              addr.stateId != 0 &&
              seenStates.add(addr.stateId!)) {
            final list = workInfo.addressDistrictCache.putIfAbsent(
              addr.state,
              () => <String>[].obs,
            );
            workInfo.markStateFetched(addr.state);
            districtFutures.add(
              workInfo.fetchDropdown(
                '/district/dropdown?stateId=${addr.stateId}',
                list,
                [],
                idMap: workInfo.globalDistrictIdMap,
                clearMap: false,
              ),
            );
          }
        }
        if (districtFutures.isNotEmpty) await Future.wait(districtFutures);
        sanitizeAddresses();
        final talukaFutures = <Future<void>>[];
        final seenDistricts = <int>{};
        for (final addr in contactInfo.addresses) {
          if (addr.districtId != null &&
              addr.districtId != 0 &&
              seenDistricts.add(addr.districtId!)) {
            final list = workInfo.addressTalukaCache.putIfAbsent(
              addr.district,
              () => <String>[].obs,
            );
            workInfo.markDistrictFetched(addr.district);
            talukaFutures.add(
              workInfo.fetchDropdown(
                '/taluka/dropdown?districtId=${addr.districtId}',
                list,
                [],
                idMap: workInfo.globalTalukaIdMap,
                clearMap: false,
              ),
            );
          }
        }
        if (talukaFutures.isNotEmpty) await Future.wait(talukaFutures);
        sanitizeAddresses();
        final areaFutures = <Future<void>>[];
        final seenTalukas = <int>{};
        for (final addr in contactInfo.addresses) {
          if (addr.talukaId != null &&
              addr.talukaId != 0 &&
              seenTalukas.add(addr.talukaId!)) {
            final list = workInfo.addressAreaCache.putIfAbsent(
              addr.taluka,
              () => <String>[].obs,
            );
            workInfo.markTalukaFetched(addr.taluka);
            areaFutures.add(
              workInfo.fetchDropdown(
                '/Area/dropdown?talukaId=${addr.talukaId}',
                list,
                [],
                idMap: workInfo.globalAreaIdMap,
                clearMap: false,
              ),
            );
          }
        }
        if (areaFutures.isNotEmpty) await Future.wait(areaFutures);
        sanitizeAddresses();
        if (updateSnapshot) {
          _initialAddressesJson = jsonEncode(
            contactInfo.addresses.map((e) => e.toJson()).toList(),
          );
          _checkAndTakeSnapshot();
        }
        contactInfo.addresses.refresh();
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason:
            'ProfileFormController.loadAddresses failed for member $memberId',
      );
    }
  }

  void markAsAddMode() {
    isAddMode = true;
    isMemberLoaded = true;
    _checkAndTakeSnapshot();
    fetchFamilyMembers();
  }

  Future<void> checkNativePlaceRequired() async {
    try {
      final apiClient = Get.find<ApiClient>();
      final response = await apiClient.get(ApiEndpoints.TabManagement);
      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> dataMap =
            response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : (response.data is String
                  ? jsonDecode(response.data as String) as Map<String, dynamic>
                  : <String, dynamic>{});
        final model = tab.TabManagementModel.fromJson(dataMap);
        final tabs = model.data?.tabs ?? const <tab.Tabs>[];
        isNativePlaceRequired.value = tabs.any((t) {
          final normalized = (t.key ?? '').trim().toLowerCase().replaceAll(
            RegExp(r'[\s_-]+'),
            '',
          );
          return t.isVisible == true && normalized == 'nativeplace';
        });
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'ProfileFormController.checkNativePlaceRequired failed',
      );
    }
  }

  Future<void> loadAllDropdowns() async {
    final tokenManager = Get.find<TokenManager>();
    final samajId = tokenManager.samajId;
    final gotraPath = samajId != null
        ? '/Gotra/dropdown?samajId=$samajId'
        : '/Gotra/dropdown';

    await Future.wait([
      checkNativePlaceRequired(),
      personalInfo.fetchNativePlaces(samajId: samajId ?? 10083),
      workInfo.fetchDropdown(
        '/gender/dropdown',
        personalInfo.genderList,
        [],
        idMap: personalInfo.genderIdMap,
      ),
      workInfo.fetchDropdown(
        '/MaritalStatus/dropdown',
        personalInfo.maritalStatusList,
        [],
        idMap: personalInfo.maritalStatusIdMap,
      ),
      workInfo.fetchDropdown(
        '/BloodGroup/dropdown',
        personalInfo.bloodGroupList,
        [],
        idMap: personalInfo.bloodGroupIdMap,
      ),
      workInfo.fetchDropdown(
        '/RelationType/dropdown',
        personalInfo.relationList,
        [],
        idMap: personalInfo.relationIdMap,
      ),
      workInfo.fetchDropdown(
        '/AddressType/dropdown',
        contactInfo.addressTypeList,
        [],
        idMap: contactInfo.addressTypeIdMap,
      ),
      workInfo.fetchDropdown(
        '/EducationalQualification/mobile/dropdown',
        contactInfo.qualificationList,
        [],
        idMap: contactInfo.educationIdMap,
      ),
      workInfo.fetchDropdown(
        '/occupation-type/dropdown',
        workInfo.occupationTypeList,
        [],
        idMap: workInfo.occupationTypeIdMap,
      ),
      workInfo.fetchDropdown(
        '/JobPosition/mobile/dropdown',
        workInfo.jobPositionList,
        [],
        idMap: workInfo.jobPositionIdMap,
      ),
      workInfo.fetchDropdown(
        '/Sign/dropdown',
        personalInfo.signList,
        [],
        idMap: personalInfo.signIdMap,
      ),
      workInfo.fetchDropdown(
        gotraPath,
        personalInfo.gotraList,
        [],
        idMap: personalInfo.gotraIdMap,
      ),
      workInfo.fetchDropdown(
        gotraPath,
        personalInfo.mothersGotraList,
        [],
        idMap: personalInfo.mothersGotraIdMap,
      ),
      workInfo.fetchDropdown(
        '/state/dropdown',
        workInfo.workStateList,
        [],
        idMap: workInfo.workStateIdMap,
      ),
      fetchFamilyMembers(),
    ]);

    await workInfo.fetchOccupations();
    await workInfo.fetchDistricts();
    await workInfo.fetchTalukas();
    await workInfo.fetchAreas();

    areDropdownsLoaded = true;
    personalInfo.syncSignWithDropdown();
    sanitizeAddresses();
    _checkAndTakeSnapshot();
  }

  int? getHeadMemberId() {
    if (_currentMember != null) {
      if (_currentMember!.isHead == true) {
        return _currentMember!.memberId;
      }
      if (_currentMember!.relatedToMemberId != null &&
          _currentMember!.relatedToMemberId! > 0) {
        return _currentMember!.relatedToMemberId;
      }
      if (_currentMember!.familyId != null && _currentMember!.familyId! > 0) {
        return _currentMember!.familyId;
      }
    }
    if (Get.isRegistered<DrawerUserController>()) {
      final drawerMember = Get.find<DrawerUserController>().member.value;
      if (drawerMember != null) {
        if (drawerMember.isHead == true) {
          return drawerMember.memberId;
        }
        if (drawerMember.relatedToMemberId != null &&
            drawerMember.relatedToMemberId! > 0) {
          return drawerMember.relatedToMemberId;
        }
        if (drawerMember.familyId != null && drawerMember.familyId! > 0) {
          return drawerMember.familyId;
        }
        return drawerMember.memberId;
      }
    }
    if (Get.isRegistered<TokenManager>()) {
      return Get.find<TokenManager>().memberId;
    }
    return null;
  }

  /// Returns the main family head's member ID without using
  /// `relatedToMemberId` or `selectedFamilyMemberId`.
  int? getMainHeadMemberId() {
    if (_currentMember != null) {
      if (_currentMember!.isHead == true) {
        return _currentMember!.memberId;
      }
      if (_currentMember!.headMemberId != null &&
          _currentMember!.headMemberId! > 0) {
        return _currentMember!.headMemberId;
      }
      if (_currentMember!.familyId != null && _currentMember!.familyId! > 0) {
        return _currentMember!.familyId;
      }
    }
    if (Get.isRegistered<DrawerUserController>()) {
      final drawerMember = Get.find<DrawerUserController>().member.value;
      if (drawerMember != null) {
        if (drawerMember.isHead == true) {
          return drawerMember.memberId;
        }
        if (drawerMember.headMemberId != null &&
            drawerMember.headMemberId! > 0) {
          return drawerMember.headMemberId;
        }
        if (drawerMember.familyId != null && drawerMember.familyId! > 0) {
          return drawerMember.familyId;
        }
      }
    }
    if (Get.isRegistered<TokenManager>()) {
      return Get.find<TokenManager>().memberId;
    }
    return null;
  }

  Future<void> toggleSameAsFamilyHeadAddress(bool value) async {
    if (value) {
      if (isLoadingHeadAddress.value) return;
      sameAsFamilyHeadAddress.value = true;

      final headId = getMainHeadMemberId();
      if (headId == null || headId <= 0) {
        sameAsFamilyHeadAddress.value = false;
        PSDelightToastBar(
          snackbarDuration: const Duration(seconds: 3),
          builder: (context) => ToastCard(
            title: LK.error.tr,
            subtitle: LK.headAddressNotAvailable.tr,
            isErrorMessage: true,
          ),
        ).show();
        return;
      }

      isLoadingHeadAddress.value = true;
      try {
        final apiClient = Get.find<ApiClient>();
        final response = await apiClient.get(
          ApiEndpoints.memberAddressList,
          queryParameters: {'MemberId': headId},
        );
        final Map<String, dynamic> jsonMap =
            response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : jsonDecode(response.data.toString()) as Map<String, dynamic>;
        final headModel = head_addr_model.HeadMemberAddresModel.fromJson(
          jsonMap,
        );
        final items = headModel.data ?? const <head_addr_model.Data>[];

        if (headModel.succeeded != true || items.isEmpty) {
          sameAsFamilyHeadAddress.value = false;
          PSDelightToastBar(
            snackbarDuration: const Duration(seconds: 3),
            builder: (context) => ToastCard(
              title: LK.error.tr,
              subtitle: LK.headAddressNotAvailable.tr,
              isErrorMessage: true,
            ),
          ).show();
          return;
        }

        String? resolveNameById(int? id, Map<String, int> idMap) {
          if (id == null || id <= 0) return null;
          for (final entry in idMap.entries) {
            if (entry.value == id) return entry.key;
          }
          return null;
        }

        final mapped = items.map((d) {
          final resolvedType =
              resolveNameById(d.addressTypeId, contactInfo.addressTypeIdMap) ??
              (d.addressTypeName ?? '');
          final resolvedState =
              resolveNameById(d.stateId, workInfo.workStateIdMap) ??
              resolveNameById(d.stateId, workInfo.globalStateIdMap) ??
              (d.stateName ?? '');
          return AddressModel(
            type: resolvedType,
            typeId: d.addressTypeId,
            state: resolvedState,
            stateId: d.stateId,
            district: d.districtName ?? '',
            districtId: d.districtId,
            taluka: d.talukaName ?? '',
            talukaId: d.talukaId,
            area: d.areaName ?? '',
            areaId: d.areaId,
            line1: d.addressLine1 ?? '',
            line2: d.addressLine2 ?? '',
            landmark: d.landmark ?? '',
            pincode: d.pincode ?? '',
            isPrimary: d.isPrimary ?? false,
          );
        }).toList();

        mapped.sort((a, b) {
          if (a.isPrimary && !b.isPrimary) return -1;
          if (!a.isPrimary && b.isPrimary) return 1;
          return 0;
        });

        contactInfo.addresses.assignAll(mapped);

        final districtFutures = <Future<void>>[];
        final seenStates = <int>{};
        for (final addr in contactInfo.addresses) {
          if (addr.stateId != null &&
              addr.stateId != 0 &&
              addr.state.isNotEmpty &&
              seenStates.add(addr.stateId!)) {
            final list = workInfo.addressDistrictCache.putIfAbsent(
              addr.state,
              () => <String>[].obs,
            );
            workInfo.markStateFetched(addr.state);
            districtFutures.add(
              workInfo.fetchDropdown(
                '/district/dropdown?stateId=${addr.stateId}',
                list,
                [],
                idMap: workInfo.globalDistrictIdMap,
                clearMap: false,
              ),
            );
          }
        }
        if (districtFutures.isNotEmpty) await Future.wait(districtFutures);

        for (final addr in contactInfo.addresses) {
          final resolvedDistrict = resolveNameById(
            addr.districtId,
            workInfo.globalDistrictIdMap,
          );
          if (resolvedDistrict != null) addr.district = resolvedDistrict;
        }
        sanitizeAddresses();

        final talukaFutures = <Future<void>>[];
        final seenDistricts = <int>{};
        for (final addr in contactInfo.addresses) {
          if (addr.districtId != null &&
              addr.districtId != 0 &&
              addr.district.isNotEmpty &&
              seenDistricts.add(addr.districtId!)) {
            final list = workInfo.addressTalukaCache.putIfAbsent(
              addr.district,
              () => <String>[].obs,
            );
            workInfo.markDistrictFetched(addr.district);
            talukaFutures.add(
              workInfo.fetchDropdown(
                '/taluka/dropdown?districtId=${addr.districtId}',
                list,
                [],
                idMap: workInfo.globalTalukaIdMap,
                clearMap: false,
              ),
            );
          }
        }
        if (talukaFutures.isNotEmpty) await Future.wait(talukaFutures);

        for (final addr in contactInfo.addresses) {
          final resolvedTaluka = resolveNameById(
            addr.talukaId,
            workInfo.globalTalukaIdMap,
          );
          if (resolvedTaluka != null) addr.taluka = resolvedTaluka;
        }
        sanitizeAddresses();

        final areaFutures = <Future<void>>[];
        final seenTalukas = <int>{};
        for (final addr in contactInfo.addresses) {
          if (addr.talukaId != null &&
              addr.talukaId != 0 &&
              addr.taluka.isNotEmpty &&
              seenTalukas.add(addr.talukaId!)) {
            final list = workInfo.addressAreaCache.putIfAbsent(
              addr.taluka,
              () => <String>[].obs,
            );
            workInfo.markTalukaFetched(addr.taluka);
            areaFutures.add(
              workInfo.fetchDropdown(
                '/Area/dropdown?talukaId=${addr.talukaId}',
                list,
                [],
                idMap: workInfo.globalAreaIdMap,
                clearMap: false,
              ),
            );
          }
        }
        if (areaFutures.isNotEmpty) await Future.wait(areaFutures);

        for (final addr in contactInfo.addresses) {
          final resolvedArea = resolveNameById(
            addr.areaId,
            workInfo.globalAreaIdMap,
          );
          if (resolvedArea != null) addr.area = resolvedArea;
        }
        sanitizeAddresses();
        contactInfo.addresses.refresh();
        showListErrors.value = false;
      } catch (e, stack) {
        CrashReporter.recordError(
          e,
          stack,
          reason: 'ProfileFormController.toggleSameAsFamilyHeadAddress failed',
        );
        sameAsFamilyHeadAddress.value = false;
        PSDelightToastBar(
          snackbarDuration: const Duration(seconds: 3),
          builder: (context) => ToastCard(
            title: LK.error.tr,
            subtitle: LK.headAddressNotAvailable.tr,
            isErrorMessage: true,
          ),
        ).show();
      } finally {
        isLoadingHeadAddress.value = false;
      }
    } else {
      if (isLoadingHeadAddress.value) return;
      sameAsFamilyHeadAddress.value = false;
      contactInfo.addresses.clear();
      contactInfo.addresses.refresh();
    }
  }

  Future<void> fetchFamilyMembers({int? headMemberId}) async {
    try {
      final effectiveHeadId = headMemberId ?? getHeadMemberId();
      if (effectiveHeadId == null || effectiveHeadId <= 0) return;

      personalInfo.isLoadingFamilyMembers.value = true;
      final apiClient = Get.find<ApiClient>();
      final response = await apiClient.get(
        '/api/v1/member/family-members',
        queryParameters: {'headMemberId': effectiveHeadId},
      );

      if (response.data != null) {
        final Map<String, dynamic> jsonMap =
            response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : jsonDecode(response.data.toString()) as Map<String, dynamic>;
        final familyData = FamilyMemberDropDown.fromJson(jsonMap);
        if (familyData.succeeded == true && familyData.data != null) {
          personalInfo.familyMemberList.assignAll(familyData.data!);
        }
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'ProfileFormController.fetchFamilyMembers failed',
      );
    } finally {
      personalInfo.isLoadingFamilyMembers.value = false;
    }
  }

  String? _findLocByName(String name, Iterable<String> mapKeys) {
    if (name.isEmpty) return null;
    final cleanName = name
        .replaceAll(RegExp(r'\s*\([a-zA-Z]+\)$'), '')
        .trim()
        .toLowerCase();
    for (final key in mapKeys) {
      final cleanKey = key
          .replaceAll(RegExp(r'\s*\([a-zA-Z]+\)$'), '')
          .trim()
          .toLowerCase();
      if (cleanKey == cleanName) return key;
    }
    return null;
  }

  void sanitizeAddresses() {
    bool changed = false;
    for (final addr in contactInfo.addresses) {
      if (addr.stateId != null && addr.stateId != 0) {
        String? loc;
        for (final e in workInfo.workStateIdMap.entries) {
          if (e.value == addr.stateId) {
            loc = e.key;
            break;
          }
        }
        if (loc == null)
          loc = _findLocByName(addr.state, workInfo.workStateIdMap.keys);
        if (loc != null && addr.state != loc) {
          workInfo.renameState(addr.state, loc);
          addr.state = loc;
          changed = true;
        }
      }
      if (addr.districtId != null && addr.districtId != 0) {
        String? loc;
        for (final e in workInfo.globalDistrictIdMap.entries) {
          if (e.value == addr.districtId) {
            loc = e.key;
            break;
          }
        }
        if (loc == null)
          loc = _findLocByName(
            addr.district,
            workInfo.globalDistrictIdMap.keys,
          );
        if (loc != null && addr.district != loc) {
          workInfo.renameDistrict(addr.district, loc);
          addr.district = loc;
          changed = true;
        }
        final list = workInfo.addressDistrictCache[addr.state];
        if (list != null &&
            addr.district.isNotEmpty &&
            !list.contains(addr.district)) {
          list.add(addr.district);
        }
      }
      if (addr.talukaId != null && addr.talukaId != 0) {
        String? loc;
        for (final e in workInfo.globalTalukaIdMap.entries) {
          if (e.value == addr.talukaId) {
            loc = e.key;
            break;
          }
        }
        if (loc == null)
          loc = _findLocByName(addr.taluka, workInfo.globalTalukaIdMap.keys);
        if (loc != null && addr.taluka != loc) {
          workInfo.renameTaluka(addr.taluka, loc);
          addr.taluka = loc;
          changed = true;
        }
        final list = workInfo.addressTalukaCache[addr.district];
        if (list != null &&
            addr.taluka.isNotEmpty &&
            !list.contains(addr.taluka)) {
          list.add(addr.taluka);
        }
      }
      if (addr.areaId != null && addr.areaId != 0) {
        String? loc;
        for (final e in workInfo.globalAreaIdMap.entries) {
          if (e.value == addr.areaId) {
            loc = e.key;
            break;
          }
        }
        if (loc == null)
          loc = _findLocByName(addr.area, workInfo.globalAreaIdMap.keys);
        if (loc != null && addr.area != loc) {
          addr.area = loc;
          changed = true;
        }
        final list = workInfo.addressAreaCache[addr.taluka];
        if (list != null && addr.area.isNotEmpty && !list.contains(addr.area)) {
          list.add(addr.area);
        }
      }
      if (addr.typeId != null && addr.typeId != 0) {
        String? loc;
        for (final e in contactInfo.addressTypeIdMap.entries) {
          if (e.value == addr.typeId) {
            loc = e.key;
            break;
          }
        }
        if (loc != null && addr.type != loc) {
          addr.type = loc;
          changed = true;
        }
      }
    }
    if (changed) {
      contactInfo.addresses.refresh();
      _initialAddressesJson = jsonEncode(
        contactInfo.addresses.map((e) => e.toJson()).toList(),
      );
    }
  }

  bool isMemberLoaded = false;
  bool areDropdownsLoaded = false;

  void checkAndTakeSnapshot() {
    if (isMemberLoaded && areDropdownsLoaded) {
      takeSnapshot();
    }
  }

  void _checkAndTakeSnapshot() => checkAndTakeSnapshot();

  Future<void> takeSnapshot() async {
    _ensureSelectionValue(personalInfo.gender, personalInfo.genderList);
    _ensureSelectionValue(
      personalInfo.maritalStatus,
      personalInfo.maritalStatusList,
    );
    _ensureSelectionValue(personalInfo.bloodGroup, personalInfo.bloodGroupList);
    if (_currentMember != null) {
      if (_currentMember!.genderId != null) {
        final id = _currentMember!.genderId;
        for (final entry in personalInfo.genderIdMap.entries) {
          if (entry.value == id) {
            personalInfo.gender.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.maritalStatusId != null) {
        final id = _currentMember!.maritalStatusId;
        for (final entry in personalInfo.maritalStatusIdMap.entries) {
          if (entry.value == id) {
            personalInfo.maritalStatus.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.bloodGroupId != null) {
        final id = _currentMember!.bloodGroupId;
        for (final entry in personalInfo.bloodGroupIdMap.entries) {
          if (entry.value == id) {
            personalInfo.bloodGroup.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.nativePlaceId != null) {
        final id = _currentMember!.nativePlaceId;
        for (final entry in personalInfo.nativePlaceIdMap.entries) {
          if (entry.value == id) {
            personalInfo.nativePlace.value = entry.key;
            break;
          }
        }
      } else if (_currentMember!.nativePlaceName != null &&
          _currentMember!.nativePlaceName!.isNotEmpty) {
        personalInfo.nativePlace.value = _currentMember!.nativePlaceName!;
      }
      if (_currentMember!.relationTypeId != null) {
        final id = _currentMember!.relationTypeId;
        for (final entry in personalInfo.relationIdMap.entries) {
          if (entry.value == id) {
            personalInfo.relation.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.motherGotraId != null) {
        final id = _currentMember!.motherGotraId;
        for (final entry in personalInfo.mothersGotraIdMap.entries) {
          if (entry.value == id) {
            personalInfo.mothersGotra.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.motherStateId != null) {
        await _resolveMotherLocations(_currentMember!);
      }
      if (_currentMember!.fatherStateId != null && isMarriedFemale) {
        await _resolveFatherLocations(_currentMember!);
      } else if (!isMarriedFemale) {
        clearFatherDetails();
      }
      if (_currentMember!.signId != null) {
        final id = _currentMember!.signId;
        for (final entry in personalInfo.signIdMap.entries) {
          if (entry.value == id) {
            personalInfo.sign.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.occupationTypeId != null) {
        final id = _currentMember!.occupationTypeId;
        for (final entry in workInfo.occupationTypeIdMap.entries) {
          if (entry.value == id) {
            workInfo.occupationType.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.occupationId != null) {
        final id = _currentMember!.occupationId;
        for (final entry in workInfo.occupationIdMap.entries) {
          if (entry.value == id) {
            workInfo.occupation.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.jobPositionId != null) {
        final id = _currentMember!.jobPositionId;
        for (final entry in workInfo.jobPositionIdMap.entries) {
          if (entry.value == id) {
            workInfo.jobPosition.value = entry.key;
            break;
          }
        }
      }
    }
    _ensureSelectionValue(personalInfo.relation, personalInfo.relationList);
    _ensureSelectionValue(workInfo.occupationType, workInfo.occupationTypeList);
    _ensureSelectionValue(workInfo.occupation, workInfo.occupationList);
    _ensureSelectionValue(workInfo.jobPosition, workInfo.jobPositionList);
    personalInfo.syncSignWithDropdown();
    _ensureSelectionValue(personalInfo.sign, personalInfo.signList);

    if (_currentMember != null) {
      if (_currentMember!.signId != null) {
        final id = _currentMember!.signId;
        for (final entry in personalInfo.signIdMap.entries) {
          if (entry.value == id) {
            personalInfo.sign.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.gotraId != null) {
        final id = _currentMember!.gotraId;
        for (final entry in personalInfo.gotraIdMap.entries) {
          if (entry.value == id) {
            personalInfo.gotra.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.motherGotraId != null) {
        final id = _currentMember!.motherGotraId;
        for (final entry in personalInfo.mothersGotraIdMap.entries) {
          if (entry.value == id) {
            personalInfo.mothersGotra.value = entry.key;
            break;
          }
        }
      }
      if (_currentMember!.occupationStateId != null) {
        final id = _currentMember!.occupationStateId;
        for (final entry in workInfo.workStateIdMap.entries) {
          if (entry.value == id) {
            workInfo.workState.value = entry.key;
            await workInfo.fetchDistricts();
            break;
          }
        }
      }
      if (_currentMember!.occupationDistrictId != null) {
        final id = _currentMember!.occupationDistrictId;
        for (final entry in workInfo.workDistrictIdMap.entries) {
          if (entry.value == id) {
            workInfo.workDistrict.value = entry.key;
            await workInfo.fetchTalukas();
            break;
          }
        }
      }
      if (_currentMember!.occupationTalukaId != null) {
        final id = _currentMember!.occupationTalukaId;
        for (final entry in workInfo.workTalukaIdMap.entries) {
          if (entry.value == id) {
            workInfo.workTaluka.value = entry.key;
            await workInfo.fetchAreas();
            break;
          }
        }
      }
      if (_currentMember!.occupationAreaId != null) {
        final id = _currentMember!.occupationAreaId;
        for (final entry in workInfo.workAreaIdMap.entries) {
          if (entry.value == id) {
            workInfo.workArea.value = entry.key;
            break;
          }
        }
      }
    }
    _ensureSelectionValue(
      personalInfo.nativePlace,
      personalInfo.nativePlaceList,
    );
    _ensureSelectionValue(personalInfo.gotra, personalInfo.gotraList);
    _ensureSelectionValue(
      personalInfo.mothersGotra,
      personalInfo.mothersGotraList,
    );
    _ensureSelectionValue(workInfo.workState, workInfo.workStateList);

    _ensureSelectionValue(workInfo.workDistrict, workInfo.workDistrictList);

    _ensureSelectionValue(workInfo.workTaluka, workInfo.workTalukaList);

    _ensureSelectionValue(workInfo.workArea, workInfo.workAreaList);

    _initialDropdownValues['GenderId'] = personalInfo.gender.value;
    _initialDropdownValues['NativePlaceId'] = personalInfo.nativePlace.value;
    _initialDropdownValues['MaritalStatusId'] =
        personalInfo.maritalStatus.value;
    _initialDropdownValues['BloodGroupId'] = personalInfo.bloodGroup.value;
    _initialDropdownValues['GotraId'] = personalInfo.gotra.value;
    _initialDropdownValues['MotherGotraId'] = personalInfo.mothersGotra.value;
    _initialDropdownValues['MotherStateId'] = personalInfo.motherState.value;
    _initialDropdownValues['MotherDistrictId'] =
        personalInfo.motherDistrict.value;
    _initialDropdownValues['MotherTalukaId'] = personalInfo.motherTaluka.value;
    _initialDropdownValues['MotherAreaId'] = personalInfo.motherArea.value;
    _initialDropdownValues['FatherStateId'] = personalInfo.fatherState.value;
    _initialDropdownValues['FatherDistrictId'] =
        personalInfo.fatherDistrict.value;
    _initialDropdownValues['FatherTalukaId'] = personalInfo.fatherTaluka.value;
    _initialDropdownValues['FatherAreaId'] = personalInfo.fatherArea.value;
    _initialDropdownValues['signId'] = personalInfo.sign.value;
    _initialDropdownValues['RelationTypeId'] = personalInfo.relation.value;
    _initialDropdownValues['OccupationTypeId'] = workInfo.occupationType.value;
    _initialDropdownValues['OccupationId'] = workInfo.occupation.value;
    _initialDropdownValues['JobPositionId'] = workInfo.jobPosition.value;
    _initialDropdownValues['OccupationStateId'] = workInfo.workState.value;
    _initialDropdownValues['OccupationDistrictId'] =
        workInfo.workDistrict.value;
    _initialDropdownValues['OccupationTalukaId'] = workInfo.workTaluka.value;
    _initialDropdownValues['OccupationAreaId'] = workInfo.workArea.value;
    for (final addr in contactInfo.addresses) {
      if (addr.typeId != null) {
        for (final entry in contactInfo.addressTypeIdMap.entries) {
          if (entry.value == addr.typeId) {
            addr.type = entry.key;
            break;
          }
        }
      }
    }
    contactInfo.addresses.refresh();
    _initialAddressesJson = jsonEncode(
      contactInfo.addresses.map((e) => e.toJson()).toList(),
    );
    _initialEducationJson = jsonEncode(
      contactInfo.educationList.map((e) => e.toJson()).toList(),
    );
    changedFormData;
    fieldStatuses.refresh();
  }

  Future<void> _resolveMotherLocations(Member m) async {
    await _resolveParentLocationChain(
      stateId: m.motherStateId,
      districtId: m.motherDistrictId,
      talukaId: m.motherTalukaId,
      areaId: m.motherAreaId,
      stateTarget: personalInfo.motherState,
      districtTarget: personalInfo.motherDistrict,
      talukaTarget: personalInfo.motherTaluka,
      areaTarget: personalInfo.motherArea,
      stateKey: 'MotherStateId',
      districtKey: 'MotherDistrictId',
      talukaKey: 'MotherTalukaId',
      areaKey: 'MotherAreaId',
    );
  }

  Future<void> _resolveFatherLocations(Member m) async {
    await _resolveParentLocationChain(
      stateId: m.fatherStateId,
      districtId: m.fatherDistrictId,
      talukaId: m.fatherTalukaId,
      areaId: m.fatherAreaId,
      stateTarget: personalInfo.fatherState,
      districtTarget: personalInfo.fatherDistrict,
      talukaTarget: personalInfo.fatherTaluka,
      areaTarget: personalInfo.fatherArea,
      stateKey: 'FatherStateId',
      districtKey: 'FatherDistrictId',
      talukaKey: 'FatherTalukaId',
      areaKey: 'FatherAreaId',
    );
  }

  Future<void> _resolveParentLocationChain({
    required int? stateId,
    required int? districtId,
    required int? talukaId,
    required int? areaId,
    required RxString stateTarget,
    required RxString districtTarget,
    required RxString talukaTarget,
    required RxString areaTarget,
    required String stateKey,
    required String districtKey,
    required String talukaKey,
    required String areaKey,
  }) async {
    try {
      if (stateId != null) {
        String? stateName;
        for (final entry in workInfo.globalStateIdMap.entries) {
          if (entry.value == stateId) {
            stateName = entry.key;
            break;
          }
        }
        if (stateName == null) {
          for (final entry in workInfo.workStateIdMap.entries) {
            if (entry.value == stateId) {
              stateName = entry.key;
              break;
            }
          }
        }
        if (stateName != null) stateTarget.value = stateName;
      }

      if (stateTarget.value.isEmpty) return;

      if (districtId != null) {
        final list = <String>[].obs;
        await workInfo.fetchDropdown(
          '/district/dropdown?stateId=$stateId',
          list,
          [],
          idMap: workInfo.globalDistrictIdMap,
          clearMap: false,
        );
        String? districtName;
        for (final entry in workInfo.globalDistrictIdMap.entries) {
          if (entry.value == districtId) {
            districtName = entry.key;
            break;
          }
        }
        if (districtName != null) {
          districtTarget.value = districtName;
          workInfo.addressDistrictCache.putIfAbsent(
            stateTarget.value,
            () => <String>[].obs,
          );
          if (!workInfo.addressDistrictCache[stateTarget.value]!.contains(
            districtName,
          )) {
            workInfo.addressDistrictCache[stateTarget.value]!.add(districtName);
          }
        }
      }

      if (districtTarget.value.isEmpty) return;

      if (talukaId != null) {
        final list = <String>[].obs;
        await workInfo.fetchDropdown(
          '/taluka/dropdown?districtId=$districtId',
          list,
          [],
          idMap: workInfo.globalTalukaIdMap,
          clearMap: false,
        );
        String? talukaName;
        for (final entry in workInfo.globalTalukaIdMap.entries) {
          if (entry.value == talukaId) {
            talukaName = entry.key;
            break;
          }
        }
        if (talukaName != null) {
          talukaTarget.value = talukaName;
          workInfo.addressTalukaCache.putIfAbsent(
            districtTarget.value,
            () => <String>[].obs,
          );
          if (!workInfo.addressTalukaCache[districtTarget.value]!.contains(
            talukaName,
          )) {
            workInfo.addressTalukaCache[districtTarget.value]!.add(talukaName);
          }
        }
      }

      if (talukaTarget.value.isEmpty) return;

      if (areaId != null) {
        final list = <String>[].obs;
        await workInfo.fetchDropdown(
          '/Area/dropdown?talukaId=$talukaId',
          list,
          [],
          idMap: workInfo.globalAreaIdMap,
          clearMap: false,
        );
        String? areaName;
        for (final entry in workInfo.globalAreaIdMap.entries) {
          if (entry.value == areaId) {
            areaName = entry.key;
            break;
          }
        }
        if (areaName != null) {
          areaTarget.value = areaName;
          workInfo.addressAreaCache.putIfAbsent(
            talukaTarget.value,
            () => <String>[].obs,
          );
          if (!workInfo.addressAreaCache[talukaTarget.value]!.contains(
            areaName,
          )) {
            workInfo.addressAreaCache[talukaTarget.value]!.add(areaName);
          }
        }
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'ProfileFormController._resolveParentLocationChain failed',
      );
    } finally {
      _initialDropdownValues[stateKey] = stateTarget.value;
      _initialDropdownValues[districtKey] = districtTarget.value;
      _initialDropdownValues[talukaKey] = talukaTarget.value;
      _initialDropdownValues[areaKey] = areaTarget.value;
    }
  }

  void _ensureSelectionValue(RxString selected, List<String> list) {
    if (selected.value.isNotEmpty && !list.contains(selected.value)) {
      if (list.isEmpty) return;
      final query = selected.value.replaceAll(' ', '').toLowerCase();

      String? match;
      for (final item in list) {
        if (item.replaceAll(' ', '').toLowerCase() == query) {
          match = item;
          break;
        }
      }

      if (match != null) {
        selected.value = match;
      } else {
        selected.value = '';
      }
    }
  }

  /// Messages from `MemberUpdateRequest/create` meaning some changes are
  /// pending approval.
  static const Set<String> _pendingApprovalMessages = {
    'some fields were updated. remaining fields were sent for approval',
    'request saved successfully',
  };

  /// Marks [isPendingApproval] when [message] is a pending-approval message.
  void trackApprovalMessage(String? message) {
    if (message == null) return;
    var normalized = message.trim().toLowerCase();
    if (normalized.endsWith('.')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (_pendingApprovalMessages.contains(normalized)) {
      isPendingApproval.value = true;
    }
  }

  /// Posts the edit request comment for [memberId]. An empty comment is
  /// skipped. Returns false (after showing an error) if the request fails.
  Future<bool> submitEditRequestComment(int? memberId) async {
    final comment = editRequestCommentCtrl.text.trim();
    if (comment.isEmpty || memberId == null) return true;

    bool success = false;
    await submitThrottled(() async {
      try {
        await Get.find<ApiClient>().post(
          '/api/v1/MemberUpdateRequest/authorized-comment',
          data: {
            'memberId': memberId,
            'profileUpdateComment': comment,
            'rejectedReasonCommentByAdmin': null,
          },
        );
        success = true;
      } catch (e, stack) {
        CrashReporter.recordError(
          e,
          stack,
          reason: 'ProfileFormController.submitEditRequestComment failed',
        );
        PSDelightToastBar(
          snackbarDuration: const Duration(seconds: 3),
          builder: (context) => ToastCard(
            title: LK.error.tr,
            subtitle: e is Failure ? e.message : LK.unexpectedError.tr,
            isErrorMessage: true,
          ),
        ).show();
      }
    });
    return success;
  }

  Future<bool> submitForm({
    String? successMessage,
    bool navigateBack = true,
    bool syncAddresses = true,
  }) async {
    final isEdit = _currentMember != null;
    bool hasListErrors = false;

    if (syncAddresses && contactInfo.addresses.isEmpty) {
      hasListErrors = true;
    }

    showListErrors.value = hasListErrors;

    if (!hasListErrors && (formKey.currentState?.validate() ?? false)) {
      personalInfo.firstName.value = personalInfo.firstNameCtrl.text;
      personalInfo.lastName.value = personalInfo.lastNameCtrl.text;

      bool success = false;
      await submitThrottled(() async {
        personalInfo.uploadProgress.value = 0.1;

        try {
          final formDataMap = <String, dynamic>{};

          if (isEdit) {
            final formDataChanges = changedFormData;
            formDataMap.addAll(formDataChanges);
            if (personalInfo.profileImage.value != null) {
              final file = personalInfo.profileImage.value!;
              final fileName = file.path.split('/').last;
              formDataMap['ProfileImage'] = await dio.MultipartFile.fromFile(
                file.path,
                filename: fileName,
              );
            } else if (personalInfo.isPhotoRemoved.value) {
              formDataMap['ProfileImage'] = 'null';
              formDataMap['ProfilePhotoPath'] = 'null';
            }
          } else {
            int? getId(
              String? name,
              Map<String, int> idMap, [
              Map<String, int>? fallbackMap,
            ]) {
              if (name == null) return null;
              final trimmed = name.trim();
              if (trimmed.isEmpty) return null;
              if (idMap.containsKey(trimmed)) return idMap[trimmed];
              if (fallbackMap != null && fallbackMap.containsKey(trimmed)) {
                return fallbackMap[trimmed];
              }
              for (final e in idMap.entries) {
                if (e.key.trim().toLowerCase() == trimmed.toLowerCase()) {
                  return e.value;
                }
              }
              if (fallbackMap != null) {
                for (final e in fallbackMap.entries) {
                  if (e.key.trim().toLowerCase() == trimmed.toLowerCase()) {
                    return e.value;
                  }
                }
              }
              return null;
            }

            String? formatDob(String? d) {
              if (d == null || d.isEmpty) return null;
              try {
                DateTime dt;
                if (d.contains('-') && d.split('-')[0].length == 2) {
                  final parts = d.split('-');
                  dt = DateTime(
                    int.parse(parts[2]),
                    int.parse(parts[1]),
                    int.parse(parts[0]),
                  );
                } else if (d.contains('/') && d.split('/')[0].length == 2) {
                  final parts = d.split('/');
                  dt = DateTime(
                    int.parse(parts[2]),
                    int.parse(parts[1]),
                    int.parse(parts[0]),
                  );
                } else {
                  dt = DateTime.parse(d);
                }
                return dt.toIso8601String();
              } catch (_) {
                return d;
              }
            }

            formDataMap['FirstName'] = personalInfo.firstNameCtrl.text;
            formDataMap['MiddleName'] = personalInfo.middleNameCtrl.text;
            formDataMap['LastName'] = personalInfo.lastNameCtrl.text;
            formDataMap['FirstNameEnglish'] = personalInfo.firstNameEnCtrl.text;
            formDataMap['MiddleNameEnglish'] =
                personalInfo.middleNameEnCtrl.text;
            formDataMap['LastNameEnglish'] = personalInfo.lastNameEnCtrl.text;
            formDataMap['DateOfBirth'] = formatDob(personalInfo.dob.value);
            formDataMap['DateOfBirthTime'] = personalInfo.tob.value;
            formDataMap['BornPlace'] = personalInfo.bornPlaceCtrl.text;
            formDataMap['Latitude'] = personalInfo.bornPlaceLat.value;
            formDataMap['Longitude'] = personalInfo.bornPlaceLng.value;
            final weightText = personalInfo.weightCtrl.text.trim();
            final heightText = personalInfo.heightCtrl.text.trim();
            formDataMap['Weight'] = weightText.isEmpty ? 0 : weightText;
            formDataMap['Height'] = heightText.isEmpty ? 0 : heightText;
            formDataMap['GenderId'] = getId(
              personalInfo.gender.value,
              personalInfo.genderIdMap,
            );
            formDataMap['NativePlaceId'] = getId(
              personalInfo.nativePlace.value,
              personalInfo.nativePlaceIdMap,
            );
            formDataMap['MaritalStatusId'] = getId(
              personalInfo.maritalStatus.value,
              personalInfo.maritalStatusIdMap,
            );
            formDataMap['BloodGroupId'] = getId(
              personalInfo.bloodGroup.value,
              personalInfo.bloodGroupIdMap,
            );
            formDataMap['RelationTypeId'] = getId(
              personalInfo.relation.value,
              personalInfo.relationIdMap,
            );
            formDataMap['GotraId'] = getId(
              personalInfo.gotra.value,
              personalInfo.gotraIdMap,
            );
            formDataMap['MotherGotraId'] = getId(
              personalInfo.mothersGotra.value,
              personalInfo.mothersGotraIdMap,
            );
            formDataMap['MotherStateId'] = getId(
              personalInfo.motherState.value,
              workInfo.workStateIdMap,
              workInfo.globalStateIdMap,
            );
            formDataMap['MotherDistrictId'] = getId(
              personalInfo.motherDistrict.value,
              workInfo.globalDistrictIdMap,
              workInfo.workDistrictIdMap,
            );
            formDataMap['MotherTalukaId'] = getId(
              personalInfo.motherTaluka.value,
              workInfo.globalTalukaIdMap,
              workInfo.workTalukaIdMap,
            );
            formDataMap['MotherAreaId'] = getId(
              personalInfo.motherArea.value,
              workInfo.globalAreaIdMap,
              workInfo.workAreaIdMap,
            );
            formDataMap['MotherName'] = personalInfo.motherNameCtrl.text.trim();
            formDataMap['MotherFatherName'] =
                personalInfo.motherFatherNameCtrl.text;
            if (isMarriedFemale) {
              formDataMap['FatherName'] = personalInfo.fatherNameCtrl.text
                  .trim();
              formDataMap['FatherStateId'] = getId(
                personalInfo.fatherState.value,
                workInfo.workStateIdMap,
                workInfo.globalStateIdMap,
              );
              formDataMap['FatherDistrictId'] = getId(
                personalInfo.fatherDistrict.value,
                workInfo.globalDistrictIdMap,
                workInfo.workDistrictIdMap,
              );
              formDataMap['FatherTalukaId'] = getId(
                personalInfo.fatherTaluka.value,
                workInfo.globalTalukaIdMap,
                workInfo.workTalukaIdMap,
              );
              formDataMap['FatherAreaId'] = getId(
                personalInfo.fatherArea.value,
                workInfo.globalAreaIdMap,
                workInfo.workAreaIdMap,
              );
            }
            formDataMap['signId'] = getId(
              personalInfo.sign.value,
              personalInfo.signIdMap,
              PersonalInfoController.defaultSignIdMap,
            );
            formDataMap['IsLookingforMarriage'] = isMaritalStatusMarried
                ? false
                : personalInfo.openToMarriage.value;

            formDataMap['MobileNo'] = contactInfo.mobileCtrl.text;
            formDataMap['SecondaryMobile'] =
                contactInfo.secondaryMobileCtrl.text;
            formDataMap['EmailAddress'] = contactInfo.emailCtrl.text;
            formDataMap['EmergencyContactName'] =
                contactInfo.emergencyNameCtrl.text;
            formDataMap['EmergencyContactNo'] =
                contactInfo.emergencyNoCtrl.text;
            formDataMap['EntryPersonMobileNo'] =
                contactInfo.entryPersonMobileCtrl.text;
            formDataMap['FacebookUrl'] = contactInfo.facebookCtrl.text;
            formDataMap['WhatsappUrl'] = contactInfo.whatsappCtrl.text;
            formDataMap['InstagramUrl'] = contactInfo.instagramCtrl.text;
            formDataMap['TwitterUrl'] = contactInfo.twitterCtrl.text;

            formDataMap['OccupationTypeId'] = getId(
              workInfo.occupationType.value,
              workInfo.occupationTypeIdMap,
            );
            formDataMap['OccupationId'] = getId(
              workInfo.occupation.value,
              workInfo.occupationIdMap,
            );
            formDataMap['JobPositionId'] = getId(
              workInfo.jobPosition.value,
              workInfo.jobPositionIdMap,
            );
            formDataMap['OtherOccupation'] = workInfo.otherOccupation.value;
            formDataMap['OtherJobPosition'] = workInfo.otherJobPosition.value;
            formDataMap['OtherJobPositionEnglish'] =
                workInfo.otherJobPositionEnglish.value;
            formDataMap['CompanyName'] = workInfo.companyNameCtrl.text;
            formDataMap['BusinessName'] = workInfo.businessNameCtrl.text;
            final mIncome = personalInfo.monthlyIncomeCtrl.text;
            formDataMap['MonthlyIncome'] = mIncome.isEmpty
                ? 0
                : (double.tryParse(mIncome) ?? 0);
            formDataMap['OccupationDescription'] =
                workInfo.occupationDescription.value.length > 500
                ? workInfo.occupationDescription.value.substring(0, 500)
                : workInfo.occupationDescription.value;

            formDataMap['IsOwnLand'] = personalInfo.ownLand.value;
            formDataMap['IsOwnHouse'] = personalInfo.ownHouse.value;
            formDataMap['HasTwoWheeler'] = personalInfo.twoWheeler.value;
            formDataMap['HasFourWheeler'] = personalInfo.fourWheeler.value;

            formDataMap['OccupationTalukaId'] = getId(
              workInfo.workTaluka.value,
              workInfo.globalTalukaIdMap,
            );
            formDataMap['OccupationAreaId'] = getId(
              workInfo.workArea.value,
              workInfo.workAreaIdMap,
            );
            formDataMap['OccupationAddressLine1'] =
                workInfo.workAddressLine1Ctrl.text.length > 300
                ? workInfo.workAddressLine1Ctrl.text.substring(0, 300)
                : workInfo.workAddressLine1Ctrl.text;
            formDataMap['OccupationAddressLine2'] =
                workInfo.workAddressLine2Ctrl.text.length > 300
                ? workInfo.workAddressLine2Ctrl.text.substring(0, 300)
                : workInfo.workAddressLine2Ctrl.text;
            formDataMap['OccupationLandmark'] = workInfo.workLandmarkCtrl.text;
            formDataMap['OccupationPincode'] = workInfo.workPincodeCtrl.text;

            if (contactInfo.addresses.isNotEmpty) {
              final addr = contactInfo.addresses.firstWhere(
                (a) => a.isPrimary,
                orElse: () => contactInfo.addresses.first,
              );
              formDataMap['AddressTypeId'] =
                  getId(addr.type, contactInfo.addressTypeIdMap) ??
                  addr.typeId ??
                  0;
              formDataMap['AddressLine1'] = addr.line1.isEmpty
                  ? null
                  : addr.line1;
              formDataMap['AddressLine2'] = addr.line2.isEmpty
                  ? null
                  : addr.line2;
              formDataMap['Landmark'] = addr.landmark.isEmpty
                  ? null
                  : addr.landmark;
              formDataMap['Pincode'] = addr.pincode.isEmpty
                  ? null
                  : addr.pincode;
              final arId =
                  getId(
                    addr.area,
                    workInfo.globalAreaIdMap,
                    workInfo.workAreaIdMap,
                  ) ??
                  addr.areaId;
              final talId =
                  getId(
                    addr.taluka,
                    workInfo.globalTalukaIdMap,
                    workInfo.workTalukaIdMap,
                  ) ??
                  addr.talukaId;

              formDataMap['AreaId'] = arId ?? 0;
              formDataMap['TalukaId'] = talId ?? 0;

              if (talId == null || talId == 0) {
                formDataMap['TalukaName'] = addr.taluka;
              }
              if (arId == null || arId == 0) {
                formDataMap['AreaName'] = addr.area;
              }
              final distId =
                  getId(
                    addr.district,
                    workInfo.globalDistrictIdMap,
                    workInfo.workDistrictIdMap,
                  ) ??
                  addr.districtId ??
                  0;
              if (distId != 0) {
                formDataMap['DistrictId'] = distId;
              }
              final stId =
                  getId(
                    addr.state,
                    workInfo.globalStateIdMap,
                    workInfo.workStateIdMap,
                  ) ??
                  addr.stateId ??
                  0;
              if (stId != 0) {
                formDataMap['StateId'] = stId;
              }
            }

            formDataMap['IsHead'] = false;
            formDataMap['IsDemised'] = personalInfo.isDemised.value;
            if (personalInfo.isDemised.value &&
                personalInfo.demisedDate.value.trim().isNotEmpty) {
              formDataMap['DemisedDate'] =
                  formatDob(personalInfo.demisedDate.value);
            }
            formDataMap['IsActive'] = true;
            formDataMap['IsMobileVerified'] = contactInfo.mobileVerified.value;
            formDataMap['IssameAddressasMyFamilyHeadAddress'] =
                personalInfo.sameAsFamilyHeadAddress.value;
            formDataMap['showDob'] = personalInfo.showDobAndTime.value;
            formDataMap['showMobileNumber'] =
                personalInfo.showMobileNumber.value;
            personalInfo.memberNoCtrl.text = generateMemberNo();
            formDataMap['MemberNo'] = personalInfo.memberNoCtrl.text;

            formDataMap['ApproveStatus'] = null;
            formDataMap['ApprovedBy'] = null;
            formDataMap['ApprovedDate'] = null;
            formDataMap['RelatedToMemberId'] =
                personalInfo.selectedFamilyMemberId.value;
            formDataMap['ProfilePhotoPath'] = null;
            formDataMap['PasswordModifiedDate'] = null;

            if (personalInfo.profileImage.value != null) {
              final file = personalInfo.profileImage.value!;
              final fileName = file.path.split('/').last;
              formDataMap['ProfileImage'] = await dio.MultipartFile.fromFile(
                file.path,
                filename: fileName,
              );
            } else if (personalInfo.isPhotoRemoved.value) {
              formDataMap['ProfileImage'] = 'null';
              formDataMap['ProfilePhotoPath'] = 'null';
            }
          }

          if (formDataMap.isNotEmpty) {
            formDataMap.removeWhere((key, value) => key.startsWith('_dummy_'));

            final formData = dio.FormData.fromMap(formDataMap);
            final apiClient = Get.find<ApiClient>();
            final response = await apiClient.post(
              isEdit
                  ? '/api/v2/MemberUpdateRequest/create'
                  : '/api/v2/member/mobile/upsert',
              data: formData,
            );

            if (response.data != null &&
                response.data is Map<String, dynamic>) {
              final msg = response.data['message'] as String?;
              if (isEdit) trackApprovalMessage(msg);
              if (msg != null && msg.isNotEmpty) {
                successMessage = msg.tr;
              }
            }

            int? targetMemberId;
            if (isEdit) {
              targetMemberId = _currentMember?.memberId;
            } else if (response.data != null &&
                response.data is Map<String, dynamic>) {
              final resData = response.data['data'];
              if (resData is int) {
                targetMemberId = resData;
              } else if (resData is Map<String, dynamic>) {
                targetMemberId =
                    resData['memberId'] as int? ??
                    resData['id'] as int? ??
                    resData['MemberId'] as int? ??
                    resData['Id'] as int?;
              }
              targetMemberId ??=
                  response.data['memberId'] as int? ??
                  response.data['id'] as int? ??
                  response.data['MemberId'] as int? ??
                  response.data['Id'] as int?;
            }

            if (syncAddresses &&
                targetMemberId != null &&
                contactInfo.addresses.isNotEmpty &&
                !personalInfo.sameAsFamilyHeadAddress.value &&
                (!isEdit || hasContactAddressChanged)) {
              int? safeGetId(
                String? name,
                Map<String, int> idMap, [
                Map<String, int>? fallbackMap,
              ]) {
                if (name == null) return null;
                final trimmed = name.trim();
                if (trimmed.isEmpty) return null;
                if (idMap.containsKey(trimmed)) return idMap[trimmed];
                if (fallbackMap != null && fallbackMap.containsKey(trimmed)) {
                  return fallbackMap[trimmed];
                }
                for (final e in idMap.entries) {
                  if (e.key.trim().toLowerCase() == trimmed.toLowerCase()) {
                    return e.value;
                  }
                }
                if (fallbackMap != null) {
                  for (final e in fallbackMap.entries) {
                    if (e.key.trim().toLowerCase() == trimmed.toLowerCase()) {
                      return e.value;
                    }
                  }
                }
                return null;
              }

              try {
                final addressesPayload = {
                  "memberId": targetMemberId,
                  "addresses": contactInfo.addresses.map((addr) {
                    final distId =
                        safeGetId(
                          addr.district,
                          workInfo.globalDistrictIdMap,
                          workInfo.workDistrictIdMap,
                        ) ??
                        addr.districtId ??
                        _currentMember?.districtId ??
                        0;
                    final stId =
                        safeGetId(
                          addr.state,
                          workInfo.globalStateIdMap,
                          workInfo.workStateIdMap,
                        ) ??
                        addr.stateId ??
                        _currentMember?.stateId ??
                        0;
                    final talId =
                        safeGetId(
                          addr.taluka,
                          workInfo.globalTalukaIdMap,
                          workInfo.workTalukaIdMap,
                        ) ??
                        addr.talukaId ??
                        0;
                    final arId =
                        safeGetId(
                          addr.area,
                          workInfo.globalAreaIdMap,
                          workInfo.workAreaIdMap,
                        ) ??
                        addr.areaId ??
                        0;

                    final addrItem = <String, dynamic>{
                      "memberAddressId": 0,
                      "memberId": targetMemberId,
                      "addressTypeId":
                          safeGetId(addr.type, contactInfo.addressTypeIdMap) ??
                          addr.typeId ??
                          0,
                      "stateId": stId,
                      "districtId": distId,
                      "talukaId": talId,
                      "areaId": arId,
                      "addressLine1": addr.line1,
                      "addressLine2": addr.line2,
                      "landmark": addr.landmark,
                      "pincode": addr.pincode,
                      "isPrimary": addr.isPrimary,
                      "isActive": true,
                    };
                    if (talId == 0) {
                      addrItem["talukaName"] = addr.taluka;
                    }
                    if (arId == 0) {
                      addrItem["areaName"] = addr.area;
                    }
                    return addrItem;
                  }).toList(),
                };
                await apiClient.post(
                  '/api/v2/member-address/mobile/upsert',
                  data: addressesPayload,
                );
              } catch (e, stack) {
                CrashReporter.recordError(
                  e,
                  stack,
                  reason:
                      'ProfileFormController._saveMember member-address/mobile/upsert failed',
                );
              }
            }

            if (!isEdit &&
                targetMemberId != null &&
                contactInfo.educationList.isNotEmpty) {
              try {
                final educationsPayload = {
                  "memberId": targetMemberId,
                  "educations": contactInfo.educationList.map((edu) {
                    return {
                      "memberEducationId": 0,
                      "memberId": targetMemberId,
                      "educationalQualificationId":
                          contactInfo.educationIdMap[edu.qualification] ??
                          edu.qualificationId ??
                          0,
                      "description": edu.description,
                      "institutionName": edu.institute,
                      "yearOfPassing": int.tryParse(edu.passingYear) ?? 0,
                      "percentage": double.tryParse(edu.percentage) ?? 0,
                      "grade": edu.grade,
                      "isHighestQualification": edu.isHighest,
                      "isActive": true,
                    };
                  }).toList(),
                };
                await apiClient.post(
                  '/api/v1/MemberEducation/mobile/upsert',
                  data: educationsPayload,
                );
              } catch (e, stack) {
                CrashReporter.recordError(
                  e,
                  stack,
                  reason:
                      'ProfileFormController._saveMember MemberEducation/mobile/upsert failed',
                );
              }
            }
          }

          bool hasProfileUpdates = formDataMap.isNotEmpty;
          bool hasEducationUpdates = false;

          if (isEdit) {
            final currentEduJson = jsonEncode(
              educationList.map((e) => e.toJson()).toList(),
            );
            if (currentEduJson != _initialEducationJson) {
              final newEducations = contactInfo.educationList
                  .where((e) => e.isNew)
                  .toList();
              if (newEducations.isNotEmpty) {
                hasEducationUpdates = true;
                final apiClient = Get.find<ApiClient>();
                try {
                  final educationsPayload = {
                    "memberId": _currentMember!.memberId,
                    "educations": newEducations.map((edu) {
                      return {
                        "memberEducationId": 0,
                        "memberId": _currentMember!.memberId,
                        "educationalQualificationId":
                            contactInfo.educationIdMap[edu.qualification] ??
                            edu.qualificationId ??
                            0,
                        "description": edu.description,
                        "institutionName": edu.institute,
                        "yearOfPassing": int.tryParse(edu.passingYear) ?? 0,
                        "percentage": double.tryParse(edu.percentage) ?? 0,
                        "grade": edu.grade,
                        "isHighestQualification": edu.isHighest,
                        "isActive": true,
                      };
                    }).toList(),
                  };
                  await apiClient.post(
                    '/api/v1/MemberEducation/mobile/upsert',
                    data: educationsPayload,
                  );
                } catch (e, stack) {
                  CrashReporter.recordError(
                    e,
                    stack,
                    reason:
                        'ProfileFormController._saveMember edit MemberEducation/mobile/upsert failed',
                  );
                }
              }
            }
          }

          String snackbarMsg = isEdit
              ? LK.editProfileRequestSent.tr
              : LK.memberAddedSuccessfully.tr;
          if (isEdit) {
            if (hasProfileUpdates && hasEducationUpdates) {
              snackbarMsg = LK.profileAndEducationUpdated.tr;
            } else if (hasEducationUpdates && !hasProfileUpdates) {
              snackbarMsg = LK.educationAddedSuccessfully.tr;
            }
          }

          PSDelightToastBar(
            snackbarDuration: const Duration(seconds: 3),
            builder: (context) =>
                ToastCard(title: LK.success.tr, subtitle: snackbarMsg),
          ).show();

          if (Get.isRegistered<DrawerUserController>()) {
            Get.find<DrawerUserController>().fetchUser();
          }

          if (navigateBack) {
            await Future<void>.delayed(const Duration(milliseconds: 1500));
            await Get.offAllNamed<void>(AppRouter.home);
          } else {
            fetchProfileUpdateStatus();
            _checkAndTakeSnapshot();
          }
          success = true;
        } catch (e) {
          if (e is Failure && e.message == 'No member changes found.') {
            if (navigateBack) {
              await Future<void>.delayed(const Duration(milliseconds: 500));
              await Get.offAllNamed<void>(AppRouter.home);
            } else {
              fetchProfileUpdateStatus();
              _checkAndTakeSnapshot();
            }
            success = true;
            return;
          }
          String errorMessage = LK.unexpectedError.tr;
          if (e is Failure) {
            errorMessage = e.message;
          }
          PSDelightToastBar(
            snackbarDuration: const Duration(seconds: 3),
            builder: (context) => ToastCard(
              title: LK.error.tr,
              subtitle: errorMessage,
              isErrorMessage: true,
            ),
          ).show();
        } finally {
          personalInfo.uploadProgress.value = 0.0;
        }
      });
      return success;
    } else {
      showListErrors.value = true;
      PSDelightToastBar(
        snackbarDuration: const Duration(seconds: 3),
        builder: (context) => ToastCard(
          title: LK.errorValidation.tr,
          subtitle: LK.pleaseFillRequiredFields.tr,
          isErrorMessage: true,
        ),
      ).show();
      return false;
    }
  }
}
