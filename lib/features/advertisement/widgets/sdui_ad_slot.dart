import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/module_permission/models/app_module.dart';
import 'package:pscommunitymobileapp/core/module_permission/services/module_permission_service.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import '../models/sdui_ad_model.dart';
import '../models/sdui_node.dart';
import '../services/sdui_ad_service.dart';
import 'sdui_ad_renderer.dart';
import 'sdui_ad_scaffold.dart';

/// Drop-in SDUI advertisement slot for any screen or section.
/// Automatically renders a Carousel with dot indicators when > 1 ads exist
/// at this position (unless [adIndex] is specified for in-list rotation).
class SduiAdSlot extends StatefulWidget {
  final String placementCode;
  final int? adIndex;
  final int limit;
  final SduiAdPosition? targetPosition;

  const SduiAdSlot({
    super.key,
    required this.placementCode,
    this.adIndex,
    this.limit = 5,
    this.targetPosition,
  });

  @override
  State<SduiAdSlot> createState() => _SduiAdSlotState();
}

class _SduiAdSlotState extends State<SduiAdSlot> {
  @override
  void initState() {
    super.initState();
    _fetchIfNeeded();
  }

  @override
  void didUpdateWidget(covariant SduiAdSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placementCode != widget.placementCode ||
        oldWidget.limit != widget.limit) {
      _fetchIfNeeded();
    }
  }

  void _fetchIfNeeded() {
    if (Get.isRegistered<SduiAdService>()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          SduiAdService.to.fetchAdsForPlacement(
            widget.placementCode,
            limit: widget.limit,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<SduiAdService>()) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      if (Get.isRegistered<ModulePermissionService>() &&
          !ModulePermissionService.to.isAccessible(AppModule.advertisement) &&
          !SduiAdService.to.isPreviewActive(widget.placementCode)) {
        return const SizedBox.shrink();
      }

      final rawAds = SduiAdService.to.getAdsForPlacement(widget.placementCode);
      final ads = widget.targetPosition == null
          ? rawAds
          : rawAds
              .where(
                (a) =>
                    a.displayPosition == widget.targetPosition ||
                    a.displayPosition == SduiAdPosition.any,
              )
              .toList();
      if (ads.isEmpty) {
        return const SizedBox.shrink();
      }

      final Widget content;
      if (widget.adIndex != null) {
        final rotatedAd = ads[widget.adIndex! % ads.length];
        content = SduiAdRenderer(ad: rotatedAd);
      } else if (ads.length > 1) {
        content = _SduiAdCarousel(ads: ads);
      } else {
        content = SduiAdRenderer(ad: ads.first);
      }

      final isPreview = SduiAdService.to.isPreviewActive(widget.placementCode);
      if (!isPreview) {
        return content;
      }

      return Stack(
        children: [
          content,
          Positioned(
            top: 10.h,
            right: 18.w,
            child: GestureDetector(
              onTap: () =>
                  SduiAdService.to.clearPreviewOverride(widget.placementCode),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: Colors.deepOrange,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'PREVIEW',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(Icons.close, color: Colors.white, size: 11.sp),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _SduiAdCarousel extends StatefulWidget {
  final List<SduiAdModel> ads;
  const _SduiAdCarousel({required this.ads});

  @override
  State<_SduiAdCarousel> createState() => _SduiAdCarouselState();
}

class _SduiAdCarouselState extends State<_SduiAdCarousel> {
  final CarouselSliderController _carouselController =
      CarouselSliderController();
  int _currentIndex = 0;
  ScrollPosition? _scrollPosition;
  bool _isVisibleEnough = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newScrollPos = Scrollable.maybeOf(context)?.position;
    if (newScrollPos != _scrollPosition) {
      _scrollPosition?.removeListener(_onScrollChanged);
      _scrollPosition = newScrollPos;
      _scrollPosition?.addListener(_onScrollChanged);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_onScrollChanged);
    super.dispose();
  }

  void _onScrollChanged() {
    _checkVisibility();
  }

  void _checkVisibility() {
    if (!mounted) return;
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        !renderObject.attached) {
      _setVisible(false);
      return;
    }

    final size = renderObject.size;
    if (size.height <= 0 || size.width <= 0) {
      _setVisible(false);
      return;
    }

    final topLeft = renderObject.localToGlobal(Offset.zero);
    final screenSize = MediaQuery.sizeOf(context);
    final visibleTop = topLeft.dy.clamp(0.0, screenSize.height);
    final visibleBottom =
        (topLeft.dy + size.height).clamp(0.0, screenSize.height);
    final visibleLeft = topLeft.dx.clamp(0.0, screenSize.width);
    final visibleRight =
        (topLeft.dx + size.width).clamp(0.0, screenSize.width);

    final visibleH = (visibleBottom - visibleTop).clamp(0.0, size.height);
    final visibleW = (visibleRight - visibleLeft).clamp(0.0, size.width);
    final totalArea = size.height * size.width;
    final fraction = totalArea > 0 ? ((visibleH * visibleW) / totalArea) : 0.0;

    _setVisible(fraction >= 0.85);
  }

  void _setVisible(bool visible) {
    if (_isVisibleEnough == visible || !mounted) return;
    setState(() {
      _isVisibleEnough = visible;
    });
  }

  @override
  void didUpdateWidget(covariant _SduiAdCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentIndex >= widget.ads.length && widget.ads.isNotEmpty) {
      _currentIndex = 0;
    }
  }

  static bool _containsVideo(SduiNode node) {
    if (node.type == 'video') return true;
    if (node.child != null && _containsVideo(node.child!)) return true;
    for (final c in node.children) {
      if (_containsVideo(c)) return true;
    }
    return false;
  }

  static double _estimateHeight(SduiAdModel ad, double maxWidth) {
    final root = ad.root;
    if (root.type == 'canvas_box') {
      final p = root.props;
      final baseW = (p['baseWidth'] is num)
          ? (p['baseWidth'] as num).toDouble()
          : (double.tryParse(p['baseWidth']?.toString() ?? '') ?? 362.0);
      final baseH = (p['baseHeight'] is num)
          ? (p['baseHeight'] as num).toDouble()
          : (double.tryParse(p['baseHeight']?.toString() ?? '') ?? 195.0);

      double hMargin = 20.w;
      double vMargin = 8.h;
      final margin = p['margin'];
      if (margin is Map) {
        final h = (margin['horizontal'] is num)
            ? (margin['horizontal'] as num).toDouble() * 2
            : null;
        final v = (margin['vertical'] is num)
            ? (margin['vertical'] as num).toDouble() * 2
            : null;
        if (h != null) hMargin = h.w;
        if (v != null) vMargin = v.h;
      }

      final usableW = (maxWidth - hMargin).clamp(120.0, maxWidth);
      final aspect = baseH > 0 ? (baseW / baseH) : 1.85;
      return (usableW / aspect) + vMargin;
    }
    return 180.h;
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = _currentIndex.clamp(0, widget.ads.length - 1);
    final hasVideoOnCurrent = _containsVideo(widget.ads[safeIndex].root);
    final scopeVisible = SduiAdVisibilityScope.of(context);
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final canAutoPlay =
        _isVisibleEnough && scopeVisible && tickerEnabled && !hasVideoOnCurrent;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final slideHeight = _estimateHeight(widget.ads[safeIndex], maxW);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CarouselSlider.builder(
              carouselController: _carouselController,
              itemCount: widget.ads.length,
              itemBuilder: (context, index, _) {
                final ad = widget.ads[index];
                return TickerMode(
                  enabled: index == safeIndex,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: maxW,
                        child: SduiAdRenderer(
                          key: ValueKey('sdui_carousel_${ad.adId}_$index'),
                          ad: ad,
                        ),
                      ),
                    ),
                  ),
                );
              },
              options: CarouselOptions(
                height: slideHeight,
                viewportFraction: 1.0,
                enableInfiniteScroll: widget.ads.length > 1,
                autoPlay: canAutoPlay,
                autoPlayInterval: const Duration(seconds: 5),
                autoPlayAnimationDuration: const Duration(milliseconds: 500),
                onPageChanged: (index, _) {
                  if (mounted) {
                    setState(() => _currentIndex = index);
                  }
                },
              ),
            ),
            SizedBox(height: 6.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.ads.length, (index) {
                final isActive = index == safeIndex;
                return GestureDetector(
                  onTap: () => _carouselController.animateToPage(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: EdgeInsets.symmetric(horizontal: 3.w),
                    width: isActive ? 18.w : 7.w,
                    height: 7.w,
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.primary
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                );
              }),
            ),
            SizedBox(height: 6.h),
          ],
        );
      },
    );
  }
}
