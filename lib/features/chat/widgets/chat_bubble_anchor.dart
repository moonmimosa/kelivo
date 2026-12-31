import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lets a baseline-aligned row share a vertical anchor between the avatar
/// center and the center of the first line of the bubble.
class ChatBubbleAnchor extends SingleChildRenderObjectWidget {
  const ChatBubbleAnchor({
    super.key,
    required this.offset,
    required super.child,
  });

  final double offset;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderChatBubbleAnchor(offset);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderChatBubbleAnchor).offset = offset;
  }
}

class _RenderChatBubbleAnchor extends RenderProxyBox {
  _RenderChatBubbleAnchor(this._offset);

  double _offset;

  set offset(double value) {
    if (_offset == value) return;
    _offset = value;
    markNeedsLayout();
  }

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) => _offset;

  @override
  double computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _offset;
}
