import 'package:flutter/material.dart';

/// 只在"确实能滚"的时候显示滚动条：内容装得下就不出现。
///
/// 包在滚动视图（包括 [TextField] 内部的滚动）外面，并把同一个
/// [ScrollController] 交给两边。
class AutoScrollbar extends StatefulWidget {
  const AutoScrollbar({
    super.key,
    required this.controller,
    required this.child,
    this.thickness = 4,
  });

  final ScrollController controller;
  final Widget child;
  final double thickness;

  @override
  State<AutoScrollbar> createState() => _AutoScrollbarState();
}

class _AutoScrollbarState extends State<AutoScrollbar> {
  bool _scrollable = false;

  bool _onMetrics(ScrollMetricsNotification notification) {
    final bool scrollable = notification.metrics.maxScrollExtent > 0;
    if (scrollable != _scrollable && mounted) {
      setState(() => _scrollable = scrollable);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: Scrollbar(
        controller: widget.controller,
        thumbVisibility: _scrollable,
        thickness: widget.thickness,
        radius: const Radius.circular(2),
        child: widget.child,
      ),
    );
  }
}
