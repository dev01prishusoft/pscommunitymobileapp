import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_service.dart';
import 'sdui_ad_scaffold.dart';
import 'sdui_node_renderer.dart';

/// Root SDUI Advertisement Renderer.
/// Checks [schemaVersion], fires deduplicated impression only when visible on
/// the active screen/slide, and delegates rendering to [SduiNodeRenderer].
class SduiAdRenderer extends StatefulWidget {
  final SduiAdModel ad;
  final int supportedSchemaVersion;

  const SduiAdRenderer({
    super.key,
    required this.ad,
    this.supportedSchemaVersion = 1,
  });

  @override
  State<SduiAdRenderer> createState() => _SduiAdRendererState();
}

class _SduiAdRendererState extends State<SduiAdRenderer> {
  bool _impressionFired = false;

  @override
  void initState() {
    super.initState();
    _scheduleImpressionCheck();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleImpressionCheck();
  }

  @override
  void didUpdateWidget(covariant SduiAdRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ad.adId != widget.ad.adId ||
        oldWidget.ad.placementCode != widget.ad.placementCode) {
      _impressionFired = false;
      _scheduleImpressionCheck();
    }
  }

  void _scheduleImpressionCheck() {
    if (_impressionFired) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryTrackImpression());
  }

  void _tryTrackImpression() {
    if (!mounted || _impressionFired) return;
    if (widget.ad.schemaVersion > widget.supportedSchemaVersion) return;
    if (!Get.isRegistered<SduiAdService>()) return;

    // Only track for the active screen/tab and the currently visible carousel slide
    if (!TickerMode.valuesOf(context).enabled) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    if (!SduiAdVisibilityScope.of(context)) return;

    if (SduiAdService.to.isPreviewActive(widget.ad.placementCode)) return;

    _impressionFired = true;
    SduiAdService.to.trackImpression(widget.ad);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ad.schemaVersion > widget.supportedSchemaVersion) {
      return const SizedBox.shrink();
    }
    return SduiNodeRenderer(ad: widget.ad, node: widget.ad.root);
  }
}
