import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/dropdown_item.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/safe_launcher.dart';
import 'package:pscommunitymobileapp/core/widgets/app_state_view.dart';
import 'package:pscommunitymobileapp/core/models/family.dart';
import 'package:pscommunitymobileapp/core/models/family_area.dart';
import 'package:pscommunitymobileapp/features/family/repositories/family_repository.dart';
import 'package:pscommunitymobileapp/core/models/education_model.dart';
import 'package:pscommunitymobileapp/core/models/member.dart';
import 'package:pscommunitymobileapp/core/models/member_address.dart';
import 'package:pscommunitymobileapp/core/models/tab_management_model.dart';

class FamilyController extends GetxController {
  FamilyController(this._repository);
  final FamilyRepository _repository;

  final Rx<AppState> state = AppState.loading.obs;
  final RxList<FamilyArea> areas = <FamilyArea>[].obs;
  final RxList<Family> families = <Family>[].obs;

  final Rx<AppState> familyListState = AppState.loading.obs;
  final Rx<AppState> memberDetailState = AppState.loading.obs;
  final Rxn<Member> selectedMember = Rxn<Member>();
  final RxList<MemberAddress> memberAddresses = <MemberAddress>[].obs;
  final RxList<EducationModel> memberEducations = <EducationModel>[].obs;

  final RxBool filtersExpanded = true.obs;
  final RxBool isStatesLoading = false.obs;
  final RxBool isDistrictsLoading = false.obs;
  final RxBool isTalukasLoading = false.obs;
  final RxList<DropdownItem> states = <DropdownItem>[].obs;
  final RxList<DropdownItem> districts = <DropdownItem>[].obs;
  final RxList<DropdownItem> talukas = <DropdownItem>[].obs;
  final Rxn<DropdownItem> selectedState = Rxn<DropdownItem>();
  final Rxn<DropdownItem> selectedDistrict = Rxn<DropdownItem>();
  final Rxn<DropdownItem> selectedTaluka = Rxn<DropdownItem>();

  /// Filter by type for Family Areas (1: by Area, 2: by Native Place)
  final RxInt filterBy = 1.obs;
  final RxList<Tabs> areaTabs = <Tabs>[].obs;
  final RxBool isTabsLoading = false.obs;
  final RxString nativePlaceSearchQuery = ''.obs;
  String _lastNativePlaceSearchQuery = '';

  static int filterValueForTabKey(String? key) {
    switch (key?.trim().toLowerCase()) {
      case 'native_place':
      case 'nativeplace':
        return 2;
      case 'area':
      default:
        return 1;
    }
  }

  Future<void> loadFamilyAreaTabs() async {
    isTabsLoading.value = true;
    try {
      final fetched = await _repository.getFamilyAreaTabs();
      final visibleTabs =
          fetched
              .where(
                (t) => t.isVisible == true && (t.key ?? '').trim().isNotEmpty,
              )
              .toList()
            ..sort((a, b) => (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0));

      if (visibleTabs.isEmpty) {
        areaTabs.assignAll([
          Tabs(key: 'area', isVisible: true, sortOrder: 1),
          Tabs(key: 'native_place', isVisible: true, sortOrder: 2),
        ]);
      } else {
        areaTabs.assignAll(visibleTabs);
      }

      final firstFilter = filterValueForTabKey(areaTabs.first.key);
      if (filterBy.value != firstFilter) {
        setFilterBy(firstFilter);
      }
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'FamilyController.loadFamilyAreaTabs failed',
      );
      if (areaTabs.isEmpty) {
        areaTabs.assignAll([
          Tabs(key: 'area', isVisible: true, sortOrder: 1),
          Tabs(key: 'native_place', isVisible: true, sortOrder: 2),
        ]);
      }
    } finally {
      isTabsLoading.value = false;
    }
  }

  void updateNativePlaceSearch(String query) {
    nativePlaceSearchQuery.value = query;
  }

  void clearNativePlaceSearch() {
    if (nativePlaceSearchQuery.value.isEmpty) return;
    _lastNativePlaceSearchQuery = '';
    nativePlaceSearchQuery.value = '';
    loadAreas();
  }

  void setFilterBy(int value) {
    if (filterBy.value == value) return;
    filterBy.value = value;
    _lastNativePlaceSearchQuery = '';
    nativePlaceSearchQuery.value = '';
    selectedState.value = null;
    selectedDistrict.value = null;
    selectedTaluka.value = null;
    districts.clear();
    talukas.clear();
    loadAreas();
  }

  int get activeFilterCount {
    int count = 0;
    if (selectedState.value != null) count++;
    if (selectedDistrict.value != null) count++;
    if (selectedTaluka.value != null) count++;
    return count;
  }

  Future<void> loadMemberDetails(int memberId) async {
    memberDetailState.value = AppState.loading;
    try {
      final detailFuture = _repository.getMemberDetails(memberId);
      final educationFuture = _repository.getMemberEducations(memberId);

      final results = await Future.wait([detailFuture, educationFuture]);
      final member = results[0] as Member;
      final educations = results[1] as List<EducationModel>;

      final List<MemberAddress> addresses;
      if (member.issameAddressasMyFamilyHeadAddress == true &&
          member.headMemberId != null &&
          member.headMemberId! > 0) {
        addresses = await _repository.getHeadMemberAddresses(
          member.headMemberId!,
        );
      } else {
        addresses = await _repository.getMemberAddresses(memberId);
      }

      selectedMember.value = member;
      memberAddresses.assignAll(addresses);
      memberEducations.assignAll(educations);

      memberDetailState.value = AppState.data;
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason:
            'FamilyController.loadMemberDetails failed for memberId: $memberId',
      );
      memberDetailState.value = AppState.error;
    }
  }

  Future<void> loadStates() async {
    isStatesLoading.value = true;
    try {
      final results = await _repository.getStates();
      states.assignAll(results);
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'FamilyController.loadStates failed',
      );
    } finally {
      isStatesLoading.value = false;
    }
  }

  Future<void> onStateChanged(DropdownItem? state) async {
    selectedState.value = state;
    selectedDistrict.value = null;
    selectedTaluka.value = null;
    districts.clear();
    talukas.clear();

    if (state != null) {
      isDistrictsLoading.value = true;
      try {
        final results = await _repository.getDistricts(state.id);
        districts.assignAll(results);
      } finally {
        isDistrictsLoading.value = false;
      }
    }
  }

  Future<void> loadDistricts(DropdownItem? state) async {
    districts.clear();
    talukas.clear();

    if (state == null) return;

    isDistrictsLoading.value = true;

    try {
      final result = await _repository.getDistricts(state.id);
      districts.assignAll(result);
    } finally {
      isDistrictsLoading.value = false;
    }
  }

  Future<void> loadTalukas(DropdownItem? district) async {
    talukas.clear();

    if (district == null) return;

    isTalukasLoading.value = true;

    try {
      final result = await _repository.getTalukas(district.id);
      talukas.assignAll(result);
    } finally {
      isTalukasLoading.value = false;
    }
  }

  Future<List<DropdownItem>> fetchDistricts(int stateId) async {
    return _repository.getDistricts(stateId);
  }

  Future<List<DropdownItem>> fetchTalukas(int districtId) async {
    return _repository.getTalukas(districtId);
  }

  Future<void> applyFilters({
    required DropdownItem? state,
    required DropdownItem? district,
    required DropdownItem? taluka,
  }) async {
    selectedState.value = state;
    selectedDistrict.value = district;
    selectedTaluka.value = taluka;

    await loadAreas();
  }

  void searchAreas() {
    loadAreas();
  }

  int _currentPage = 1;
  final int _pageSize = 20;
  final RxBool hasMore = true.obs;
  final RxBool isNextPageLoading = false.obs;
  int _currentLoadRequestId = 0;

  final RxString memberSearchQuery = ''.obs;
  final RxList<Family> filteredFamilies = <Family>[].obs;

  final tempSelectedState = Rxn<DropdownItem>();
  final tempSelectedDistrict = Rxn<DropdownItem>();
  final tempSelectedTaluka = Rxn<DropdownItem>();

  @override
  void onInit() {
    super.onInit();
    debounce(
      memberSearchQuery,
      (_) => _filterFamilies(),
      time: Duration(milliseconds: 300),
    );
    debounce(nativePlaceSearchQuery, (query) {
      if (query != _lastNativePlaceSearchQuery) {
        _lastNativePlaceSearchQuery = query;
        loadAreas();
      }
    }, time: const Duration(milliseconds: 400));
  }

  void _filterFamilies() {
    if (memberSearchQuery.value.isEmpty) {
      filteredFamilies.assignAll(families);
      return;
    }

    final query = memberSearchQuery.value.toLowerCase();
    final results = families
        .map((family) {
          final matchingMembers = family.members.where((member) {
            final name = member.name.toLowerCase();
            final mobile = member.mobileNo?.toLowerCase() ?? '';
            final memberId = member.id.toLowerCase();
            return name.contains(query) ||
                mobile.contains(query) ||
                memberId.contains(query);
          }).toList();

          if (matchingMembers.isEmpty) return null;
          return Family(
            familyName: family.familyName,
            members: matchingMembers,
          );
        })
        .whereType<Family>()
        .toList();

    filteredFamilies.assignAll(results);
  }

  Future<void> loadAreas() async {
    _currentPage = 1;
    hasMore.value = true;
    state.value = AppState.loading;
    areas.clear();
    await _fetchAreas(isRefresh: true);
  }

  Future<void> loadNextPage() async {
    if (!hasMore.value ||
        isNextPageLoading.value ||
        state.value == AppState.loading)
      return;
    isNextPageLoading.value = true;
    await _fetchAreas(isRefresh: false);
  }

  Future<void> _fetchAreas({required bool isRefresh}) async {
    final requestId = ++_currentLoadRequestId;

    try {
      final searchParam =
          filterBy.value == 2 && nativePlaceSearchQuery.value.trim().isNotEmpty
          ? nativePlaceSearchQuery.value.trim()
          : null;

      final results = await _repository.getFamilyAreas(
        stateId: selectedState.value?.id ?? 0,
        districtId: selectedDistrict.value?.id ?? 0,
        talukaId: selectedTaluka.value?.id ?? 0,
        pageNo: _currentPage,
        pageSize: _pageSize,
        FilterBy: filterBy.value,
        Search: searchParam,
      );

      if (requestId != _currentLoadRequestId) return;
      if (isRefresh) {
        areas.clear();
      }

      if (results.isEmpty) {
        hasMore.value = false;

        if (areas.isEmpty) {
          state.value = AppState.empty;
        } else {
          state.value = AppState.data;
        }

        return;
      }

      if (isRefresh) {
        areas.assignAll(List.unmodifiable(results));
      } else {
        areas.assignAll(List.unmodifiable([...areas, ...results]));
      }

      _currentPage++;

      if (results.length < _pageSize) {
        hasMore.value = false;
      }

      state.value = AppState.data;
    } catch (e, stack) {
      if (requestId != _currentLoadRequestId) return;
      CrashReporter.recordError(
        e,
        stack,
        reason: 'FamilyController.loadAreas failed',
      );
      if (isRefresh) {
        state.value = AppState.error;
      }
    } finally {
      if (requestId == _currentLoadRequestId) {
        isNextPageLoading.value = false;
      }
    }
  }

  int _familiesPage = 1;
  final RxBool hasMoreFamilies = true.obs;
  final RxBool isNextPageFamiliesLoading = false.obs;

  Future<void> loadFamilies(
    int areaId, {
    bool? byArea,
    bool isRefresh = true,
  }) async {
    final effectiveByArea = byArea ?? (filterBy.value == 1);
    if (isRefresh) {
      _familiesPage = 1;
      hasMoreFamilies.value = true;
      familyListState.value = AppState.loading;
      families.clear();
    } else {
      if (!hasMoreFamilies.value || isNextPageFamiliesLoading.value) return;
      isNextPageFamiliesLoading.value = true;
    }

    try {
      final results = await _repository.getFamiliesByArea(
        areaId,
        pageNo: _familiesPage,
        pageSize: _pageSize,
        byArea: effectiveByArea,
      );

      if (results.isEmpty) {
        hasMoreFamilies.value = false;
        if (families.isEmpty) {
          familyListState.value = AppState.empty;
        } else {
          familyListState.value = AppState.data;
        }
        isNextPageFamiliesLoading.value = false;
        return;
      }

      if (isRefresh) {
        families.assignAll(results);
      } else {
        families.addAll(results);
      }

      _familiesPage++;
      if (results.length < _pageSize) {
        hasMoreFamilies.value = false;
      }

      _filterFamilies();
      familyListState.value = filteredFamilies.isEmpty
          ? AppState.empty
          : AppState.data;
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'FamilyController.loadFamilies failed for areaId: $areaId',
      );
      if (isRefresh) {
        familyListState.value = AppState.error;
      }
    } finally {
      isNextPageFamiliesLoading.value = false;
    }
  }

  Future<void> resetFilters() async {
    tempSelectedState.value = null;
    tempSelectedDistrict.value = null;
    tempSelectedTaluka.value = null;

    selectedState.value = null;
    selectedDistrict.value = null;
    selectedTaluka.value = null;
    districts.clear();

    talukas.clear();
    _lastNativePlaceSearchQuery = '';
    nativePlaceSearchQuery.value = '';
    await loadAreas();
  }

  String _formatDouble(double? value) {
    if (value == null) return '0';
    if (value == value.toInt()) return value.toInt().toString();
    return value.toString();
  }

  String formatGender(Member member) => (member.genderName ?? LK.na).tr;
  String formatBloodGroup(Member member) => member.bloodGroupName ?? LK.na;
  String formatHeight(Member member) {
    final h = member.height;
    if (h == null || h <= 0) return LK.na.tr;
    return '${_formatDouble(h)} cm';
  }

  String formatWeight(Member member) {
    final w = member.weight;
    if (w == null || w <= 0) return LK.na.tr;
    return '${_formatDouble(w)} kg';
  }
  String formatMotherFather(Member member) => member.motherFatherName ?? LK.na;
  String formatOccupation(Member member) =>
      member.occupationName ?? member.occupationTypeName ?? LK.na;
  String formatOccupationArea(Member member) =>
      member.occupationAreaName ?? LK.na;
  String formatMaritalStatus(Member member) =>
      (member.maritalStatusName ?? LK.na).tr;
  String formatMobileNo(Member member) {
    if (member.showMobileNumber == false) return 'xxxxxxxxxx';
    return member.mobileNo ?? LK.na;
  }
  String formatEmergencyContact(Member member) =>
      member.emergencyContactNo ?? LK.na;
  String formatGotra(Member member) => member.gotraName ?? LK.na;
  String formatEmail(Member member) => member.emailAddress ?? LK.na;
  String formatIncome(double monthlyIncome) =>
      '₹${currencyFormatter.format(monthlyIncome)}';
  String formatAge(Member member) =>
      member.age > 0 ? '${member.age} ${LK.ageYears.tr}' : LK.na;
  final NumberFormat currencyFormatter = NumberFormat('#,##0.##', 'en_IN');

  Future<bool> launchSafeUrl(String urlString) async {
    try {
      return await SafeLauncher.open(urlString);
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'FamilyController.launchSafeUrl failed for: $urlString',
      );
      return false;
    }
  }

  String getFormattedDateOfBirth(Member member) {
    if (member.showDob == false) return 'xx/xx/xxxx';
    if (member.dateOfBirth == null) return LK.na;
    String dobStr = '';
    try {
      final dob = DateTime.parse(member.dateOfBirth!);
      dobStr =
          '${dob.day.toString().padLeft(2, '0')} / ${dob.month.toString().padLeft(2, '0')} / ${dob.year}';
    } catch (_) {
      final parts = member.dateOfBirth!.split('T')[0].split('-');
      if (parts.length == 3) {
        dobStr = '${parts[2]} / ${parts[1]} / ${parts[0]}';
      } else {
        dobStr = member.dateOfBirth!;
      }
    }

    return dobStr;
  }

  DateTime? _parseDate(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;

    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) return parsed;

    final datePart = trimmed.split('T').first;
    final separator = datePart.contains('-')
        ? '-'
        : (datePart.contains('/') ? '/' : null);
    if (separator == null) return null;

    final parts = datePart.split(separator);
    if (parts.length != 3) return null;

    int? y;
    int? m;
    int? d;
    if (parts[0].length == 4) {
      y = int.tryParse(parts[0]);
      m = int.tryParse(parts[1]);
      d = int.tryParse(parts[2]);
    } else if (parts[2].length == 4) {
      d = int.tryParse(parts[0]);
      m = int.tryParse(parts[1]);
      y = int.tryParse(parts[2]);
    }
    if (y == null || m == null || d == null) return null;

    final dt = DateTime(y, m, d);
    if (dt.year == y && dt.month == m && dt.day == d) return dt;
    return null;
  }

  String getCalculatedAge(Member member) {
    final dob = _parseDate(member.dateOfBirth);
    if (dob == null) return LK.na;

    final DateTime referenceDate;
    if (member.isDemised == true) {
      final demised = _parseDate(member.demisedDate);
      if (demised == null) return LK.na;
      referenceDate = demised;
    } else {
      referenceDate = DateTime.now();
    }

    int age = referenceDate.year - dob.year;
    if (referenceDate.month < dob.month ||
        (referenceDate.month == dob.month && referenceDate.day < dob.day)) {
      age--;
    }
    if (age < 0) age = 0;
    return '$age ${LK.ageYears.tr}';
  }

  String getFormattedBirthTime(Member member) {
    if (member.showDob == false) return 'xx:xx x';
    if (member.dateOfBirthTime == null || member.dateOfBirthTime!.isEmpty) {
      return LK.na;
    }
    final parts = member.dateOfBirthTime!.split(':');
    if (parts.length >= 2) {
      try {
        final int hour = int.parse(parts[0]);
        final int minute = int.parse(parts[1]);
        final String amPm = hour >= 12 ? 'PM' : 'AM';
        final int displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
        final String displayMinute = minute.toString().padLeft(2, '0');
        return '$displayHour:$displayMinute $amPm';
      } catch (_) {
        return '${parts[0]}:${parts[1]}';
      }
    }
    return member.dateOfBirthTime!;
  }

  String formatDemisedDate(Member member) {
    final raw = member.demisedDate?.trim();
    if (raw == null || raw.isEmpty) return LK.na;
    final dt = _parseDate(raw);
    if (dt != null) {
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    }
    return raw;
  }
}
