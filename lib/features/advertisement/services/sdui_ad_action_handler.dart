import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/utils/safe_launcher.dart';
import 'package:pscommunitymobileapp/core/widgets/app_webview_page.dart';
import '../models/sdui_action.dart';
import '../models/sdui_ad_model.dart';
import '../pages/sdui_ad_detail_page.dart';
import 'sdui_ad_service.dart';

/// Executes any server-driven [SduiAction] and fires click tracking.
class SduiAdActionHandler {
  SduiAdActionHandler._();

  static Future<void> execute({
    required SduiAdModel ad,
    required SduiAction action,
    String source = 'card',
  }) async {
    if (!action.isExecutable) return;
    print(action.type);
    if (action.type == SduiActionType.inAppDetail) {
      final hasTitle = action.title?.trim().isNotEmpty ?? false;
      final hasMessage = action.message?.trim().isNotEmpty ?? false;
      final rawMedia = action.params['media'];
      final hasMedia =
          rawMedia is List &&
          rawMedia.any((e) => SduiDetailMediaItem.fromDynamic(e) != null);
      if (!hasTitle && !hasMessage && !hasMedia) {
        return;
      }
    }

    if (Get.isRegistered<SduiAdService>()) {
      SduiAdService.to.trackClick(ad, source: source);
    }

    switch (action.type) {
      case SduiActionType.inAppWebview:
        final url = action.url?.trim();
        if (url == null || url.isEmpty) return;
        await Get.to<void>(
          () => AppWebViewPage(
            title: action.title ?? 'Sponsored',
            url: url,
            allowAnyUrl: true,
          ),
        );
        break;

      case SduiActionType.inAppDetail:
        final rawMedia = action.params['media'];
        final mediaItems = rawMedia is List
            ? rawMedia
                  .map(SduiDetailMediaItem.fromDynamic)
                  .whereType<SduiDetailMediaItem>()
                  .toList()
            : const <SduiDetailMediaItem>[];
        final ctaUrl = action.url ?? action.params['ctaUrl']?.toString();
        await Get.to<void>(
          () => SduiAdDetailPage(
            ad: ad,
            title: action.title ?? 'Offer details',
            information: action.message ?? '',
            mediaItems: mediaItems,
            ctaText: action.params['ctaText']?.toString(),
            ctaAction: (ctaUrl != null && ctaUrl.isNotEmpty)
                ? SduiAction(
                    type: SduiActionType.inAppWebview,
                    url: ctaUrl,
                    title: action.title,
                  )
                : null,
          ),
        );
        break;

      case SduiActionType.externalUrl:
        final url = action.url?.trim();
        if (url != null && url.isNotEmpty) {
          await SafeLauncher.open(url);
        }
        break;

      case SduiActionType.deepLink:
        final route = action.route?.trim();
        if (route != null && route.isNotEmpty) {
          await Get.toNamed<void>(route, arguments: action.params);
        }
        break;

      case SduiActionType.call:
        final phone = action.phone ?? action.url;
        if (phone != null && phone.trim().isNotEmpty) {
          await SafeLauncher.open(phone.trim());
        }
        break;

      case SduiActionType.whatsapp:
        final rawPhone = (action.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
        final target = action.url?.trim().isNotEmpty == true
            ? action.url!.trim()
            : (rawPhone.isNotEmpty ? 'https://wa.me/$rawPhone' : '');
        if (target.isNotEmpty) {
          await SafeLauncher.open(target);
        }
        break;

      case SduiActionType.bottomSheet:
        _showInfoBottomSheet(action);
        break;

      case SduiActionType.none:
        break;
    }
  }

  static void _showInfoBottomSheet(SduiAction action) {
    Get.bottomSheet<void>(
      Container(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 28.h),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              action.title ?? 'About this Ad',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              action.message ??
                  'This sponsored advertisement is served dynamically based on your community placement.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.grey.shade700,
              ),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back<void>(),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
