import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_dropdown.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_text_field.dart';
import 'package:pscommunitymobileapp/features/member/controllers/profile_form_controller.dart';

/// Reusable cascading State -> District -> Taluka -> Area dropdown chain
/// for parent location fields (e.g., Father's details for married females).
class ParentLocationCascadeFields extends StatelessWidget {
  const ParentLocationCascadeFields({
    super.key,
    required this.controller,
    required this.stateValue,
    required this.districtValue,
    required this.talukaValue,
    required this.areaValue,
    required this.stateLabel,
    required this.districtLabel,
    required this.talukaLabel,
    required this.areaLabel,
    required this.stateStatusKey,
    required this.districtStatusKey,
    required this.talukaStatusKey,
    required this.areaStatusKey,
    this.isRequired = false,
    this.stateRequiredMessage,
    this.districtRequiredMessage,
    this.talukaRequiredMessage,
    this.areaRequiredMessage,
  });

  final ProfileFormController controller;
  final RxString stateValue;
  final RxString districtValue;
  final RxString talukaValue;
  final RxString areaValue;
  final String stateLabel;
  final String districtLabel;
  final String talukaLabel;
  final String areaLabel;
  final String stateStatusKey;
  final String districtStatusKey;
  final String talukaStatusKey;
  final String areaStatusKey;
  final bool isRequired;
  final String? stateRequiredMessage;
  final String? districtRequiredMessage;
  final String? talukaRequiredMessage;
  final String? areaRequiredMessage;

  List<DropdownMenuItem<String>> _buildItems(List<String> items) {
    return items
        .map(
          (e) => DropdownMenuItem<String>(
            value: e,
            child: Text(
              e,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        )
        .toList();
  }

  List<String> _withSelectedFallback(List<String> items, String selected) {
    if (selected.isNotEmpty && !items.contains(selected)) {
      return [selected, ...items];
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          final stateList = _withSelectedFallback(
            controller.workStateList,
            stateValue.value,
          );
          return AppFormDropdown<String>(
            value: stateValue.value.isNotEmpty ? stateValue.value : null,
            items: _buildItems(stateList),
            isRequired: isRequired,
            requiredErrorMessage: stateRequiredMessage,
            onChanged: (v) {
              if (v != null) {
                stateValue.value = v;
                districtValue.value = '';
                talukaValue.value = '';
                areaValue.value = '';
                controller.getAddressDistricts(v);
              }
            },
            label: stateLabel,
            updateStatus: controller.getUpdateStatus(
              stateStatusKey,
              idMap: controller.workInfo.globalStateIdMap,
            ),
          );
        }),
        AppSpacing.vM,
        Obx(() {
          final districtList = _withSelectedFallback(
            controller.getAddressDistricts(stateValue.value),
            districtValue.value,
          );
          return AppFormDropdown<String>(
            value: districtList.contains(districtValue.value)
                ? districtValue.value
                : null,
            items: _buildItems(districtList),
            isRequired: isRequired,
            requiredErrorMessage: districtRequiredMessage,
            onChanged: (v) {
              if (v != null) {
                districtValue.value = v;
                talukaValue.value = '';
                areaValue.value = '';
                controller.getAddressTalukas(v);
              }
            },
            label: districtLabel,
            updateStatus: controller.getUpdateStatus(
              districtStatusKey,
              idMap: controller.workInfo.globalDistrictIdMap,
            ),
          );
        }),
        AppSpacing.vM,
        Obx(() {
          final talukaList = _withSelectedFallback(
            controller.getAddressTalukas(districtValue.value),
            talukaValue.value,
          );
          return AppFormDropdown<String>(
            value: talukaValue.value.isNotEmpty &&
                    talukaList.contains(talukaValue.value)
                ? talukaValue.value
                : null,
            items: _buildItems(talukaList),
            isRequired: isRequired,
            requiredErrorMessage: talukaRequiredMessage,
            onChanged: (v) {
              if (v != null) {
                talukaValue.value = v;
                areaValue.value = '';
                controller.getAddressAreas(v);
              }
            },
            label: talukaLabel,
            updateStatus: controller.getUpdateStatus(
              talukaStatusKey,
              idMap: controller.workInfo.globalTalukaIdMap,
            ),
          );
        }),
        AppSpacing.vM,
        Obx(() {
          final areaList = _withSelectedFallback(
            controller.getAddressAreas(talukaValue.value),
            areaValue.value,
          );
          return AppFormDropdown<String>(
            value:
                areaValue.value.isNotEmpty && areaList.contains(areaValue.value)
                    ? areaValue.value
                    : null,
            items: _buildItems(areaList),
            isRequired: isRequired,
            requiredErrorMessage: areaRequiredMessage,
            onChanged: (v) {
              if (v != null) {
                areaValue.value = v;
              }
            },
            label: areaLabel,
            updateStatus: controller.getUpdateStatus(
              areaStatusKey,
              idMap: controller.workInfo.globalAreaIdMap,
            ),
          );
        }),
      ],
    );
  }
}

/// Conditional Father's Details section shown only when
/// Gender == Female AND Marital Status == Married.
class MarriedFemaleFatherSection extends StatelessWidget {
  const MarriedFemaleFatherSection({
    super.key,
    required this.controller,
  });

  final ProfileFormController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.isMarriedFemale) {
        return const SizedBox.shrink();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSpacing.vM,
          AppFormTextField(
            controller: controller.fatherNameCtrl,
            label: LK.fatherName.tr,
            prefixIcon: const Icon(Icons.person_outline),
            maxLength: 100,
            isRequired: true,
            validator: (v) {
              if (!controller.isMarriedFemale) return null;
              if (v == null || v.trim().isEmpty) {
                return "Please enter Father's Name";
              }
              return null;
            },
            updateStatus: controller.getUpdateStatus('FatherName'),
          ),
          AppSpacing.vM,
          ParentLocationCascadeFields(
            controller: controller,
            stateValue: controller.personalInfo.fatherState,
            districtValue: controller.personalInfo.fatherDistrict,
            talukaValue: controller.personalInfo.fatherTaluka,
            areaValue: controller.personalInfo.fatherArea,
            stateLabel: LK.fathersState.tr,
            districtLabel: LK.fathersDistrict.tr,
            talukaLabel: LK.fathersTaluka.tr,
            areaLabel: LK.fathersArea.tr,
            stateStatusKey: 'FatherStateId',
            districtStatusKey: 'FatherDistrictId',
            talukaStatusKey: 'FatherTalukaId',
            areaStatusKey: 'FatherAreaId',
            isRequired: true,
            stateRequiredMessage: "Please select Father's State",
            districtRequiredMessage: "Please select Father's District",
            talukaRequiredMessage: "Please select Father's Taluka",
            areaRequiredMessage: "Please select Father's Area",
          ),
        ],
      );
    });
  }
}
