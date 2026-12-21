import 'dart:io';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/widgets/app_primary_button.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import 'package:pscommunitymobileapp/features/notice_board/controllers/notice_board_controller.dart';

class NoticePreviewPage extends StatefulWidget {
  const NoticePreviewPage({
    super.key,
    required this.typeName,
    required this.typeColor,
    required this.title,
    required this.descriptionHtml,
    required this.audienceName,
    required this.when,
    required this.publishAt,
    required this.images,
    required this.pageSource,
    required this.onPublish,
    this.isEdit = false,
  });

  final String typeName;
  final Color typeColor;
  final String title;
  final String descriptionHtml;
  final String audienceName;
  final String when;
  final DateTime publishAt;
  final List<String> images;
  final String pageSource;
  final Future<void> Function() onPublish;
  final bool isEdit;

  @override
  State<NoticePreviewPage> createState() => _NoticePreviewPageState();
}

class _NoticePreviewPageState extends State<NoticePreviewPage> {
  int _currentImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NoticeBoardController>();
    final isScheduled = widget.when == 'schedule';
    final publishLabel = widget.isEdit
        ? (isScheduled
            ? LK.notice_update_scheduled.tr
            : LK.notice_publish_now.tr)
        : (isScheduled
            ? LK.notice_schedule_and_publish.tr
            : LK.notice_publish.tr);

    return Scaffold(
      backgroundColor: AppColors.sfBackground,
      appBar: AppBar(
        title: Text(LK.notice_preview_title.tr),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 5.h,
                  width: double.infinity,
                  color: widget.typeColor,
                ),
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 6.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: widget.typeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999.r),
                            ),
                            child: Text(
                              widget.typeName,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: widget.typeColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: isScheduled
                                  ? AppColors.warningLight
                                  : AppColors.successLight,
                              borderRadius: BorderRadius.circular(999.r),
                            ),
                            child: Text(
                              isScheduled
                                  ? LK.notice_scheduled.tr
                                  : LK.notice_publish_immediately.tr,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: isScheduled
                                    ? AppColors.warning
                                    : AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        NoticeBoardController.formatDateTime(
                          context,
                          widget.publishAt,
                        ),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.neutral,
                        ),
                      ),
                      if (widget.images.isNotEmpty) ...[
                        SizedBox(height: 12.h),
                        if (widget.images.length == 1)
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10.r),
                              child: _buildPreviewImage(widget.images.first),
                            ),
                          )
                        else
                          Column(
                            children: [
                              CarouselSlider.builder(
                                itemCount: widget.images.length,
                                options: CarouselOptions(
                                  viewportFraction: 1.0,
                                  autoPlay: true,
                                  autoPlayInterval: const Duration(seconds: 3),
                                  enableInfiniteScroll: true,
                                  onPageChanged: (index, _) {
                                    if (mounted) {
                                      setState(
                                        () => _currentImageIndex = index,
                                      );
                                    }
                                  },
                                ),
                                itemBuilder: (_, idx, __) => _buildPreviewImage(widget.images[idx]),
                              ),
                              SizedBox(height: 8.h),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  widget.images.length,
                                  (idx) => Container(
                                    width: _currentImageIndex == idx ? 16.w : 6.w,
                                    height: 6.h,
                                    margin: EdgeInsets.symmetric(
                                      horizontal: 3.w,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _currentImageIndex == idx
                                          ? AppColors.primary
                                          : Colors.grey.shade300,
                                      borderRadius: BorderRadius.circular(4.r),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                      SizedBox(height: 12.h),
                      Text(
                        widget.title,
                        style: AppTextStyles.headlineSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.black,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      HtmlWidget(
                        widget.descriptionHtml,
                        textStyle: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.black,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: AppColors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48.h,
                  child: OutlinedButton(
                    onPressed: () => Get.back<void>(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary, width: 1.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      LK.notice_edit.tr,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              AppSpacing.hM,
              Expanded(
                flex: 2,
                child: Obx(
                  () => AppPrimaryButton(
                    text: publishLabel,
                    height: 48.h,
                    isLoading: controller.isSubmitting.value,
                    onPressed: controller.isSubmitting.value
                        ? null
                        : widget.onPublish,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewImage(String src) {
    final isRemote = src.startsWith('http://') ||
        src.startsWith('https://') ||
        src.startsWith('/uploads/') ||
        !File(src).existsSync();
    if (isRemote) {
      return CachedImg(
        url: src,
        fit: BoxFit.contain,
      );
    }
    return Image.file(
      File(src),
      fit: BoxFit.contain,
    );
  }
}
