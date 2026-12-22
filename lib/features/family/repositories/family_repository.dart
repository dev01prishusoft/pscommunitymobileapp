import 'package:pscommunitymobileapp/core/models/family_area.dart';
import 'package:pscommunitymobileapp/core/models/family.dart';
import 'package:pscommunitymobileapp/core/models/dropdown_item.dart';
import 'package:pscommunitymobileapp/core/models/member.dart';
import 'package:pscommunitymobileapp/core/models/member_address.dart';
import 'package:pscommunitymobileapp/core/models/education_model.dart';
import 'package:pscommunitymobileapp/core/models/tab_management_model.dart';
import 'package:pscommunitymobileapp/features/family/models/family_tree_model.dart';

abstract class FamilyRepository {
  Future<List<FamilyArea>> getFamilyAreas({
    int? stateId,
    int? districtId,
    int? talukaId,
    int pageNo = 1,
    int pageSize = 20,
    int? FilterBy,
    String? Search,
  });
  Future<List<Family>> getFamiliesByArea(
    int areaId, {
    int pageNo = 1,
    int pageSize = 20,
    bool byArea = true,
  });
  Future<Member> getMemberDetails(int memberId);
  Future<List<MemberAddress>> getMemberAddresses(int memberId);
  Future<List<MemberAddress>> getHeadMemberAddresses(int headMemberId);
  Future<List<EducationModel>> getMemberEducations(int memberId);
  Future<FamilyTreeData?> getFamilyTree(int memberId);

  Future<List<DropdownItem>> getStates();
  Future<List<DropdownItem>> getDistricts(int stateId);
  Future<List<DropdownItem>> getTalukas(int districtId);
  Future<List<DropdownItem>> getAreas(int talukaId);
  Future<List<DropdownItem>> getNativePlaces({int? samajId});
  Future<List<Tabs>> getFamilyAreaTabs();
}
