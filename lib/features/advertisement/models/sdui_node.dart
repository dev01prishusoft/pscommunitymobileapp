import 'package:flutter/foundation.dart';
import 'sdui_action.dart';

/// Represents a single recursive atomic node in a server-driven UI tree.
/// Any layout (Row, Column, Stack, Container, Text, Image, Video, Button, etc.)
/// is constructed dynamically from backend JSON without hardcoded templates.
@immutable
class SduiNode {
  final String type;
  final Map<String, dynamic> props;
  final SduiNode? child;
  final List<SduiNode> children;
  final SduiAction onTap;

  const SduiNode({
    required this.type,
    this.props = const {},
    this.child,
    this.children = const [],
    this.onTap = const SduiAction(),
  });

  factory SduiNode.empty() => const SduiNode(type: 'sized_box');

  factory SduiNode.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) {
      return SduiNode.empty();
    }

    final type = (json['type'] ?? 'sized_box').toString().trim().toLowerCase();
    final child = json['child'] is Map<String, dynamic>
        ? SduiNode.fromJson(json['child'])
        : null;

    final rawChildren = json['children'];
    final children = rawChildren is List
        ? rawChildren
            .whereType<Map<String, dynamic>>()
            .map(SduiNode.fromJson)
            .toList()
        : const <SduiNode>[];

    final onTap = SduiAction.fromJson(json['onTap'] ?? json['action']);

    return SduiNode(
      type: type,
      props: json,
      child: child,
      children: children,
      onTap: onTap,
    );
  }
}
