import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/features/wadi_booking/models/wadi_booking_model.dart';

class WadiBookingCalendarPage extends StatefulWidget {
  const WadiBookingCalendarPage({super.key});

  @override
  State<WadiBookingCalendarPage> createState() =>
      _WadiBookingCalendarPageState();
}

class _WadiBookingCalendarPageState extends State<WadiBookingCalendarPage> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  late final List<WadiBooking> _bookings;
  late final List<String> _wadiList;
  static const String _allWadis = 'All Wadis';
  String _selectedWadi = _allWadis;

  static const List<String> _weekdays = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month);
    _bookings = _buildSampleBookings(now);
    _wadiList = [_allWadis, ..._bookings.map((b) => b.wadiName).toSet()];
  }

  List<WadiBooking> _buildSampleBookings(DateTime now) {
    DateTime d(int monthOffset, int day) {
      final base = DateTime(now.year, now.month + monthOffset, 1);
      final maxDay = DateUtils.getDaysInMonth(base.year, base.month);
      return DateTime(base.year, base.month, day.clamp(1, maxDay));
    }

    return [
      WadiBooking(
        id: 'WB-101',
        wadiName: 'Shree Samaj Wadi - Main AC Hall',
        occasion: 'Ring Ceremony (Sagai)',
        bookedBy: 'Rameshbhai Pandya',
        contactNumber: '+91 98250 11223',
        date: DateTime(now.year, now.month, now.day),
        timeSlot: '09:00 AM - 02:30 PM',
        guestCount: 250,
        status: WadiBookingStatus.confirmed,
        notes: 'Stage decoration & sound system included.',
      ),
      WadiBooking(
        id: 'WB-102',
        wadiName: 'Shree Samaj Wadi - Dining Lawn',
        occasion: 'Satyanarayan Katha & Prasad',
        bookedBy: 'Kishorbhai Dave',
        contactNumber: '+91 98791 44556',
        date: DateTime(now.year, now.month, now.day),
        timeSlot: '05:00 PM - 09:30 PM',
        guestCount: 180,
        status: WadiBookingStatus.pending,
        notes: 'Awaiting kitchen utensil confirmation.',
      ),
      WadiBooking(
        id: 'WB-103',
        wadiName: 'Shree Samaj Wadi - Full Premises',
        occasion: 'Wedding Ceremony (Lagna)',
        bookedBy: 'Maheshbhai Joshi',
        contactNumber: '+91 99099 22334',
        date: d(0, 5),
        timeSlot: '07:00 AM - 11:00 PM',
        guestCount: 600,
        status: WadiBookingStatus.confirmed,
        notes: 'Full day booking with 4 guest rooms.',
      ),
      WadiBooking(
        id: 'WB-104',
        wadiName: 'Shree Samaj Wadi - Banquet Hall',
        occasion: 'Engagement & Dinner',
        bookedBy: 'Nileshbhai Trivedi',
        contactNumber: '+91 97240 55667',
        date: d(0, 11),
        timeSlot: '05:30 PM - 10:30 PM',
        guestCount: 300,
        status: WadiBookingStatus.confirmed,
      ),
      WadiBooking(
        id: 'WB-105',
        wadiName: 'Shree Samaj Wadi - Conference Room',
        occasion: 'Samaj Executive Committee Meet',
        bookedBy: 'Harshadbhai Shukla',
        contactNumber: '+91 98980 77889',
        date: d(0, 16),
        timeSlot: '10:00 AM - 01:00 PM',
        guestCount: 60,
        status: WadiBookingStatus.confirmed,
      ),
      WadiBooking(
        id: 'WB-106',
        wadiName: 'Shree Samaj Wadi - Main AC Hall',
        occasion: 'Reception Dinner',
        bookedBy: 'Prakashbhai Bhatt',
        contactNumber: '+91 98255 99001',
        date: d(0, 22),
        timeSlot: '06:00 PM - 11:00 PM',
        guestCount: 450,
        status: WadiBookingStatus.pending,
        notes: 'Advance token received; balance pending.',
      ),
      WadiBooking(
        id: 'WB-107',
        wadiName: 'Shree Samaj Wadi - Full Premises',
        occasion: 'Annual Samaj Snehmilan',
        bookedBy: 'Samaj Yuva Samiti',
        contactNumber: '+91 98240 33445',
        date: d(0, 28),
        timeSlot: '08:00 AM - 09:00 PM',
        guestCount: 800,
        status: WadiBookingStatus.confirmed,
        notes: 'Cultural program & community lunch.',
      ),
      WadiBooking(
        id: 'WB-108',
        wadiName: 'Shree Samaj Wadi - Main AC Hall',
        occasion: 'Janoi (Yagnopavit) Sanskar',
        bookedBy: 'Dineshbhai Raval',
        contactNumber: '+91 99250 66778',
        date: d(1, 4),
        timeSlot: '07:30 AM - 03:00 PM',
        guestCount: 350,
        status: WadiBookingStatus.confirmed,
      ),
      WadiBooking(
        id: 'WB-109',
        wadiName: 'Shree Samaj Wadi - Dining Lawn',
        occasion: 'Family Get-Together',
        bookedBy: 'Bhaveshbhai Mehta',
        contactNumber: '+91 98790 12345',
        date: d(1, 12),
        timeSlot: '06:00 PM - 10:00 PM',
        guestCount: 150,
        status: WadiBookingStatus.pending,
      ),
    ];
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  List<WadiBooking> _bookingsForDate(DateTime date) {
    final target = _dateOnly(date);
    return _bookings
        .where(
          (b) =>
              _dateOnly(b.date) == target &&
              (_selectedWadi == _allWadis || b.wadiName == _selectedWadi),
        )
        .toList();
  }

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDate = DateTime(now.year, now.month, now.day);
      _focusedMonth = DateTime(now.year, now.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedBookings = _bookingsForDate(_selectedDate);

    return Scaffold(
      backgroundColor: AppColors.sfBackground,
      appBar: AppBar(
        title: Text(LK.wadiBooking.tr),
        actions: [
          TextButton.icon(
            onPressed: _jumpToToday,
            icon: Icon(
              Iconsax.calendar_1_copy,
              size: 16.sp,
              color: AppColors.primary,
            ),
            label: Text(
              'Today',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCalendarCard(),
                  SizedBox(height: 8.h),
                  _buildLegendRow(),
                  SizedBox(height: 12.h),
                  _buildSelectedDateHeader(selectedBookings.length),
                  SizedBox(height: 10.h),
                ],
              ),
            ),
          ),
          if (selectedBookings.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: _buildEmptyDateCard(),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
              sliver: SliverList.separated(
                itemCount: selectedBookings.length,
                separatorBuilder: (_, __) => SizedBox(height: 12.h),
                itemBuilder: (context, index) =>
                    _buildBookingCard(selectedBookings[index]),
              ),
            ),
        ],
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
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedWadi,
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
              selectedItemBuilder: (context) => _wadiList
                  .map(
                    (wadi) => Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        wadi,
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
              items: _wadiList.map((wadi) {
                final isSelected = wadi == _selectedWadi;
                return DropdownMenuItem<String>(
                  value: wadi,
                  child: Row(
                    children: [
                      Icon(
                        wadi == _allWadis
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
                          wadi,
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
                if (val == null) return;
                setState(() {
                  _selectedWadi = val;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarCard() {
    final firstDayOfMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month,
      1,
    );
    final daysInMonth = DateUtils.getDaysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    // DateTime.weekday: Mon=1..Sun=7 -> Sunday=0..Saturday=6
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
                onTap: () => _changeMonth(-1),
              ),
              Text(
                DateFormat('MMMM yyyy').format(_focusedMonth),
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
              _MonthNavButton(
                icon: Icons.chevron_right_rounded,
                onTap: () => _changeMonth(1),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Row(
            children: _weekdays
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: day == 'Sun'
                              ? const Color(0xFFDC2626)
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
                _focusedMonth.year,
                _focusedMonth.month,
                dayNumber,
              );
              final isSelected = cellDate == _selectedDate;
              final isToday = cellDate == today;
              final dayBookings = _bookingsForDate(cellDate);
              final hasBookings = dayBookings.isNotEmpty;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedDate = cellDate;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : hasBookings
                        ? AppColors.primary.withValues(alpha: 0.06)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12.r),
                    border: isToday && !isSelected
                        ? Border.all(color: AppColors.primary, width: 1.4)
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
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
                          color: isSelected
                              ? AppColors.white
                              : cellDate.weekday == DateTime.sunday
                              ? const Color(0xFFDC2626)
                              : AppColors.black,
                        ),
                      ),
                      if (hasBookings) ...[
                        SizedBox(height: 3.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: dayBookings.take(3).map((b) {
                            final dotColor = isSelected
                                ? AppColors.white
                                : (b.status == WadiBookingStatus.confirmed
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFFD97706));
                            return Container(
                              width: 5.w,
                              height: 5.w,
                              margin: EdgeInsets.symmetric(horizontal: 1.5.w),
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _LegendItem(color: AppColors.primary, label: 'Selected'),
        const _LegendItem(color: Color(0xFF16A34A), label: 'Confirmed'),
        const _LegendItem(color: Color(0xFFD97706), label: 'Pending'),
      ],
    );
  }

  Widget _buildSelectedDateHeader(int count) {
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
              DateFormat('EEE, dd MMM yyyy').format(_selectedDate),
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
          ],
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: count > 0
                ? AppColors.primary.withValues(alpha: 0.1)
                : const Color(0xFF16A34A).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999.r),
          ),
          child: Text(
            count > 0
                ? '$count ${count == 1 ? 'Booking' : 'Bookings'}'
                : 'Available',
            style: AppTextStyles.labelSmall.copyWith(
              color: count > 0 ? AppColors.primary : const Color(0xFF16A34A),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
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
              color: const Color(0xFF16A34A).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_available_rounded,
              size: 28.sp,
              color: const Color(0xFF16A34A),
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            'No bookings on this date',
            style: AppTextStyles.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Wadi is available for booking on ${DateFormat('dd MMM yyyy').format(_selectedDate)}.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.neutral),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(WadiBooking booking) {
    final isConfirmed = booking.status == WadiBookingStatus.confirmed;
    final statusColor = isConfirmed
        ? const Color(0xFF16A34A)
        : const Color(0xFFD97706);
    final statusLabel = isConfirmed ? 'Confirmed' : 'Pending';
    final statusIcon = isConfirmed
        ? Icons.check_circle_rounded
        : Icons.schedule_rounded;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: statusColor.withValues(alpha: 0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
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
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(6.r),
                      border: Border.all(
                        color: AppColors.grey.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      '#${booking.id}',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.neutral,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5.sp,
                      ),
                    ),
                  ),
                  const Spacer(),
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
                        Icon(statusIcon, size: 13.sp, color: statusColor),
                        SizedBox(width: 4.w),
                        Text(
                          statusLabel,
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
              padding: EdgeInsets.all(14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.occasion,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(
                        Iconsax.location_copy,
                        size: 14.sp,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 5.w),
                      Expanded(
                        child: Text(
                          booking.wadiName,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Iconsax.clock_copy,
                              size: 14.sp,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              booking.timeSlot,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sfBackground,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: AppColors.grey.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Iconsax.people_copy,
                              size: 14.sp,
                              color: AppColors.black,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              '${booking.guestCount} Guests',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.black,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.sfBackground,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32.w,
                          height: 32.w,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Iconsax.user_copy,
                            size: 16.sp,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                booking.bookedBy,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.black,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Row(
                                children: [
                                  Icon(
                                    Iconsax.call_copy,
                                    size: 12.sp,
                                    color: AppColors.neutral,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    booking.contactNumber,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.neutral,
                                      fontSize: 11.5.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (booking.notes != null && booking.notes!.isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Iconsax.note_1_copy,
                            size: 14.sp,
                            color: statusColor,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              booking.notes!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.black.withValues(alpha: 0.78),
                                fontSize: 11.5.sp,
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
