import 'dart:convert';
import 'dart:io';
import 'package:pscommunitymobileapp/core/constants/app_environment.dart';
import 'package:pscommunitymobileapp/core/models/native_place_model.dart'
    hide Data;
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/token_manager.dart';

import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/models/member.dart';
import 'package:pscommunitymobileapp/core/models/family_member_dropdown.dart';
import 'package:pscommunitymobileapp/core/utils/astrology_calculator.dart';

class PersonalInfoController extends GetxController {
  final defaultGenders = ['Male', 'Female', 'Other'];
  final defaultMaritalStatuses = ['Married', 'Unmarried', 'Widow', 'Divorced'];
  final defaultBloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
  final defaultRelations = [
    'Self',
    'Wife',
    'Son',
    'Daughter',
    'Father',
    'Mother',
  ];
  final defaultSigns = [
    'Aries',
    'Taurus',
    'Gemini',
    'Cancer',
    'Leo',
    'Virgo',
    'Libra',
    'Scorpio',
    'Sagittarius',
    'Capricorn',
    'Aquarius',
    'Pisces',
  ];

  static const Map<String, int> defaultSignIdMap = {
    'Aries': 3,
    'Taurus': 4,
    'Gemini': 5,
    'Cancer': 17,
    'Leo': 7,
    'Virgo': 8,
    'Libra': 9,
    'Scorpio': 10,
    'Sagittarius': 11,
    'Capricorn': 12,
    'Aquarius': 13,
    'Pisces': 14,
    'Mesha': 3,
    'Vrishabha': 4,
    'Mithuna': 5,
    'Karka': 17,
    'Simha': 7,
    'Kanya': 8,
    'Tula': 9,
    'Vrischika': 10,
    'Dhanu': 11,
    'Makara': 12,
    'Kumbha': 13,
    'Meena': 14,
    'મેષ': 3,
    'વૃષભ': 4,
    'મિથુન': 5,
    'કર્ક': 17,
    'સિંહ': 7,
    'કન્યા': 8,
    'તુલા': 9,
    'વૃશ્ચિક': 10,
    'ધનુ': 11,
    'મકર': 12,
    'કુંભ': 13,
    'મીન': 14,
  };

  bool _isInitialLoading = false;

  final genderList = <String>[].obs;
  final maritalStatusList = <String>[].obs;
  final bloodGroupList = <String>[].obs;
  final relationList = <String>[].obs;
  final signList = <String>[].obs;
  final gotraList = <String>[].obs;
  final mothersGotraList = <String>[].obs;
  final nativePlaceList = <String>[].obs;
  final nativePlaceIdMap = <String, int>{}.obs;
  final nativePlace = ''.obs;
  final RxList<NativePlaceData> nativePlaces = <NativePlaceData>[].obs;

  final familyMemberList = <Data>[].obs;
  final Rxn<int> selectedFamilyMemberId = Rxn<int>();
  final RxBool isLoadingFamilyMembers = false.obs;

  Rxn<int> get memberId => selectedFamilyMemberId;
  set memberId(Rxn<int> val) => selectedFamilyMemberId.value = val.value;
  Rxn<int> get selectedMemberId => selectedFamilyMemberId;

  final genderIdMap = <String, int>{}.obs;
  final maritalStatusIdMap = <String, int>{}.obs;
  final bloodGroupIdMap = <String, int>{}.obs;
  final relationIdMap = <String, int>{}.obs;
  final signIdMap = <String, int>{}.obs;
  final gotraIdMap = <String, int>{}.obs;
  final mothersGotraIdMap = <String, int>{}.obs;

  final memberNo = ''.obs;
  final firstName = ''.obs;
  final middleName = ''.obs;
  final lastName = ''.obs;
  final firstNameEn = ''.obs;
  final middleNameEn = ''.obs;
  final lastNameEn = ''.obs;
  final dob = ''.obs;
  final bornPlace = ''.obs;
  final bornPlaceLat = 0.0.obs;
  final bornPlaceLng = 0.0.obs;
  final tob = ''.obs;
  final weight = ''.obs;
  final height = ''.obs;
  final gender = ''.obs;
  final maritalStatus = ''.obs;
  final bloodGroup = ''.obs;
  final sign = ''.obs;
  final isActive = true.obs;
  final isFamilyHead = false.obs;
  final relation = ''.obs;
  final motherName = ''.obs;
  final motherFatherName = ''.obs;
  final gotra = ''.obs;
  final mothersGotra = ''.obs;
  final motherState = ''.obs;
  final motherDistrict = ''.obs;
  final motherTaluka = ''.obs;
  final motherArea = ''.obs;
  final fatherName = ''.obs;
  final fatherState = ''.obs;
  final fatherDistrict = ''.obs;
  final fatherTaluka = ''.obs;
  final fatherArea = ''.obs;
  final openToMarriage = false.obs;
  final sameAsFamilyHeadAddress = false.obs;
  final showDobAndTime = true.obs;
  final showMobileNumber = true.obs;
  final isDemised = false.obs;
  final demisedDate = ''.obs;
  final relatedToMemberName = ''.obs;
  final ownLand = false.obs;
  final ownHouse = false.obs;
  final twoWheeler = false.obs;
  final fourWheeler = false.obs;
  final monthlyIncome = ''.obs;

  final Rx<File?> profileImage = Rx<File?>(null);
  final RxBool isPhotoRemoved = false.obs;
  final RxDouble uploadProgress = 0.0.obs;

  late final TextEditingController memberNoCtrl;
  late final TextEditingController tobCtrl;
  late final TextEditingController motherNameCtrl;
  late final TextEditingController motherFatherNameCtrl;
  late final TextEditingController fatherNameCtrl;
  late final TextEditingController firstNameCtrl;
  late final TextEditingController middleNameCtrl;
  late final TextEditingController lastNameCtrl;
  late final TextEditingController firstNameEnCtrl;
  late final TextEditingController middleNameEnCtrl;
  late final TextEditingController lastNameEnCtrl;
  late final TextEditingController dobCtrl;
  late final TextEditingController demisedDateCtrl;
  late final TextEditingController bornPlaceCtrl;
  late final TextEditingController bornPlaceLatCtrl;
  late final TextEditingController bornPlaceLngCtrl;
  late final TextEditingController heightCtrl;
  late final TextEditingController weightCtrl;
  late final TextEditingController monthlyIncomeCtrl;

  @override
  void onInit() {
    super.onInit();
    memberNoCtrl = TextEditingController();
    tobCtrl = TextEditingController();
    motherNameCtrl = TextEditingController();
    motherFatherNameCtrl = TextEditingController();
    fatherNameCtrl = TextEditingController();
    firstNameCtrl = TextEditingController();
    middleNameCtrl = TextEditingController();
    lastNameCtrl = TextEditingController();
    firstNameEnCtrl = TextEditingController();
    middleNameEnCtrl = TextEditingController();
    lastNameEnCtrl = TextEditingController();
    dobCtrl = TextEditingController();
    demisedDateCtrl = TextEditingController();
    bornPlaceCtrl = TextEditingController();
    bornPlaceLatCtrl = TextEditingController();
    bornPlaceLngCtrl = TextEditingController();
    heightCtrl = TextEditingController();
    weightCtrl = TextEditingController();
    monthlyIncomeCtrl = TextEditingController();

    memberNoCtrl.addListener(() => memberNo.value = memberNoCtrl.text);
    tobCtrl.addListener(_onTobChanged);
    motherNameCtrl.addListener(
      () => motherName.value = motherNameCtrl.text,
    );
    motherFatherNameCtrl.addListener(
      () => motherFatherName.value = motherFatherNameCtrl.text,
    );
    fatherNameCtrl.addListener(
      () => fatherName.value = fatherNameCtrl.text,
    );
    firstNameCtrl.addListener(() => firstName.value = firstNameCtrl.text);
    middleNameCtrl.addListener(() => middleName.value = middleNameCtrl.text);
    lastNameCtrl.addListener(() => lastName.value = lastNameCtrl.text);
    firstNameEnCtrl.addListener(() => firstNameEn.value = firstNameEnCtrl.text);
    middleNameEnCtrl.addListener(
      () => middleNameEn.value = middleNameEnCtrl.text,
    );
    fetchNativePlaces();
    lastNameEnCtrl.addListener(() => lastNameEn.value = lastNameEnCtrl.text);
    dobCtrl.addListener(_onDobChanged);
    demisedDateCtrl.addListener(
      () => demisedDate.value = demisedDateCtrl.text,
    );
    bornPlaceCtrl.addListener(() => bornPlace.value = bornPlaceCtrl.text);
    bornPlaceLatCtrl.addListener(
      () => bornPlaceLat.value = double.parse(bornPlaceLatCtrl.text),
    );
    bornPlaceLngCtrl.addListener(
      () => bornPlaceLng.value = double.parse(bornPlaceLngCtrl.text),
    );
    heightCtrl.addListener(() => height.value = heightCtrl.text);
    weightCtrl.addListener(() => weight.value = weightCtrl.text);
    monthlyIncomeCtrl.addListener(
      () => monthlyIncome.value = monthlyIncomeCtrl.text,
    );
  }

  @override
  void onClose() {
    memberNoCtrl.dispose();
    tobCtrl.dispose();
    demisedDateCtrl.dispose();
    motherNameCtrl.dispose();
    motherFatherNameCtrl.dispose();
    fatherNameCtrl.dispose();
    firstNameCtrl.dispose();
    middleNameCtrl.dispose();
    lastNameCtrl.dispose();
    firstNameEnCtrl.dispose();
    middleNameEnCtrl.dispose();
    lastNameEnCtrl.dispose();
    dobCtrl.dispose();
    bornPlaceCtrl.dispose();
    bornPlaceLatCtrl.dispose();
    bornPlaceLngCtrl.dispose();
    heightCtrl.dispose();
    weightCtrl.dispose();
    monthlyIncomeCtrl.dispose();
    super.onClose();
  }

  void loadFromMember(Member m) {
    _isInitialLoading = true;
    try {
      String formatDob(String? dobRaw) {
        if (dobRaw == null || dobRaw.isEmpty) return '';
        try {
          final dt = DateTime.parse(dobRaw);
          return DateFormat('dd-MM-yyyy').format(dt);
        } catch (_) {
          return dobRaw;
        }
      }

      isPhotoRemoved.value = false;
      memberNo.value = m.memberNo ?? '';
      firstName.value = m.firstName;
      firstNameEn.value = m.firstNameEnglish ?? '';
      middleNameEn.value = m.middleNameEnglish ?? '';
      nativePlace.value = m.nativePlaceName ?? '';
      middleName.value = m.middleName ?? '';
      lastName.value = m.lastName;
      lastNameEn.value = m.lastNameEnglish ?? '';
      dob.value = formatDob(m.dateOfBirth);
      bornPlace.value = m.bornPlaceName ?? '';
      tob.value = m.dateOfBirthTime ?? '';
      weight.value = (m.weight != null && m.weight! > 0)
          ? m.weight!.toString().replaceAll(RegExp(r'\.0$'), '')
          : '';
      height.value = (m.height != null && m.height! > 0)
          ? m.height!.toString().replaceAll(RegExp(r'\.0$'), '')
          : '';
      gender.value = m.genderName ?? '';
      maritalStatus.value = m.maritalStatusName ?? '';
      bloodGroup.value = m.bloodGroupName ?? '';
      sign.value = m.signName ?? '';
      motherName.value = m.motherName ?? '';
      motherFatherName.value = m.motherFatherName ?? '';
      gotra.value = m.gotraName ?? '';
      motherState.value = m.motherStateName ?? '';
      motherDistrict.value = m.motherDistrictName ?? '';
      motherTaluka.value = m.motherTalukaName ?? '';
      motherArea.value = m.motherAreaName ?? '';
      fatherName.value = m.fatherName ?? '';
      fatherState.value = m.fatherStateName ?? '';
      fatherDistrict.value = m.fatherDistrictName ?? '';
      fatherTaluka.value = m.fatherTalukaName ?? '';
      fatherArea.value = m.fatherAreaName ?? '';
      openToMarriage.value = m.isLookingforMarriage ?? false;
      sameAsFamilyHeadAddress.value =
          m.issameAddressasMyFamilyHeadAddress ?? false;
      showDobAndTime.value = m.showDob ?? true;
      showMobileNumber.value = m.showMobileNumber ?? true;
      isDemised.value = m.isDemised ?? false;
      demisedDate.value = formatDob(m.demisedDate).replaceAll('-', '/');
      ownLand.value = m.isOwnLand ?? false;
      ownHouse.value = m.isOwnHouse ?? false;
      twoWheeler.value = m.hasTwoWheeler ?? false;
      fourWheeler.value = m.hasFourWheeler ?? false;
      monthlyIncome.value =
          m.monthlyIncome?.toString().replaceAll(RegExp(r'\.0$'), '') ?? '';
      isFamilyHead.value = m.isHead ?? false;
      relatedToMemberName.value = m.relatedToMemberName ?? '';
      if (m.relatedToMemberId != null && m.relatedToMemberId! > 0) {
        selectedFamilyMemberId.value = m.relatedToMemberId;
      } else if (m.isHead == true) {
        selectedFamilyMemberId.value = m.memberId;
      }

      memberNoCtrl.text = memberNo.value;
      tobCtrl.text = tob.value;
      motherNameCtrl.text = motherName.value;
      motherFatherNameCtrl.text = motherFatherName.value;
      fatherNameCtrl.text = fatherName.value;
      firstNameCtrl.text = firstName.value;
      middleNameCtrl.text = middleName.value;
      lastNameCtrl.text = lastName.value;
      firstNameEnCtrl.text = firstNameEn.value;
      middleNameEnCtrl.text = middleNameEn.value;
      lastNameEnCtrl.text = lastNameEn.value;
      dobCtrl.text = dob.value;
      demisedDateCtrl.text = demisedDate.value;
      bornPlaceCtrl.text = bornPlace.value;
      bornPlaceLat.value = m.bornPlaceLatitude ?? 0.0;
      bornPlaceLng.value = m.bornPlaceLongitude ?? 0.0;
      bornPlaceLatCtrl.text = bornPlaceLat.value.toString();
      bornPlaceLngCtrl.text = bornPlaceLng.value.toString();
      heightCtrl.text = height.value;
      weightCtrl.text = weight.value;
      monthlyIncomeCtrl.text = monthlyIncome.value;
      if (sign.value.isEmpty && dob.value.isNotEmpty) {
        autoSelectSign();
      }
    } finally {
      _isInitialLoading = false;
    }
  }

  void _onDobChanged() {
    dob.value = dobCtrl.text;
    if (_isInitialLoading) return;
    autoSelectSign();
  }

  void _onTobChanged() {
    tob.value = tobCtrl.text;
    if (_isInitialLoading) return;
    autoSelectSign();
  }

  void autoSelectSign() {
    final dobText = dobCtrl.text.isNotEmpty ? dobCtrl.text : dob.value;
    final tobText = tobCtrl.text.isNotEmpty ? tobCtrl.text : tob.value;

    if (dobText.trim().isEmpty) return;

    final signInfo = AstrologyCalculator.calculateSignFromStrings(
      dobString: dobText,
      tobString: tobText,
    );

    if (signInfo != null) {
      _applyCalculatedSign(signInfo);
    }
  }

  void _applyCalculatedSign(AstrologicalSignInfo info) {
    if (signIdMap.isNotEmpty) {
      for (final entry in signIdMap.entries) {
        if (entry.value == info.id) {
          sign.value = entry.key;
          return;
        }
      }
    }

    if (signList.isNotEmpty) {
      final eng = info.englishName.toLowerCase();
      final sanskrit = info.sanskritName.toLowerCase();
      final guj = info.gujaratiName;

      for (final item in signList) {
        final itemLower = item.toLowerCase();
        if (itemLower == eng ||
            itemLower == sanskrit ||
            item == guj ||
            itemLower.contains(eng) ||
            itemLower.contains(sanskrit) ||
            item.contains(guj)) {
          sign.value = item;
          return;
        }
      }
    }

    for (final item in defaultSigns) {
      if (item.toLowerCase() == info.englishName.toLowerCase()) {
        sign.value = item;
        return;
      }
    }

    sign.value = info.englishName;
  }

  void syncSignWithDropdown() {
    if (sign.value.isNotEmpty && signIdMap.isNotEmpty) {
      if (signIdMap.containsKey(sign.value)) return;

      final currentId = defaultSignIdMap[sign.value];
      if (currentId != null) {
        for (final entry in signIdMap.entries) {
          if (entry.value == currentId) {
            sign.value = entry.key;
            return;
          }
        }
      }
    }

    if (sign.value.isEmpty &&
        (dobCtrl.text.isNotEmpty || dob.value.isNotEmpty)) {
      autoSelectSign();
    }
  }

  Future<void> pickProfilePhoto() async {
    await Get.bottomSheet<void>(
      Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.grey,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Get.back<void>(),
                    ),
                    Text(LK.profilePicture.tr, style: AppTextStyles.titleMedium),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        removePhoto();
                        Get.back<void>();
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(LK.camera.tr),
                onTap: () => _pickAndCropImage(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(LK.gallery.tr),
                onTap: () => _pickAndCropImage(ImageSource.gallery),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _pickAndCropImage(ImageSource source) async {
    Get.back<void>();
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      await _cropImage(pickedFile.path);
    }
  }

  Future<void> _cropImage(String path) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: path,
      compressQuality: AppEnvironment.I.imageQuality,
      maxHeight: 800,
      maxWidth: 800,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: LK.cropProfilePhoto.tr,
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: AppColors.white,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: true,
        ),
        IOSUiSettings(title: LK.cropProfilePhoto.tr),
      ],
    );

    if (croppedFile != null) {
      uploadProgress.value = 0.1;
      profileImage.value = File(croppedFile.path);
      isPhotoRemoved.value = false;
      uploadProgress.value = 1.0;
      Future<void>.delayed(
        Duration(milliseconds: 500),
        () => uploadProgress.value = 0.0,
      );
    }
  }

  Future<void> fetchNativePlaces({int? samajId}) async {
    try {
      final tokenManager = Get.isRegistered<TokenManager>()
          ? Get.find<TokenManager>()
          : null;
      final effectiveSamajId = samajId ?? tokenManager?.samajId ?? 10083;
      final apiClient = Get.find<ApiClient>();
      final response = await apiClient.get(
        ApiEndpoints.nativePlaceDropdown,
        queryParameters: {'samajId': effectiveSamajId},
      );
      if (response.data != null) {
        final dynamic raw = response.data;
        final Map<String, dynamic> json = raw is Map<String, dynamic>
            ? raw
            : (raw is String
                  ? jsonDecode(raw) as Map<String, dynamic>
                  : <String, dynamic>{});
        final model = NativePlaceModel.fromJson(json);
        if (model.succeeded == true && model.data != null) {
          nativePlaces.assignAll(model.data!);
          nativePlaceList.clear();
          nativePlaceIdMap.clear();
          for (final item in model.data!) {
            final name = item.name?.trim() ?? '';
            final id = item.id;
            if (name.isNotEmpty && id != null) {
              if (!nativePlaceList.contains(name)) {
                nativePlaceList.add(name);
              }
              nativePlaceIdMap[name] = id;
            }
          }
        }
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'PersonalInfoController.fetchNativePlaces failed',
      );
    }
  }

  void removePhoto() {
    profileImage.value = null;
    isPhotoRemoved.value = true;
  }
}
