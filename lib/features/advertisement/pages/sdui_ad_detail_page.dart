import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pscommunitymobileapp/core/theme/app_text_styles.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import '../models/sdui_action.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_action_handler.dart';
import '../widgets/shared/sdui_media_view.dart';

class SduiDetailMediaItem {
  final String kind; // 'image' | 'video'
  final String src;

  const SduiDetailMediaItem({
    required this.kind,
    required this.src,
  });

  bool get isVideo => kind.toLowerCase() == 'video';

  static SduiDetailMediaItem? fromDynamic(dynamic raw) {
    if (raw is Map) {
      final src = (raw['src'] ?? raw['url'] ?? '').toString().trim();
      if (src.isEmpty || src == '[uploaded]') return null;
      final kind =
          (raw['kind'] ?? raw['type'] ?? '').toString().trim().toLowerCase();
      return SduiDetailMediaItem(
        kind: kind.isNotEmpty ? kind : _inferKind(src),
        src: src,
      );
    }
    if (raw is String) {
      final src = raw.trim();
      if (src.isEmpty || src == '[uploaded]') return null;
      return SduiDetailMediaItem(kind: _inferKind(src), src: src);
    }
    return null;
  }

  static String _inferKind(String src) {
    final lower = src.toLowerCase();
    if (lower.endsWith('.mp4') ||
        lower.endsWith('.m3u8') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.webm') ||
        lower.contains('youtube.com') ||
        lower.contains('youtu.be')) {
      return 'video';
    }
    return 'image';
  }
}

/// In-app detail page for ads with `destination: "in-app-detail"` or button `action: "details"`.
/// Supports single or multiple mixed photo + video media in a carousel with dot & count indicators.
class SduiAdDetailPage extends StatefulWidget {
  final SduiAdModel ad;
  final String title;
  final String information;
  final List<SduiDetailMediaItem> mediaItems;
  final SduiAction? ctaAction;
  final String? ctaText;

  const SduiAdDetailPage({
    super.key,
    required this.ad,
    required this.title,
    required this.information,
    this.mediaItems = const [],
    this.ctaAction,
    this.ctaText,
  });

  @override
  State<SduiAdDetailPage> createState() => _SduiAdDetailPageState();
}

class _SduiAdDetailPageState extends State<SduiAdDetailPage> {
  final CarouselSliderController _carouselController =
      CarouselSliderController();
  int _currentMediaIndex = 0;

  Widget _buildMediaSlide(SduiDetailMediaItem item) {
    if (item.isVideo) {
      return SduiVideoView(
        key: ValueKey('detail_video_${item.src}'),
        url: item.src,
        aspectRatio: 16 / 10,
        borderRadius: 0,
        autoPlay: true,
        mutedByDefault: false,
        showMuteToggle: true,
        showTimer: true,
      );
    }
    return CachedImg(
      url: item.src,
      fit: BoxFit.cover,
      width: double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayTitle =
        widget.title.trim().isEmpty ? 'Offer Details' : widget.title.trim();
    final items = widget.mediaItems;
    final hasMultiple = items.length > 1;
    final isCurrentVideo =
        items.isNotEmpty && items[_currentMediaIndex.clamp(0, items.length - 1)].isVideo;

    return Scaffold(
      appBar: AppBar(title: Text(displayTitle)),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          if (items.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasMultiple)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          return CarouselSlider.builder(
                            carouselController: _carouselController,
                            itemCount: items.length,
                            itemBuilder: (context, index, _) =>
                                _buildMediaSlide(items[index]),
                            options: CarouselOptions(
                              height: constraints.maxHeight,
                              viewportFraction: 1.0,
                              enableInfiniteScroll: false,
                              autoPlay: !isCurrentVideo,
                              autoPlayInterval: const Duration(seconds: 4),
                              onPageChanged: (index, _) {
                                if (mounted) {
                                  setState(() => _currentMediaIndex = index);
                                }
                              },
                            ),
                          );
                        },
                      )
                    else
                      _buildMediaSlide(items.first),
                    if (hasMultiple)
                      Positioned(
                        top: 10.h,
                        right: 10.w,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            '${_currentMediaIndex + 1} / ${items.length}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (hasMultiple) ...[
              SizedBox(height: 10.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(items.length, (index) {
                  final isActive = index == _currentMediaIndex;
                  final isVideo = items[index].isVideo;
                  return GestureDetector(
                    onTap: () => _carouselController.animateToPage(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: EdgeInsets.symmetric(horizontal: 3.w),
                      width: isActive ? 20.w : 8.w,
                      height: 8.w,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primary
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: isVideo && !isActive
                          ? Icon(
                              Icons.play_arrow_rounded,
                              size: 7.sp,
                              color: Colors.grey.shade700,
                            )
                          : null,
                    ),
                  );
                }),
              ),
            ],
            SizedBox(height: 16.h),
          ],
          Text(
            displayTitle,
            style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.w700),
          ),
          if (widget.information.trim().isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              widget.information.trim(),
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.grey.shade800,
                height: 1.55,
              ),
            ),
          ],
          if (widget.ctaAction != null && widget.ctaAction!.isExecutable) ...[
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
                ad: widget.ad,
                action: widget.ctaAction!,
                source: 'detail_cta',
              ),
              child: Text(widget.ctaText ?? 'Continue'),
            ),
          ],
        ],
      ),
    );
  }
}
