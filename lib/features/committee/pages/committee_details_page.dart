import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/utils/date_formatter.dart';
import 'package:pscommunitymobileapp/core/utils/safe_launcher.dart';
import 'package:pscommunitymobileapp/core/widgets/app_state_view.dart';
import 'package:pscommunitymobileapp/core/widgets/full_screen_image_viewer.dart';
import 'package:pscommunitymobileapp/core/widgets/member_avatar.dart';
import 'package:pscommunitymobileapp/core/models/committee_detail.dart';
import 'package:pscommunitymobileapp/core/models/committee_node.dart';
import 'package:pscommunitymobileapp/core/widgets/responsive_containers.dart';
import 'package:pscommunitymobileapp/features/advertisement/widgets/sdui_ad_scaffold.dart';
import 'package:pscommunitymobileapp/features/committee/controllers/committee_controller.dart';

class CommitteeDetailsPage extends StatefulWidget {
  const CommitteeDetailsPage({super.key});

  @override
  State<CommitteeDetailsPage> createState() => _CommitteeDetailsPageState();
}

class _CommitteeDetailsPageState extends State<CommitteeDetailsPage> {
  final controller = Get.find<CommitteeController>();
  late CommitteeNode node;

  @override
  void initState() {
    super.initState();
    node = Get.arguments as CommitteeNode;
    controller.loadCommitteeDetail(node.id);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: Platform.isAndroid,
      child: SduiAdScaffold(
        route: AppRouter.committeeDetails,
        appBar: AppBar(title: Text(node.name)),
        body: Obx(
          () => AppStateView(
            state: controller.detailState.value,
            onRetry: () => controller.loadCommitteeDetail(node.id),
            child: _buildContent(controller.committeeDetail.value),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(CommitteeDetail? detail) {
    if (detail == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: AppSpacing.pagePadding,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.account_balance_rounded,
                        color: AppColors.white,
                        size: 24.r,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        LK.committeeInfo.tr.toUpperCase(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20.h),
                Text(
                  detail.name,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (detail.description.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Text(
                    detail.description,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.white.withValues(alpha: 0.85),
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 16.h),
          if (detail.roles.isNotEmpty)
            _buildSection(
              title: '${LK.roles.tr} (${detail.roles.length})',
              icon: Icons.verified_user_rounded,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: detail.roles.length,
                separatorBuilder: (context, index) => SduiAdSeparator(
                  route: AppRouter.committeeDetails,
                  index: index,
                  regularSeparator: SizedBox(height: 6.h),
                ),
                itemBuilder: (context, index) {
                  final role = detail.roles[index];
                  return GestureDetector(
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRouter.committeeMembers,
                      arguments: {'node': node, 'selectedRole': role.roleName},
                    ),
                    child: _buildRoleTile(
                      _getRoleIcon(role.roleTypeName),
                      role.roleName,
                      role.roleTypeName,
                      role.memberCount,
                    ),
                  );
                },
              ),
            ),
          SizedBox(height: 16.h),
          _buildSection(
            title:
                '${detail.members.length == 1 ? LK.member.tr : LK.membersCount.tr} (${detail.members.length})',
            icon: Icons.groups_rounded,
            child: Column(
              children: [
                if (detail.members.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Text(
                      LK.noMembersFound.tr,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.grey,
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: detail.members.length > 3
                        ? 3
                        : detail.members.length,
                    itemBuilder: (context, index) {
                      final member = detail.members[index];
                      final nativePlace = (member.nativePlace ?? '').trim();
                      final roleTag = nativePlace.isNotEmpty
                          ? '${member.roleName}, ${LK.Native_Place.tr}: $nativePlace'
                          : member.roleName;
                      return _buildMemberTile(
                        context,
                        member,
                        member.name,
                        formatDateString(member.startDate, fallback: '-'),
                        formatDateString(member.endDate, fallback: '-'),
                        roleTag,
                        member.imageUrl ?? '',
                        mobileNumber: member.mobileNumber,
                        emailAddress: member.emailAddress,
                      );
                    },
                  ),
                if (detail.members.isNotEmpty && detail.members.length > 3) ...[
                  SizedBox(height: 12.h),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        AppRouter.committeeMembers,
                        arguments: node,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      minimumSize: Size(double.infinity, 44.h),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          LK.showMore.tr,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16.r,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 30.h),
        ],
      ),
    );
  }

  IconData _getRoleIcon(String type) {
    switch (type.toLowerCase()) {
      case 'head':
      case 'leadership':
        return Icons.person_rounded;
      case 'administrative':
        return Icons.assignment_rounded;
      case 'financial':
        return Icons.currency_rupee_rounded;
      default:
        return Icons.verified_user_rounded;
    }
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20.r),
                ),
                SizedBox(width: 12.w),
                Text(
                  title,
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: 16.w, right: 16.w, bottom: 16.h),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleTile(
    IconData icon,
    String title,
    String subtitle,
    int count,
  ) {
    Color typeColor = AppColors.primary;
    Color bgTint = AppColors.primary.withValues(alpha: 0.1);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Container(
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.grey.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(color: bgTint, shape: BoxShape.circle),
              child: Icon(icon, color: typeColor, size: 22.r),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (count > 0)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '$count ${count <= 1 ? LK.member.tr : LK.membersCount.tr}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: typeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberTile(
    BuildContext context,
    CommitteeMember member,
    String name,
    String since,
    String endDate,
    String tag,
    String imageUrl, {
    String? mobileNumber,
    String? emailAddress,
  }) {
    final phone = (mobileNumber ?? '').trim();
    final email = (emailAddress ?? '').trim();
    final hasPhone = phone.isNotEmpty;
    final hasEmail = email.isNotEmpty;

    return Container(
      margin: EdgeInsets.symmetric(vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.08)),
      ),
      child: InkWell(
        onTap: () => _showMemberDetails(member),
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.all(12.r),
          child: Row(
            children: [
              MemberAvatar(
                imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
                fallbackName: name,
                radius: 20.r,
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      tag,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (hasPhone || hasEmail) ...[
                      SizedBox(height: 6.h),
                      Row(
                        children: [
                          if (hasPhone) ...[
                            Icon(
                              Icons.phone_rounded,
                              size: 14.sp,
                              color: Colors.grey.shade600,
                            ),
                            SizedBox(width: 4.w),
                            GestureDetector(
                              onTap: member.showMobileNumber
                                  ? () => SafeLauncher.open('tel:$phone')
                                  : null,
                              child: Text(
                                member.showMobileNumber ? phone : 'xxxxxxxxxx',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: member.showMobileNumber
                                      ? AppColors.blue
                                      : AppColors.neutral,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                          if (hasPhone && hasEmail)
                            Container(
                              margin: EdgeInsets.symmetric(horizontal: 10.w),
                              width: 1,
                              height: 12.h,
                              color: Colors.grey.shade300,
                            ),
                          if (hasEmail) ...[
                            Icon(
                              Icons.email_rounded,
                              size: 14.sp,
                              color: Colors.grey.shade600,
                            ),
                            SizedBox(width: 4.w),
                            Flexible(
                              child: GestureDetector(
                                onTap: () => SafeLauncher.open('mailto:$email'),
                                child: Text(
                                  email,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.blue,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 6.w),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.primary.withValues(alpha: 0.4),
                size: 14.r,
              ),
            ],
          ),
        ),
      ),
    );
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
}
