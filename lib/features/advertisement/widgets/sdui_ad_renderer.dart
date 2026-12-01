import 'package:flutter/material.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_service.dart';
import 'sdui_node_renderer.dart';

/// Root SDUI Advertisement Renderer.
/// Checks [schemaVersion], fires deduplicated impression, and delegates
/// rendering to the recursive [SduiNodeRenderer].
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_impressionFired) {
        _impressionFired = true;
        if (SduiAdService.to.isPreviewActive(widget.ad.placementCode)) return;
        SduiAdService.to.trackImpression(widget.ad);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ad.schemaVersion > widget.supportedSchemaVersion) {
      return const SizedBox.shrink();
    }
    return SduiNodeRenderer(ad: widget.ad, node: widget.ad.root);
  }
}
