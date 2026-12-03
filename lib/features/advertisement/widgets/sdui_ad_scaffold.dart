import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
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
    final raw = route ??
        ModalRoute.of(context)?.settings.name ??
        Get.currentRoute;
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

      final showTop = !disableTopAd &&
          ((exactCfg != null
                  ? (exactCfg.topBanner.enabled || mappedPlacement != null)
                  : mappedPlacement != null) ||
              SduiAdService.to.isPreviewActive(topCode));

      final showBottom = !disableBottomAd &&
          ((exactCfg != null
                  ? (exactCfg.bottomBanner.enabled || mappedPlacement != null)
                  : mappedPlacement != null) ||
              SduiAdService.to.isPreviewActive(bottomCode));

      if (!showTop && !showBottom) return child;

      return Column(
        children: [
          if (showTop)
            SduiAdSlot(
              placementCode: topCode,
              targetPosition: SduiAdPosition.top,
            ),
          Expanded(child: child),
          if (showBottom)
            SduiAdSlot(
              placementCode: bottomCode,
              targetPosition: SduiAdPosition.bottom,
            ),
        ],
      );
    });
  }
}

/// Drop-in SDUI in-list separator that injects an SDUI ad every [interval] items.
class SduiAdSeparator extends StatelessWidget {
  final int index;
  final String? route;
  final int? interval;
  final int? adIndex;
  final String? placementCode;
  final bool repeat;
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
    this.repeat = false,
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
      final shouldShow = repeat ? (oneBased % step == 0) : (oneBased == step);
      if (!shouldShow) return regularSeparator;

      final computedAdIndex =
          adIndex ?? (repeat ? (oneBased ~/ step) - 1 : 0);

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          regularSeparator,
          Padding(
            padding: padding ?? EdgeInsets.zero,
            child: SduiAdSlot(
              placementCode: effectiveCode,
              adIndex: computedAdIndex,
              targetPosition: ignorePositionFilter ? null : SduiAdPosition.list,
            ),
          ),
        ],
      );
    });
  }
}
