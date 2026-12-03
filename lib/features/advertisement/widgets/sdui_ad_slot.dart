import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/module_permission/models/app_module.dart';
import 'package:pscommunitymobileapp/core/module_permission/services/module_permission_service.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_service.dart';
import 'sdui_ad_renderer.dart';

/// Drop-in SDUI advertisement slot for any screen or section.
/// Usage: `const SduiAdSlot(placementCode: 'home-top')`
class SduiAdSlot extends StatefulWidget {
  final String placementCode;
  final int? adIndex;
  final int limit;
  final SduiAdPosition? targetPosition;

  const SduiAdSlot({
    super.key,
    required this.placementCode,
    this.adIndex,
    this.limit = 5,
    this.targetPosition,
  });

  @override
  State<SduiAdSlot> createState() => _SduiAdSlotState();
}

class _SduiAdSlotState extends State<SduiAdSlot> {
  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<SduiAdService>()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          SduiAdService.to.fetchAdsForPlacement(
            widget.placementCode,
            limit: widget.limit,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<SduiAdService>()) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      if (Get.isRegistered<ModulePermissionService>() &&
          !ModulePermissionService.to.isAccessible(AppModule.advertisement) &&
          !SduiAdService.to.isPreviewActive(widget.placementCode)) {
        return const SizedBox.shrink();
      }

      final rawAds = SduiAdService.to.getAdsForPlacement(widget.placementCode);
      final ads = widget.targetPosition == null
          ? rawAds
          : rawAds
              .where(
                (a) =>
                    a.displayPosition == widget.targetPosition ||
                    a.displayPosition == SduiAdPosition.any,
              )
              .toList();
      if (ads.isEmpty) {
        return const SizedBox.shrink();
      }

      final SduiAdModel ad = widget.adIndex != null
          ? ads[widget.adIndex! % ads.length]
          : ads.first;
      final isPreview = SduiAdService.to.isPreviewActive(widget.placementCode);
      if (!isPreview) {
        return SduiAdRenderer(ad: ad);
      }

      return Stack(
        children: [
          SduiAdRenderer(ad: ad),
          Positioned(
            top: 10.h,
            right: 18.w,
            child: GestureDetector(
              onTap: () =>
                  SduiAdService.to.clearPreviewOverride(widget.placementCode),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: Colors.deepOrange,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'PREVIEW',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(Icons.close, color: Colors.white, size: 11.sp),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}
