import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paneldock/src/dock_layout.dart';

/// Host-owned content for a stable panel ID.
@immutable
class DockPanel {
  /// Human-readable tab label.
  final String title;

  /// Remains mounted while the tab is open, including when inactive.
  final Widget child;

  /// Defines one tab and its independent content.
  const DockPanel({
    required this.title,
    required this.child,
  });
}

/// Captions and accessible names for docking commands.
@immutable
class DockLabels {
  /// Upper dock command.
  final String top;

  /// Lower dock command.
  final String bottom;

  /// New floating group command.
  final String detach;

  /// Hide a tab.
  final String close;

  /// Shift towards the start.
  final String earlier;

  /// Shift towards the end.
  final String later;

  /// Floating drag handle.
  final String move;

  /// Divider or corner handle.
  final String resize;

  /// Empty dock invitation.
  final String drop;

  /// Current tab menu.
  final String options;

  /// Replaces the default English strings.
  const DockLabels({
    this.top = 'Dock above',
    this.bottom = 'Dock below',
    this.detach = 'Float panel',
    this.close = 'Close panel',
    this.earlier = 'Move earlier',
    this.later = 'Move later',
    this.move = 'Move palette',
    this.resize = 'Resize',
    this.drop = 'Drop a panel',
    this.options = 'Panel options',
  });
}

/// Two dock areas and a stack of palettes sharing a single Flutter view.
///
/// Supply a bounded region. Feed each [onChanged] layout back on the next
/// build and keep any persistent storage in the host application.
class DockWorkspace extends StatefulWidget {
  /// Tab groups in the current layout.
  final DockLayout layout;

  /// Available panels keyed by stable, nonlocalized IDs.
  final Map<String, DockPanel> panels;

  /// Accepts live geometry and tab edits.
  final ValueChanged<DockLayout> onChanged;

  /// Optional boundary for writing the latest layout to storage.
  final VoidCallback? onChangeEnd;

  /// Main editor or document area.
  final Widget child;

  /// Localized actions.
  final DockLabels labels;

  /// Binds the workspace to an immutable layout.
  const DockWorkspace({
    super.key,
    required this.layout,
    required this.panels,
    required this.onChanged,
    required this.child,
    this.labels = const DockLabels(),
    this.onChangeEnd,
  });

  @override
  State<DockWorkspace> createState() => _DockWorkspaceState();
}

/// Scopes tab drags and state identity to the current workspace.
class _DockWorkspaceState extends State<DockWorkspace> {
  /// Maintains panel state across group changes.
  final Map<String, GlobalKey> _keys = {};

  /// Prevents another workspace accepting a tab that belongs here.
  final Object _scope = Object();

  /// Latest layout including events between two frames.
  late DockLayout _live = widget.layout;

  @override
  void didUpdateWidget(DockWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    _live = widget.layout;
  }

  /// Reports a new snapshot, coalescing continuous geometry changes.
  void _update(DockLayout next, {bool commit = true}) {
    _live = next;
    widget.onChanged(next);
    if (commit) {
      widget.onChangeEnd?.call();
    }
  }

  /// Moves a tab or docks a previously floating group.
  void _drop(String panel, String group, String? before) => _update(_live.move(panel, destination: group, before: before));

  /// Transfers ownership of the same keyed content when a tab moves.
  Map<String, Widget> _content() {
    final Map<String, Widget> result = {};
    for (final DockGroup group in _live.groups) {
      for (final String id in group.panels) {
        final DockPanel? panel = widget.panels[id];
        if (panel == null) {
          throw FlutterError('Panel "$id" is missing from DockWorkspace.panels.');
        }
        result[id] = KeyedSubtree(
          key: _keys.putIfAbsent(id, () => GlobalKey(debugLabel: id)),
          child: panel.child,
        );
      }
    }
    _keys.removeWhere((id, _) => !result.containsKey(id));
    return result;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (!constraints.hasBoundedHeight || !constraints.hasBoundedWidth) {
        throw FlutterError('DockWorkspace requires bounded constraints.');
      }
      final Size size = constraints.biggest;
      final Map<String, Widget> content = _content();
      final double limit = math.max(0, size.width - 64);
      final double width = _live.width.clamp(math.min(180, limit), limit);
      final double available = math.max(0, size.height - 8);
      final double minimum = math.min(100, available / 2);
      final double top = (_live.split * available).clamp(minimum, available - minimum);
      final DockLabels labels = widget.labels;

      /// Uses the latest geometry so multiple deltas between frames accumulate.
      void adjust(String id, Offset delta, {bool resize = false}) {
        final Rect frame = _live.groups.firstWhere((group) => group.id == id).fit(size);
        final Rect next = resize
            ? Rect.fromLTWH(
                frame.left,
                frame.top,
                (frame.width + delta.dx).clamp(math.min(200, size.width - frame.left), size.width - frame.left),
                (frame.height + delta.dy).clamp(math.min(132, size.height - frame.top), size.height - frame.top),
              )
            : Rect.fromLTWH(
                (frame.left + delta.dx).clamp(0, math.max(0, size.width - frame.width)),
                (frame.top + delta.dy).clamp(0, math.max(0, size.height - frame.height)),
                frame.width,
                frame.height,
              );
        _update(_live.place(id, next), commit: false);
      }

      return Stack(
        fit: .expand,
        children: [
          Positioned.fill(
            right: width + 8,
            child: DragTarget<_TabData>(
              onWillAcceptWithDetails: (details) => details.data.scope == _scope,
              onAcceptWithDetails: (details) {
                final RenderBox box = context.findRenderObject()! as RenderBox;
                final Offset point = box.globalToLocal(details.offset);
                _update(_live.detach(details.data.panel, bounds: point & const Size(300, 340)));
              },
              builder: (context, candidates, rejected) => Stack(
                fit: .expand,
                children: [
                  widget.child,
                  if (candidates.isNotEmpty) IgnorePointer(child: ColoredBox(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.09))),
                ],
              ),
            ),
          ),
          if (width > 0)
            Positioned(
              top: 0,
              bottom: 0,
              right: width,
              width: 8,
              child: _Grip(
                label: labels.resize,
                cursor: SystemMouseCursors.resizeLeftRight,
                onMove: (delta) => _update(_live.resize(width: (_live.width.clamp(math.min(180, limit), limit) - delta.dx).clamp(math.min(180, limit), limit)), commit: false),
                onEnd: widget.onChangeEnd,
              ),
            ),
          if (width > 0 && available > 0)
            Positioned(
              top: top,
              right: 0,
              width: width,
              height: 8,
              child: _Grip(
                label: labels.resize,
                cursor: SystemMouseCursors.resizeUpDown,
                onMove: (delta) => _update(_live.resize(split: (_live.split + delta.dy / available).clamp(minimum / available, 1 - minimum / available)), commit: false),
                onEnd: widget.onChangeEnd,
              ),
            ),
          for (final DockGroup group in _live.groups)
            Positioned.fromRect(
              key: ValueKey(group.id),
              rect: group.bounds != null ? group.fit(size) : Rect.fromLTWH(size.width - width, group.id == DockLayout.upper ? 0 : top + 8, width, group.id == DockLayout.upper ? top : available - top),
              child: _GroupView(
                group: group,
                content: content,
                panels: widget.panels,
                labels: labels,
                scope: _scope,
                onSelect: (id) => _update(_live.select(id)),
                onClose: (id) => _update(_live.close(id)),
                onFloat: (id) => _update(_live.detach(id)),
                onDrop: _drop,
                onMove: (delta) => adjust(group.id, delta),
                onResize: (delta) => adjust(group.id, delta, resize: true),
                onEnd: widget.onChangeEnd,
                onActivate: () {
                  if (group.bounds != null && _live.groups.last.id != group.id) {
                    _update(_live.select(group.selected!));
                  }
                },
              ),
            ),
        ],
      );
    },
  );
}

/// Payload scoped to its originating workspace.
typedef _TabData = ({Object scope, String panel});

/// Keyboard-accessible geometry adjustment with a visible focus ring.
class _Grip extends StatefulWidget {
  /// Accessible purpose.
  final String label;

  /// Direction hint for desktop pointers.
  final MouseCursor cursor;

  /// Applies a logical pixel delta.
  final ValueChanged<Offset> onMove;

  /// Marks a completed edit.
  final VoidCallback? onEnd;

  /// Optional palette handle glyph.
  final IconData? icon;

  /// Creates a handle inside a bounded strip or corner.
  const _Grip({
    required this.label,
    required this.cursor,
    required this.onMove,
    this.onEnd,
    this.icon,
  });

  @override
  State<_Grip> createState() => _GripState();
}

/// Supports arrows as an alternative to drag handles.
class _GripState extends State<_Grip> {
  /// Focus feedback for narrow grips.
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Semantics(
      label: widget.label,
      child: Focus(
        onFocusChange: (value) => setState(() => _focused = value),
        onKeyEvent: (node, event) {
          if (event is KeyUpEvent) {
            return KeyEventResult.ignored;
          }
          final Offset? delta = switch (event.logicalKey) {
            LogicalKeyboardKey.arrowLeft => const Offset(-8, 0),
            LogicalKeyboardKey.arrowRight => const Offset(8, 0),
            LogicalKeyboardKey.arrowUp => const Offset(0, -8),
            LogicalKeyboardKey.arrowDown => const Offset(0, 8),
            _ => null,
          };
          if (delta == null) {
            return KeyEventResult.ignored;
          }
          widget.onMove(delta);
          widget.onEnd?.call();
          return KeyEventResult.handled;
        },
        child: MouseRegion(
          cursor: widget.cursor,
          child: GestureDetector(
            behavior: .opaque,
            onPanUpdate: (event) => widget.onMove(event.delta),
            onPanEnd: (_) => widget.onEnd?.call(),
            onPanCancel: widget.onEnd,
            child: ColoredBox(color: _focused ? colors.primaryContainer : colors.surfaceContainerHighest, child: widget.icon == null ? const SizedBox.expand() : Icon(widget.icon, size: 18)),
          ),
        ),
      ),
    );
  }
}

/// Operations on the selected panel, independent of drag gestures.
enum _Action { upper, lower, detach, earlier, later, close }

/// One independently selected group of live panels.
class _GroupView extends StatelessWidget {
  /// Immutable tab order.
  final DockGroup group;

  /// Keyed host content.
  final Map<String, Widget> content;

  /// Title catalogue.
  final Map<String, DockPanel> panels;

  /// Localized action names.
  final DockLabels labels;

  /// Local drag identity.
  final Object scope;

  /// Changes the active tab.
  final ValueChanged<String> onSelect;

  /// Removes the active tab.
  final ValueChanged<String> onClose;

  /// Detaches the active tab.
  final ValueChanged<String> onFloat;

  /// Moves or reorders a tab.
  final void Function(String, String, String?) onDrop;

  /// Translates a floating frame.
  final ValueChanged<Offset> onMove;

  /// Resizes a floating frame.
  final ValueChanged<Offset> onResize;

  /// Brings a floating frame forward.
  final VoidCallback onActivate;

  /// Completes a continuous interaction.
  final VoidCallback? onEnd;

  /// Binds a group to its workspace callbacks.
  const _GroupView({
    required this.group,
    required this.content,
    required this.panels,
    required this.labels,
    required this.scope,
    required this.onSelect,
    required this.onClose,
    required this.onFloat,
    required this.onDrop,
    required this.onMove,
    required this.onResize,
    required this.onActivate,
    this.onEnd,
  });

  /// Executes the selected keyboard or menu operation.
  void _act(_Action action) {
    final String id = group.selected!;
    final int index = group.panels.indexOf(id);
    switch (action) {
      case _Action.upper:
        onDrop(id, DockLayout.upper, null);
      case _Action.lower:
        onDrop(id, DockLayout.lower, null);
      case _Action.detach:
        onFloat(id);
      case _Action.close:
        onClose(id);
      case _Action.earlier:
        onDrop(id, group.id, group.panels[index - 1]);
      case _Action.later:
        onDrop(id, group.id, index + 2 < group.panels.length ? group.panels[index + 2] : null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool floating = group.bounds != null;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String? selected = group.selected;
    return Listener(
      onPointerDown: (_) => onActivate(),
      child: Material(
        elevation: floating ? 8 : 0,
        clipBehavior: .antiAlias,
        borderRadius: BorderRadius.circular(floating ? 10 : 0),
        color: colors.surfaceContainerLow,
        child: DragTarget<_TabData>(
          onWillAcceptWithDetails: (details) => details.data.scope == scope,
          onAcceptWithDetails: (details) => onDrop(details.data.panel, group.id, null),
          builder: (context, candidates, rejected) => LayoutBuilder(
            builder: (context, limits) {
              final bool compact = limits.maxWidth < 112 || limits.maxHeight < 72;
              return Stack(
                children: [
                  if (!compact && selected != null)
                    SizedBox(
                      height: 44,
                      child: Row(
                        children: [
                          if (floating)
                            SizedBox(
                              width: 32,
                              child: _Grip(label: labels.move, cursor: SystemMouseCursors.move, onMove: onMove, onEnd: onEnd, icon: Icons.drag_indicator),
                            ),
                          Expanded(
                            child: ListView(
                              scrollDirection: .horizontal,
                              children: [
                                for (final String id in group.panels)
                                  DragTarget<_TabData>(
                                    onWillAcceptWithDetails: (details) => details.data.scope == scope,
                                    onAcceptWithDetails: (details) => onDrop(details.data.panel, group.id, id),
                                    builder: (context, hover, rejected) => Draggable<_TabData>(
                                      data: (scope: scope, panel: id),
                                      maxSimultaneousDrags: 1,
                                      feedback: Material(
                                        elevation: 6,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(padding: const EdgeInsets.all(10), child: Text(panels[id]!.title)),
                                      ),
                                      child: Semantics(
                                        selected: selected == id,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: hover.isNotEmpty ? colors.primaryContainer : null,
                                            border: Border(bottom: BorderSide(width: 3, color: selected == id ? colors.primary : Colors.transparent)),
                                          ),
                                          child: TextButton(onPressed: () => onSelect(id), child: Text(panels[id]!.title)),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          PopupMenuButton<_Action>(
                            tooltip: labels.options,
                            onSelected: _act,
                            itemBuilder: (context) => [
                              if (group.id != DockLayout.upper) PopupMenuItem(value: _Action.upper, child: Text(labels.top)),
                              if (group.id != DockLayout.lower) PopupMenuItem(value: _Action.lower, child: Text(labels.bottom)),
                              if (!floating || group.panels.length > 1) PopupMenuItem(value: _Action.detach, child: Text(labels.detach)),
                              if (group.panels.first != selected) PopupMenuItem(value: _Action.earlier, child: Text(labels.earlier)),
                              if (group.panels.last != selected) PopupMenuItem(value: _Action.later, child: Text(labels.later)),
                              PopupMenuItem(value: _Action.close, child: Text(labels.close)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  if (selected == null && !compact) Center(child: Text(labels.drop, overflow: .ellipsis)),
                  if (selected != null)
                    Positioned.fill(
                      top: compact ? 0 : 44,
                      child: Offstage(
                        offstage: compact,
                        child: IndexedStack(
                          sizing: .expand,
                          index: group.panels.indexOf(selected),
                          children: [for (final String id in group.panels) TickerMode(enabled: id == selected, child: content[id]!)],
                        ),
                      ),
                    ),
                  if (floating && !compact)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      width: 26,
                      height: 26,
                      child: _Grip(label: labels.resize, cursor: SystemMouseCursors.resizeDownRight, onMove: onResize, onEnd: onEnd, icon: Icons.open_in_full),
                    ),
                  if (candidates.isNotEmpty)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(border: Border.all(width: 2, color: colors.primary)),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
