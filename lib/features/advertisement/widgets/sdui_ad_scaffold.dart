import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_service.dart';
import 'sdui_ad_slot.dart';

/// Fresh SDUI-powered Scaffold wrapper that injects Top / Bottom SDUI ad slots
/// based on [SduiAdService] route configuration or active Preview overrides.
class SduiAdScaffold extends StatelessWidget {
  final String? route;
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final FloatingActionButtonAnimator? floatingActionButtonAnimator;
  final List<Widget>? persistentFooterButtons;
  final Widget? drawer;
  final DrawerCallback? onDrawerChanged;
  final Widget? endDrawer;
  final DrawerCallback? onEndDrawerChanged;
  final Widget? bottomNavigationBar;
  final Widget? bottomSheet;
  final Color? backgroundColor;
  final bool? resizeToAvoidBottomInset;
  final bool primary;
  final DragStartBehavior drawerDragStartBehavior;
  final bool extendBody;
  final bool extendBodyBehindAppBar;
  final Color? drawerScrimColor;
  final double? drawerEdgeDragWidth;
  final bool drawerEnableOpenDragGesture;
  final bool endDrawerEnableOpenDragGesture;
  final String? restorationId;
  final bool disableTopAd;
  final bool disableBottomAd;

  const SduiAdScaffold({
    super.key,
    this.route,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.floatingActionButtonAnimator,
    this.persistentFooterButtons,
    this.drawer,
    this.onDrawerChanged,
    this.endDrawer,
    this.onEndDrawerChanged,
    this.bottomNavigationBar,
    this.bottomSheet,
    this.backgroundColor,
    this.resizeToAvoidBottomInset,
    this.primary = true,
    this.drawerDragStartBehavior = DragStartBehavior.start,
    this.extendBody = false,
    this.extendBodyBehindAppBar = false,
    this.drawerScrimColor,
    this.drawerEdgeDragWidth,
    this.drawerEnableOpenDragGesture = true,
    this.endDrawerEnableOpenDragGesture = true,
    this.restorationId,
    this.disableTopAd = false,
    this.disableBottomAd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: body == null
          ? null
          : SduiAdBody(
              route: route,
              disableTopAd: disableTopAd,
              disableBottomAd: disableBottomAd,
              child: body!,
            ),
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      floatingActionButtonAnimator: floatingActionButtonAnimator,
      persistentFooterButtons: persistentFooterButtons,
      drawer: drawer,
      onDrawerChanged: onDrawerChanged,
      endDrawer: endDrawer,
      onEndDrawerChanged: onEndDrawerChanged,
      bottomNavigationBar: bottomNavigationBar,
      bottomSheet: bottomSheet,
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      primary: primary,
      drawerDragStartBehavior: drawerDragStartBehavior,
      extendBody: extendBody,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      drawerScrimColor: drawerScrimColor,
      drawerEdgeDragWidth: drawerEdgeDragWidth,
      drawerEnableOpenDragGesture: drawerEnableOpenDragGesture,
      endDrawerEnableOpenDragGesture: endDrawerEnableOpenDragGesture,
      restorationId: restorationId,
    );
  }
}

/// Inherited visibility signal for top ads wrapped in [SduiCollapsibleTopAd].
class SduiAdVisibilityScope extends InheritedWidget {
  final bool isVisible;

  const SduiAdVisibilityScope({
    super.key,
    required this.isVisible,
    required super.child,
  });

  static bool of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<SduiAdVisibilityScope>();
    return scope?.isVisible ?? true;
  }

  @override
  bool updateShouldNotify(SduiAdVisibilityScope oldWidget) =>
      isVisible != oldWidget.isVisible;
}

/// Wraps a [topAd] widget above a scrollable [child] so the top ad smoothly
/// collapses out of view like a sliver header as the user scrolls down.
class SduiCollapsibleTopAd extends StatefulWidget {
  final Widget topAd;
  final Widget child;

  const SduiCollapsibleTopAd({
    super.key,
    required this.topAd,
    required this.child,
  });

  @override
  State<SduiCollapsibleTopAd> createState() => _SduiCollapsibleTopAdState();
}

class _SduiCollapsibleTopAdState extends State<SduiCollapsibleTopAd> {
  final ValueNotifier<double> _scrollPixels = ValueNotifier<double>(0.0);
  double _topAdHeight = 0.0;

  @override
  void dispose() {
    _scrollPixels.dispose();
    super.dispose();
  }

  void _updateScrollPixels(double pixels) {
    final clamped = pixels < 0 ? 0.0 : pixels;
    if ((_scrollPixels.value - clamped).abs() < 0.5) return;

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollPixels.value = clamped;
      });
    } else {
      _scrollPixels.value = clamped;
    }
  }

  void _onTopAdSizeChanged(Size size) {
    if ((_topAdHeight - size.height).abs() < 0.5) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _topAdHeight = size.height;
        });
      }
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification ||
        notification is ScrollEndNotification) {
      _updateScrollPixels(notification.metrics.pixels);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final measuredAd = _SduiMeasureSize(
      onChange: _onTopAdSizeChanged,
      child: widget.topAd,
    );

    return Column(
      children: [
        ValueListenableBuilder<double>(
          valueListenable: _scrollPixels,
          builder: (context, pixels, child) {
            if (_topAdHeight <= 0 || pixels <= 0) {
              return SduiAdVisibilityScope(
                isVisible: true,
                child: child!,
              );
            }
            final visibleHeight =
                (_topAdHeight - pixels).clamp(0.0, _topAdHeight);
            final isMostlyVisible = visibleHeight >= (_topAdHeight * 0.85);
            return SduiAdVisibilityScope(
              isVisible: isMostlyVisible,
              child: ClipRect(
                child: SizedBox(
                  height: visibleHeight,
                  width: double.infinity,
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    minHeight: _topAdHeight,
                    maxHeight: _topAdHeight,
                    child: child,
                  ),
                ),
              ),
            );
          },
          child: measuredAd,
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

class SduiAdBody extends StatelessWidget {
  final Widget child;
  final String? route;
  final bool disableTopAd;
  final bool disableBottomAd;

  const SduiAdBody({
    super.key,
    required this.child,
    this.route,
    this.disableTopAd = false,
    this.disableBottomAd = false,
  });

  String _resolveRoute(BuildContext context) {
    final raw =
        route ?? ModalRoute.of(context)?.settings.name ?? Get.currentRoute;
    return raw.trim();
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<SduiAdService>()) return child;

    final resolvedRoute = _resolveRoute(context);
    final routeKey = resolvedRoute.replaceAll('/', '').trim();
    final mappedPlacement = SduiAdService.defaultPlacementForRoute(
      resolvedRoute,
    );
    final defaultTopCode =
        mappedPlacement ?? (routeKey.isEmpty ? 'home-top' : '$routeKey-top');
    final defaultBottomCode =
        mappedPlacement ??
        (routeKey.isEmpty ? 'home-bottom' : '$routeKey-bottom');

    return Obx(() {
      final exactCfg = SduiAdService.to.getExactConfigForRoute(resolvedRoute);
      final topCode = SduiAdService.normalizePlacementCode(
        exactCfg?.topBanner.placementCode ?? defaultTopCode,
      );
      final bottomCode = SduiAdService.normalizePlacementCode(
        exactCfg?.bottomBanner.placementCode ?? defaultBottomCode,
      );

      final showTop =
          !disableTopAd &&
          ((exactCfg != null
                  ? (exactCfg.topBanner.enabled || mappedPlacement != null)
                  : mappedPlacement != null) ||
              SduiAdService.to.isPreviewActive(topCode));

      final showBottom =
          !disableBottomAd &&
          ((exactCfg != null
                  ? (exactCfg.bottomBanner.enabled || mappedPlacement != null)
                  : mappedPlacement != null) ||
              SduiAdService.to.isPreviewActive(bottomCode));

      if (!showTop && !showBottom) return child;

      final Widget bodyContent = showTop
          ? SduiCollapsibleTopAd(
              topAd: SduiAdSlot(
                placementCode: topCode,
                targetPosition: SduiAdPosition.top,
              ).paddingSymmetric(horizontal: 16),
              child: child,
            )
          : child;

      if (!showBottom) return bodyContent;

      return Column(
        children: [
          Expanded(child: bodyContent),
          SduiAdSlot(
            placementCode: bottomCode,
            targetPosition: SduiAdPosition.bottom,
          ),
        ],
      );
    });
  }
}

class _SduiMeasureSize extends SingleChildRenderObjectWidget {
  final ValueChanged<Size> onChange;

  const _SduiMeasureSize({required this.onChange, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _SduiMeasureSizeRenderObject(onChange);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _SduiMeasureSizeRenderObject renderObject,
  ) {
    renderObject.onChange = onChange;
  }
}

class _SduiMeasureSizeRenderObject extends RenderProxyBox {
  ValueChanged<Size> onChange;
  Size? _oldSize;

  _SduiMeasureSizeRenderObject(this.onChange);

  @override
  void performLayout() {
    super.performLayout();
    final newSize = child?.size ?? Size.zero;
    if (_oldSize == newSize) return;
    _oldSize = newSize;
    onChange(newSize);
  }
}

/// Drop-in SDUI in-list separator that injects an SDUI ad at [interval] (once, non-repeating).
class SduiAdSeparator extends StatelessWidget {
  final int index;
  final String? route;
  final int? interval;
  final int? adIndex;
  final String? placementCode;
  final Widget regularSeparator;
  final EdgeInsetsGeometry? padding;
  final bool ignorePositionFilter;

  const SduiAdSeparator({
    super.key,
    required this.index,
    this.route,
    this.interval,
    this.adIndex,
    this.placementCode,
    this.regularSeparator = const SizedBox.shrink(),
    this.padding,
    this.ignorePositionFilter = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<SduiAdService>()) return regularSeparator;

    final resolvedRoute =
        route ?? ModalRoute.of(context)?.settings.name ?? Get.currentRoute;
    final routeKey = resolvedRoute.replaceAll('/', '').trim();
    final mappedPlacement = SduiAdService.defaultPlacementForRoute(
      resolvedRoute,
    );
    final fallbackCode =
        mappedPlacement ??
        (routeKey.isEmpty ? 'general-feed' : '$routeKey-feed');

    return Obx(() {
      final exactCfg = SduiAdService.to.getExactConfigForRoute(resolvedRoute);
      final cfg = exactCfg ?? SduiAdService.to.getConfigForRoute(resolvedRoute);
      final rawCode =
          placementCode ?? exactCfg?.inList.placementCode ?? fallbackCode;
      final effectiveCode = SduiAdService.normalizePlacementCode(rawCode);
      final isDirectory = effectiveCode.contains('directory');
      final isPreview = SduiAdService.to.isPreviewActive(effectiveCode);
      final enabled =
          ignorePositionFilter ||
          placementCode != null ||
          isDirectory ||
          (exactCfg != null
              ? exactCfg.inList.enabled
              : (mappedPlacement != null || (cfg?.inList.enabled ?? false))) ||
          isPreview;
      final step = interval ?? cfg?.inList.interval ?? 3;
      if (!enabled || step <= 0) return regularSeparator;

      final oneBased = index + 1;
      if (oneBased != step) return regularSeparator;

      final targetPos = ignorePositionFilter ? null : SduiAdPosition.list;
      final rawAds = SduiAdService.to.getAdsForPlacement(effectiveCode);
      final hasVisibleAd = targetPos == null
          ? rawAds.isNotEmpty
          : rawAds.any(
              (a) =>
                  a.displayPosition == targetPos ||
                  a.displayPosition == SduiAdPosition.any,
            );

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          regularSeparator,
          Padding(
            padding: padding ?? EdgeInsets.zero,
            child: SduiAdSlot(
              placementCode: effectiveCode,
              adIndex: adIndex,
              targetPosition: targetPos,
            ),
          ),
          if (hasVisibleAd) regularSeparator,
        ],
      );
    });
  }
}
