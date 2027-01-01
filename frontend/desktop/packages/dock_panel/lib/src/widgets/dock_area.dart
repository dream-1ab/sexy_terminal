import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/dock_manager.dart';
import '../theme/dock_theme.dart';
import 'dock_group_view.dart';
import 'dock_divider.dart';

/// The root widget that renders the entire dock layout tree.
class DockArea extends ConsumerWidget {
  const DockArea({super.key, this.theme, this.emptyBuilder});

  /// Optional theme override.
  final DockThemeData? theme;

  /// Builder for the empty state when no panels exist.
  final WidgetBuilder? emptyBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(dockManagerProvider);
    final themeData = theme ?? DockTheme.of(context);

    Widget child;
    if (layout.root == null) {
      child =
          emptyBuilder?.call(context) ??
          Center(
            child: Text(
              'No panels',
              style: TextStyle(color: themeData.tabTextColor),
            ),
          );
    } else {
      final root = layout.root!;
      final requested = layout.maximizedPanelId;
      final maximized = requested != null && _containsPanel(root, requested)
          ? requested
          : null;
      child = _buildNode(root, maximized);
    }

    return DockTheme(data: themeData, child: child);
  }
}

Widget _buildNode(DockNode node, String? maximizedPanelId) => switch (node) {
  DockGroup() => DockGroupView(group: node, maximizedPanelId: maximizedPanelId),
  DockSplit() => _DockSplitView(
    split: node,
    maximizedPanelId: maximizedPanelId,
  ),
};

bool _containsPanel(DockNode node, String id) => switch (node) {
  DockGroup() => node.panels.any((panel) => panel.id == id),
  DockSplit() => node.children.any((child) => _containsPanel(child, id)),
};

/// Renders a split node with resizable dividers between children.
class _DockSplitView extends ConsumerStatefulWidget {
  const _DockSplitView({required this.split, required this.maximizedPanelId});

  final DockSplit split;
  final String? maximizedPanelId;

  @override
  ConsumerState<_DockSplitView> createState() => _DockSplitViewState();
}

class _DockSplitViewState extends ConsumerState<_DockSplitView> {
  late List<double> _flexes;

  @override
  void initState() {
    super.initState();
    _flexes = List.of(widget.split.flexes);
  }

  @override
  void didUpdateWidget(_DockSplitView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.split.id != widget.split.id ||
        oldWidget.split.flexes.length != widget.split.flexes.length) {
      _flexes = List.of(widget.split.flexes);
    }
  }

  void _onDividerDrag(int index, double delta, double totalSize) {
    if (totalSize <= 0) return;
    final deltaFlex = delta / totalSize;
    setState(() {
      _flexes[index] += deltaFlex;
      _flexes[index + 1] -= deltaFlex;
      // Clamp minimum.
      const minFlex = 0.05;
      if (_flexes[index] < minFlex) {
        _flexes[index + 1] -= (minFlex - _flexes[index]);
        _flexes[index] = minFlex;
      }
      if (_flexes[index + 1] < minFlex) {
        _flexes[index] -= (minFlex - _flexes[index + 1]);
        _flexes[index + 1] = minFlex;
      }
    });
  }

  void _onDividerDragEnd() {
    ref
        .read(dockManagerProvider.notifier)
        .resizeSplit(widget.split.id, List.of(_flexes));
  }

  @override
  Widget build(BuildContext context) {
    final theme = DockTheme.of(context);
    final isHorizontal = widget.split.axis == DockAxis.horizontal;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalSize = isHorizontal
            ? constraints.maxWidth
            : constraints.maxHeight;
        final dividerTotal =
            theme.dividerThickness * (widget.split.children.length - 1);
        final availableSize = totalSize - dividerTotal;

        final maximized = widget.maximizedPanelId;
        final children = <Widget>[];
        for (var i = 0; i < widget.split.children.length; i++) {
          final node = widget.split.children[i];
          final visible = maximized == null || _containsPanel(node, maximized);
          final childSize = maximized != null && visible
              ? totalSize
              : (availableSize * _flexes[i]).clamp(0.0, totalSize);
          children.add(
            Offstage(
              key: ValueKey(node.id),
              offstage: !visible,
              child: TickerMode(
                enabled: visible,
                child: ExcludeFocus(
                  excluding: !visible,
                  child: SizedBox(
                    width: isHorizontal ? childSize : null,
                    height: isHorizontal ? null : childSize,
                    child: _buildNode(node, visible ? maximized : null),
                  ),
                ),
              ),
            ),
          );
          if (i < widget.split.children.length - 1) {
            children.add(
              Offstage(
                offstage: maximized != null,
                child: DockDivider(
                  axis: widget.split.axis,
                  thickness: theme.dividerThickness,
                  color: theme.dividerColor,
                  onDrag: (delta) => _onDividerDrag(i, delta, totalSize),
                  onDragEnd: _onDividerDragEnd,
                ),
              ),
            );
          }
        }

        return isHorizontal
            ? Row(children: children)
            : Column(children: children);
      },
    );
  }
}
