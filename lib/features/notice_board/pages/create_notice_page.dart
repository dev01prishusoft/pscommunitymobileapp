import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/notification_group_model.dart'
    as group_model;
import 'package:pscommunitymobileapp/core/models/notification_mobile_list_model.dart'
    as list_model;
import 'package:pscommunitymobileapp/core/models/notification_pagesource_model.dart'
    as pagesource_model;
import 'package:pscommunitymobileapp/core/models/notification_type_model.dart'
    as type_model;
import 'package:pscommunitymobileapp/core/theme/app_spacing.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_dropdown.dart';
import 'package:pscommunitymobileapp/core/widgets/app_form_text_field.dart';
import 'package:pscommunitymobileapp/core/widgets/app_primary_button.dart';
import 'package:pscommunitymobileapp/core/widgets/app_snackbar.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import 'package:pscommunitymobileapp/features/notice_board/controllers/notice_board_controller.dart';
import 'package:pscommunitymobileapp/features/notice_board/pages/notice_preview_page.dart';

class CreateNoticePage extends StatefulWidget {
  const CreateNoticePage({super.key, this.editingNotice});

  final list_model.Notifications? editingNotice;

  @override
  State<CreateNoticePage> createState() => _CreateNoticePageState();
}

class _CreateNoticePageState extends State<CreateNoticePage> {
  static const int _maxChars = 3000;
  static const int _maxImages = 5;

  late final NoticeBoardController _controller;
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = _RichTextEditingController();
  final _picker = ImagePicker();

  int? _notificationTypeId;
  String _pageSource = '';
  int? _notificationGroupId;
  String _when = 'now';
  DateTime? _scheduleAt;
  final List<String> _imagePaths = <String>[];
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;

  bool get _isEdit => widget.editingNotice != null;

  bool _isLocalFile(String path) =>
      !path.startsWith('http://') &&
      !path.startsWith('https://') &&
      !path.startsWith('/uploads/') &&
      File(path).existsSync();

  @override
  void initState() {
    super.initState();
    _controller = Get.find<NoticeBoardController>();

    final edit = widget.editingNotice;
    if (edit != null) {
      _notificationTypeId = edit.notificationTypeId;
      _pageSource = (edit.pageSource ?? '').toString();
      _notificationGroupId = edit.notificationGroupId;
      _when = edit.isScheduled ? 'schedule' : 'now';
      _scheduleAt = edit.isScheduled
          ? (edit.scheduleDateTimeParsed ?? edit.displayDate)
          : null;
      _titleCtrl.text = edit.safeTitle;
      _descCtrl.text = edit.plainDescription;
      _imagePaths.addAll(edit.safeImagePaths);
    } else {
      if (_controller.notificationTypes.isNotEmpty) {
        _notificationTypeId = _controller.notificationTypes.first.id;
      }
      if (_controller.notificationGroups.isNotEmpty) {
        _notificationGroupId = _controller.notificationGroups.first.id;
      }
    }

    _controller.loadDropdowns().then((_) {
      if (!mounted) return;
      setState(() {
        if (_notificationTypeId == null &&
            _controller.notificationTypes.isNotEmpty) {
          _notificationTypeId = _controller.notificationTypes.first.id;
        }
        if (_notificationGroupId == null &&
            _controller.notificationGroups.isNotEmpty) {
          _notificationGroupId = _controller.notificationGroups.first.id;
        }
      });
    });

    _titleCtrl.addListener(_onDraftChanged);
    _descCtrl.addListener(_onDraftChanged);
  }

  void _onDraftChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleCtrl.removeListener(_onDraftChanged);
    _descCtrl.removeListener(_onDraftChanged);
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  int get _plainDescLength => _stripHtml(_descCtrl.text).length;

  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  bool get _isValid {
    if (_notificationTypeId == null || _notificationGroupId == null) {
      return false;
    }
    if (_titleCtrl.text.trim().isEmpty) return false;
    final len = _plainDescLength;
    if (len == 0 || len > _maxChars) return false;
    if (_when == 'schedule' && _scheduleAt == null) return false;
    return true;
  }

  void _clearDraft() {
    setState(() {
      _pageSource = '';
      _titleCtrl.clear();
      _descCtrl.clear();
      _imagePaths.clear();
      _when = 'now';
      _scheduleAt = null;
      _descCtrl.clearFormats();
      _isBold = false;
      _isItalic = false;
      _isUnderline = false;
    });
  }

  Future<void> _pickImages() async {
    final remaining = _maxImages - _imagePaths.length;
    if (remaining <= 0) return;

    final picked = await _picker.pickMultiImage(imageQuality: 85);
    if (picked.isEmpty) return;

    for (final xFile in picked.take(remaining)) {
      if (!mounted) return;
      final cropped = await _cropImage(xFile.path);
      if (!mounted) return;
      setState(() {
        _imagePaths.add(cropped ?? xFile.path);
      });
    }
  }

  Future<String?> _cropImage(String path) async {
    try {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: path,
        compressQuality: 85,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: LK.notice_crop_image.tr,
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: AppColors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
          ),
          IOSUiSettings(title: LK.notice_crop_image.tr),
        ],
      );
      return croppedFile?.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _reCropAt(int index) async {
    if (index < 0 || index >= _imagePaths.length) return;
    final cropped = await _cropImage(_imagePaths[index]);
    if (cropped != null && mounted) {
      setState(() {
        _imagePaths[index] = cropped;
      });
    }
  }

  Future<void> _pickScheduleDateTime() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final defaultFuture = now.add(const Duration(hours: 1));
    final initialDate =
        (_scheduleAt != null && !_scheduleAt!.isBefore(today))
        ? _scheduleAt!
        : defaultFuture;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(2035),
    );
    if (pickedDate == null || !mounted) return;

    final isToday =
        pickedDate.year == now.year &&
        pickedDate.month == now.month &&
        pickedDate.day == now.day;
    final initialTime = (isToday && !initialDate.isAfter(now))
        ? TimeOfDay.fromDateTime(now.add(const Duration(minutes: 5)))
        : TimeOfDay.fromDateTime(initialDate);

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (pickedTime == null || !mounted) return;

    final candidate = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (!candidate.isAfter(DateTime.now())) {
      PSDelightToastBar(
        snackbarDuration: const Duration(seconds: 3),
        builder: (context) => ToastCard(
          title: LK.error.tr,
          subtitle: LK.notice_select_future_time.tr,
          isErrorMessage: true,
        ),
      ).show();
      return;
    }

    setState(() {
      _scheduleAt = candidate;
    });
  }

  void _insertList({required bool ordered}) {
    final text = _descCtrl.text;
    final sel = _descCtrl.selection;
    final cursor = sel.isValid ? sel.start : text.length;
    final lineStart = text.lastIndexOf('\n', cursor > 0 ? cursor - 1 : 0);
    final insertPos = lineStart == -1 ? 0 : lineStart + 1;
    final prefix = ordered ? '${_nextOrderedIndex(text, insertPos)}. ' : '• ';
    final updated = text.replaceRange(insertPos, insertPos, prefix);
    _descCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: cursor + prefix.length),
    );
  }

  int _nextOrderedIndex(String text, int upTo) {
    final before = text.substring(0, upTo).split('\n');
    int count = 1;
    for (final line in before) {
      if (RegExp(r'^\d+\.\s').hasMatch(line.trimLeft())) {
        count++;
      }
    }
    return count;
  }

  void _toggleInlineFormat({
    bool bold = false,
    bool italic = false,
    bool underline = false,
  }) {
    final sel = _descCtrl.selection;
    if (sel.isValid && sel.start < sel.end) {
      _descCtrl.toggleRangeFormat(
        sel.start,
        sel.end,
        bold: bold,
        italic: italic,
        underline: underline,
      );
      setState(() {});
      return;
    }
    setState(() {
      if (bold) {
        _isBold = !_isBold;
        _descCtrl.activeBold = _isBold;
      }
      if (italic) {
        _isItalic = !_isItalic;
        _descCtrl.activeItalic = _isItalic;
      }
      if (underline) {
        _isUnderline = !_isUnderline;
        _descCtrl.activeUnderline = _isUnderline;
      }
    });
  }

  String _buildDescriptionHtml() {
    return _descCtrl.toHtml();
  }

  void _openPreview() {
    if (!(_formKey.currentState?.validate() ?? false) || !_isValid) {
      return;
    }

    if (_when == 'schedule' &&
        (_scheduleAt == null || !_scheduleAt!.isAfter(DateTime.now()))) {
      PSDelightToastBar(
        snackbarDuration: const Duration(seconds: 3),
        builder: (context) => ToastCard(
          title: LK.error.tr,
          subtitle: LK.notice_select_future_time.tr,
          isErrorMessage: true,
        ),
      ).show();
      return;
    }

    final publishAt = (_when == 'schedule' && _scheduleAt != null)
        ? _scheduleAt!
        : DateTime.now();

    final selectedType = _notificationTypeId != null
        ? _controller.typeById(_notificationTypeId!)
        : null;
    final selectedGroup = _controller.notificationGroups
        .where((g) => g.id == _notificationGroupId)
        .firstOrNull;

    Get.to<void>(
      () => NoticePreviewPage(
        typeName: selectedType?.name ?? LK.notice_default_type.tr,
        typeColor: type_model.parseNoticeColor(selectedType?.color),
        title: _titleCtrl.text.trim(),
        descriptionHtml: _buildDescriptionHtml(),
        audienceName: selectedGroup?.name ?? LK.notice_all_community_members.tr,
        when: _when,
        publishAt: publishAt,
        images: List<String>.from(_imagePaths),
        pageSource: _pageSource,
        isEdit: _isEdit,
        onPublish: _publishOrSchedule,
      ),
    );
  }

  Future<void> _publishOrSchedule() async {
    if (_notificationTypeId == null || _notificationGroupId == null) return;

    final descHtml = _buildDescriptionHtml();
    final existingPaths = _imagePaths.where((p) => !_isLocalFile(p)).toList();
    final newFilePaths = _imagePaths.where(_isLocalFile).toList();

    final ok = await _controller.upsertNotice(
      communityNoticeId: widget.editingNotice?.id ?? 0,
      notificationTypeId: _notificationTypeId!,
      pageSource: _pageSource.isEmpty ? null : _pageSource,
      notificationGroupId: _notificationGroupId!,
      isImmediate: _when == 'now',
      scheduleDateTime: _when == 'schedule' ? _scheduleAt : null,
      title: _titleCtrl.text.trim(),
      description: descHtml,
      existingImagePaths: existingPaths,
      newImageFilePaths: newFilePaths,
    );
    if (ok) {
      Get.back<void>();
      Get.back<void>();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sfBackground,
      appBar: AppBar(
        title: Text(
          _isEdit ? LK.notice_edit_scheduled.tr : LK.notice_create_and_send.tr,
        ),
        actions: [
          TextButton(onPressed: _clearDraft, child: Text(LK.notice_clear.tr)),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 28.h),
          child: Obx(
            () => _buildComposerCard(
              _controller.notificationTypes.toList(),
              _controller.notificationGroups.toList(),
              _controller.pageSources.toList(),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: AppColors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: AppPrimaryButton(
            text: LK.notice_preview.tr,
            height: 48.h,
            onPressed: _isValid ? _openPreview : null,
          ),
        ),
      ),
    );
  }

  Widget _buildComposerCard(
    List<type_model.Data> types,
    List<group_model.Data> groups,
    List<pagesource_model.Data> sources,
  ) {
    final descLen = _plainDescLength;
    final countColor = descLen >= _maxChars
        ? AppColors.error
        : (descLen >= 2700 ? AppColors.warning : AppColors.neutral);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppFormDropdown<int>(
          value: types.any((t) => t.id == _notificationTypeId)
              ? _notificationTypeId
              : null,
          label: LK.notice_notification_type.tr,
          hint: LK.notice_select_notification_type.tr,
          isRequired: true,
          items: types
              .where((t) => t.id != null)
              .map(
                (t) => DropdownMenuItem<int>(
                  value: t.id!,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10.r,
                        height: 10.r,
                        decoration: BoxDecoration(
                          color: type_model.parseNoticeColor(t.color),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          t.name ?? '',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() => _notificationTypeId = v);
            }
          },
        ),
        AppSpacing.vM,
        AppFormDropdown<int>(
          value: groups.any((g) => g.id == _notificationGroupId)
              ? _notificationGroupId
              : null,
          label: LK.notice_send_to.tr,
          hint: LK.notice_select_target_group.tr,
          isRequired: true,
          items: groups
              .where((g) => g.id != null)
              .map(
                (g) => DropdownMenuItem<int>(
                  value: g.id!,
                  child: Text(g.name ?? '', overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _notificationGroupId = v);
          },
        ),
        AppSpacing.vM,
        Row(
          children: [
            Expanded(
              child: AppFormDropdown<String>(
                value: _when,
                label: LK.notice_when.tr,
                isRequired: true,
                enableSearch: false,
                items: [
                  DropdownMenuItem<String>(
                    value: 'now',
                    child: Text(
                      LK.notice_send_now.tr,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem<String>(
                    value: 'schedule',
                    child: Text(
                      LK.notice_schedule_for_later.tr,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _when = v);
                },
              ),
            ),
            AppSpacing.hM,
            Expanded(
              child: AppFormDropdown<String>(
                value: sources.any((s) => s.pageValue == _pageSource)
                    ? _pageSource
                    : '',
                label: LK.notice_page_source.tr,
                enableSearch: false,
                items: [
                  DropdownMenuItem<String>(
                    value: '',
                    child: Text(
                      LK.notice_none.tr,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...sources
                      .where((ps) => (ps.pageValue ?? '').isNotEmpty)
                      .map(
                        (ps) => DropdownMenuItem<String>(
                          value: ps.pageValue!,
                          child: Text(
                            ps.pageText ?? ps.pageValue ?? '',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _pageSource = v);
                },
              ),
            ),
          ],
        ),

        if (_when == 'schedule') ...[
          AppSpacing.vL,
          RichText(
            text: TextSpan(
              text: LK.notice_schedule_date_time.tr,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
              ),
              children: const [
                TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.error),
                ),
              ],
            ),
          ).paddingOnly(left: 3.w),
          SizedBox(height: 6.h),
          InkWell(
            onTap: _pickScheduleDateTime,
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: AppColors.grey.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Iconsax.calendar_1_copy,
                    size: 18.sp,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      _scheduleAt == null
                          ? LK.notice_select_date_time.tr
                          : NoticeBoardController.formatDateTime(
                              context,
                              _scheduleAt!,
                            ),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _scheduleAt == null
                            ? AppColors.neutral
                            : AppColors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        AppSpacing.vM,
        AppFormTextField(
          controller: _titleCtrl,
          label: LK.notice_title_label.tr,
          hint: LK.notice_enter_title.tr,
          isRequired: true,
          maxLength: 100,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? LK.notice_title_required.tr
              : null,
        ),
        AppSpacing.vM,
        _buildImagesUploader(),
        AppSpacing.vM,
        RichText(
          text: TextSpan(
            text: LK.notice_description.tr,
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.black,
              fontWeight: FontWeight.w600,
            ),
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.error),
              ),
            ],
          ),
        ).paddingOnly(left: 3.w),
        SizedBox(height: 6.h),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: AppColors.grey.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              TextFormField(
                controller: _descCtrl,
                minLines: 5,
                maxLines: 10,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.black,
                ),
                decoration: InputDecoration(
                  hintText: LK.notice_write_description.tr,
                  border: InputBorder.none,
                  errorBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  contentPadding: EdgeInsets.all(12.w),
                ),
                validator: (v) {
                  if (v == null || _stripHtml(v).isEmpty) {
                    return LK.notice_description_required.tr;
                  }
                  if (_plainDescLength > _maxChars) {
                    return LK.notice_description_exceeds.trParams({
                      'max': '$_maxChars',
                    });
                  }
                  return null;
                },
              ).paddingAll(5.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  border: Border(
                    top: BorderSide(
                      color: AppColors.grey.withValues(alpha: 0.2),
                    ),
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(10.r),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _fmtButton(
                              'B',
                              bold: true,
                              active: _isBold,
                              onTap: () => _toggleInlineFormat(bold: true),
                            ),
                            _fmtButton(
                              'I',
                              italic: true,
                              active: _isItalic,
                              onTap: () => _toggleInlineFormat(italic: true),
                            ),
                            _fmtButton(
                              'U',
                              underline: true,
                              active: _isUnderline,
                              onTap: () => _toggleInlineFormat(underline: true),
                            ),
                            _fmtButton(
                              LK.notice_bullet_list.tr,
                              onTap: () {
                                _insertList(ordered: false);
                              },
                            ),
                            _fmtButton(
                              LK.notice_numbered_list.tr,
                              onTap: () {
                                _insertList(ordered: true);
                              },
                            ),
                            _fmtButton(
                              LK.notice_clear.tr,
                              onTap: () {
                                setState(() {
                                  _isBold = false;
                                  _isItalic = false;
                                  _isUnderline = false;
                                  _descCtrl.clearFormats();
                                  _descCtrl.text = _stripHtml(_descCtrl.text);
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      '$descLen / $_maxChars',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: countColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fmtButton(
    String label, {
    required VoidCallback onTap,
    bool bold = false,
    bool italic = false,
    bool underline = false,
    bool active = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            decoration: underline
                ? TextDecoration.underline
                : TextDecoration.none,
            color: active ? AppColors.primary : AppColors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildImagesUploader() {
    final canAddMore = _imagePaths.length < _maxImages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LK.notice_images_optional_max.trParams({'max': '$_maxImages'}),
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              LK.notice_images_uploaded_count.trParams({
                'count': '${_imagePaths.length}',
                'max': '$_maxImages',
              }),
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.neutral),
            ),
          ],
        ).paddingOnly(left: 3.w),
        SizedBox(height: 6.h),
        Container(
          padding: EdgeInsets.all(15.w),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColors.grey.withValues(alpha: 0.25)),
          ),
          child: _imagePaths.isEmpty
              ? InkWell(
                  onTap: _pickImages,
                  borderRadius: BorderRadius.circular(10.r),
                  child: Row(
                    children: [
                      Container(
                        width: 38.w,
                        height: 38.w,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Iconsax.gallery_add_copy,
                          color: AppColors.primary,
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              LK.notice_tap_to_upload_images.tr,
                              style: AppTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              LK.notice_crop_before_adding.tr,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.neutral,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8.w,
                    mainAxisSpacing: 8.h,
                  ),
                  itemCount: canAddMore
                      ? _imagePaths.length + 1
                      : _imagePaths.length,
                  itemBuilder: (context, idx) {
                    if (idx == _imagePaths.length) {
                      return InkWell(
                        onTap: _pickImages,
                        borderRadius: BorderRadius.circular(8.r),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                color: AppColors.primary,
                                size: 24.sp,
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                LK.notice_add_image.tr,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final path = _imagePaths[idx];
                    final isLocal = _isLocalFile(path);
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child: isLocal
                              ? Image.file(File(path), fit: BoxFit.cover)
                              : CachedImg(url: path, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _imagePaths.removeAt(idx)),
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          left: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              idx == 0 ? LK.notice_cover.tr : '#${idx + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        if (isLocal)
                          Positioned(
                            bottom: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => _reCropAt(idx),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  LK.notice_crop.tr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _CharStyle {
  const _CharStyle({
    this.bold = false,
    this.italic = false,
    this.underline = false,
  });

  final bool bold;
  final bool italic;
  final bool underline;

  _CharStyle copyWith({bool? bold, bool? italic, bool? underline}) {
    return _CharStyle(
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _CharStyle &&
      other.bold == bold &&
      other.italic == italic &&
      other.underline == underline;

  @override
  int get hashCode => Object.hash(bold, italic, underline);
}

class _RichTextEditingController extends TextEditingController {
  List<_CharStyle> _styles = <_CharStyle>[];
  String _prevText = '';

  bool activeBold = false;
  bool activeItalic = false;
  bool activeUnderline = false;

  void clearFormats() {
    _styles = List<_CharStyle>.filled(text.length, const _CharStyle());
    activeBold = false;
    activeItalic = false;
    activeUnderline = false;
    notifyListeners();
  }

  void toggleRangeFormat(
    int start,
    int end, {
    bool bold = false,
    bool italic = false,
    bool underline = false,
  }) {
    _syncStylesLength();
    final s = start.clamp(0, _styles.length);
    final e = end.clamp(0, _styles.length);
    if (s >= e) return;

    bool allSet = true;
    for (var i = s; i < e; i++) {
      final st = _styles[i];
      if ((bold && !st.bold) ||
          (italic && !st.italic) ||
          (underline && !st.underline)) {
        allSet = false;
        break;
      }
    }

    for (var i = s; i < e; i++) {
      final st = _styles[i];
      _styles[i] = st.copyWith(
        bold: bold ? !allSet : null,
        italic: italic ? !allSet : null,
        underline: underline ? !allSet : null,
      );
    }
    notifyListeners();
  }

  void _syncStylesLength() {
    if (text == _prevText && _styles.length == text.length) return;

    final oldLen = _prevText.length;
    final newLen = text.length;
    if (_styles.length != oldLen) {
      _styles = List<_CharStyle>.filled(oldLen, const _CharStyle());
    }

    int prefix = 0;
    while (prefix < oldLen &&
        prefix < newLen &&
        _prevText.codeUnitAt(prefix) == text.codeUnitAt(prefix)) {
      prefix++;
    }

    int oldSuffix = oldLen;
    int newSuffix = newLen;
    while (oldSuffix > prefix &&
        newSuffix > prefix &&
        _prevText.codeUnitAt(oldSuffix - 1) == text.codeUnitAt(newSuffix - 1)) {
      oldSuffix--;
      newSuffix--;
    }

    final insertedCount = newSuffix - prefix;
    final insertedStyle = _CharStyle(
      bold: activeBold,
      italic: activeItalic,
      underline: activeUnderline,
    );

    _styles = <_CharStyle>[
      ..._styles.sublist(0, prefix),
      ...List<_CharStyle>.filled(insertedCount, insertedStyle),
      ..._styles.sublist(oldSuffix),
    ];
    _prevText = text;
  }

  @override
  set value(TextEditingValue newValue) {
    super.value = newValue;
    _syncStylesLength();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    _syncStylesLength();
    final baseStyle = style ?? const TextStyle();
    if (text.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }

    final children = <TextSpan>[];
    var runStart = 0;
    var runStyle = _styles.isNotEmpty ? _styles[0] : const _CharStyle();

    for (var i = 1; i <= text.length; i++) {
      final curr = i < text.length ? _styles[i] : null;
      if (curr != runStyle) {
        children.add(
          TextSpan(
            text: text.substring(runStart, i),
            style: baseStyle.copyWith(
              fontWeight: runStyle.bold
                  ? FontWeight.w700
                  : baseStyle.fontWeight,
              fontStyle: runStyle.italic
                  ? FontStyle.italic
                  : baseStyle.fontStyle,
              decoration: runStyle.underline
                  ? TextDecoration.underline
                  : baseStyle.decoration,
            ),
          ),
        );
        runStart = i;
        if (curr != null) runStyle = curr;
      }
    }

    return TextSpan(style: baseStyle, children: children);
  }

  String toHtml() {
    _syncStylesLength();
    if (text.trim().isEmpty) return '';

    String escapeChar(String ch) {
      if (ch == '&') return '&amp;';
      if (ch == '<') return '&lt;';
      if (ch == '>') return '&gt;';
      return ch;
    }

    String formatSegment(int start, int end) {
      if (start >= end) return '';
      final sb = StringBuffer();
      var i = start;
      while (i < end) {
        final st = _styles[i];
        var j = i + 1;
        while (j < end && _styles[j] == st) {
          j++;
        }
        final raw = text.substring(i, j).split('').map(escapeChar).join();
        var chunk = raw;
        if (st.bold) chunk = '<b>$chunk</b>';
        if (st.italic) chunk = '<i>$chunk</i>';
        if (st.underline) chunk = '<u>$chunk</u>';
        sb.write(chunk);
        i = j;
      }
      return sb.toString();
    }

    final buffer = StringBuffer();
    bool inUl = false;
    bool inOl = false;

    void closeLists() {
      if (inUl) {
        buffer.write('</ul>');
        inUl = false;
      }
      if (inOl) {
        buffer.write('</ol>');
        inOl = false;
      }
    }

    var lineStart = 0;
    var lineIndex = 0;
    while (lineStart <= text.length) {
      final nl = text.indexOf('\n', lineStart);
      final lineEnd = nl == -1 ? text.length : nl;
      final line = text.substring(lineStart, lineEnd);
      final trimmed = line.trimLeft();
      final leadingSpaces = line.length - trimmed.length;

      if (trimmed.startsWith('• ')) {
        if (inOl) {
          buffer.write('</ol>');
          inOl = false;
        }
        if (!inUl) {
          buffer.write('<ul>');
          inUl = true;
        }
        buffer.write(
          '<li>${formatSegment(lineStart + leadingSpaces + 2, lineEnd)}</li>',
        );
      } else {
        final olMatch = RegExp(r'^\d+\.\s').firstMatch(trimmed);
        if (olMatch != null) {
          if (inUl) {
            buffer.write('</ul>');
            inUl = false;
          }
          if (!inOl) {
            buffer.write('<ol>');
            inOl = true;
          }
          buffer.write(
            '<li>${formatSegment(lineStart + leadingSpaces + olMatch.end, lineEnd)}</li>',
          );
        } else {
          closeLists();
          if (lineIndex > 0) buffer.write('<br>');
          buffer.write(formatSegment(lineStart, lineEnd));
        }
      }

      if (nl == -1) break;
      lineStart = nl + 1;
      lineIndex++;
    }
    closeLists();
    return buffer.toString().trim();
  }
}
