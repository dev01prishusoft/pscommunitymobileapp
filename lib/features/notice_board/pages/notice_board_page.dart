import 'dart:io';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/notification_mobile_list_model.dart'
    as list_model;
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/utils/debouncer.dart';
import 'package:pscommunitymobileapp/core/widgets/app_empty_state.dart';
import 'package:pscommunitymobileapp/core/widgets/app_error_state.dart';
import 'package:pscommunitymobileapp/core/widgets/app_primary_button.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import 'package:pscommunitymobileapp/core/widgets/cupertino_searchbar.dart';
import 'package:pscommunitymobileapp/core/widgets/custom_dropdown.dart';
import 'package:pscommunitymobileapp/features/home/controllers/home_controller.dart';
import 'package:pscommunitymobileapp/features/notice_board/controllers/notice_board_controller.dart';
import 'package:pscommunitymobileapp/features/notice_board/pages/create_notice_page.dart';
import 'package:pscommunitymobileapp/features/notice_board/pages/notice_channel_page.dart';

class NoticeBoardPage extends StatefulWidget {
  const NoticeBoardPage({super.key});

  @override
  State<NoticeBoardPage> createState() => _NoticeBoardPageState();
}

class _NoticeBoardPageState extends State<NoticeBoardPage>
    with WidgetsBindingObserver {
  late final NoticeBoardController _controller;
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final Debouncer _searchDebouncer = Debouncer(milliseconds: 450);
  bool _isSearchVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = Get.find<NoticeBoardController>();
    _controller.isBoardScreenOpen = true;
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _controller.fetchNotices(refresh: true);
    }
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    final currentScroll = _scrollCtrl.position.pixels;
    if (maxScroll - currentScroll <= 200) {
      _controller.loadMoreNotices();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.isBoardScreenOpen = false;
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _searchDebouncer.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime dt) {
    return NoticeBoardController.formatDateTime(context, dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sfBackground,
      appBar: AppBar(
        title: _isSearchVisible
            ? CupertinoSearchbar(
                controller: _searchCtrl,
                hintText: LK.notice_search_notices.tr,
                onChanged: (v) {
                  _searchDebouncer.run(() => _controller.setSearchQuery(v));
                },
                onTapSuffix: () {
                  _searchCtrl.clear();
                  _controller.setSearchQuery('');
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => _isSearchVisible = false);
                },
              )
            : Text(LK.notice_board.tr),
        actions: [
          Obx(() {
            final count = Get.isRegistered<HomeController>()
                ? Get.find<HomeController>().unreadNotificationCount.value
                : 0;
            return IconButton(
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Iconsax.notification_copy),
                  if (count > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: EdgeInsets.all(count > 9 ? 2.5.r : 3.5.r),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        constraints: BoxConstraints(
                          minWidth: 15.r,
                          minHeight: 15.r,
                        ),
                        child: Center(
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: TextStyle(
                              fontSize: 8.5.sp,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              onPressed: () {
                Get.to<void>(() => const NoticeChannelPage())?.then((_) {
                  if (Get.isRegistered<HomeController>()) {
                    Get.find<HomeController>().fetchUnreadNotificationCount();
                  }
                });
              },
            );
          }),
          if (!_isSearchVisible)
            IconButton(
              icon: const Icon(Iconsax.search_normal_copy),
              onPressed: () => setState(() => _isSearchVisible = true),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create_notice_fab',
        onPressed: () {
          Get.to<void>(() => const CreateNoticePage());
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Iconsax.add_copy),
        label: Text(LK.notice_create_notice.tr),
      ),
      body: Column(
        children: [
          _buildFiltersBar(),
          Expanded(
            child: Obx(() {
              if (_controller.isLoading.value && _controller.notices.isEmpty) {
                return Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                );
              }

              if (_controller.errorMessage.value.isNotEmpty &&
                  _controller.notices.isEmpty) {
                return AppErrorState(
                  errorMessage: _controller.errorMessage.value,
                  onRetry: _controller.refreshNotices,
                );
              }

              final items = _controller.notices;
              if (items.isEmpty) {
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _controller.refreshNotices,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(height: 120.h),
                      AppEmptyState(
                        icon: Iconsax.clipboard_text_copy,
                        title: LK.notice_no_notices_found.tr,
                        subtitle: LK.notice_empty_board_subtitle.tr,
                      ),
                    ],
                  ),
                );
              }

              final showLoader = _controller.isLoadingMore.value;
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _controller.refreshNotices,
                child: ListView.separated(
                  controller: _scrollCtrl,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 100.h),
                  itemCount: items.length + (showLoader ? 1 : 0),
                  separatorBuilder: (_, __) => SizedBox(height: 10.h),
                  itemBuilder: (context, index) {
                    if (index >= items.length) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        child: Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      );
                    }
                    return _buildNoticeCard(items[index]);
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersBar() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 0.h, 14.w, 10.h),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.grey.withValues(alpha: 0.18)),
        ),
      ),
      child: Obx(() {
        final selectedStatus = _controller.selectedStatus.value;
        final selectedTypeId =
            _controller.selectedNotificationTypeId.value ?? 0;
        final types = _controller.notificationTypes;
        return Row(
          children: [
            Expanded(
              child: CustomDropdown<String>(
                height: 45.h,
                label: LK.notice_status.tr,
                hint: LK.notice_all.tr,
                value: selectedStatus,
                enableSearch: false,
                items: [
                  DropdownMenuItem<String>(
                    value: 'all',
                    child: Text(
                      LK.notice_all.tr,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  DropdownMenuItem<String>(
                    value: 'sent',
                    child: Text(
                      LK.notice_published.tr,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  DropdownMenuItem<String>(
                    value: 'scheduled',
                    child: Text(
                      LK.notice_scheduled.tr,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) _controller.setStatusFilter(v);
                },
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: CustomDropdown<int>(
                height: 45.h,
                label: LK.notice_category.tr,
                hint: LK.notice_all_categories.tr,
                value: selectedTypeId,
                items: [
                  DropdownMenuItem<int>(
                    value: 0,
                    child: Text(
                      LK.notice_all_categories.tr,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  ...types
                      .where((t) => t.id != null)
                      .map(
                        (t) => DropdownMenuItem<int>(
                          value: t.id!,
                          child: Text(
                            t.name ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.black,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    _controller.setCategoryFilter(v == 0 ? null : v);
                  }
                },
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildNoticeCard(list_model.Notifications notice) {
    final typeColor = notice.typeColor;
    final isPublished = notice.isPublished;
    final statusColor = isPublished ? AppColors.success : AppColors.warning;
    final statusBg = isPublished
        ? AppColors.successLight
        : AppColors.warningLight;
    final images = notice.safeImagePaths;

    return InkWell(
      onTap: () => _showNoticeDetails(notice),
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.grey.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12.r),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 5.w, color: typeColor),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 8.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 6.h,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: typeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999.r),
                              ),
                              child: Text(
                                notice.typeName,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: typeColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(999.r),
                              ),
                              child: Text(
                                isPublished
                                    ? LK.notice_published.tr
                                    : LK.notice_scheduled.tr,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (images.isNotEmpty) ...[
                              _buildCardThumbnail(images),
                              SizedBox(width: 10.w),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    notice.safeTitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.titleSmall.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.black,
                                    ),
                                  ),
                                  if (notice.plainDescription.isNotEmpty) ...[
                                    SizedBox(height: 4.h),
                                    Text(
                                      notice.plainDescription,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.neutral,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        5.verticalSpace,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: notice.scheduleDateTimeParsed != null
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Iconsax.calendar_1_copy,
                                          size: 13.sp,
                                          color: AppColors.neutral,
                                        ),
                                        SizedBox(width: 4.w),
                                        Flexible(
                                          child: Text(
                                            _formatDateTime(
                                              notice.scheduleDateTimeParsed!,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                              color: AppColors.neutral,
                                              fontSize: 11.sp,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.done_all_rounded,
                                        size: 13.sp,
                                        color: AppColors.success,
                                      ),
                                      SizedBox(width: 4.w),
                                      Text(
                                        LK.notice_sent.tr,
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                          color: AppColors.success,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 10.5.sp,
                                        ),
                                      ),
                                    ],
                                  ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (notice.isScheduled) ...[
                                  TextButton.icon(
                                    onPressed: () =>
                                        _controller.sendNoticeNow(notice),
                                    icon: Icon(
                                      Icons.send_rounded,
                                      size: 14.sp,
                                      color: AppColors.primary,
                                    ),
                                    label: Text(
                                      LK.notice_send_now.tr,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 3.w,
                                        vertical: 4.h,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      Get.to<void>(
                                        () => CreateNoticePage(
                                          editingNotice: notice,
                                        ),
                                      );
                                    },
                                    icon: Icon(
                                      Iconsax.edit_2_copy,
                                      size: 18.sp,
                                      color: AppColors.neutral,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  IconButton(
                                    onPressed: () => _confirmDelete(notice),
                                    icon: Icon(
                                      Iconsax.trash_copy,
                                      size: 18.sp,
                                      color: AppColors.error,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ],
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

  Widget _buildCardThumbnail(List<String> images) {
    final src = images.first;
    final isRemote =
        src.startsWith('http://') ||
        src.startsWith('https://') ||
        src.startsWith('/uploads/') ||
        !File(src).existsSync();
    return Container(
      width: 80.r,
      height: 80.r,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.15)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9.r),
        child: isRemote
            ? CachedImg(url: src, fit: BoxFit.contain)
            : Image.file(File(src), fit: BoxFit.contain),
      ),
    );
  }

  void _showNoticeDetails(list_model.Notifications notice) {
    final typeColor = notice.typeColor;
    final isPublished = notice.isPublished;
    final images = notice.safeImagePaths;
    final pageSourceStr = (notice.pageSourceText ?? '').toString().trim();
    var currentImageIndex = 0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: 0.88.sh),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 10.h, 12.w, 10.h),
                      child: Column(
                        children: [
                          Container(
                            width: 40.w,
                            height: 4.h,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(2.r),
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 8.w,
                                  runSpacing: 6.h,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.w,
                                        vertical: 5.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: typeColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999.r,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 7.r,
                                            height: 7.r,
                                            decoration: BoxDecoration(
                                              color: typeColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          SizedBox(width: 6.w),
                                          Text(
                                            notice.typeName,
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                                  color: typeColor,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.w,
                                        vertical: 5.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isPublished
                                            ? AppColors.successLight
                                            : AppColors.warningLight,
                                        borderRadius: BorderRadius.circular(
                                          999.r,
                                        ),
                                      ),
                                      child: Text(
                                        isPublished
                                            ? LK.notice_published.tr
                                            : LK.notice_scheduled.tr,
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: isPublished
                                                  ? AppColors.success
                                                  : AppColors.warning,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                onTap: () => Navigator.of(ctx).pop(),
                                borderRadius: BorderRadius.circular(20.r),
                                child: Container(
                                  padding: EdgeInsets.all(6.r),
                                  decoration: BoxDecoration(
                                    color: AppColors.grey.shade100,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18.sp,
                                    color: AppColors.black,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: AppColors.grey.withValues(alpha: 0.16),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 20.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              notice.safeTitle,
                              style: AppTextStyles.titleLarge.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.black,
                                height: 1.3,
                              ),
                            ),
                            SizedBox(height: 12.h),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(12.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildDetailMetaRow(
                                    icon: Iconsax.calendar_1_copy,
                                    label: isPublished
                                        ? LK.notice_published_on.tr
                                        : LK.notice_scheduled_for.tr,
                                    value: _formatDateTime(notice.displayDate),
                                  ),
                                  SizedBox(height: 8.h),
                                  _buildDetailMetaRow(
                                    icon: Iconsax.people_copy,
                                    label: LK.notice_audience.tr,
                                    value: notice.groupName,
                                  ),
                                  if (pageSourceStr.isNotEmpty) ...[
                                    SizedBox(height: 8.h),
                                    _buildDetailMetaRow(
                                      icon: Iconsax.link_1_copy,
                                      label: LK.notice_page_source.tr,
                                      value: pageSourceStr,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (images.isNotEmpty) ...[
                              SizedBox(height: 14.h),
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(10.w),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14.r),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    if (images.length == 1)
                                      GestureDetector(
                                        onTap: () => Get.to(
                                          () => NoticeImagePreviewPage(
                                            images: images,
                                            initialIndex: 0,
                                          ),
                                        ),
                                        child: Stack(
                                          alignment: Alignment.topRight,
                                          children: [
                                            Center(
                                              child: _buildNoticeImageBox(
                                                images.first,
                                                maxHeight: 220.h,
                                              ),
                                            ),
                                            _buildZoomBadge(),
                                          ],
                                        ),
                                      )
                                    else ...[
                                      Stack(
                                        alignment: Alignment.topRight,
                                        children: [
                                          CarouselSlider.builder(
                                            itemCount: images.length,
                                            options: CarouselOptions(
                                              height: 210.h,
                                              viewportFraction: 1.0,
                                              autoPlay: false,
                                              enableInfiniteScroll: false,
                                              onPageChanged: (index, _) =>
                                                  setSheetState(
                                                    () => currentImageIndex =
                                                        index,
                                                  ),
                                            ),
                                            itemBuilder: (_, idx, __) => Center(
                                              child: GestureDetector(
                                                onTap: () => Get.to(
                                                  () => NoticeImagePreviewPage(
                                                    images: images,
                                                    initialIndex: idx,
                                                  ),
                                                ),
                                                child: _buildNoticeImageBox(
                                                  images[idx],
                                                  maxHeight: 210.h,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            margin: EdgeInsets.all(6.r),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 8.w,
                                              vertical: 3.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: 0.65,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12.r),
                                            ),
                                            child: Text(
                                              '${currentImageIndex + 1}/${images.length}',
                                              style: AppTextStyles.labelSmall
                                                  .copyWith(
                                                    color: Colors.white,
                                                    fontSize: 10.5.sp,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 8.h),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: List.generate(
                                          images.length,
                                          (idx) => Container(
                                            width: currentImageIndex == idx
                                                ? 14.w
                                                : 6.r,
                                            height: 6.r,
                                            margin: EdgeInsets.symmetric(
                                              horizontal: 2.5.w,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(4.r),
                                              color: currentImageIndex == idx
                                                  ? AppColors.primary
                                                  : AppColors.grey.withValues(
                                                      alpha: 0.35,
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            SizedBox(height: 16.h),
                            Text(
                              LK.notice_details.tr,
                              style: AppTextStyles.labelMedium.copyWith(
                                color: AppColors.neutral,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(14.w),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: HtmlWidget(
                                notice.safeDescription,
                                textStyle: AppTextStyles.bodyMedium.copyWith(
                                  height: 1.55,
                                  color: AppColors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (notice.isScheduled) ...[
                      Divider(
                        height: 1,
                        color: AppColors.grey.withValues(alpha: 0.16),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                  Get.to<void>(
                                    () =>
                                        CreateNoticePage(editingNotice: notice),
                                  );
                                },
                                icon: const Icon(Iconsax.edit_2_copy, size: 17),
                                label: Text(LK.notice_edit.tr),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: BorderSide(color: AppColors.primary),
                                  padding: EdgeInsets.symmetric(vertical: 12.h),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                  _controller.sendNoticeNow(notice);
                                },
                                icon: const Icon(Icons.send_rounded, size: 17),
                                label: Text(LK.notice_send_now.tr),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: EdgeInsets.symmetric(vertical: 12.h),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailMetaRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 15.sp, color: AppColors.primary),
        SizedBox(width: 8.w),
        Text(
          '$label: ',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.neutral,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildZoomBadge() {
    return Container(
      margin: EdgeInsets.all(6.r),
      padding: EdgeInsets.all(5.r),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.zoom_out_map_rounded, color: Colors.white, size: 14.sp),
    );
  }

  void _confirmDelete(list_model.Notifications notice) {
    Get.dialog<void>(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        elevation: 6,
        backgroundColor: AppColors.white,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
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
                LK.notice_delete_title.tr,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.black,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10.h),
              Text(
                LK.notice_delete_confirm.trParams({'title': notice.safeTitle}),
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
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        side: BorderSide(
                          color: AppColors.grey.withValues(alpha: 0.3),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        LK.notice_cancel.tr,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: AppColors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: AppPrimaryButton(
                      text: LK.notice_delete.tr,
                      height: 48.h,
                      color: AppColors.red,
                      onPressed: () {
                        Get.back<void>();
                        _controller.deleteNotice(notice.id);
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
  }

  Widget _buildNoticeImageBox(String src, {double? maxHeight}) {
    final isRemote =
        src.startsWith('http://') ||
        src.startsWith('https://') ||
        src.startsWith('/uploads/') ||
        !File(src).existsSync();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight ?? 260.h),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: isRemote
            ? CachedImg(url: src, fit: BoxFit.contain)
            : Image.file(File(src), fit: BoxFit.contain),
      ),
    );
  }
}
