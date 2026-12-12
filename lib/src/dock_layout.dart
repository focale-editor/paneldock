import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Persistent group of panel identifiers with an active tab.
@immutable
final class DockGroup {
  /// Stable group identifier for drag targets.
  final String id;

  /// Ordered tabs. The layout guarantees unique panel IDs across groups.
  final List<String> panels;

  /// Active panel, absent only for an empty dock.
  final String? selected;

  /// Floating rectangle in workspace coordinates, or null for a dock.
  final Rect? bounds;

  /// Creates a docked group or a floating palette with [bounds].
  DockGroup({
    required this.id,
    required Iterable<String> panels,
    String? selected,
    this.bounds,
  }) : panels = List.unmodifiable(panels),
       selected = selected ?? panels.firstOrNull {
    if (id.isEmpty || this.panels.any((key) => key.isEmpty) || (this.selected != null && !this.panels.contains(this.selected))) {
      throw ArgumentError('Invalid identifier or selection in group $id.');
    }
    if (bounds case final Rect rect) {
      if (!rect.isFinite || !rect.width.isFinite || !rect.height.isFinite || rect.isEmpty || this.panels.isEmpty) {
        throw ArgumentError('Floating palettes require finite positive bounds and a panel.');
      }
    }
  }

  /// Fits a floating palette to a smaller window without altering saved bounds.
  Rect fit(Size size) {
    final Rect? saved = bounds;
    if (saved == null) {
      throw StateError('Only floating groups have a frame.');
    }
    final double width = saved.width.clamp(math.min(200, size.width), size.width);
    final double height = saved.height.clamp(math.min(132, size.height), size.height);
    return Rect.fromLTWH(saved.left.clamp(0, size.width - width), saved.top.clamp(0, size.height - height), width, height);
  }

  /// Changes only the selected tab.
  DockGroup select(String panel) => DockGroup(id: id, panels: panels, selected: panel, bounds: bounds);

  /// Writes JSON-compatible geometry and tab state.
  Map<String, Object?> toJson() => {
    'id': id,
    'panels': panels,
    'selected': selected,
    if (bounds case final Rect frame) 'bounds': [frame.left, frame.top, frame.width, frame.height],
  };
}

/// Immutable placement of two dock groups and back-to-front floating palettes.
@immutable
final class DockLayout {
  /// Stable destination for the top group.
  static const String upper = 'upper';

  /// Stable destination for the bottom group.
  static const String lower = 'lower';

  /// Two fixed docks, followed by floating groups in stacking order.
  final List<DockGroup> groups;

  /// Requested width of the docked sidebar.
  final double width;

  /// Fraction of sidebar height used by the top dock.
  final double split;

  /// Creates a workspace with the first tab active in each dock.
  factory DockLayout({
    List<String> top = const [],
    List<String> bottom = const [],
    double width = 300,
    double split = 0.5,
  }) => DockLayout._(
    [
      DockGroup(id: upper, panels: top),
      DockGroup(id: lower, panels: bottom),
    ],
    width,
    split,
  );

  /// Restores an existing host layout without serializing it first.
  ///
  /// The first two groups must be [upper] and [lower]. Floating groups follow
  /// from back to front. The same validation applies as for [DockLayout.fromJson].
  factory DockLayout.fromGroups({
    required List<DockGroup> groups,
    double width = 300,
    double split = 0.5,
  }) => DockLayout._(groups, width, split);

  /// Validates each new immutable snapshot, including restored layouts.
  DockLayout._(List<DockGroup> groups, this.width, this.split) : groups = List.unmodifiable(groups) {
    if (!width.isFinite || width <= 0 || !split.isFinite || split <= 0 || split >= 1 || groups.length < 2 || groups[0].id != upper || groups[1].id != lower) {
      throw ArgumentError('Invalid dock layout dimensions or missing dock groups.');
    }
    final Set<String> ids = {};
    final Set<String> tabs = {};
    for (final DockGroup group in groups) {
      if (!ids.add(group.id) || ((group.id == upper || group.id == lower) != (group.bounds == null)) || group.panels.any((panel) => !tabs.add(panel))) {
        throw ArgumentError('A group or panel occurs twice or has invalid geometry.');
      }
    }
  }

  /// Restores an entire layout, rejecting malformed or ambiguous state.
  factory DockLayout.fromJson(Object? source) {
    if (source case {'version': 1, 'width': final num width, 'split': final num split, 'groups': final List<Object?> items}) {
      final List<DockGroup> groups = [];
      try {
        for (final Object? item in items) {
          if (item case {'id': final String id, 'panels': final List<Object?> tabs, 'selected': final String? selected}) {
            final Rect? frame = switch (item['bounds']) {
              null => null,
              [final num left, final num top, final num width, final num height] => Rect.fromLTWH(left.toDouble(), top.toDouble(), width.toDouble(), height.toDouble()),
              _ => throw const FormatException('Invalid palette bounds.'),
            };
            if (tabs.any((tab) => tab is! String) || tabs.isEmpty != (selected == null)) {
              throw const FormatException('Invalid tab list.');
            }
            groups.add(DockGroup(id: id, panels: tabs.cast<String>(), selected: selected, bounds: frame));
          } else {
            throw const FormatException('Invalid group.');
          }
        }
        return DockLayout._(groups, width.toDouble(), split.toDouble());
      } on ArgumentError catch (error) {
        throw FormatException(error.message.toString());
      }
    }
    throw const FormatException('Unknown dock layout.');
  }

  /// Finds the current group containing [panel], if it is open.
  DockGroup? containing(String panel) => groups.where((item) => item.panels.contains(panel)).firstOrNull;

  /// Selects a visible panel, optionally raising its floating group.
  DockLayout select(String panel, {bool raise = true}) {
    final DockGroup? current = containing(panel);
    if (current == null) {
      return this;
    }
    return _replace(current.select(panel), raise: raise);
  }

  /// Preserves all other groups when replacing a single group.
  DockLayout _replace(DockGroup group, {bool raise = false}) {
    final bool front = raise && group.bounds != null;
    return DockLayout._(
      [
        for (final DockGroup existing in groups)
          if (existing.id != group.id) existing else if (!front) group,
        if (front) group,
      ],
      width,
      split,
    );
  }

  /// Removes a tab and discards a floating palette if it became empty.
  DockLayout close(String panel) {
    final DockGroup? current = containing(panel);
    if (current == null) {
      return this;
    }
    final List<String> others = [...current.panels]..remove(panel);
    if (others.isEmpty && current.bounds != null) {
      return DockLayout._(groups.where((group) => group != current).toList(), width, split);
    }
    return _replace(DockGroup(id: current.id, panels: others, bounds: current.bounds, selected: current.selected == panel ? null : current.selected));
  }

  /// Opens or moves a panel to [destination], before [before] or at the end.
  ///
  /// Pass `raise: false` if the host manages stacking order separately.
  DockLayout move(String panel, {required String destination, String? before, bool raise = true}) {
    final DockGroup? target = groups.where((group) => group.id == destination).firstOrNull;
    if (target == null) {
      throw ArgumentError.value(destination, 'destination');
    }
    if (before != null && !target.panels.contains(before)) {
      throw ArgumentError.value(before, 'before');
    }
    if (before == panel || target.panels.length == 1 && target.panels.single == panel) {
      return select(panel, raise: raise);
    }
    final DockLayout without = close(panel);
    final List<String> tabs = [...target.panels]..remove(panel);
    tabs.insert(before == null ? tabs.length : tabs.indexOf(before), panel);
    return without._replace(
      DockGroup(id: destination, panels: tabs, selected: panel, bounds: target.bounds),
      raise: raise,
    );
  }

  /// Creates an independent group in the same Flutter view.
  DockLayout detach(String panel, {Rect bounds = const Rect.fromLTWH(80, 64, 300, 340)}) {
    final DockLayout without = close(panel);
    int index = 1;
    final Set<String> used = groups.map((group) => group.id).toSet();
    while (used.contains('palette-$index')) {
      index++;
    }
    return DockLayout._(
      [
        ...without.groups,
        DockGroup(id: 'palette-$index', panels: [panel], bounds: bounds),
      ],
      width,
      split,
    );
  }

  /// Moves or resizes an existing palette in logical pixels.
  DockLayout place(String groupId, Rect bounds) {
    final DockGroup? current = groups.where((group) => group.id == groupId && group.bounds != null).firstOrNull;
    if (current == null) {
      throw ArgumentError.value(groupId, 'groupId');
    }
    return _replace(DockGroup(id: groupId, panels: current.panels, selected: current.selected, bounds: bounds), raise: true);
  }

  /// Replaces the sidebar's width or the two docks' split fraction.
  DockLayout resize({double? width, double? split}) => DockLayout._(groups, width ?? this.width, split ?? this.split);

  /// A versioned snapshot without widgets or host-specific content.
  Map<String, Object> toJson() => {'version': 1, 'width': width, 'split': split, 'groups': groups.map((group) => group.toJson()).toList()};
}
