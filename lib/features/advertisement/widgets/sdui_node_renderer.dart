import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import '../models/sdui_ad_model.dart';
import '../models/sdui_node.dart';
import '../services/sdui_ad_action_handler.dart';
import 'shared/sdui_media_view.dart';

/// Recursive Atomic SDUI Engine.
/// Renders ANY widget tree sent by backend JSON without hardcoded templates.
class SduiNodeRenderer extends StatelessWidget {
  static const int maxTreeDepth = 25;

  final SduiAdModel ad;
  final SduiNode node;
  final int depth;

  const SduiNodeRenderer({
    super.key,
    required this.ad,
    required this.node,
    this.depth = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (depth > maxTreeDepth) {
      return const SizedBox.shrink();
    }

    final Widget built = _buildNode(context);

    if (node.onTap.isExecutable && node.type != 'button') {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => SduiAdActionHandler.execute(
          ad: ad,
          action: node.onTap,
          source: node.type,
        ),
        child: built,
      );
    }

    return built;
  }

  Widget _buildChild(SduiNode? childNode) {
    if (childNode == null) return const SizedBox.shrink();
    return SduiNodeRenderer(ad: ad, node: childNode, depth: depth + 1);
  }

  List<Widget> _buildChildren(List<SduiNode> list) {
    return list
        .map((c) => SduiNodeRenderer(ad: ad, node: c, depth: depth + 1))
        .toList();
  }

  Widget _buildNode(BuildContext context) {
    final p = node.props;
    switch (node.type) {
      case 'container':
        return _buildContainer(p);
      case 'canvas_box':
        return _buildCanvasBox(p);
      case 'column':
        return Column(
          mainAxisAlignment: _parseMainAxis(p['mainAxisAlignment']),
          crossAxisAlignment: _parseCrossAxis(p['crossAxisAlignment']),
          mainAxisSize: p['mainAxisSize']?.toString() == 'max'
              ? MainAxisSize.max
              : MainAxisSize.min,
          children: _buildChildren(node.children),
        );
      case 'row':
        return Row(
          mainAxisAlignment: _parseMainAxis(p['mainAxisAlignment']),
          crossAxisAlignment: _parseCrossAxis(p['crossAxisAlignment']),
          mainAxisSize: p['mainAxisSize']?.toString() == 'min'
              ? MainAxisSize.min
              : MainAxisSize.max,
          children: _buildChildren(node.children),
        );
      case 'stack':
        return Stack(
          alignment: _parseAlignment(p['alignment']) ?? Alignment.topLeft,
          children: _buildChildren(node.children),
        );
      case 'padding':
        return Padding(
          padding: _parseEdgeInsets(p['padding']) ?? EdgeInsets.zero,
          child: _buildChild(node.child),
        );
      case 'sized_box':
        return SizedBox(
          width: _toDouble(p['width'])?.w,
          height: _toDouble(p['height'])?.h,
          child: node.child != null ? _buildChild(node.child) : null,
        );
      case 'expanded':
        return Expanded(
          flex: _toInt(p['flex']) ?? 1,
          child: _buildChild(node.child),
        );
      case 'flexible':
        return Flexible(
          flex: _toInt(p['flex']) ?? 1,
          fit: p['fit']?.toString() == 'tight'
              ? FlexFit.tight
              : FlexFit.loose,
          child: _buildChild(node.child),
        );
      case 'spacer':
        return Spacer(flex: _toInt(p['flex']) ?? 1);
      case 'align':
        return Align(
          alignment: _parseAlignment(p['alignment']) ?? Alignment.center,
          child: _buildChild(node.child),
        );
      case 'positioned':
        return Positioned(
          top: _toDouble(p['top'])?.h,
          bottom: _toDouble(p['bottom'])?.h,
          left: _toDouble(p['left'])?.w,
          right: _toDouble(p['right'])?.w,
          width: _toDouble(p['width'])?.w,
          height: _toDouble(p['height'])?.h,
          child: _buildChild(node.child),
        );
      case 'aspect_ratio':
        final ratio = _toDouble(p['aspectRatio']) ?? (16 / 9);
        return AspectRatio(
          aspectRatio: ratio > 0 ? ratio : (16 / 9),
          child: _buildChild(node.child),
        );
      case 'clip_rrect':
        return ClipRRect(
          borderRadius:
              BorderRadius.circular((_toDouble(p['borderRadius']) ?? 12).r),
          child: _buildChild(node.child),
        );
      case 'divider':
        return Divider(
          height: (_toDouble(p['height']) ?? 1).h,
          thickness: _toDouble(p['thickness']) ?? 1,
          color: parseSduiColor(p['color']?.toString()) ?? Colors.grey.shade200,
        );
      case 'text':
        return _buildText(p);
      case 'image':
        return _buildImage(p);
      case 'video':
        return SduiVideoView(
          url: p['url']?.toString() ?? '',
          thumbnailUrl: p['thumbnailUrl']?.toString(),
          aspectRatio: _toDouble(p['aspectRatio']) ?? 1.0,
          borderRadius: _toDouble(p['borderRadius']) ?? 12,
          fit: p['fit']?.toString() ?? 'cover',
          align: p['align']?.toString() ?? 'center',
          valign: p['valign']?.toString() ?? 'middle',
          autoPlay: _toBool(p['autoPlay'], fallback: true),
          loop: _toBool(p['loop'], fallback: true),
          mutedByDefault: _toBool(p['mutedByDefault'], fallback: true),
          showMuteToggle: _toBool(p['showMuteToggle'], fallback: true),
          showTimer: _toBool(p['showTimer'], fallback: true),
          durationSeconds: _toInt(p['durationSeconds']) ?? 0,
          durationText: p['durationText']?.toString(),
        );
      case 'avatar':
        final radius = (_toDouble(p['radius']) ?? 18).r;
        return ClipOval(
          child: SizedBox(
            width: radius * 2,
            height: radius * 2,
            child: CachedImg(
              url: p['url']?.toString() ?? '',
              fit: BoxFit.cover,
            ),
          ),
        );
      case 'button':
        return _buildButton(p);
      case 'badge':
        return _buildBadge(p);
      case 'icon':
        return Icon(
          _parseIcon(p['name']?.toString()),
          size: (_toDouble(p['size']) ?? 20).sp,
          color: parseSduiColor(p['color']?.toString()) ?? Colors.grey.shade700,
        );
      default:
        // Unknown future node type -> gracefully hide instead of crashing
        return const SizedBox.shrink();
    }
  }

  Widget _buildContainer(Map<String, dynamic> p) {
    final shape = p['shape']?.toString().trim().toLowerCase();
    final radius = _toDouble(p['borderRadius']) ?? 0;
    final elevation = _toDouble(p['elevation']) ?? 0;
    final borderWidth = _toDouble(p['borderWidth']) ?? 0;
    final borderStyle =
        p['borderStyle']?.toString().trim().toLowerCase() ?? 'solid';
    final bgColor = parseSduiColor(p['color']?.toString() ??
        p['backgroundColor']?.toString());
    final borderColor = parseSduiColor(p['borderColor']?.toString()) ??
        (borderWidth > 0
            ? (bgColor != null
                ? (bgColor.computeLuminance() > 0.5
                    ? Colors.black
                    : Colors.white)
                : Colors.black)
            : null);
    final rawGrad = p['gradientColors'];
    Gradient? gradient;
    if (rawGrad is List && rawGrad.length >= 2) {
      final colors = rawGrad
          .map((e) => parseSduiColor(e?.toString()))
          .whereType<Color>()
          .toList();
      if (colors.length >= 2) {
        gradient = LinearGradient(colors: colors);
      }
    }

    final rawOpacity = _toDouble(p['opacity']);
    final opacity = rawOpacity == null
        ? 1.0
        : (rawOpacity > 1.0 ? (rawOpacity / 100.0) : rawOpacity).clamp(0.0, 1.0);

    final isPolygonClip =
        shape == 'triangle' ||
        shape == 'diamond' ||
        shape == 'pentagon' ||
        shape == 'hexagon' ||
        shape == 'star';

    final hasBorder = borderColor != null && borderWidth > 0;
    final isDashedOrDotted =
        hasBorder && (borderStyle == 'dashed' || borderStyle == 'dotted');

    Widget buildDecoratedBox(
      BoxDecoration decoration, {
      BorderRadius? resolvedRadius,
    }) {
      Widget box = Container(
        width: p['width']?.toString() == 'infinity'
            ? double.infinity
            : _toDouble(p['width'])?.w,
        height: _toDouble(p['height'])?.h,
        margin: _parseEdgeInsets(p['margin']),
        padding: _parseEdgeInsets(p['padding']),
        alignment: _parseAlignment(p['alignment']),
        decoration: decoration,
        child: node.child != null ? _buildChild(node.child) : null,
      );
      if (isPolygonClip) {
        box = ClipPath(clipper: _SduiShapeClipper(shape!), child: box);
      } else if (shape == 'oval' || shape == 'ellipse') {
        box = ClipOval(child: box);
      }
      if (isDashedOrDotted || (hasBorder && isPolygonClip)) {
        box = CustomPaint(
          foregroundPainter: _SduiBorderPainter(
            shape: shape,
            borderRadius: resolvedRadius,
            borderColor: borderColor,
            borderWidth: borderWidth,
            borderStyle: borderStyle,
          ),
          child: box,
        );
      }
      return box;
    }

    final solidBorder =
        hasBorder && !isDashedOrDotted && !isPolygonClip
            ? Border.all(color: borderColor, width: borderWidth)
            : null;
    final shadows = elevation > 0
        ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: elevation * 4,
              offset: Offset(0, elevation),
            ),
          ]
        : null;

    Widget result;
    if (shape == 'arch' || shape == 'arch-bottom' || shape == 'inverted-arch') {
      result = LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 100.0;
          final archRadius = Radius.circular(w / 2);
          final borderRadius = shape == 'arch'
              ? BorderRadius.only(
                  topLeft: archRadius,
                  topRight: archRadius,
                  bottomLeft: radius > 0
                      ? Radius.circular(radius.r)
                      : Radius.zero,
                  bottomRight: radius > 0
                      ? Radius.circular(radius.r)
                      : Radius.zero,
                )
              : BorderRadius.only(
                  topLeft: radius > 0 ? Radius.circular(radius.r) : Radius.zero,
                  topRight: radius > 0
                      ? Radius.circular(radius.r)
                      : Radius.zero,
                  bottomLeft: archRadius,
                  bottomRight: archRadius,
                );
          return buildDecoratedBox(
            BoxDecoration(
              color: gradient == null ? bgColor : null,
              gradient: gradient,
              borderRadius: borderRadius,
              border: solidBorder,
              boxShadow: shadows,
            ),
            resolvedRadius: borderRadius,
          );
        },
      );
    } else if (shape == 'leaf') {
      result = LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 100.0;
          final h = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 100.0;
          final leafRadius = Radius.circular(math.min(w, h));
          final leafBorderRadius = BorderRadius.only(
            topLeft: leafRadius,
            bottomRight: leafRadius,
          );
          return buildDecoratedBox(
            BoxDecoration(
              color: gradient == null ? bgColor : null,
              gradient: gradient,
              borderRadius: leafBorderRadius,
              border: solidBorder,
              boxShadow: shadows,
            ),
            resolvedRadius: leafBorderRadius,
          );
        },
      );
    } else if (shape == 'circle') {
      result = buildDecoratedBox(
        BoxDecoration(
          shape: BoxShape.circle,
          color: gradient == null ? bgColor : null,
          gradient: gradient,
          border: solidBorder,
          boxShadow: shadows,
        ),
      );
    } else {
      final effectiveRadius = (shape == 'pill' || shape == 'capsule')
          ? BorderRadius.circular(999)
          : (radius > 0 ? BorderRadius.circular(radius.r) : null);
      result = buildDecoratedBox(
        BoxDecoration(
          color: gradient == null ? bgColor : null,
          gradient: gradient,
          borderRadius: isPolygonClip || shape == 'oval' || shape == 'ellipse'
              ? null
              : effectiveRadius,
          border: isPolygonClip ? null : solidBorder,
          boxShadow: shadows,
        ),
        resolvedRadius: effectiveRadius,
      );
    }

    if (opacity < 1.0) {
      return Opacity(opacity: opacity, child: result);
    }
    return result;
  }

  Widget _buildCanvasBox(Map<String, dynamic> p) {
    final baseWidth = _toDouble(p['baseWidth']) ?? 362;
    final baseHeight = _toDouble(p['baseHeight']) ?? 195;
    final radius = _toDouble(p['borderRadius']) ?? 16;
    final bgColor =
        parseSduiColor(p['backgroundColor']?.toString()) ?? Colors.white;
    final aspect = baseHeight > 0 ? (baseWidth / baseHeight) : 1.85;

    return Container(
      margin: _parseEdgeInsets(p['margin']),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius.r),
        child: AspectRatio(
          aspectRatio: aspect,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = constraints.maxWidth / baseWidth;
              return Stack(
                fit: StackFit.expand,
                children: node.children.map((item) {
                  if (item.type != 'canvas_item' || item.child == null) {
                    return SduiNodeRenderer(
                      ad: ad,
                      node: item,
                      depth: depth + 1,
                    );
                  }
                  final ip = item.props;
                  final x = (_toDouble(ip['x']) ?? 0) * scale;
                  final y = (_toDouble(ip['y']) ?? 0) * scale;
                  final w = (_toDouble(ip['width']) ?? 100) * scale;
                  final h = (_toDouble(ip['height']) ?? 40) * scale;
                  return Positioned(
                    left: x,
                    top: y,
                    width: w,
                    height: h,
                    child: SduiNodeRenderer(
                      ad: ad,
                      node: item.child!,
                      depth: depth + 1,
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildText(Map<String, dynamic> p) {
    final isItalic = _toBool(p['italic']);
    final isUnderline = _toBool(p['underline']);
    final family = p['fontFamily']?.toString().trim();
    return Text(
      p['value']?.toString() ?? p['text']?.toString() ?? '',
      maxLines: _toInt(p['maxLines']),
      overflow:
          _toInt(p['maxLines']) != null ? TextOverflow.ellipsis : null,
      textAlign: _parseTextAlign(p['textAlign']),
      style: TextStyle(
        fontFamily: (family != null && family.isNotEmpty) ? family : null,
        fontSize: (_toDouble(p['fontSize']) ?? 14).sp,
        fontWeight: _parseFontWeight(p['fontWeight']),
        fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
        decoration: isUnderline ? TextDecoration.underline : TextDecoration.none,
        color: parseSduiColor(p['color']?.toString()) ?? const Color(0xFF1A1A1A),
        height: _toDouble(p['height']),
        letterSpacing: _toDouble(p['letterSpacing']),
      ),
    );
  }

  Widget _buildImage(Map<String, dynamic> p) {
    final radius = _toDouble(p['borderRadius']) ?? 0;
    final rawUrl = (p['url'] ?? p['src'] ?? '').toString().trim();
    final isPlaceholder =
        rawUrl.isEmpty || rawUrl == '[uploaded]' || !rawUrl.contains('.');

    final Widget img = isPlaceholder
        ? Container(
            width: p['width']?.toString() == 'infinity'
                ? double.infinity
                : _toDouble(p['width'])?.w,
            height: _toDouble(p['height'])?.h,
            color: Colors.black.withValues(alpha: 0.06),
            alignment: Alignment.center,
            child: Icon(
              Icons.image_outlined,
              color: Colors.grey.shade500,
              size: 28.sp,
            ),
          )
        : CachedImg(
            url: rawUrl,
            fit: _parseBoxFit(p['fit']),
            width: p['width']?.toString() == 'infinity'
                ? double.infinity
                : _toDouble(p['width'])?.w,
            height: _toDouble(p['height'])?.h,
          );
    if (radius > 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius.r),
        child: img,
      );
    }
    return img;
  }

  Widget _buildBadge(Map<String, dynamic> p) {
    final bg = parseSduiColor(p['backgroundColor']?.toString()) ??
        const Color(0x88000000);
    final fg = parseSduiColor(p['textColor']?.toString()) ?? Colors.white;
    final radius = _toDouble(p['borderRadius']) ?? 4;
    return Container(
      padding: _parseEdgeInsets(p['padding']) ??
          EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius.r),
      ),
      child: Text(
        p['text']?.toString() ?? 'AD',
        style: TextStyle(
          color: fg,
          fontSize: (_toDouble(p['fontSize']) ?? 10).sp,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildButton(Map<String, dynamic> p) {
    final style = p['style']?.toString().toLowerCase() ?? 'filled_pill';
    final text = p['text']?.toString() ?? 'Learn More';
    final bg = parseSduiColor(p['backgroundColor']?.toString()) ??
        const Color(0xFFEAE7DF);
    final fg = parseSduiColor(p['textColor']?.toString()) ??
        const Color(0xFF111111);
    final radius = _toDouble(p['borderRadius']) ?? 12;
    final showArrow = _toBool(p['showArrow'], fallback: false);
    final fullWidth = _toBool(p['fullWidth'], fallback: true);
    final fontSize =
        _toDouble(p['fontSize']) ?? (style == 'compact_pill' ? 11.5 : 14);
    final family = p['fontFamily']?.toString().trim();
    final fontWeight = _parseFontWeight(p['fontWeight'] ?? 'semibold');
    final isItalic = _toBool(p['italic']);
    final isUnderline = _toBool(p['underline']);

    void handleTap() {
      if (node.onTap.isExecutable) {
        SduiAdActionHandler.execute(
          ad: ad,
          action: node.onTap,
          source: 'button',
        );
      }
    }

    if (style == 'text') {
      return InkWell(
        onTap: handleTap,
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 12.w),
          alignment: Alignment.center,
          child: _buttonLabel(
            text,
            fg,
            fontSize,
            showArrow,
            fontFamily: family,
            fontWeight: fontWeight,
            isItalic: isItalic,
            isUnderline: isUnderline,
          ),
        ),
      );
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(radius.r),
      child: InkWell(
        onTap: handleTap,
        borderRadius: BorderRadius.circular(radius.r),
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: style == 'compact_pill'
              ? EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h)
              : EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          alignment: Alignment.center,
          child: _buttonLabel(
            text,
            fg,
            fontSize,
            showArrow,
            fontFamily: family,
            fontWeight: fontWeight,
            isItalic: isItalic,
            isUnderline: isUnderline,
          ),
        ),
      ),
    );
  }

  Widget _buttonLabel(
    String text,
    Color fg,
    double fontSize,
    bool showArrow, {
    String? fontFamily,
    FontWeight fontWeight = FontWeight.w600,
    bool isItalic = false,
    bool isUnderline = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: fg,
            fontSize: fontSize.sp,
            fontFamily:
                (fontFamily != null && fontFamily.isNotEmpty) ? fontFamily : null,
            fontWeight: fontWeight,
            fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
            decoration:
                isUnderline ? TextDecoration.underline : TextDecoration.none,
          ),
        ),
        if (showArrow) ...[
          SizedBox(width: 4.w),
          Icon(Icons.chevron_right_rounded, size: (fontSize + 4).sp, color: fg),
        ],
      ],
    );
  }

  // --- Safe Parsing Helpers ---

  static double? _toDouble(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

  static int? _toInt(dynamic v) =>
      v is int ? v : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? ''));

  static bool _toBool(dynamic v, {bool fallback = false}) {
    if (v is bool) return v;
    final s = v?.toString().toLowerCase().trim();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return fallback;
  }

  static EdgeInsets? _parseEdgeInsets(dynamic json) {
    if (json == null) return null;
    if (json is num) return EdgeInsets.all(json.toDouble().w);
    if (json is Map<String, dynamic>) {
      final h = _toDouble(json['horizontal']);
      final v = _toDouble(json['vertical']);
      return EdgeInsets.only(
        left: (_toDouble(json['left']) ?? h ?? 0).w,
        right: (_toDouble(json['right']) ?? h ?? 0).w,
        top: (_toDouble(json['top']) ?? v ?? 0).h,
        bottom: (_toDouble(json['bottom']) ?? v ?? 0).h,
      );
    }
    return null;
  }

  static MainAxisAlignment _parseMainAxis(dynamic v) {
    switch (v?.toString()) {
      case 'center':
        return MainAxisAlignment.center;
      case 'end':
        return MainAxisAlignment.end;
      case 'spaceBetween':
        return MainAxisAlignment.spaceBetween;
      case 'spaceAround':
        return MainAxisAlignment.spaceAround;
      case 'spaceEvenly':
        return MainAxisAlignment.spaceEvenly;
      default:
        return MainAxisAlignment.start;
    }
  }

  static CrossAxisAlignment _parseCrossAxis(dynamic v) {
    switch (v?.toString()) {
      case 'center':
        return CrossAxisAlignment.center;
      case 'end':
        return CrossAxisAlignment.end;
      case 'stretch':
        return CrossAxisAlignment.stretch;
      default:
        return CrossAxisAlignment.start;
    }
  }

  static Alignment? _parseAlignment(dynamic v) {
    switch (v?.toString()) {
      case 'center':
        return Alignment.center;
      case 'topLeft':
        return Alignment.topLeft;
      case 'topRight':
        return Alignment.topRight;
      case 'bottomLeft':
        return Alignment.bottomLeft;
      case 'bottomRight':
        return Alignment.bottomRight;
      case 'centerLeft':
        return Alignment.centerLeft;
      case 'centerRight':
        return Alignment.centerRight;
      default:
        return null;
    }
  }

  static TextAlign? _parseTextAlign(dynamic v) {
    switch (v?.toString()) {
      case 'center':
        return TextAlign.center;
      case 'right':
      case 'end':
        return TextAlign.right;
      default:
        return TextAlign.left;
    }
  }

  static FontWeight _parseFontWeight(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'bold':
      case 'w700':
        return FontWeight.w700;
      case 'semibold':
      case 'w600':
        return FontWeight.w600;
      case 'medium':
      case 'w500':
        return FontWeight.w500;
      default:
        return FontWeight.w400;
    }
  }

  static BoxFit _parseBoxFit(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'contain':
        return BoxFit.contain;
      case 'fill':
        return BoxFit.fill;
      default:
        return BoxFit.cover;
    }
  }

  static IconData _parseIcon(String? name) {
    switch (name?.toLowerCase().trim()) {
      case 'help_outline':
        return Icons.help_outline_rounded;
      case 'info_outline':
        return Icons.info_outline_rounded;
      case 'chevron_right':
        return Icons.chevron_right_rounded;
      case 'close':
        return Icons.close_rounded;
      case 'phone':
        return Icons.phone_rounded;
      case 'open_in_new':
        return Icons.open_in_new_rounded;
      case 'star':
        return Icons.star_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }
}

class _SduiShapeClipper extends CustomClipper<Path> {
  final String shape;
  const _SduiShapeClipper(this.shape);

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    switch (shape) {
      case 'triangle':
        return Path()
          ..moveTo(cx, 0)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      case 'diamond':
        return Path()
          ..moveTo(cx, 0)
          ..lineTo(w, cy)
          ..lineTo(cx, h)
          ..lineTo(0, cy)
          ..close();
      case 'pentagon':
        return _regularPolygon(cx, cy, math.min(cx, cy), 5);
      case 'hexagon':
        return _regularPolygon(cx, cy, math.min(cx, cy), 6);
      case 'star':
        return _starPath(cx, cy, math.min(cx, cy), math.min(cx, cy) * 0.45, 5);
      default:
        return Path()..addRect(Rect.fromLTWH(0, 0, w, h));
    }
  }

  Path _regularPolygon(double cx, double cy, double r, int sides) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / sides);
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  Path _starPath(
    double cx,
    double cy,
    double outerR,
    double innerR,
    int points,
  ) {
    final path = Path();
    final total = points * 2;
    for (int i = 0; i < total; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + (math.pi * i / points);
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  @override
  bool shouldReclip(covariant _SduiShapeClipper oldClipper) =>
      oldClipper.shape != shape;
}

class _SduiBorderPainter extends CustomPainter {
  final String? shape;
  final BorderRadius? borderRadius;
  final Color borderColor;
  final double borderWidth;
  final String borderStyle;

  const _SduiBorderPainter({
    required this.shape,
    required this.borderRadius,
    required this.borderColor,
    required this.borderWidth,
    required this.borderStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (borderWidth <= 0 || size.isEmpty) return;

    final inset = borderWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      math.max(0.0, size.width - borderWidth),
      math.max(0.0, size.height - borderWidth),
    );
    if (rect.width <= 0 || rect.height <= 0) return;

    final path = _buildPath(rect);
    final paint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    if (borderStyle == 'dotted') {
      paint.strokeCap = StrokeCap.round;
      final step = math.max(borderWidth * 2.0, 4.0);
      for (final metric in path.computeMetrics()) {
        double distance = 0;
        while (distance < metric.length) {
          final tangent = metric.getTangentForOffset(distance);
          if (tangent != null) {
            canvas.drawCircle(
              tangent.position,
              borderWidth / 2,
              Paint()
                ..color = borderColor
                ..style = PaintingStyle.fill,
            );
          }
          distance += step;
        }
      }
      return;
    }

    if (borderStyle == 'dashed') {
      final dashLen = math.max(borderWidth * 2.0, 6.0);
      final gapLen = math.max(borderWidth * 1.2, 4.0);
      for (final metric in path.computeMetrics()) {
        double distance = 0;
        while (distance < metric.length) {
          final next = math.min(distance + dashLen, metric.length);
          canvas.drawPath(metric.extractPath(distance, next), paint);
          distance = next + gapLen;
        }
      }
      return;
    }

    canvas.drawPath(path, paint);
  }

  Path _buildPath(Rect rect) {
    if (shape == 'circle') {
      final d = math.min(rect.width, rect.height);
      final circleRect = Rect.fromCenter(
        center: rect.center,
        width: d,
        height: d,
      );
      return Path()..addOval(circleRect);
    }
    if (shape == 'oval' || shape == 'ellipse') {
      return Path()..addOval(rect);
    }
    if (shape == 'triangle' ||
        shape == 'diamond' ||
        shape == 'pentagon' ||
        shape == 'hexagon' ||
        shape == 'star') {
      final raw = _SduiShapeClipper(shape!).getClip(rect.size);
      return raw.shift(rect.topLeft);
    }
    if (borderRadius != null) {
      return Path()..addRRect(borderRadius!.toRRect(rect));
    }
    return Path()..addRect(rect);
  }

  @override
  bool shouldRepaint(covariant _SduiBorderPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.borderWidth != borderWidth ||
      oldDelegate.borderStyle != borderStyle;
}
