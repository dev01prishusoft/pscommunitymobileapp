import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/datewise_wadi_booking_demol.dart'
    as day_model;
import 'package:pscommunitymobileapp/core/models/monthly_wadibooking_calendar_model.dart'
    as monthly_model;
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/features/wadi_booking/controllers/wadi_booking_controller.dart';

class WadiBookingCalendarPage extends StatefulWidget {
  const WadiBookingCalendarPage({super.key});

  @override
  State<WadiBookingCalendarPage> createState() =>
      _WadiBookingCalendarPageState();
}

class _WadiBookingCalendarPageState extends State<WadiBookingCalendarPage> {
  late final WadiBookingController _controller;

  static const List<String> _weekdayKeys = [
    LK.sun,
    LK.mon,
    LK.tue,
    LK.wed,
    LK.thu,
    LK.fri,
    LK.sat,
  ];

  @override
  void initState() {
    super.initState();
    _controller = Get.find<WadiBookingController>();
    if (!_controller.isWadiDropdownLoading.value) {
      _controller.fetchSamajWadiDropdown(force: true);
    }
    if (!_controller.isMonthlyLoading.value) {
      _controller.fetchMonthlyAvailability();
    }
    if (!_controller.isDayBookingsLoading.value) {
      _controller.fetchDateWiseBookings();
    }
  }

  Color _dotColorForEntry(monthly_model.CalendarData entry) {
    final rawStatus = entry.status?.trim() ?? '';
    if (rawStatus.isNotEmpty) {
      return _resolveBookingStatus(rawStatus).color;
    }
    final st = WadiBookingController.statusOfEntry(entry);
    return switch (st) {
      CalendarAvailabilityStatus.fullyBooked => _resolveBookingStatus(
        'Confirmed',
      ).color,
      CalendarAvailabilityStatus.partiallyBooked => _resolveBookingStatus(
        'Pending',
      ).color,
      CalendarAvailabilityStatus.available => AppColors.success,
      CalendarAvailabilityStatus.none => AppColors.neutral,
    };
  }

  int _statusDotPriority(String? rawStatus) {
    final lower = (rawStatus ?? '').trim().toLowerCase();
    if (lower.contains('confirm')) return 0;
    if (lower.contains('approv')) return 1;
    if (lower.contains('pending')) return 2;
    if (lower.contains('complet')) return 3;
    if (lower.contains('cancel')) return 4;
    if (lower.contains('reject')) return 5;
    return 6;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sfBackground,
      appBar: AppBar(
        title: Text(LK.wadiBooking.tr),
        actions: [
          TextButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              _controller.jumpToToday();
            },
            icon: Icon(
              Iconsax.calendar_1_copy,
              size: 16.sp,
              color: AppColors.primary,
            ),
            label: Text(
              LK.today.tr,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _controller.refreshAll,
        child: Obx(() {
          final isDayLoading = _controller.isDayBookingsLoading.value;
          final dayError = _controller.dayBookingsError.value;
          final bookings = _controller.selectedDateBookings;
          final summary = _controller.selectedDateSummary.value;
          final totalCount = summary?.totalBookings ?? bookings.length;

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCalendarCard(),
                      SizedBox(height: 14.h),
                      _buildSelectedDateHeader(
                        count: totalCount,
                        isLoading: isDayLoading,
                      ),
                      SizedBox(height: 10.h),
                    ],
                  ),
                ),
              ),
              if (isDayLoading)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                  sliver: SliverList.separated(
                    itemCount: 2,
                    separatorBuilder: (_, __) => SizedBox(height: 12.h),
                    itemBuilder: (_, __) => const _BookingSkeletonCard(),
                  ),
                )
              else if (dayError.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                    child: _buildDayErrorCard(dayError),
                  ),
                )
              else if (bookings.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                    child: _buildEmptyDateCard(),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 28.h),
                  sliver: SliverList.separated(
                    itemCount: bookings.length,
                    separatorBuilder: (_, __) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) =>
                        _buildBookingCard(bookings[index]),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildWadiDropdown() {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(
            Iconsax.buildings_copy,
            size: 18.sp,
            color: AppColors.primary,
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Obx(() {
            final isLoading = _controller.isWadiDropdownLoading.value;
            final error = _controller.wadiDropdownError.value;
            final wadis = _controller.wadiList;
            final selectedId = _controller.selectedWadiId.value;

            if (isLoading && wadis.isEmpty) {
              return Row(
                children: [
                  SizedBox(
                    width: 16.w,
                    height: 16.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      LK.wadiBooking.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.neutral,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              );
            }

            if (error.isNotEmpty && wadis.isEmpty) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      error,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        _controller.fetchSamajWadiDropdown(force: true),
                    icon: Icon(
                      Icons.refresh_rounded,
                      size: 18.sp,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              );
            }

            final options = <({int? id, String name})>[
              (id: null, name: LK.allWadi.tr),
              ...wadis
                  .where((w) => w.wadiId != null)
                  .map(
                    (w) => (
                      id: w.wadiId,
                      name: (w.wadiName?.trim().isNotEmpty == true)
                          ? w.wadiName!.trim()
                          : '${LK.wadi.tr} #${w.wadiId}',
                    ),
                  ),
            ];
            final validSelectedId = options.any((o) => o.id == selectedId)
                ? selectedId
                : null;

            return DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                value: validSelectedId,
                isExpanded: true,
                isDense: true,
                dropdownColor: AppColors.white,
                borderRadius: BorderRadius.circular(14.r),
                elevation: 6,
                icon: Container(
                  decoration: BoxDecoration(
                    color: AppColors.sfBackground,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primary,
                    size: 20.sp,
                  ),
                ),
                selectedItemBuilder: (context) => options
                    .map(
                      (option) => Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          option.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                items: options.map((option) {
                  final isSelected = option.id == validSelectedId;
                  return DropdownMenuItem<int?>(
                    value: option.id,
                    child: Row(
                      children: [
                        Icon(
                          option.id == null
                              ? Icons.apps_rounded
                              : Iconsax.building_4_copy,
                          size: 16.sp,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.neutral,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            option.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  HapticFeedback.selectionClick();
                  _controller.selectWadi(val);
                },
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCalendarCard() {
    return Obx(() {
      final focusedMonth = _controller.focusedMonth.value;
      final selectedDate = _controller.selectedDate.value;
      final isMonthlyLoading = _controller.isMonthlyLoading.value;
      final monthlyError = _controller.monthlyError.value;
      // Subscribe Obx to map mutations, cached day bookings, and Wadi filter.
      _controller.monthlyAvailabilityMap.length;
      _controller.selectedWadiId.value;
      _controller.dayBookingsCacheByDate.length;
      final legendItems = _controller.bookingStatusList
          .map((item) {
            final color =
                WadiBookingController.parseHexColor(item.colorCode) ??
                AppColors.neutral;
            final label = WadiBookingController.localizedStatusLabel(item);
            return (color: color, label: label);
          })
          .where((item) => item.label.isNotEmpty)
          .toList();

      final firstDayOfMonth = DateTime(
        focusedMonth.year,
        focusedMonth.month,
        1,
      );
      final daysInMonth = DateUtils.getDaysInMonth(
        focusedMonth.year,
        focusedMonth.month,
      );
      final leadingEmptyCells = firstDayOfMonth.weekday % 7;
      final totalCells = ((leadingEmptyCells + daysInMonth + 6) ~/ 7) * 7;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      return Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildWadiDropdown(),
            SizedBox(height: 12.h),
            Divider(height: 1, color: AppColors.grey.withValues(alpha: 0.15)),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _MonthNavButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _controller.changeMonth(-1);
                  },
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('MMMM yyyy').format(focusedMonth),
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.black,
                      ),
                    ),
                    if (isMonthlyLoading) ...[
                      SizedBox(width: 8.w),
                      SizedBox(
                        width: 13.w,
                        height: 13.w,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
                _MonthNavButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _controller.changeMonth(1);
                  },
                ),
              ],
            ),
            if (monthlyError.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 15.sp,
                      color: AppColors.error,
                    ),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        monthlyError,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _controller.fetchMonthlyAvailability,
                      child: Text(
                        LK.retry.tr,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 14.h),
            Row(
              children: _weekdayKeys
                  .map(
                    (dayKey) => Expanded(
                      child: Center(
                        child: Text(
                          dayKey.tr,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: dayKey == LK.sun
                                ? AppColors.error
                                : AppColors.neutral,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            SizedBox(height: 8.h),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6.h,
                crossAxisSpacing: 4.w,
                childAspectRatio: 0.95,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                final dayNumber = index - leadingEmptyCells + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const SizedBox.shrink();
                }

                final cellDate = DateTime(
                  focusedMonth.year,
                  focusedMonth.month,
                  dayNumber,
                );
                final isSelected = cellDate == selectedDate;
                final isToday = cellDate == today;
                final entries = _controller.entriesForDate(cellDate);

                // Pick status-colored entries for the date; when multiple
                // bookings exist, the 1st sorted entry's color becomes the
                // full cell background color.
                final bookedEntries =
                    entries.where((e) {
                      final st = WadiBookingController.statusOfEntry(e);
                      final raw = (e.status ?? '').trim().toLowerCase();
                      final isStatusBooking =
                          raw.isNotEmpty &&
                          !raw.contains('available') &&
                          !raw.contains('free') &&
                          !raw.contains('open') &&
                          !raw.contains('unbooked');
                      return st == CalendarAvailabilityStatus.fullyBooked ||
                          st == CalendarAvailabilityStatus.partiallyBooked ||
                          isStatusBooking;
                    }).toList()..sort(
                      (a, b) => _statusDotPriority(
                        a.status,
                      ).compareTo(_statusDotPriority(b.status)),
                    );

                // Use cached day-wise bookings keyed by dateKey so selecting a
                // new date never briefly renders the previous date's bookings.
                final dateKey = WadiBookingController.formatApiDate(cellDate);
                final dayBookingsForDots =
                    _controller.dayBookingsCacheByDate[dateKey];
                final List<Color> dotColors;
                if (dayBookingsForDots != null &&
                    dayBookingsForDots.isNotEmpty) {
                  final sorted = dayBookingsForDots.toList()
                    ..sort(
                      (a, b) => _statusDotPriority(
                        a.status,
                      ).compareTo(_statusDotPriority(b.status)),
                    );
                  dotColors = sorted
                      .take(4)
                      .map((b) => _resolveBookingStatus(b.status).color)
                      .toList();
                } else {
                  dotColors = bookedEntries
                      .take(4)
                      .map(_dotColorForEntry)
                      .toList();
                }
                final hasBookings = dotColors.isNotEmpty;
                final Color cellBgColor = hasBookings
                    ? dotColors.first
                    : isSelected
                    ? AppColors.primary
                    : Colors.transparent;
                final bool hasColoredBg = hasBookings || isSelected;
                final Color dayTextColor = hasColoredBg
                    ? (cellBgColor.computeLuminance() > 0.55
                          ? AppColors.black
                          : AppColors.white)
                    : cellDate.weekday == DateTime.sunday
                    ? AppColors.error
                    : AppColors.black;

                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _controller.selectDate(cellDate);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: isSelected
                        ? EdgeInsets.all(2.2.w)
                        : EdgeInsets.zero,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.r),
                      gradient: isSelected
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.white,
                                AppColors.white.withValues(alpha: 0.45),
                                AppColors.white,
                              ],
                            )
                          : null,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color:
                                    (hasBookings
                                            ? dotColors.first
                                            : AppColors.primary)
                                        .withValues(alpha: 0.34),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                              BoxShadow(
                                color: AppColors.black.withValues(alpha: 0.12),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: cellBgColor,
                        borderRadius: BorderRadius.circular(
                          isSelected ? 10.r : 12.r,
                        ),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: hasBookings
                                    ? AppColors.white
                                    : AppColors.primary,
                                width: 1.4,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNumber',
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: isSelected || isToday || hasBookings
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: dayTextColor,
                            ),
                          ),
                          if (dotColors.length > 1) ...[
                            SizedBox(height: 3.h),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: dotColors.map((dotColor) {
                                return Container(
                                  width: 4.5.w,
                                  height: 4.5.w,
                                  margin: EdgeInsets.symmetric(
                                    horizontal: 1.0.w,
                                  ),
                                  decoration: BoxDecoration(
                                    color: dotColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.white,
                                      width: 0.7,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            if (legendItems.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Divider(height: 1, color: AppColors.grey.withValues(alpha: 0.14)),
              SizedBox(height: 8.h),
              _LegendMarquee(items: legendItems),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildSelectedDateHeader({
    required int count,
    required bool isLoading,
  }) {
    final selectedDate = _controller.selectedDate.value;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(
              Iconsax.calendar_2_copy,
              size: 18.sp,
              color: AppColors.primary,
            ),
            SizedBox(width: 8.w),
            Text(
              DateFormat('EEE, dd MMM yyyy').format(selectedDate),
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
          ],
        ),
        if (!isLoading)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: count > 0
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999.r),
            ),
            child: Text(
              count > 0
                  ? '$count ${count == 1 ? LK.booking.tr : LK.bookings.tr}'
                  : LK.available.tr,
              style: AppTextStyles.labelSmall.copyWith(
                color: count > 0 ? AppColors.primary : AppColors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDayErrorCard(String message) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 22.h),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 32.sp, color: AppColors.error),
          SizedBox(height: 10.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 12.h),
          ElevatedButton.icon(
            onPressed: _controller.fetchDateWiseBookings,
            icon: Icon(Icons.refresh_rounded, size: 17.sp),
            label: Text(LK.retry.tr),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDateCard() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_available_rounded,
              size: 28.sp,
              color: AppColors.success,
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            LK.noWadiBooking.tr,
            style: AppTextStyles.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
        ],
      ),
    );
  }

  ({Color color, String label, IconData icon}) _resolveBookingStatus(
    String? rawStatus,
  ) {
    final clean = (rawStatus ?? '').trim();
    final lower = clean.toLowerCase();
    final apiStatus = _controller.findBookingStatus(clean);
    final apiColor = apiStatus != null
        ? WadiBookingController.parseHexColor(apiStatus.colorCode)
        : null;
    final apiLabel = apiStatus != null
        ? WadiBookingController.localizedStatusLabel(apiStatus)
        : '';
    final resolvedLabel = apiLabel.isNotEmpty
        ? apiLabel
        : (clean.isNotEmpty ? clean : '');

    if (lower == 'completed' || lower.contains('complet')) {
      return (
        color: apiColor ?? AppColors.neutral,
        label: resolvedLabel.isNotEmpty ? resolvedLabel : 'Completed',
        icon: Icons.task_alt_rounded,
      );
    }
    if (lower == 'confirmed' || lower.contains('confirm')) {
      return (
        color: apiColor ?? AppColors.success,
        label: resolvedLabel.isNotEmpty ? resolvedLabel : 'Confirmed',
        icon: Icons.check_circle_rounded,
      );
    }
    if (lower == 'approved' || lower.contains('approv')) {
      return (
        color: apiColor ?? AppColors.info,
        label: resolvedLabel.isNotEmpty ? resolvedLabel : 'Approved',
        icon: Icons.verified_rounded,
      );
    }
    if (lower == 'cancelled' || lower.contains('cancel')) {
      return (
        color: apiColor ?? AppColors.error,
        label: resolvedLabel.isNotEmpty ? resolvedLabel : 'Cancelled',
        icon: Icons.cancel_rounded,
      );
    }
    if (lower == 'rejected' || lower.contains('reject')) {
      return (
        color: apiColor ?? AppColors.treeFemaleDark,
        label: resolvedLabel.isNotEmpty ? resolvedLabel : 'Rejected',
        icon: Icons.block_rounded,
      );
    }
    if (lower == 'pending' || lower.contains('pend')) {
      return (
        color: apiColor ?? AppColors.warning,
        label: resolvedLabel.isNotEmpty ? resolvedLabel : 'Pending',
        icon: Icons.schedule_rounded,
      );
    }
    return (
      color: apiColor ?? AppColors.warning,
      label: resolvedLabel.isNotEmpty ? resolvedLabel : 'Pending',
      icon: Icons.schedule_rounded,
    );
  }

  String _formatBookingDate(String? rawDate) {
    final parsed = WadiBookingController.parseBackendDate(rawDate);
    if (parsed != null) {
      return DateFormat('dd MMM yyyy').format(parsed);
    }
    final clean = (rawDate ?? '').trim();
    if (clean.isNotEmpty) return clean;
    return DateFormat('dd MMM yyyy').format(_controller.selectedDate.value);
  }

  String _resolveTimeSlot(day_model.Bookings booking) {
    final slot = booking.timeSlot?.trim() ?? '';
    if (slot.isNotEmpty) return slot;
    final start = booking.startTime?.trim() ?? '';
    final end = booking.endTime?.trim() ?? '';
    if (start.isNotEmpty && end.isNotEmpty) return '$start - $end';
    if (start.isNotEmpty) return start;
    return end;
  }

  Widget _buildBookingCard(day_model.Bookings booking) {
    final statusInfo = _resolveBookingStatus(booking.status);
    final statusColor = statusInfo.color;
    final occasion = (booking.occasion?.trim().isNotEmpty == true)
        ? booking.occasion!.trim()
        : (booking.wadiName?.trim().isNotEmpty == true
              ? booking.wadiName!.trim()
              : LK.wadiBooking.tr);
    final wadiName = booking.wadiName?.trim() ?? '';
    final timeSlot = _resolveTimeSlot(booking);
    final guestCount = booking.guestCount ?? 0;
    final bookedBy = booking.bookedBy?.trim() ?? '';
    final contactNumber = booking.contactNumber?.trim() ?? '';
    final notes = booking.notes?.trim() ?? '';
    final formattedDate = _formatBookingDate(booking.bookingDate);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: AppColors.grey.withValues(alpha: 0.16),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.07),
                border: Border(
                  bottom: BorderSide(
                    color: statusColor.withValues(alpha: 0.12),
                  ),
                ),
              ),
              child: Row(
                children: [
                  if (wadiName.isNotEmpty) ...[
                    Expanded(
                      child: Text(
                        wadiName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    5.horizontalSpace,
                  ],
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusInfo.icon, size: 13.sp, color: statusColor),
                        SizedBox(width: 4.w),
                        Text(
                          statusInfo.label,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Name & Mobile Number with User Icon
                  if (bookedBy.isNotEmpty || contactNumber.isNotEmpty) ...[
                    Row(
                      children: [
                        Container(
                          width: 38.w,
                          height: 38.w,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Iconsax.user_copy,
                            size: 18.sp,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(width: 11.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (bookedBy.isNotEmpty)
                                Text(
                                  bookedBy,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleSmall.copyWith(
                                    fontSize: 14.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.black,
                                  ),
                                ),
                              if (contactNumber.isNotEmpty) ...[
                                if (bookedBy.isNotEmpty) SizedBox(height: 2.h),
                                Row(
                                  children: [
                                    Icon(
                                      Iconsax.call_copy,
                                      size: 12.sp,
                                      color: AppColors.neutral,
                                    ),
                                    SizedBox(width: 4.w),
                                    Text(
                                      contactNumber,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.neutral,
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Divider(
                      height: 1,
                      thickness: 0.8,
                      color: AppColors.grey.withValues(alpha: 0.14),
                    ),
                    SizedBox(height: 11.h),
                  ],

                  // 2. Purpose / Occasion
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 3.w,
                        height: 16.h,
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(999.r),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          occasion,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleSmall.copyWith(
                            fontSize: 14.8.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.black,
                            letterSpacing: -0.15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 11.h),

                  // 3. Date, Time & Guests in a clean aligned metadata bar
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.sfBackground,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: AppColors.grey.withValues(alpha: 0.14),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Iconsax.calendar_1_copy,
                                    size: 13.5.sp,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 6.w),
                                  Text(
                                    formattedDate,
                                    style: AppTextStyles.labelMedium.copyWith(
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.black,
                                    ),
                                  ),
                                ],
                              ),
                              if (timeSlot.isNotEmpty) ...[
                                SizedBox(height: 4.h),
                                Row(
                                  children: [
                                    Icon(
                                      Iconsax.clock_copy,
                                      size: 13.5.sp,
                                      color: AppColors.neutral,
                                    ),
                                    SizedBox(width: 6.w),
                                    Flexible(
                                      child: Text(
                                        timeSlot,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.bodySmall.copyWith(
                                          fontSize: 11.8.sp,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.neutral,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (guestCount > 0) ...[
                          Container(
                            width: 1,
                            height: timeSlot.isNotEmpty ? 32.h : 22.h,
                            margin: EdgeInsets.symmetric(horizontal: 12.w),
                            color: AppColors.grey.withValues(alpha: 0.22),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9.w,
                              vertical: 5.h,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: EdgeInsets.all(4.5.w),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.09,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Iconsax.people_copy,
                                    size: 13.sp,
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$guestCount',
                                      style: AppTextStyles.labelLarge.copyWith(
                                        fontSize: 13.sp,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.black,
                                      ),
                                    ),
                                    2.verticalSpace,
                                    Text(
                                      guestCount == 1
                                          ? LK.guest.tr
                                          : LK.guests.tr,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        fontSize: 11.8.sp,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.neutral,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // 4. Note in double quotes (no background container)
                  if (notes.isNotEmpty) ...[
                    SizedBox(height: 11.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Iconsax.note_1_copy,
                          size: 14.sp,
                          color: AppColors.neutral,
                        ),
                        SizedBox(width: 7.w),
                        Expanded(
                          child: Text(
                            '"$notes"',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.neutral,
                              fontStyle: FontStyle.italic,
                              fontSize: 12.sp,
                              height: 1.38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.all(6.w),
        decoration: BoxDecoration(
          color: AppColors.sfBackground,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Icon(icon, size: 22.sp, color: AppColors.primary),
      ),
    );
  }
}

class _LegendMarquee extends StatefulWidget {
  const _LegendMarquee({required this.items});

  final List<({Color color, String label})> items;

  @override
  State<_LegendMarquee> createState() => _LegendMarqueeState();
}

class _LegendMarqueeState extends State<_LegendMarquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );
  final GlobalKey _rowKey = GlobalKey();
  double _singleWidth = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureAndStart());
    }
  }

  @override
  void didUpdateWidget(covariant _LegendMarquee oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items &&
        !MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureAndStart());
    }
  }

  void _measureAndStart() {
    if (!mounted) return;
    final ctx = _rowKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || box.size.width <= 0) return;

    if ((box.size.width - _singleWidth).abs() > 0.5) {
      setState(() => _singleWidth = box.size.width);
    }
    if (!_ctrl.isAnimating && !MediaQuery.disableAnimationsOf(context)) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _buildLegendStrip({Key? key}) {
    return Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: widget.items
          .map(
            (item) => Padding(
              padding: EdgeInsets.only(right: 18.w),
              child: _LegendItem(color: item.color, label: item.label),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: _buildLegendStrip(),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _ctrl.stop(),
      onTapUp: (_) {
        if (mounted && _singleWidth > 0) _ctrl.repeat();
      },
      onTapCancel: () {
        if (mounted && _singleWidth > 0) _ctrl.repeat();
      },
      child: SizedBox(
        height: 18.h,
        width: double.infinity,
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Colors.transparent,
              Colors.white,
              Colors.white,
              Colors.transparent,
            ],
            stops: [0.0, 0.06, 0.94, 1.0],
          ).createShader(bounds),
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: 0,
              maxWidth: double.infinity,
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, child) {
                  final dx = _singleWidth > 0
                      ? -(_ctrl.value * _singleWidth)
                      : 0.0;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildLegendStrip(key: _rowKey),
                    _buildLegendStrip(),
                    _buildLegendStrip(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.w,
          height: 8.w,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6.w),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.neutral,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _BookingSkeletonCard extends StatelessWidget {
  const _BookingSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 16.h,
                width: 64.w,
                decoration: BoxDecoration(
                  color: AppColors.grey.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6.r),
                ),
              ),
              Container(
                height: 20.h,
                width: 82.w,
                decoration: BoxDecoration(
                  color: AppColors.grey.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Container(
            height: 15.h,
            width: 190.w,
            decoration: BoxDecoration(
              color: AppColors.grey.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6.r),
            ),
          ),
          SizedBox(height: 8.h),
          Container(
            height: 12.h,
            width: 140.w,
            decoration: BoxDecoration(
              color: AppColors.grey.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6.r),
            ),
          ),
          SizedBox(height: 14.h),
          Container(
            height: 44.h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
        ],
      ),
    );
  }
}
