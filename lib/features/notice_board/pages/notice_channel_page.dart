import 'dart:io';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pscommunitymobileapp/core/constants/app_environment.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/notification_mobile_list_model.dart'
    as list_model;
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/widgets/app_empty_state.dart';
import 'package:pscommunitymobileapp/core/widgets/app_error_state.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_text_field.dart';
import 'package:pscommunitymobileapp/core/widgets/app_primary_button.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import 'package:pscommunitymobileapp/core/widgets/custom_dropdown.dart';
import 'package:pscommunitymobileapp/features/notice_board/controllers/notice_board_controller.dart';

class NoticeChannelPage extends StatefulWidget {
  const NoticeChannelPage({super.key});

  @override
  State<NoticeChannelPage> createState() => _NoticeChannelPageState();
}

class _NoticeChannelPageState extends State<NoticeChannelPage>
    with WidgetsBindingObserver {
  late final NoticeBoardController _controller;
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  int? _sharingNoticeId;

  bool get _hasActiveFilter =>
      _controller.channelTypeFilterId.value != null ||
      _controller.channelSearchQuery.value.isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = Get.find<NoticeBoardController>();
    _controller.isChannelScreenOpen = true;
    _controller.resetChannelReadTracking();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.fetchChannelNotices(refresh: true);
    });
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    final currentScroll = _scrollCtrl.position.pixels;
    if (maxScroll - currentScroll <= 200) {
      _controller.loadMoreChannelNotices();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _controller.fetchChannelNotices(refresh: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.isChannelScreenOpen = false;
    _scrollCtrl.removeListener(_onScroll);
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _dayHeaderLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return LK.notice_today.tr;
    if (diff == 1) return LK.notice_yesterday.tr;
    return DateFormat('dd MMM yyyy').format(dt);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.alphaBlend(
        AppColors.primary.withValues(alpha: 0.08),
        Colors.white,
      ),
      appBar: AppBar(
        titleSpacing: 0,
        title: Obx(() {
          final count = _controller.channelTotalCount.value > 0
              ? _controller.channelTotalCount.value
              : _controller.channelNotices.length;
          return Row(
            children: [
              Container(
                width: 36.r,
                height: 36.r,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  Icons.campaign_rounded,
                  color: AppColors.primary,
                  size: 20.sp,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            LK.notice_channel_title.tr,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SizedBox(width: 5.w),
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF2563EB),
                          size: 16,
                        ),
                      ],
                    ),
                    Text(
                      LK.notice_broadcast_count.trParams({'count': '$count'}),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.neutral,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
        actions: [
          Obx(
            () => IconButton(
              onPressed: _openFilterDialog,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Iconsax.filter_copy),
                  if (_hasActiveFilter)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 8.r,
                        height: 8.r,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildChannelFooter(),
          Expanded(
            child: Obx(() {
              if (_controller.isChannelLoading.value &&
                  _controller.channelNotices.isEmpty) {
                return Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                );
              }

              if (_controller.channelErrorMessage.value.isNotEmpty &&
                  _controller.channelNotices.isEmpty) {
                return AppErrorState(
                  errorMessage: _controller.channelErrorMessage.value,
                  onRetry: () => _controller.fetchChannelNotices(refresh: true),
                );
              }

              final items = _controller.channelNotices;
              if (items.isEmpty) {
                return Center(
                  child: AppEmptyState(
                    icon: Iconsax.messages_3_copy,
                    title: LK.notice_no_notices_found.tr,
                    subtitle: _hasActiveFilter
                        ? LK.notice_channel_filter_empty_subtitle.tr
                        : LK.notice_channel_empty_subtitle.tr,
                  ),
                );
              }

              final showBottomItem =
                  _controller.isChannelLoadingMore.value ||
                  _controller.channelHasNextPage.value;
              return NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 200) {
                    _controller.loadMoreChannelNotices();
                  }
                  return false;
                },
                child: ListView.builder(
                  reverse: true,
                  controller: _scrollCtrl,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 16.h),
                  itemCount: items.length + (showBottomItem ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= items.length) {
                      if (_controller.isChannelLoadingMore.value) {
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
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        child: Center(
                          child: InkWell(
                            onTap: _controller.loadMoreChannelNotices,
                            borderRadius: BorderRadius.circular(16.r),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Text(
                                LK.notice_load_more.tr,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    final notice = items[index];
                    final pillDate = notice.sentDateTime ?? notice.displayDate;
                    final nextDate = index < items.length - 1
                        ? (items[index + 1].sentDateTime ??
                              items[index + 1].displayDate)
                        : null;
                    final showDateHeader =
                        index == items.length - 1 ||
                        !_isSameDay(nextDate!, pillDate);
                    return Column(
                      children: [
                        if (showDateHeader) _buildDatePill(pillDate),
                        _buildChatBubble(notice),
                      ],
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilterDialog() async {
    _searchCtrl.text = _controller.channelSearchQuery.value;
    var tempTypeId = _controller.channelTypeFilterId.value ?? 0;

    final result = await showDialog<({String query, int typeId})>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final types = _controller.notificationTypes;
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.symmetric(
                horizontal: 24.w,
                vertical: 24.h,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(
                    color: AppColors.grey.withValues(alpha: 0.15),
                    width: 1.w,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Iconsax.filter_search_copy,
                              color: AppColors.primary,
                              size: 20.sp,
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Text(
                              LK.notice_filter_notices.tr,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.black,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              FocusManager.instance.primaryFocus?.unfocus();
                              Navigator.of(dialogContext).pop();
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.grey.shade100,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 20.h),
                      AppFormTextField(
                        controller: _searchCtrl,
                        label: LK.notice_search.tr,
                        hint: LK.notice_search_hint.tr,
                        prefixIcon: Icon(
                          Iconsax.search_normal_copy,
                          size: 18.sp,
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setDialogState(() {});
                                },
                              )
                            : null,
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      SizedBox(height: 16.h),
                      CustomDropdown<int>(
                        label: LK.notice_category.tr,
                        hint: LK.notice_all_categories.tr,
                        value: tempTypeId,
                        items: [
                          DropdownMenuItem<int>(
                            value: 0,
                            child: Text(
                              LK.notice_all_categories.tr,
                              style: AppTextStyles.titleSmall.copyWith(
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
                                    style: AppTextStyles.titleSmall.copyWith(
                                      color: AppColors.black,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => tempTypeId = val);
                          }
                        },
                      ),
                      SizedBox(height: 24.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            Navigator.of(dialogContext).pop((
                              query: _searchCtrl.text.trim(),
                              typeId: tempTypeId,
                            ));
                          },
                          icon: const Icon(Icons.check_rounded, size: 20),
                          label: Text(LK.notice_apply_filters.tr),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            elevation: 0,
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            _searchCtrl.clear();
                            Navigator.of(
                              dialogContext,
                            ).pop((query: '', typeId: 0));
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.grey.shade700,
                            side: BorderSide(
                              color: AppColors.grey.shade400,
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                          ),
                          child: Text(
                            LK.notice_reset.tr,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ).paddingAll(24.w),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;
    _controller.applyChannelFilters(
      typeId: result.typeId == 0 ? null : result.typeId,
      search: result.query,
    );
  }

  Widget _buildDatePill(DateTime dt) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              AppColors.primary.withValues(alpha: 0.12),
              Colors.white,
            ),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            _dayHeaderLabel(dt),
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 11.sp,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatBubble(list_model.Notifications notice) {
    final typeColor = notice.typeColor;
    final showTypeAndShare =
        (notice.communityNoticeId ?? 0) != 0 &&
        (notice.notificationTypeId ?? 0) != 0;
    final timeStr = NoticeBoardController.formatDateTime(
      context,
      notice.displayDate,
    );
    final images = notice.safeImagePaths;
    final pageSourceVal = notice.pageSource?.toString().trim();
    final pageSourceTextVal = notice.pageSourceText?.toString().trim();
    final rawPageSource =
        (pageSourceVal != null &&
            pageSourceVal.isNotEmpty &&
            _canNavigateByPageSource(pageSourceVal))
        ? pageSourceVal
        : pageSourceTextVal;
    final canNavigate = _canNavigateByPageSource(rawPageSource);
    final deleteId = notice.memberNotificationId ?? 0;

    return Dismissible(
      key: ValueKey('channel_notice_${notice.memberNotificationId ?? notice.id}'),
      direction: DismissDirection.startToEnd,
      background: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
        ),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(Iconsax.trash_copy, color: AppColors.error, size: 20.sp),
            SizedBox(width: 8.w),
            Text(
              LK.notice_delete.tr,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        if (deleteId <= 0) return false;
        final confirmed = await _confirmDeleteChannelNotice(notice);
        if (!confirmed) return false;
        return _controller.deleteChannelNotice(deleteId);
      },
      child: Align(
        alignment: Alignment.centerLeft,
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: canNavigate
            ? () => _navigateByPageSource(rawPageSource)
            : null,
        child: Container(
          constraints: BoxConstraints(maxWidth: 0.88.sw),
          margin: EdgeInsets.only(bottom: 10.h),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(4.r),
              topRight: Radius.circular(16.r),
              bottomLeft: Radius.circular(16.r),
              bottomRight: Radius.circular(16.r),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(4.r),
              topRight: Radius.circular(16.r),
              bottomLeft: Radius.circular(16.r),
              bottomRight: Radius.circular(16.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 3.5.h,
                  width: double.infinity,
                  color: typeColor,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showTypeAndShare)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 2.h,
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
                                fontSize: 10.5.sp,
                              ),
                            ),
                          ),
                          20.horizontalSpace,
                          InkWell(
                            onTap: _sharingNoticeId == notice.id
                                ? null
                                : () => _shareNotice(notice),
                            borderRadius: BorderRadius.circular(8.r),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4.w,
                                vertical: 2.h,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_sharingNoticeId == notice.id)
                                    SizedBox(
                                      width: 14.r,
                                      height: 14.r,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              AppColors.primary,
                                            ),
                                      ),
                                    )
                                  else
                                    Icon(
                                      Icons.share_outlined,
                                      size: 15.sp,
                                      color: AppColors.primary,
                                    ),
                                  SizedBox(width: 4.w),
                                  Text(
                                        LK.notice_share.tr,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (images.isNotEmpty) ...[
                        SizedBox(height: 10.h),
                        if (images.length == 1)
                          Center(
                            child: GestureDetector(
                              onTap: () => _openFullImagePreview(images, 0),
                              child: _buildNoticeImageBox(images.first),
                            ),
                          )
                        else
                          _ManualNoticeCarousel(
                            images: images,
                            imageBuilder: _buildNoticeImageBox,
                            onImageTap: (idx) =>
                                _openFullImagePreview(images, idx),
                          ),
                      ],
                      SizedBox(height: 8.h),
                      Text(
                        notice.safeTitle,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.black,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      _ExpandableNoticeDescription(
                        key: ValueKey('desc_${notice.id}'),
                        htmlContent: notice.safeDescription,
                        plainText: notice.plainDescription,
                      ),
                      SizedBox(height: 8.h),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              timeStr,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.neutral,
                                fontSize: 10.5.sp,
                              ),
                            ),
                            SizedBox(width: 4.w),
                            Icon(
                              Icons.done_all_rounded,
                              size: 14.sp,
                              color: AppColors.primary,
                            ),
                          ],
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
    ),
    );
  }

  String _normalizePageKey(String? rawPageSource) {
    return (rawPageSource ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s_-]+'), '');
  }

  String? _resolveRouteByPageSource(String? rawPageSource) {
    switch (_normalizePageKey(rawPageSource)) {
      case 'family':
      case 'familyareas':
        return AppRouter.familyAreas;
      case 'familytree':
        return AppRouter.familyTree;
      case 'familymembers':
        return AppRouter.familyMembers;
      case 'findmember':
        return AppRouter.findMember;
      case 'committee':
      case 'committees':
        return AppRouter.committees;
      case 'payment':
      case 'payments':
        return AppRouter.payments;
      case 'paymenthistory':
        return AppRouter.paymentHistory;
      case 'makepayment':
        return AppRouter.makePayment;
      case 'occupationdirectory':
      case 'occupation':
        return AppRouter.occupationDirectory;
      case 'matrimonial':
      case 'marriage':
        return AppRouter.marriage;
      case 'shareapp':
      case 'share':
        return AppRouter.shareApp;
      case 'samaj':
      case 'samajprofile':
      case 'samajinfo':
      case 'bankdetails':
        return AppRouter.bankDetails;
      case 'support':
      case 'customersupport':
        return AppRouter.customerSupport;
      case 'event':
      case 'events':
        return AppRouter.events;
      case 'myevent':
      case 'myevents':
        return AppRouter.myEvents;
      case 'library':
      case 'librarycategories':
        return AppRouter.libraryCategories;
      case 'advertisement':
      case 'advertisements':
        return AppRouter.advertisementList;
      case 'samajsanstha':
      case 'samajsansthas':
        return AppRouter.samajSansthas;
      case 'editprofile':
      case 'profile':
        return AppRouter.editProfile;
      case 'addfamilymember':
      case 'addmember':
        return AppRouter.addFamilyMember;
      case 'addedmembers':
        return AppRouter.addedMembers;
      case 'home':
        return AppRouter.home;
      default:
        return null;
    }
  }

  bool _canNavigateByPageSource(String? rawPageSource) {
    return _resolveRouteByPageSource(rawPageSource) != null;
  }

  void _navigateByPageSource(String? rawPageSource) {
    final targetRoute = _resolveRouteByPageSource(rawPageSource);
    if (targetRoute != null) {
      if (Get.currentRoute == targetRoute) {
        return;
      }
      Get.toNamed<void>(targetRoute);
    }
  }

  Future<bool> _confirmDeleteChannelNotice(
    list_model.Notifications notice,
  ) async {
    final confirmed = await Get.dialog<bool>(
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
                      onPressed: () => Get.back<bool>(result: false),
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
                      onPressed: () => Get.back<bool>(result: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _shareNotice(list_model.Notifications notice) async {
    if (_sharingNoticeId != null) return;
    setState(() => _sharingNoticeId = notice.id);

    try {
      final parts = <String>[
        if (notice.typeName.trim().isNotEmpty) notice.typeName.trim(),
        notice.safeTitle.trim(),
        if (notice.plainDescription.isNotEmpty) '',
        if (notice.plainDescription.isNotEmpty) notice.plainDescription,
        '',
      ];
      final shareText = parts.join('\n');
      final xFiles = await _resolveShareImages(
        notice.id,
        notice.safeImagePaths,
      );

      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: notice.safeTitle.trim(),
          files: xFiles.isNotEmpty ? xFiles : null,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sharingNoticeId = null);
      }
    }
  }

  Future<List<XFile>> _resolveShareImages(
    int noticeId,
    List<String> imagePaths,
  ) async {
    if (imagePaths.isEmpty) return const [];
    final files = <XFile>[];
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 12),
        followRedirects: true,
      ),
    );

    for (var i = 0; i < imagePaths.length; i++) {
      final raw = imagePaths[i].trim();
      if (raw.isEmpty) continue;

      final isRemote =
          raw.startsWith('http://') ||
          raw.startsWith('https://') ||
          raw.startsWith('/uploads/') ||
          !File(raw).existsSync();

      if (!isRemote) {
        files.add(XFile(raw));
        continue;
      }

      var resolvedUrl = raw;
      if (!resolvedUrl.startsWith('http://') &&
          !resolvedUrl.startsWith('https://')) {
        try {
          final base = AppEnvironment.I.apiBaseUrl;
          final cleanBase = base.endsWith('/')
              ? base.substring(0, base.length - 1)
              : base;
          final cleanPath = resolvedUrl.startsWith('/')
              ? resolvedUrl
              : '/$resolvedUrl';
          resolvedUrl = '$cleanBase$cleanPath';
        } catch (_) {}
      }

      try {
        final response = await dio.get<List<int>>(
          resolvedUrl,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = response.data;
        if (bytes != null && bytes.isNotEmpty) {
          final extMatch = RegExp(
            r'\.(png|jpe?g|webp)(?:\?|$)',
            caseSensitive: false,
          ).firstMatch(resolvedUrl);
          final ext = extMatch?.group(1)?.toLowerCase() ?? 'jpg';
          final outFile = File(
            '${Directory.systemTemp.path}/share_notice_${noticeId}_$i.$ext',
          );
          await outFile.writeAsBytes(bytes, flush: true);
          files.add(XFile(outFile.path));
        }
      } catch (_) {}
    }

    return files;
  }

  void _openFullImagePreview(List<String> images, int initialIndex) {
    Get.to(
      () => NoticeImagePreviewPage(images: images, initialIndex: initialIndex),
    );
  }

  Widget _buildNoticeImageBox(String src, {double? maxHeight}) {
    final isRemote =
        src.startsWith('http://') ||
        src.startsWith('https://') ||
        src.startsWith('/uploads/') ||
        !File(src).existsSync();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight ?? 300.h),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: isRemote
            ? CachedImg(url: src, fit: BoxFit.contain)
            : Image.file(File(src), fit: BoxFit.contain),
      ),
    );
  }

  Widget _buildChannelFooter() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        border: Border(
          bottom: BorderSide(color: AppColors.grey.withValues(alpha: 0.2)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 15.sp,
            color: AppColors.neutral,
          ),
          SizedBox(width: 6.w),
          Text(
            LK.notice_only_admins_broadcast.tr,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.neutral,
              fontSize: 11.5.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableNoticeDescription extends StatefulWidget {
  const _ExpandableNoticeDescription({
    super.key,
    required this.htmlContent,
    required this.plainText,
  });

  final String htmlContent;
  final String plainText;

  @override
  State<_ExpandableNoticeDescription> createState() =>
      _ExpandableNoticeDescriptionState();
}

class _ExpandableNoticeDescriptionState
    extends State<_ExpandableNoticeDescription> {
  static const int _charLimit = 200;
  bool _isExpanded = false;

  String _truncatedPreview(String text) {
    if (text.length <= _charLimit) return text;
    var cut = text.substring(0, _charLimit);
    final lastSpace = cut.lastIndexOf(' ');
    if (lastSpace > _charLimit - 25) {
      cut = cut.substring(0, lastSpace);
    }
    return '${cut.trimRight()}...';
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = AppTextStyles.bodySmall.copyWith(
      color: const Color(0xFF334155),
      height: 1.45,
      fontSize: 13.sp,
    );

    final needsToggle = widget.plainText.length > _charLimit;
    if (!needsToggle) {
      return HtmlWidget(widget.htmlContent, textStyle: baseStyle);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: Alignment.topLeft,
          child: _isExpanded
              ? HtmlWidget(widget.htmlContent, textStyle: baseStyle)
              : Text(_truncatedPreview(widget.plainText), style: baseStyle),
        ),
        SizedBox(height: 4.h),
        InkWell(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          borderRadius: BorderRadius.circular(4.r),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 2.h),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _isExpanded ? LK.notice_show_less.tr : LK.notice_read_more.tr,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(width: 2.w),
                Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 16.sp,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ManualNoticeCarousel extends StatefulWidget {
  const _ManualNoticeCarousel({
    required this.images,
    required this.imageBuilder,
    this.onImageTap,
  });

  final List<String> images;
  final Widget Function(String src) imageBuilder;
  final void Function(int index)? onImageTap;

  @override
  State<_ManualNoticeCarousel> createState() => _ManualNoticeCarouselState();
}

class _ManualNoticeCarouselState extends State<_ManualNoticeCarousel> {
  int _current = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.topRight,
          children: [
            CarouselSlider.builder(
              itemCount: widget.images.length,
              options: CarouselOptions(
                height: 220.h,
                viewportFraction: 1.0,
                autoPlay: false,
                enableInfiniteScroll: false,
                onPageChanged: (index, _) => setState(() => _current = index),
              ),
              itemBuilder: (_, idx, __) => Center(
                child: GestureDetector(
                  onTap: () => widget.onImageTap?.call(idx),
                  child: widget.imageBuilder(widget.images[idx]),
                ),
              ),
            ),
            Positioned(
              top: 6.h,
              right: 6.w,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  '${_current + 1}/${widget.images.length}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: Colors.white,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            widget.images.length,
            (index) => Container(
              width: _current == index ? 14.w : 6.r,
              height: 6.r,
              margin: EdgeInsets.symmetric(horizontal: 2.5.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4.r),
                color: _current == index
                    ? AppColors.primary
                    : AppColors.grey.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class NoticeImagePreviewPage extends StatefulWidget {
  const NoticeImagePreviewPage({
    super.key,
    required this.images,
    this.initialIndex = 0,
  });

  final List<String> images;
  final int initialIndex;

  @override
  State<NoticeImagePreviewPage> createState() => _NoticeImagePreviewPageState();
}

class _NoticeImagePreviewPageState extends State<NoticeImagePreviewPage> {
  late final PageController _pageController;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex.clamp(0, widget.images.length - 1);
    _pageController = PageController(initialPage: _current);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: widget.images.length > 1
            ? Text(
                '${_current + 1} / ${widget.images.length}',
                style: AppTextStyles.titleSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              )
            : null,
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.images.length,
        onPageChanged: (index) => setState(() => _current = index),
        itemBuilder: (context, index) {
          final src = widget.images[index];
          final isRemote =
              src.startsWith('http://') ||
              src.startsWith('https://') ||
              src.startsWith('/uploads/') ||
              !File(src).existsSync();
          return Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: isRemote
                  ? CachedImg(
                      url: src,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                    )
                  : Image.file(
                      File(src),
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                    ),
            ),
          );
        },
      ),
    );
  }
}
