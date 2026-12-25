import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/constants/mappers.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/dropdown_item.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/utils/date_formatter.dart';
import 'package:pscommunitymobileapp/core/utils/safe_launcher.dart';
import 'package:pscommunitymobileapp/core/widgets/app_empty_state.dart';
import 'package:pscommunitymobileapp/core/widgets/app_state_view.dart';
import 'package:pscommunitymobileapp/core/widgets/cupertino_searchbar.dart';
import 'package:pscommunitymobileapp/core/widgets/full_screen_image_viewer.dart';
import 'package:pscommunitymobileapp/core/widgets/member_avatar.dart';
import 'package:pscommunitymobileapp/core/widgets/responsive_containers.dart';
import 'package:pscommunitymobileapp/core/models/committee_detail.dart';
import 'package:pscommunitymobileapp/core/models/committee_node.dart';
import 'package:pscommunitymobileapp/features/advertisement/widgets/sdui_ad_scaffold.dart';
import 'package:pscommunitymobileapp/features/committee/controllers/committee_members_controller.dart';

class CommitteeMembersPage extends StatefulWidget {
  const CommitteeMembersPage({super.key});

  @override
  State<CommitteeMembersPage> createState() => _CommitteeMembersPageState();
}

class _CommitteeMembersPageState extends State<CommitteeMembersPage> {
  final CommitteeMembersController controller = Get.put(
    CommitteeMembersController(),
  );
  late CommitteeNode node;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    String? initialRole;
    if (args is CommitteeNode) {
      node = args;
    } else if (args is Map<String, dynamic>) {
      node = args['node'] as CommitteeNode;
      initialRole = args['selectedRole'] as String?;
    }
    controller.init(node, initialRole: initialRole);
    _searchController.text = controller.searchQuery.value;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SduiAdScaffold(
      route: AppRouter.committeeMembers,
      appBar: AppBar(
        title: _isSearchVisible
            ? CupertinoSearchbar(
              onTapSuffix: () {
                    _searchController.clear();
                    controller.onSearchChanged('');
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() {
                      _isSearchVisible = false;
                    });
                  },
                hintText: LK.searchMember.tr,
                controller: _searchController,
                onChanged: (value) {
                  if (value.isEmpty) {
                    _searchController.clear();
                    controller.onSearchChanged('');
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() {
                      _isSearchVisible = false;
                    });
                  } else {
                    controller.onSearchChanged(value);
                  }
                },
              )
            : Text(LK.committeeMembers.tr),
        actions: [
          if (!_isSearchVisible) ...[
            IconButton(
              icon: const Icon(Iconsax.search_normal_copy),
              onPressed: () {
                setState(() {
                  _isSearchVisible = true;
                });
              },
            ),
            Obx(() {
              final roles = controller.getRoles(controller.membersList);
              return PopupMenuButton<DropdownItem?>(
                icon: const Icon(Iconsax.filter_search_copy),
                initialValue:
                    controller.selectedRole.value ??
                    roles.firstWhere((r) => r?.id == -1, orElse: () => null),
                onSelected: (DropdownItem? item) {
                  controller.selectRole(item);
                },
                itemBuilder: (BuildContext context) {
                  return roles.map((DropdownItem? role) {
                    final displayText = role?.text ?? 'All';
                    final valKey = RoleMapper.getLabelKey(displayText);
                    final resolvedText = valKey != null
                        ? valKey.tr
                        : (displayText == 'All' ? LK.all.tr : displayText);
                    return PopupMenuItem<DropdownItem?>(
                      value: role,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            LK.role.tr,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.grey,
                              fontSize: 9,
                            ),
                          ),
                          Text(
                            resolvedText,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  }).toList();
                },
              );
            }),
          ],
        ],
      ),
      body: Obx(() {
        return AppStateView(
          state: controller.membersState.value,
          onRetry: () => controller.init(controller.node),
          child: _buildContent(
            controller.getGroupedMembers(controller.membersList),
          ),
        );
      }),
    );
  }

  Widget _buildContent(Map<String, List<CommitteeMember>> groups) {
    return Column(
      children: [
        Expanded(
          child: groups.isEmpty
              ? Center(
                  child: AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: LK.noResultsFound.tr,
                    subtitle: '',
                  ),
                )
              : ListView.separated(
                  itemCount: groups.length,
                  padding: AppSpacing.pagePadding,
                  separatorBuilder: (context, index) => SduiAdSeparator(
                    index: index,
                    route: AppRouter.committeeMembers,
                    regularSeparator: SizedBox(height: 10.h),
                  ),
                  itemBuilder: (context, index) {
                    final role = groups.keys.elementAt(index);
                    final members = groups[role]!;
                    return _buildRoleGroup(role, members);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRoleGroup(String role, List<CommitteeMember> members) {
    return Obx(() {
      final isExpanded = controller.expandedGroups[role] ?? true;
      return Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.grey.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            InkWell(
              onTap: () => controller.toggleGroup(role),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                color: AppColors.primary.withValues(alpha: 0.1),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(6.r),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.badge_rounded,
                        color: AppColors.primary,
                        size: 16.r,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        '${role.toUpperCase()} (${members.length})',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primary,
                      size: 22.r,
                    ),
                  ],
                ),
              ),
            ),
            if (isExpanded) ...[
              const Divider(height: 1, thickness: 0.5),
              Column(
                children: members.map((member) {
                  return Column(
                    children: [
                      _buildMemberTile(member),
                      if (member != members.last)
                        Divider(
                          height: 1,
                          thickness: 0.5,
                          color: AppColors.grey.withValues(alpha: 0.1),
                        ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      );
    });
  }

  void _showMemberDetails(CommitteeMember member) {
    FocusManager.instance.primaryFocus?.unfocus();
    AdaptiveBottomSheet.show<void>(
      context: context,
      isScrollControlled: true,
      safeKeyboardInset: true,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 40),
                  Text(
                    LK.memberDetails.tr,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: AppColors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Container(
                      padding: EdgeInsets.all(4.r),
                      decoration: BoxDecoration(
                        color: AppColors.grey.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: AppColors.black,
                        size: 18.r,
                      ),
                    ),
                    onPressed: () => Get.back<void>(),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              GestureDetector(
                onTap: () {
                  if (member.imageUrl != null && member.imageUrl!.isNotEmpty) {
                    Get.to(
                      () => FullScreenImageViewer(
                        imageUrl: member.imageUrl!,
                        heroTag: 'committee_member_${member.hashCode}',
                      ),
                    );
                  }
                },
                child: Hero(
                  tag: 'committee_member_${member.hashCode}',
                  child: MemberAvatar(
                    imageUrl: member.imageUrl,
                    fallbackName: member.name,
                    radius: 44.r,
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                member.name,
                style: AppTextStyles.headlineLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 6.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  member.roleTypeName.trim().isEmpty
                      ? member.roleName
                      : '${member.roleName} (${member.roleTypeName})',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(height: 24.h),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.grey.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: AppColors.grey.withValues(alpha: 0.08),
                  ),
                ),
                padding: EdgeInsets.all(16.r),
                child: Column(
                  children: [
                    _buildDetailsItem(
                      Icons.account_balance_rounded,
                      LK.committeeInfo.tr,
                      node.name,
                    ),
                    Divider(
                      height: 24.h,
                      thickness: 0.5,
                      color: AppColors.grey.withValues(alpha: 0.1),
                    ),
                    _buildDetailsItem(
                      Icons.assignment_ind_rounded,
                      LK.role.tr,
                      member.roleName,
                    ),
                    if (member.nativePlace != null &&
                        member.nativePlace!.trim().isNotEmpty) ...[
                      Divider(
                        height: 24.h,
                        thickness: 0.5,
                        color: AppColors.grey.withValues(alpha: 0.1),
                      ),
                      _buildDetailsItem(
                        Iconsax.location_copy,
                        LK.Native_Place.tr,
                        member.nativePlace!.trim(),
                      ),
                    ],
                    if (member.mobileNumber != null &&
                        member.mobileNumber!.trim().isNotEmpty) ...[
                      Divider(
                        height: 24.h,
                        thickness: 0.5,
                        color: AppColors.grey.withValues(alpha: 0.1),
                      ),
                      _buildDetailsItem(
                        Icons.phone_rounded,
                        LK.mobileNoLabel.tr,
                        member.showMobileNumber
                            ? member.mobileNumber!.trim()
                            : 'xxxxxxxxxx',
                        onTap: member.showMobileNumber
                            ? () => SafeLauncher.open(
                                'tel:${member.mobileNumber!.trim()}',
                              )
                            : null,
                      ),
                    ],
                    if (member.emailAddress != null &&
                        member.emailAddress!.trim().isNotEmpty) ...[
                      Divider(
                        height: 24.h,
                        thickness: 0.5,
                        color: AppColors.grey.withValues(alpha: 0.1),
                      ),
                      _buildDetailsItem(
                        Icons.email_rounded,
                        LK.email.tr,
                        member.emailAddress!.trim(),
                        onTap: () => SafeLauncher.open(
                          'mailto:${member.emailAddress!.trim()}',
                        ),
                      ),
                    ],
                    if (member.reportsToName != null &&
                        member.reportsToName!.isNotEmpty) ...[
                      Divider(
                        height: 24.h,
                        thickness: 0.5,
                        color: AppColors.grey.withValues(alpha: 0.1),
                      ),
                      _buildDetailsItem(
                        Icons.supervisor_account_rounded,
                        LK.reportsToColon.tr.replaceAll(':', '').trim(),
                        member.reportsToName!,
                      ),
                    ],
                    Divider(
                      height: 24.h,
                      thickness: 0.5,
                      color: AppColors.grey.withValues(alpha: 0.1),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailsItem(
                            Icons.calendar_today_rounded,
                            LK.startDateLabel.tr,
                            formatDateString(member.startDate, fallback: '-'),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: _buildDetailsItem(
                            Icons.event_busy_rounded,
                            LK.endDateLabel.tr,
                            formatDateString(member.endDate, fallback: '-'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              ElevatedButton(
                onPressed: () {
                  Get.back<void>();
                  Get.toNamed<void>(
                    AppRouter.memberProfile,
                    arguments: {'memberId': member.memberId},
                  );
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: Size(double.infinity, 50.h),
                  backgroundColor: AppColors.primary,
                  elevation: 2,
                  shadowColor: AppColors.primary.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.account_circle_outlined,
                      color: AppColors.white,
                      size: 22.r,
                    ),
                    SizedBox(width: 10.w),
                    Text(
                      LK.viewProfile.tr,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsItem(
    IconData icon,
    String title,
    String value, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(6.r),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 16.r),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.grey,
                    fontSize: 10,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  value,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: onTap != null ? AppColors.blue : AppColors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTile(CommitteeMember member) {
    return InkWell(
      onTap: () => _showMemberDetails(member),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Row(
          children: [
            MemberAvatar(
              imageUrl: member.imageUrl,
              fallbackName: member.name,
              radius: 20.r,
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Builder(
                    builder: (context) {
                      final nameKey = RoleMapper.getLabelKey(member.roleName);
                      final typeKey = RoleMapper.getLabelKey(
                        member.roleTypeName,
                      );
                      final roleNameStr = nameKey != null
                          ? nameKey.tr
                          : member.roleName;
                      final roleTypeStr = typeKey != null
                          ? typeKey.tr
                          : member.roleTypeName;

                      final text = roleTypeStr.trim().isEmpty
                          ? '${LK.role.tr}: $roleNameStr'
                          : '${LK.role.tr}: $roleNameStr ($roleTypeStr)';

                      return Text(
                        text,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      );
                    },
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primary.withValues(alpha: 0.4),
              size: 20.r,
            ),
          ],
        ),
      ),
    );
  }
}
