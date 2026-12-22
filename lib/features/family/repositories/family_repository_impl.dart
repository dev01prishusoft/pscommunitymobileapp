import 'dart:convert';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/models/dropdown_item.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/models/family.dart';
import 'package:pscommunitymobileapp/core/models/family_area.dart';
import 'package:pscommunitymobileapp/core/models/head_member_address_model.dart';
import 'package:pscommunitymobileapp/features/family/repositories/family_repository.dart';
import 'package:pscommunitymobileapp/core/models/education_model.dart';
import 'package:pscommunitymobileapp/core/models/member.dart';
import 'package:pscommunitymobileapp/core/models/member_address.dart';
import 'package:pscommunitymobileapp/core/models/tab_management_model.dart';
import 'package:pscommunitymobileapp/features/family/models/family_tree_model.dart';

class FamilyRepositoryImpl implements FamilyRepository {
  FamilyRepositoryImpl(this._apiClient);
  final ApiClient _apiClient;

  @override
  Future<FamilyTreeData?> getFamilyTree(int memberId) async {
    final response = await _apiClient.get(ApiEndpoints.familyTree(memberId));
    if (response.statusCode == 200 && response.data != null) {
      final Map<String, dynamic> dataMap = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : (response.data is String
                ? jsonDecode(response.data as String) as Map<String, dynamic>
                : <String, dynamic>{});
      final treeResponse = FamilyTreeResponse.fromJson(dataMap);
      return treeResponse.data;
    }
    return null;
  }

  @override
  Future<Member> getMemberDetails(int memberId) async {
    final response = await _apiClient.getParsed<Member>(
      '${ApiEndpoints.memberDetail}/$memberId',
      fromJsonT: (json) => Member.fromJson(json as Map<String, dynamic>),
    );
    return response.dataOrNull!.data!;
  }

  @override
  Future<List<MemberAddress>> getMemberAddresses(int memberId) async {
    final response = await _apiClient.getParsed<List<MemberAddress>>(
      '${ApiEndpoints.memberAddress}/$memberId',
      fromJsonT: (json) => (json as List)
          .map((e) => MemberAddress.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.dataOrNull?.data ?? [];
  }

  @override
  Future<List<MemberAddress>> getHeadMemberAddresses(int headMemberId) async {
    final response = await _apiClient.get(
      ApiEndpoints.memberAddressList,
      queryParameters: {'MemberId': headMemberId},
    );
    if (response.data is Map<String, dynamic>) {
      final parsed = HeadMemberAddresModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      final items = parsed.data ?? const [];
      return items.map((d) => MemberAddress.fromJson(d.toJson())).toList();
    }
    return const [];
  }

  @override
  Future<List<EducationModel>> getMemberEducations(int memberId) async {
    final response = await _apiClient.get(
      '/api/v1/MemberEducation/mobile/member/$memberId',
    );

    if (response.statusCode == 200 && response.data != null) {
      final List<dynamic> data = response.data['data'] as List<dynamic>? ?? [];
      return data.map((e) {
        final map = e as Map<String, dynamic>;
        return EducationModel(
          qualification: map['educationalQualificationName']?.toString() ?? '',
          qualificationId: map['educationalQualificationId'] as int?,
          institute: map['institutionName']?.toString() ?? '',
          passingYear: map['yearOfPassing']?.toString() ?? '',
          percentage: map['percentage']?.toString() ?? '',
          grade: map['grade']?.toString() ?? '',
          description: map['description']?.toString() ?? '',
          isHighest: map['isHighestQualification'] as bool? ?? false,
        );
      }).toList();
    }
    return [];
  }

  @override
  Future<List<DropdownItem>> getStates() async {
    final response = await _apiClient.getParsed<List<DropdownItem>>(
      ApiEndpoints.stateDropdown,
      fromJsonT: (json) => _parseDropdownListData(json),
    );
    return response.dataOrNull?.data ?? [];
  }

  @override
  Future<List<DropdownItem>> getDistricts(int stateId) async {
    final response = await _apiClient.getParsed<List<DropdownItem>>(
      ApiEndpoints.districtDropdown,
      queryParameters: {'stateId': stateId},
      fromJsonT: (json) => _parseDropdownListData(json),
    );
    return response.dataOrNull?.data ?? [];
  }

  @override
  Future<List<DropdownItem>> getTalukas(int districtId) async {
    final response = await _apiClient.getParsed<List<DropdownItem>>(
      ApiEndpoints.talukaDropdown,
      queryParameters: {'districtId': districtId},
      fromJsonT: (json) => _parseDropdownListData(json),
    );
    return response.dataOrNull?.data ?? [];
  }

  @override
  Future<List<DropdownItem>> getAreas(int talukaId) async {
    final response = await _apiClient.getParsed<List<DropdownItem>>(
      ApiEndpoints.areaDropdown,
      queryParameters: {'talukaId': talukaId},
      fromJsonT: (json) => _parseDropdownListData(json),
    );
    return response.dataOrNull?.data ?? [];
  }

  @override
  Future<List<DropdownItem>> getNativePlaces({int? samajId}) async {
    final response = await _apiClient.getParsed<List<DropdownItem>>(
      ApiEndpoints.nativePlaceDropdown,
      queryParameters: {'samajId': samajId},
      fromJsonT: (json) => _parseDropdownListData(json),
    );
    return response.dataOrNull?.data ?? [];
  }

  @override
  Future<List<Tabs>> getFamilyAreaTabs() async {
    final response = await _apiClient.get(ApiEndpoints.TabManagement);
    if (response.statusCode == 200 && response.data != null) {
      final Map<String, dynamic> dataMap = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : (response.data is String
                ? jsonDecode(response.data as String) as Map<String, dynamic>
                : <String, dynamic>{});
      final model = TabManagementModel.fromJson(dataMap);
      return model.data?.tabs ?? <Tabs>[];
    }
    return <Tabs>[];
  }

  List<DropdownItem> _parseDropdownListData(dynamic data) {
    if (data is Map<String, dynamic>) {
      data = data['data'] ?? data['items'] ?? [];
    }
    if (data is! List) return [];
    return data
        .map((e) => DropdownItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<FamilyArea>> getFamilyAreas({
    int? FilterBy,
    int? stateId,
    int? districtId,
    int? talukaId,
    int pageNo = 1,
    int pageSize = 20,
    String? Search,
  }) async {
    final queryParameters = <String, dynamic>{
      if (stateId != null && stateId > 0) 'stateId': stateId,
      if (districtId != null && districtId > 0) 'districtId': districtId,
      if (talukaId != null && talukaId > 0) 'talukaId': talukaId,
      'pageNumber': pageNo,
      'pageSize': pageSize,
      if (FilterBy != null) 'FilterBy': FilterBy,
      if (Search != null && Search.trim().isNotEmpty) 'Search': Search.trim(),
    };

    try {
      final response = await _apiClient.getPaginated<FamilyArea>(
        ApiEndpoints.familyAreas,
        queryParameters: queryParameters,
        listKey: 'data',
        fromJsonT: (json) => FamilyArea.fromJson(json as Map<String, dynamic>),
      );
      return response.dataOrNull?.data ?? [];
    } on Exception catch (_) {
      rethrow;
    }
  }

  @override
  Future<List<Family>> getFamiliesByArea(
    int areaId, {
    int pageNo = 1,
    int pageSize = 20,
    bool byArea = true,
  }) async {
    final queryParameters = <String, dynamic>{
      if (byArea) 'areaId': areaId else 'nativePlaceId': areaId,
      'pageNumber': pageNo,
      'pageSize': pageSize,
    };

    try {
      final response = await _apiClient.getPaginated<Family>(
        byArea
            ? ApiEndpoints.getFamiliesByArea
            : ApiEndpoints.GetFamilyByNativeplace,
        queryParameters: queryParameters,
        listKey: 'families',
        fromJsonT: (json) => Family.fromJson(json as Map<String, dynamic>),
      );
      return response.dataOrNull?.data ?? [];
    } on Exception catch (_) {
      rethrow;
    }
  }
}
