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
  bool _isStrike = false;
  double? _fontSize;
  Color? _textColor;

  static const List<({String label, double? size})> _fontSizeOptions = [
    (label: 'Small', size: 12),
    (label: 'Normal', size: null),
    (label: 'Large', size: 18),
    (label: 'Heading', size: 22),
  ];

  static const List<({String label, Color? color})> _colorOptions = [
    (label: 'Default', color: null),
    (label: 'Navy', color: Color(0xFF1E3A8A)),
    (label: 'Red', color: Color(0xFFDC2626)),
    (label: 'Green', color: Color(0xFF16A34A)),
    (label: 'Purple', color: Color(0xFF7C3AED)),
  ];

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
      _descCtrl.loadFromHtml(edit.safeDescription);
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
      _isStrike = false;
      _fontSize = null;
      _textColor = null;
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
    final lineEndIdx = text.indexOf('\n', insertPos);
    final lineEnd = lineEndIdx == -1 ? text.length : lineEndIdx;
    final currentLine = text.substring(insertPos, lineEnd);

    final bulletMatch = RegExp(r'^•\s*').firstMatch(currentLine);
    final orderedMatch = RegExp(r'^\d+\.\s*').firstMatch(currentLine);

    if (ordered && orderedMatch != null) {
      final targetOffset = insertPos + orderedMatch.end;
      if (cursor < targetOffset) {
        _descCtrl.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: targetOffset),
        );
      }
      return;
    }

    if (!ordered && bulletMatch != null) {
      final targetOffset = insertPos + bulletMatch.end;
      if (cursor < targetOffset) {
        _descCtrl.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: targetOffset),
        );
      }
      return;
    }

    final prefix = ordered ? '${_nextOrderedIndex(text, insertPos)}. ' : '• ';
    final existingLen = ordered
        ? (bulletMatch?.end ?? 0)
        : (orderedMatch?.end ?? 0);

    final updated = text.replaceRange(
      insertPos,
      insertPos + existingLen,
      prefix,
    );
    final delta = prefix.length - existingLen;
    final newCursor = cursor <= insertPos + existingLen
        ? insertPos + prefix.length
        : cursor + delta;

    _descCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: newCursor.clamp(0, updated.length),
      ),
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
    bool strike = false,
  }) {
    final sel = _descCtrl.selection;
    if (sel.isValid && sel.start < sel.end) {
      _descCtrl.toggleRangeFormat(
        sel.start,
        sel.end,
        bold: bold,
        italic: italic,
        underline: underline,
        strike: strike,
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
      if (strike) {
        _isStrike = !_isStrike;
        _descCtrl.activeStrike = _isStrike;
      }
    });
  }

  void _applyFontSize(double? size) {
    final sel = _descCtrl.selection;
    if (sel.isValid && sel.start < sel.end) {
      _descCtrl.applyRangeAttribute(
        sel.start,
        sel.end,
        fontSize: size,
        clearFontSize: size == null,
      );
    }
    setState(() {
      _fontSize = size;
      _descCtrl.activeFontSize = size;
    });
  }

  void _applyTextColor(Color? color) {
    final sel = _descCtrl.selection;
    if (sel.isValid && sel.start < sel.end) {
      _descCtrl.applyRangeAttribute(
        sel.start,
        sel.end,
        color: color,
        clearColor: color == null,
      );
    }
    setState(() {
      _textColor = color;
      _descCtrl.activeColor = color;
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      crossAxisAlignment: WrapCrossAlignment.center,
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
                          'S',
                          strike: true,
                          active: _isStrike,
                          onTap: () => _toggleInlineFormat(strike: true),
                        ),
                        _buildSizeMenuButton(),
                        _buildColorMenuButton(),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6.w,
                            runSpacing: 4.h,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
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
                                  _descCtrl.clearAll();
                                  setState(() {
                                    _isBold = false;
                                    _isItalic = false;
                                    _isUnderline = false;
                                    _isStrike = false;
                                    _fontSize = null;
                                    _textColor = null;
                                  });
                                },
                              ),
                            ],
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
    bool strike = false,
    bool active = false,
  }) {
    final decorations = <TextDecoration>[];
    if (underline) decorations.add(TextDecoration.underline);
    if (strike) decorations.add(TextDecoration.lineThrough);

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
            decoration: decorations.isEmpty
                ? TextDecoration.none
                : TextDecoration.combine(decorations),
            color: active ? AppColors.primary : AppColors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildSizeMenuButton() {
    final selectedLabel = _fontSize == null
        ? LK.notice_size.tr
        : (_fontSizeOptions
                  .where((e) => e.size == _fontSize)
                  .firstOrNull
                  ?.label ??
              LK.notice_size.tr);

    return PopupMenuButton<double?>(
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      offset: Offset(0, 34.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
        side: BorderSide(color: AppColors.grey.withValues(alpha: 0.18)),
      ),
      onSelected: (val) => _applyFontSize(val != null && val < 0 ? null : val),
      itemBuilder: (context) => _fontSizeOptions.map((opt) {
        final isSelected = _fontSize == opt.size;
        final previewSize = opt.size == null
            ? 14.sp
            : (opt.size! > 18 ? 18.sp : opt.size!.sp);
        return PopupMenuItem<double?>(
          value: opt.size ?? -1,
          height: 42.h,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                opt.label,
                style: TextStyle(
                  fontSize: previewSize,
                  fontWeight: opt.label == 'Heading' || isSelected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: isSelected ? AppColors.primary : AppColors.black,
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_rounded,
                  size: 16.sp,
                  color: AppColors.primary,
                ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: _fontSize != null
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.white,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: _fontSize != null
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.grey.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selectedLabel,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: _fontSize != null ? AppColors.primary : AppColors.black,
              ),
            ),
            SizedBox(width: 2.w),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16.sp,
              color: _fontSize != null ? AppColors.primary : AppColors.black,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorMenuButton() {
    final selectedLabel = _textColor == null
        ? LK.notice_color.tr
        : (_colorOptions
                  .where((e) => e.color == _textColor)
                  .firstOrNull
                  ?.label ??
              LK.notice_color.tr);

    return PopupMenuButton<Color?>(
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      offset: Offset(0, 34.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
        side: BorderSide(color: AppColors.grey.withValues(alpha: 0.18)),
      ),
      onSelected: (val) =>
          _applyTextColor(val == Colors.transparent ? null : val),
      itemBuilder: (context) => _colorOptions.map((opt) {
        final isSelected = _textColor == opt.color;
        return PopupMenuItem<Color?>(
          value: opt.color ?? Colors.transparent,
          height: 42.h,
          child: Row(
            children: [
              Container(
                width: 16.w,
                height: 16.w,
                decoration: BoxDecoration(
                  color: opt.color ?? Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: opt.color ?? AppColors.grey.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  opt.label,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.primary : AppColors.black,
                  ),
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_rounded,
                  size: 16.sp,
                  color: AppColors.primary,
                ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: _textColor != null
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.white,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: _textColor != null
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.grey.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_textColor != null) ...[
              Container(
                width: 10.w,
                height: 10.w,
                decoration: BoxDecoration(
                  color: _textColor,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 5.w),
            ],
            Text(
              selectedLabel,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: _textColor ?? AppColors.black,
              ),
            ),
            SizedBox(width: 2.w),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16.sp,
              color: _textColor ?? AppColors.black,
            ),
          ],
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
    this.strike = false,
    this.fontSize,
    this.color,
  });

  final bool bold;
  final bool italic;
  final bool underline;
  final bool strike;
  final double? fontSize;
  final Color? color;

  _CharStyle copyWith({
    bool? bold,
    bool? italic,
    bool? underline,
    bool? strike,
    double? fontSize,
    bool clearFontSize = false,
    Color? color,
    bool clearColor = false,
  }) {
    return _CharStyle(
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
      strike: strike ?? this.strike,
      fontSize: clearFontSize ? null : (fontSize ?? this.fontSize),
      color: clearColor ? null : (color ?? this.color),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _CharStyle &&
      other.bold == bold &&
      other.italic == italic &&
      other.underline == underline &&
      other.strike == strike &&
      other.fontSize == fontSize &&
      other.color == color;

  @override
  int get hashCode =>
      Object.hash(bold, italic, underline, strike, fontSize, color);
}

class _RichTextEditingController extends TextEditingController {
  List<_CharStyle> _styles = <_CharStyle>[];
  String _prevText = '';

  bool activeBold = false;
  bool activeItalic = false;
  bool activeUnderline = false;
  bool activeStrike = false;
  double? activeFontSize;
  Color? activeColor;

  void loadFromHtml(String html) {
    _isHandlingAutoList = true;
    try {
      activeBold = false;
      activeItalic = false;
      activeUnderline = false;
      activeStrike = false;
      activeFontSize = null;
      activeColor = null;

      if (html.trim().isEmpty) {
        _styles = <_CharStyle>[];
        _prevText = '';
        super.value = TextEditingValue.empty;
        return;
      }

      final textBuf = StringBuffer();
      final styles = <_CharStyle>[];
      final styleStack = <({String tag, _CharStyle style})>[];
      final listStack = <({bool ordered, int index})>[];

      _CharStyle currentStyle() =>
          styleStack.isEmpty ? const _CharStyle() : styleStack.last.style;

      void appendText(String str, _CharStyle st) {
        if (str.isEmpty) return;
        textBuf.write(str);
        for (var k = 0; k < str.length; k++) {
          styles.add(st);
        }
      }

      String decodeEntities(String input) {
        return input
            .replaceAll('&nbsp;', ' ')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&quot;', '"')
            .replaceAll('&#39;', "'");
      }

      final tokenPattern = RegExp(r'<[^>]+>|[^<]+');
      for (final match in tokenPattern.allMatches(html)) {
        final token = match.group(0)!;
        if (!token.startsWith('<')) {
          appendText(decodeEntities(token), currentStyle());
          continue;
        }

        final tagMatch = RegExp(
          r'^<\s*(/?)\s*([a-zA-Z0-9]+)(?:\s+([^>]*?))?\s*/?\s*>$',
          dotAll: true,
        ).firstMatch(token);
        if (tagMatch == null) continue;

        final isClosing = tagMatch.group(1) == '/';
        final tagName = tagMatch.group(2)!.toLowerCase();
        final attrs = tagMatch.group(3) ?? '';

        if (!isClosing) {
          if (tagName == 'br') {
            appendText('\n', const _CharStyle());
            continue;
          }
          if (tagName == 'ul') {
            if (textBuf.isNotEmpty && !textBuf.toString().endsWith('\n')) {
              appendText('\n', const _CharStyle());
            }
            listStack.add((ordered: false, index: 0));
            continue;
          }
          if (tagName == 'ol') {
            if (textBuf.isNotEmpty && !textBuf.toString().endsWith('\n')) {
              appendText('\n', const _CharStyle());
            }
            listStack.add((ordered: true, index: 0));
            continue;
          }
          if (tagName == 'li') {
            if (textBuf.isNotEmpty && !textBuf.toString().endsWith('\n')) {
              appendText('\n', const _CharStyle());
            }
            if (listStack.isNotEmpty) {
              final top = listStack.removeLast();
              final nextIndex = top.index + 1;
              listStack.add((ordered: top.ordered, index: nextIndex));
              final prefix = top.ordered ? '$nextIndex. ' : '• ';
              appendText(prefix, const _CharStyle());
            } else {
              appendText('• ', const _CharStyle());
            }
            continue;
          }

          var next = currentStyle();
          if (tagName == 'b' || tagName == 'strong') {
            next = next.copyWith(bold: true);
          } else if (tagName == 'i' || tagName == 'em') {
            next = next.copyWith(italic: true);
          } else if (tagName == 'u' || tagName == 'ins') {
            next = next.copyWith(underline: true);
          } else if (tagName == 's' ||
              tagName == 'strike' ||
              tagName == 'del') {
            next = next.copyWith(strike: true);
          } else if (tagName == 'h1') {
            next = next.copyWith(bold: true, fontSize: 22);
          } else if (tagName == 'h2') {
            next = next.copyWith(bold: true, fontSize: 18);
          } else if (tagName == 'h3') {
            next = next.copyWith(bold: true, fontSize: 16);
          }

          Color? parseCssColor(String raw) {
            final c = raw.trim().toLowerCase();
            final hex6 = RegExp(r'^#([0-9a-f]{6})$').firstMatch(c);
            if (hex6 != null) {
              final v = int.tryParse('FF${hex6.group(1)!}', radix: 16);
              return v != null ? Color(v) : null;
            }
            final hex3 = RegExp(r'^#([0-9a-f]{3})$').firstMatch(c);
            if (hex3 != null) {
              final h = hex3.group(1)!;
              final expanded = '${h[0]}${h[0]}${h[1]}${h[1]}${h[2]}${h[2]}';
              final v = int.tryParse('FF$expanded', radix: 16);
              return v != null ? Color(v) : null;
            }
            final rgb = RegExp(
              r'^rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)',
            ).firstMatch(c);
            if (rgb != null) {
              final r = int.tryParse(rgb.group(1)!)?.clamp(0, 255) ?? 0;
              final g = int.tryParse(rgb.group(2)!)?.clamp(0, 255) ?? 0;
              final b = int.tryParse(rgb.group(3)!)?.clamp(0, 255) ?? 0;
              return Color.fromARGB(255, r, g, b);
            }
            const namedColors = <String, Color>{
              'black': Colors.black,
              'navy': Color(0xFF1E3A8A),
              'red': Color(0xFFDC2626),
              'green': Color(0xFF16A34A),
              'purple': Color(0xFF7C3AED),
              'blue': Color(0xFF2563EB),
              'orange': Color(0xFFD97706),
              'grey': Color(0xFF475569),
              'gray': Color(0xFF475569),
            };
            return namedColors[c];
          }

          final classAttrMatch = RegExp(
            r'''class\s*=\s*(?:"([^"]*)"|'([^']*)')''',
            caseSensitive: false,
          ).firstMatch(attrs);
          final classNames =
              (classAttrMatch?.group(1) ?? classAttrMatch?.group(2) ?? '')
                  .toLowerCase();
          if (classNames.contains('ql-size-small')) {
            next = next.copyWith(fontSize: 12);
          } else if (classNames.contains('ql-size-large')) {
            next = next.copyWith(fontSize: 18);
          } else if (classNames.contains('ql-size-huge')) {
            next = next.copyWith(fontSize: 22);
          }

          if (tagName == 'font') {
            final fontColorMatch = RegExp(
              r'''color\s*=\s*(?:"([^"]*)"|'([^']*)')''',
              caseSensitive: false,
            ).firstMatch(attrs);
            final fc = fontColorMatch?.group(1) ?? fontColorMatch?.group(2);
            if (fc != null) {
              final parsedColor = parseCssColor(fc);
              if (parsedColor != null) next = next.copyWith(color: parsedColor);
            }
          }

          final styleAttrMatch = RegExp(
            r'''style\s*=\s*(?:"([^"]*)"|'([^']*)')''',
            caseSensitive: false,
          ).firstMatch(attrs);
          final styleCss =
              styleAttrMatch?.group(1) ?? styleAttrMatch?.group(2) ?? '';
          if (styleCss.isNotEmpty) {
            final sizeMatch = RegExp(
              r'font-size\s*:\s*([^;"]+)',
              caseSensitive: false,
            ).firstMatch(styleCss);
            if (sizeMatch != null) {
              final rawSize = sizeMatch.group(1)!.trim().toLowerCase();
              final numMatch = RegExp(
                r'^(\d+(?:\.\d+)?)\s*(px|pt|em|rem)?$',
              ).firstMatch(rawSize);
              if (numMatch != null) {
                final val = double.tryParse(numMatch.group(1)!);
                final unit = numMatch.group(2) ?? 'px';
                if (val != null) {
                  final px = switch (unit) {
                    'pt' => val * 1.333,
                    'em' || 'rem' => val * 14.0,
                    _ => val,
                  };
                  next = next.copyWith(fontSize: px);
                }
              } else if (rawSize == 'small' || rawSize == 'x-small') {
                next = next.copyWith(fontSize: 12);
              } else if (rawSize == 'medium') {
                next = next.copyWith(clearFontSize: true);
              } else if (rawSize == 'large') {
                next = next.copyWith(fontSize: 18);
              } else if (rawSize == 'x-large' || rawSize == 'xx-large') {
                next = next.copyWith(fontSize: 22);
              }
            }

            final colorMatch = RegExp(
              r'(?:^|;)\s*color\s*:\s*([^;"]+)',
              caseSensitive: false,
            ).firstMatch(styleCss);
            if (colorMatch != null) {
              final parsedColor = parseCssColor(colorMatch.group(1)!);
              if (parsedColor != null) {
                next = next.copyWith(color: parsedColor);
              }
            }

            if (RegExp(
              r'text-decoration(?:-line)?[^;"]*underline',
              caseSensitive: false,
            ).hasMatch(styleCss)) {
              next = next.copyWith(underline: true);
            }
            if (RegExp(
              r'text-decoration(?:-line)?[^;"]*line-through',
              caseSensitive: false,
            ).hasMatch(styleCss)) {
              next = next.copyWith(strike: true);
            }
            if (RegExp(
              r'font-weight\s*:\s*(bold|700|800|900)',
              caseSensitive: false,
            ).hasMatch(styleCss)) {
              next = next.copyWith(bold: true);
            }
            if (RegExp(
              r'font-style\s*:\s*italic',
              caseSensitive: false,
            ).hasMatch(styleCss)) {
              next = next.copyWith(italic: true);
            }
          }

          if (tagName == 'b' ||
              tagName == 'strong' ||
              tagName == 'i' ||
              tagName == 'em' ||
              tagName == 'u' ||
              tagName == 'ins' ||
              tagName == 's' ||
              tagName == 'strike' ||
              tagName == 'del' ||
              tagName == 'h1' ||
              tagName == 'h2' ||
              tagName == 'h3' ||
              tagName == 'span' ||
              tagName == 'font' ||
              classNames.isNotEmpty ||
              styleCss.isNotEmpty) {
            styleStack.add((tag: tagName, style: next));
          }
        } else {
          if (tagName == 'ul' || tagName == 'ol') {
            if (listStack.isNotEmpty) listStack.removeLast();
            continue;
          }
          if (tagName == 'p' ||
              tagName == 'div' ||
              RegExp(r'^h[1-6]$').hasMatch(tagName)) {
            if (textBuf.isNotEmpty && !textBuf.toString().endsWith('\n')) {
              appendText('\n', const _CharStyle());
            }
          }
          for (var idx = styleStack.length - 1; idx >= 0; idx--) {
            if (styleStack[idx].tag == tagName) {
              styleStack.removeAt(idx);
              break;
            }
          }
        }
      }

      var finalText = textBuf.toString();
      var finalStyles = styles;
      while (finalText.endsWith('\n')) {
        finalText = finalText.substring(0, finalText.length - 1);
        finalStyles = finalStyles.sublist(0, finalStyles.length - 1);
      }

      _styles = finalStyles;
      _prevText = finalText;
      super.value = TextEditingValue(text: finalText);
    } finally {
      _isHandlingAutoList = false;
    }
  }

  void clearFormats() {
    _styles = List<_CharStyle>.filled(text.length, const _CharStyle());
    activeBold = false;
    activeItalic = false;
    activeUnderline = false;
    activeStrike = false;
    activeFontSize = null;
    activeColor = null;
    notifyListeners();
  }

  void clearAll() {
    _isHandlingAutoList = true;
    try {
      activeBold = false;
      activeItalic = false;
      activeUnderline = false;
      activeStrike = false;
      activeFontSize = null;
      activeColor = null;
      _styles = <_CharStyle>[];
      _prevText = '';
      super.value = TextEditingValue.empty;
    } finally {
      _isHandlingAutoList = false;
    }
  }

  void toggleRangeFormat(
    int start,
    int end, {
    bool bold = false,
    bool italic = false,
    bool underline = false,
    bool strike = false,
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
          (underline && !st.underline) ||
          (strike && !st.strike)) {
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
        strike: strike ? !allSet : null,
      );
    }
    notifyListeners();
  }

  void applyRangeAttribute(
    int start,
    int end, {
    double? fontSize,
    bool clearFontSize = false,
    Color? color,
    bool clearColor = false,
  }) {
    _syncStylesLength();
    final s = start.clamp(0, _styles.length);
    final e = end.clamp(0, _styles.length);
    if (s >= e) return;

    for (var i = s; i < e; i++) {
      _styles[i] = _styles[i].copyWith(
        fontSize: fontSize,
        clearFontSize: clearFontSize,
        color: color,
        clearColor: clearColor,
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
      strike: activeStrike,
      fontSize: activeFontSize,
      color: activeColor,
    );

    _styles = <_CharStyle>[
      ..._styles.sublist(0, prefix),
      ...List<_CharStyle>.filled(insertedCount, insertedStyle),
      ..._styles.sublist(oldSuffix),
    ];
    _prevText = text;
  }

  bool _isHandlingAutoList = false;

  @override
  set value(TextEditingValue newValue) {
    final oldText = value.text;
    final newText = newValue.text;
    final newSel = newValue.selection;

    if (!_isHandlingAutoList &&
        newSel.isCollapsed &&
        newSel.baseOffset > 0 &&
        newText.length == oldText.length + 1 &&
        newText[newSel.baseOffset - 1] == '\n') {
      final newlineIdx = newSel.baseOffset - 1;
      final prevLineStartIdx = newlineIdx > 0
          ? newText.lastIndexOf('\n', newlineIdx - 1)
          : -1;
      final prevLineStart = prevLineStartIdx == -1 ? 0 : prevLineStartIdx + 1;
      final prevLine = newText.substring(prevLineStart, newlineIdx);

      final bulletMatch = RegExp(r'^•\s*').firstMatch(prevLine);
      final orderedMatch = RegExp(r'^(\d+)\.\s*').firstMatch(prevLine);

      if (bulletMatch != null) {
        _isHandlingAutoList = true;
        try {
          if (prevLine.substring(bulletMatch.end).trim().isEmpty) {
            final updated = newText.replaceRange(prevLineStart, newlineIdx, '');
            super.value = TextEditingValue(
              text: updated,
              selection: TextSelection.collapsed(offset: prevLineStart),
            );
          } else {
            const prefix = '• ';
            final updated = newText.replaceRange(
              newSel.baseOffset,
              newSel.baseOffset,
              prefix,
            );
            super.value = TextEditingValue(
              text: updated,
              selection: TextSelection.collapsed(
                offset: newSel.baseOffset + prefix.length,
              ),
            );
          }
          _syncStylesLength();
          return;
        } finally {
          _isHandlingAutoList = false;
        }
      } else if (orderedMatch != null) {
        _isHandlingAutoList = true;
        try {
          if (prevLine.substring(orderedMatch.end).trim().isEmpty) {
            final updated = newText.replaceRange(prevLineStart, newlineIdx, '');
            super.value = TextEditingValue(
              text: updated,
              selection: TextSelection.collapsed(offset: prevLineStart),
            );
          } else {
            final prevNum = int.tryParse(orderedMatch.group(1)!) ?? 1;
            final prefix = '${prevNum + 1}. ';
            final updated = newText.replaceRange(
              newSel.baseOffset,
              newSel.baseOffset,
              prefix,
            );
            super.value = TextEditingValue(
              text: updated,
              selection: TextSelection.collapsed(
                offset: newSel.baseOffset + prefix.length,
              ),
            );
          }
          _syncStylesLength();
          return;
        } finally {
          _isHandlingAutoList = false;
        }
      }
    }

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
        final decorations = <TextDecoration>[];
        if (runStyle.underline) decorations.add(TextDecoration.underline);
        if (runStyle.strike) decorations.add(TextDecoration.lineThrough);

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
              decoration: decorations.isEmpty
                  ? baseStyle.decoration
                  : TextDecoration.combine(decorations),
              fontSize: runStyle.fontSize ?? baseStyle.fontSize,
              color: runStyle.color ?? baseStyle.color,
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
        if (st.strike) chunk = '<s>$chunk</s>';
        if (st.fontSize != null || st.color != null) {
          final css = <String>[];
          if (st.fontSize != null) {
            css.add('font-size:${st.fontSize!.toInt()}px');
          }
          if (st.color != null) {
            final hex = st.color!
                .toARGB32()
                .toRadixString(16)
                .padLeft(8, '0')
                .substring(2)
                .toUpperCase();
            css.add('color:#$hex');
          }
          chunk = '<span style="${css.join(';')}">$chunk</span>';
        }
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
