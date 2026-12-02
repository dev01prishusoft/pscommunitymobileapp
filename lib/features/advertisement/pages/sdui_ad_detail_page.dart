import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import '../models/sdui_action.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_action_handler.dart';

/// In-app detail page for ads with `destination: "in-app-detail"` and `details` payload.
class SduiAdDetailPage extends StatelessWidget {
  final SduiAdModel ad;
  final String title;
  final String information;
  final List<String> mediaUrls;
  final SduiAction? ctaAction;
  final String? ctaText;

  const SduiAdDetailPage({
    super.key,
    required this.ad,
    required this.title,
    required this.information,
    this.mediaUrls = const [],
    this.ctaAction,
    this.ctaText,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title.isEmpty ? 'Offer Details' : title)),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          if (mediaUrls.isNotEmpty) ...[
            SizedBox(
              height: 200.h,
              child: PageView.builder(
                itemCount: mediaUrls.length,
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(14.r),
                  child: CachedImg(url: mediaUrls[index], fit: BoxFit.cover),
                ),
              ),
            ),
            SizedBox(height: 16.h),
          ],
          Text(
            title.isEmpty ? 'Offer Details' : title,
            style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 10.h),
          Text(
            information,
            style: AppTextStyles.bodyMedium.copyWith(
              color: Colors.grey.shade800,
              height: 1.5,
            ),
          ),
          if (ctaAction != null && ctaAction!.isExecutable) ...[
            SizedBox(height: 24.h),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onPressed: () => SduiAdActionHandler.execute(
                ad: ad,
                action: ctaAction!,
                source: 'detail_cta',
              ),
              child: Text(ctaText ?? 'Continue'),
            ),
          ],
        ],
      ),
    );
  }
}
