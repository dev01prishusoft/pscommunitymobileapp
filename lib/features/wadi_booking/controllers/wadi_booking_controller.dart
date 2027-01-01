import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pscommunitymobileapp/core/constants/failures.dart';
import 'package:pscommunitymobileapp/core/models/datewise_wadi_booking_demol.dart'
    as day_model;
import 'package:pscommunitymobileapp/core/models/monthly_wadibooking_calendar_model.dart'
    as monthly_model;
import 'package:pscommunitymobileapp/core/models/samaj_wadi_model.dart'
    as wadi_model;
import 'package:pscommunitymobileapp/core/models/wadi_booking_status_model.dart'
    as status_model;
import 'package:pscommunitymobileapp/core/utils/token_manager.dart';
import 'package:pscommunitymobileapp/features/wadi_booking/repositories/wadi_booking_repository.dart';

enum CalendarAvailabilityStatus {
  none,
  available,
  partiallyBooked,
  fullyBooked,
}

class WadiBookingController extends GetxController {
  WadiBookingController([WadiBookingRepository? repository])
    : _repository = repository ?? Get.find<WadiBookingRepository>();

  final WadiBookingRepository _repository;

  // Wadi dropdown state
  final RxList<wadi_model.Data> wadiList = <wadi_model.Data>[].obs;
  final RxnInt selectedWadiId = RxnInt();
  final RxBool isWadiDropdownLoading = false.obs;
  final RxString wadiDropdownError = ''.obs;

  // Calendar month & selected date state (initialized inline for hot-reload safety)
  final Rx<DateTime> focusedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  ).obs;
  final Rx<DateTime> selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  ).obs;

  // Monthly availability map keyed by 'yyyy-MM-dd'
  final RxMap<String, List<monthly_model.CalendarData>> monthlyAvailabilityMap =
      <String, List<monthly_model.CalendarData>>{}.obs;
  final RxBool isMonthlyLoading = false.obs;
  final RxString monthlyError = ''.obs;

  // Selected date day-wise bookings state
  final Rxn<day_model.Data> selectedDateSummary = Rxn<day_model.Data>();
  final RxList<day_model.Bookings> selectedDateBookings =
      <day_model.Bookings>[].obs;
  final RxBool isDayBookingsLoading = false.obs;
  final RxString dayBookingsError = ''.obs;

  // Cached day-wise bookings keyed by 'yyyy-MM-dd' so unselected dates also
  // display accurate multiple dots (even for multiple bookings in the same Wadi).
  final RxMap<String, List<day_model.Bookings>> dayBookingsCacheByDate =
      <String, List<day_model.Bookings>>{}.obs;

  // Booking status legend list from API
  final RxList<status_model.Data> bookingStatusList =
      <status_model.Data>[].obs;

  CancelToken? _dropdownCancelToken;
  CancelToken? _monthlyCancelToken;
  CancelToken? _dayCancelToken;
  CancelToken? _prefetchCancelToken;
  CancelToken? _statusCancelToken;

  @override
  void onInit() {
    super.onInit();
    final defaultSamajId = Get.isRegistered<TokenManager>()
        ? Get.find<TokenManager>().samajId
        : null;

    unawaited(fetchSamajWadiDropdown(samajId: defaultSamajId));
    unawaited(fetchBookingStatusList());
    unawaited(fetchMonthlyAvailability());
    unawaited(fetchDateWiseBookings());
  }

  @override
  void onClose() {
    _dropdownCancelToken?.cancel();
    _monthlyCancelToken?.cancel();
    _dayCancelToken?.cancel();
    _prefetchCancelToken?.cancel();
    _statusCancelToken?.cancel();
    super.onClose();
  }

  static String formatApiDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static final List<DateFormat> _backendDateFormats = [
    DateFormat('dd-MMM-yyyy', 'en_US'),
    DateFormat('d-MMM-yyyy', 'en_US'),
    DateFormat('dd MMM yyyy', 'en_US'),
    DateFormat('d MMM yyyy', 'en_US'),
    DateFormat('dd/MMM/yyyy', 'en_US'),
    DateFormat('dd-MMMM-yyyy', 'en_US'),
    DateFormat('yyyy-MM-dd', 'en_US'),
  ];

  /// Parses any backend date string (including `05-Jan-2027`, `yyyy-MM-dd`,
  /// `yyyy-MM-ddTHH:mm:ss`, `dd-MM-yyyy`, `dd/MM/yyyy`, `yyyy/MM/dd`).
  static DateTime? parseBackendDate(String? rawDate, {int? expectedMonth}) {
    if (rawDate == null || rawDate.trim().isEmpty) return null;
    final trimmed = rawDate.trim();

    for (final fmt in _backendDateFormats) {
      try {
        return fmt.parseStrict(trimmed);
      } catch (_) {}
    }

    final isoParsed = DateTime.tryParse(trimmed);
    if (isoParsed != null) return isoParsed;

    final ymdMatch = RegExp(
      r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})',
    ).firstMatch(trimmed);
    if (ymdMatch != null) {
      final y = int.tryParse(ymdMatch.group(1)!) ?? 1;
      final m = int.tryParse(ymdMatch.group(2)!) ?? 1;
      final d = int.tryParse(ymdMatch.group(3)!) ?? 1;
      return DateTime(y, m, d);
    }

    final dmyMatch = RegExp(
      r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})',
    ).firstMatch(trimmed);
    if (dmyMatch != null) {
      final part1 = int.tryParse(dmyMatch.group(1)!) ?? 1;
      final part2 = int.tryParse(dmyMatch.group(2)!) ?? 1;
      final y = int.tryParse(dmyMatch.group(3)!) ?? 1;

      int day = part1;
      int month = part2;
      if (part2 > 12 && part1 <= 12) {
        month = part1;
        day = part2;
      } else if (expectedMonth != null &&
          part1 == expectedMonth &&
          part2 != expectedMonth &&
          part2 <= 31) {
        month = part1;
        day = part2;
      }
      return DateTime(y, month, day);
    }

    return null;
  }

  static String? _normalizeDateKey(String? rawDate, {int? expectedMonth}) {
    if (rawDate == null || rawDate.trim().isEmpty) return null;
    final parsed = parseBackendDate(rawDate, expectedMonth: expectedMonth);
    return parsed != null ? formatApiDate(parsed) : rawDate.trim();
  }

  /// Returns all [monthly_model.CalendarData] entries for [date], filtered by
  /// [selectedWadiId] when a specific Wadi is selected.
  List<monthly_model.CalendarData> entriesForDate(DateTime date) {
    final key = formatApiDate(date);
    final entries = monthlyAvailabilityMap[key];
    if (entries == null || entries.isEmpty) return const [];

    final targetWadiId = selectedWadiId.value;
    if (targetWadiId == null) return entries;

    final filtered = entries.where((e) => e.wadiId == targetWadiId).toList();
    if (filtered.isNotEmpty) return filtered;
    if (entries.every((e) => e.wadiId == null)) return entries;
    return const [];
  }

  /// Evaluates a single [monthly_model.CalendarData] entry's availability status
  /// directly from `fullyBooked`, `partiallyBooked`, and `status`.
  static CalendarAvailabilityStatus statusOfEntry(
    monthly_model.CalendarData entry,
  ) {
    if (entry.fullyBooked == true) {
      return CalendarAvailabilityStatus.fullyBooked;
    }
    if (entry.partiallyBooked == true) {
      return CalendarAvailabilityStatus.partiallyBooked;
    }

    final rawStatus = (entry.status ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('_', '')
        .replaceAll('-', '');

    if (rawStatus.contains('full')) {
      return CalendarAvailabilityStatus.fullyBooked;
    }
    if (rawStatus.contains('partial') ||
        rawStatus.contains('pending') ||
        rawStatus.contains('half')) {
      return CalendarAvailabilityStatus.partiallyBooked;
    }
    if (rawStatus.contains('available') ||
        rawStatus.contains('free') ||
        rawStatus.contains('open')) {
      return CalendarAvailabilityStatus.available;
    }
    if (rawStatus.contains('booked') || rawStatus.contains('confirm')) {
      if (!rawStatus.contains('unbooked')) {
        return CalendarAvailabilityStatus.fullyBooked;
      }
    }

    if (entry.fullyBooked == false && entry.partiallyBooked == false) {
      return CalendarAvailabilityStatus.available;
    }
    return CalendarAvailabilityStatus.none;
  }

  /// Evaluates the overall cell availability status for [date].
  CalendarAvailabilityStatus overallStatusForDate(DateTime date) {
    final entries = entriesForDate(date);
    if (entries.isEmpty) return CalendarAvailabilityStatus.none;

    var hasFull = false;
    var hasPartial = false;
    var hasAvailable = false;
    var allFull = true;

    for (final entry in entries) {
      final st = statusOfEntry(entry);
      switch (st) {
        case CalendarAvailabilityStatus.fullyBooked:
          hasFull = true;
        case CalendarAvailabilityStatus.partiallyBooked:
          hasPartial = true;
          allFull = false;
        case CalendarAvailabilityStatus.available:
          hasAvailable = true;
          allFull = false;
        case CalendarAvailabilityStatus.none:
          allFull = false;
      }
    }

    if (allFull && hasFull) {
      return CalendarAvailabilityStatus.fullyBooked;
    }
    if (hasPartial || (hasFull && hasAvailable)) {
      return CalendarAvailabilityStatus.partiallyBooked;
    }
    if (hasFull) {
      return CalendarAvailabilityStatus.fullyBooked;
    }
    if (hasAvailable) {
      return CalendarAvailabilityStatus.available;
    }
    return CalendarAvailabilityStatus.none;
  }

  Future<void> refreshAll() async {
    dayBookingsCacheByDate.clear();
    _prefetchCancelToken?.cancel();
    await Future.wait([
      if (!isWadiDropdownLoading.value) fetchSamajWadiDropdown(force: true),
      fetchMonthlyAvailability(),
      fetchDateWiseBookings(),
    ]);
  }

  Future<void> fetchSamajWadiDropdown({
    int? samajId,
    bool force = false,
  }) async {
    if (isWadiDropdownLoading.value && !force) return;
    if (!force && wadiList.isNotEmpty) return;

    _dropdownCancelToken?.cancel();
    final currentToken = CancelToken();
    _dropdownCancelToken = currentToken;

    isWadiDropdownLoading.value = true;
    wadiDropdownError.value = '';

    final resolvedSamajId =
        samajId ??
        (Get.isRegistered<TokenManager>()
            ? Get.find<TokenManager>().samajId
            : null);

    try {
      final result = await _repository.getSamajWadiDropdown(
        samajId: resolvedSamajId,
        isActive: true,
        cancelToken: currentToken,
      );

      if (currentToken.isCancelled) return;

      switch (result) {
        case Success(:final data):
          wadiList.assignAll(data);
          if (selectedWadiId.value != null &&
              !data.any((w) => w.wadiId == selectedWadiId.value)) {
            selectedWadiId.value = null;
          }
        case Error(:final failure):
          if (failure is! CancelFailure) {
            wadiDropdownError.value = failure.message;
          }
      }
    } finally {
      if (_dropdownCancelToken == currentToken) {
        isWadiDropdownLoading.value = false;
      }
    }
  }

  Future<void> fetchMonthlyAvailability() async {
    _monthlyCancelToken?.cancel();
    final currentToken = CancelToken();
    _monthlyCancelToken = currentToken;

    final targetMonth = focusedMonth.value;
    final targetWadiId = selectedWadiId.value;

    isMonthlyLoading.value = true;
    monthlyError.value = '';

    try {
      final result = await _repository.getMonthlyAvailability(
        wadiId: targetWadiId,
        month: targetMonth.month,
        year: targetMonth.year,
        cancelToken: currentToken,
      );

      if (currentToken.isCancelled) return;

      switch (result) {
        case Success(:final data):
          final nextMap = <String, List<monthly_model.CalendarData>>{};
          for (final dayEntry in data) {
            final key = _normalizeDateKey(
              dayEntry.date,
              expectedMonth: targetMonth.month,
            );
            if (key == null) continue;
            final items = dayEntry.data ?? const <monthly_model.CalendarData>[];
            nextMap
                .putIfAbsent(key, () => <monthly_model.CalendarData>[])
                .addAll(items);
          }
          monthlyAvailabilityMap
            ..clear()
            ..addAll(nextMap);
          monthlyAvailabilityMap.refresh();
          unawaited(
            _prefetchBookedDateDots(
              nextMap.keys.toList(),
              wadiId: targetWadiId,
            ),
          );
        case Error(:final failure):
          if (failure is! CancelFailure) {
            monthlyError.value = failure.message;
          }
      }
    } finally {
      if (_monthlyCancelToken == currentToken) {
        isMonthlyLoading.value = false;
      }
    }
  }

  Future<void> fetchDateWiseBookings() async {
    _dayCancelToken?.cancel();
    final currentToken = CancelToken();
    _dayCancelToken = currentToken;

    final targetDateStr = formatApiDate(selectedDate.value);
    final targetWadiId = selectedWadiId.value;

    isDayBookingsLoading.value = true;
    dayBookingsError.value = '';

    try {
      final result = await _repository.getDateWiseBookings(
        wadiId: targetWadiId,
        bookingDate: targetDateStr,
        cancelToken: currentToken,
      );

      if (currentToken.isCancelled) return;

      switch (result) {
        case Success(:final data):
          final bookings = data.bookings ?? const <day_model.Bookings>[];
          selectedDateSummary.value = data;
          selectedDateBookings.assignAll(bookings);
          dayBookingsCacheByDate[targetDateStr] = bookings;
        case Error(:final failure):
          if (failure is! CancelFailure) {
            dayBookingsError.value = failure.message;
            selectedDateSummary.value = null;
            selectedDateBookings.clear();
          }
      }
    } finally {
      if (_dayCancelToken == currentToken) {
        isDayBookingsLoading.value = false;
      }
    }
  }

  /// Prefetches day-wise booking details in small batches for dates present
  /// in `monthly-availability` so dates with multiple bookings in the same
  /// Wadi still render all status dots (up to 4) even when unselected.
  Future<void> _prefetchBookedDateDots(
    List<String> dateKeys, {
    required int? wadiId,
  }) async {
    _prefetchCancelToken?.cancel();
    final currentToken = CancelToken();
    _prefetchCancelToken = currentToken;

    final pendingKeys = dateKeys
        .where((key) => !dayBookingsCacheByDate.containsKey(key))
        .toList();
    if (pendingKeys.isEmpty) return;

    const batchSize = 4;
    for (var i = 0; i < pendingKeys.length; i += batchSize) {
      if (currentToken.isCancelled) return;
      final end = (i + batchSize < pendingKeys.length)
          ? i + batchSize
          : pendingKeys.length;
      final batch = pendingKeys.sublist(i, end);

      final results = await Future.wait(
        batch.map(
          (dateKey) => _repository
              .getDateWiseBookings(
                wadiId: wadiId,
                bookingDate: dateKey,
                cancelToken: currentToken,
              )
              .then((res) => (dateKey: dateKey, res: res)),
        ),
      );

      if (currentToken.isCancelled) return;
      var updated = false;
      for (final item in results) {
        if (item.res case Success(:final data)) {
          dayBookingsCacheByDate[item.dateKey] =
              data.bookings ?? const <day_model.Bookings>[];
          updated = true;
        }
      }
      if (updated) {
        dayBookingsCacheByDate.refresh();
      }
    }
  }

  void selectWadi(int? wadiId) {
    if (selectedWadiId.value == wadiId) return;
    selectedWadiId.value = wadiId;
    dayBookingsCacheByDate.clear();
    _prefetchCancelToken?.cancel();
    unawaited(fetchMonthlyAvailability());
    unawaited(fetchDateWiseBookings());
  }

  void changeMonth(int delta) {
    final current = focusedMonth.value;
    focusedMonth.value = DateTime(current.year, current.month + delta);
    monthlyAvailabilityMap.clear();
    dayBookingsCacheByDate.clear();
    _prefetchCancelToken?.cancel();
    unawaited(fetchMonthlyAvailability());
  }

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final prev = selectedDate.value;
    final monthChanged =
        normalized.year != focusedMonth.value.year ||
        normalized.month != focusedMonth.value.month;

    selectedDate.value = normalized;
    if (monthChanged) {
      focusedMonth.value = DateTime(normalized.year, normalized.month);
      monthlyAvailabilityMap.clear();
      unawaited(fetchMonthlyAvailability());
    }

    if (prev != normalized || dayBookingsError.value.isNotEmpty) {
      if (prev != normalized) {
        final cached = dayBookingsCacheByDate[formatApiDate(normalized)];
        selectedDateBookings.assignAll(cached ?? const <day_model.Bookings>[]);
      }
      unawaited(fetchDateWiseBookings());
    }
  }

  void jumpToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayMonth = DateTime(now.year, now.month);
    final monthChanged =
        focusedMonth.value.year != todayMonth.year ||
        focusedMonth.value.month != todayMonth.month;

    selectedDate.value = today;
    if (monthChanged) {
      focusedMonth.value = todayMonth;
      monthlyAvailabilityMap.clear();
      unawaited(fetchMonthlyAvailability());
    }
    unawaited(fetchDateWiseBookings());
  }

  Future<void> fetchBookingStatusList() async {
    _statusCancelToken?.cancel();
    final currentToken = CancelToken();
    _statusCancelToken = currentToken;

    final result = await _repository.getBookingStatusList(
      cancelToken: currentToken,
    );
    if (currentToken.isCancelled) return;

    if (result case Success(:final data)) {
      bookingStatusList.assignAll(data);
    }
  }

  static Color? parseHexColor(String? rawHex) {
    final hex = (rawHex ?? '').trim().replaceFirst('#', '');
    if (hex.length == 6) {
      final value = int.tryParse('FF$hex', radix: 16);
      return value != null ? Color(value) : null;
    }
    if (hex.length == 8) {
      final value = int.tryParse(hex, radix: 16);
      return value != null ? Color(value) : null;
    }
    return null;
  }

  static String localizedStatusLabel(status_model.Data item) {
    final isGujarati = Get.locale?.languageCode == 'gu';
    final primary = isGujarati ? item.name : item.nameEnglish;
    final secondary = isGujarati ? item.nameEnglish : item.name;
    final first = (primary ?? '').trim();
    if (first.isNotEmpty) return first;
    final second = (secondary ?? '').trim();
    if (second.isNotEmpty) return second;
    return (item.code ?? '').trim();
  }

  status_model.Data? findBookingStatus(String? rawStatus) {
    final needle = (rawStatus ?? '').trim().toLowerCase();
    if (needle.isEmpty) return null;
    for (final item in bookingStatusList) {
      final code = (item.code ?? '').trim().toLowerCase();
      final nameEn = (item.nameEnglish ?? '').trim().toLowerCase();
      final nameGu = (item.name ?? '').trim().toLowerCase();
      if (needle == code || needle == nameEn || needle == nameGu) {
        return item;
      }
    }
    for (final item in bookingStatusList) {
      final code = (item.code ?? '').trim().toLowerCase();
      final nameEn = (item.nameEnglish ?? '').trim().toLowerCase();
      final nameGu = (item.name ?? '').trim().toLowerCase();
      if ((code.isNotEmpty && (needle.contains(code) || code.contains(needle))) ||
          (nameEn.isNotEmpty &&
              (needle.contains(nameEn) || nameEn.contains(needle))) ||
          (nameGu.isNotEmpty &&
              (needle.contains(nameGu) || nameGu.contains(needle)))) {
        return item;
      }
    }
    return null;
  }
}
