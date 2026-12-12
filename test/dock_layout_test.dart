import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:paneldock/paneldock.dart';

/// Exercises dock layout operations and JSON restoration.
void main() {
  test('a host can restore groups and retain its own stacking order', () {
    final DockLayout initial = DockLayout(top: const ['a', 'b', 'c', 'd']).detach('a').detach('b');
    final DockLayout layout = DockLayout.fromGroups(groups: initial.groups);
    final String first = layout.groups[2].id;
    final DockLayout moved = layout.move('c', destination: first, raise: false);
    expect(moved.groups[2].selected, 'c');
    expect(moved.select('a', raise: false).groups[2].selected, 'a');
    expect(moved.move('a', destination: first, before: 'a', raise: false).groups[2].selected, 'a');
    expect(moved.select('a').groups.last.id, first);
    expect(() => DockLayout.fromGroups(groups: [...layout.groups, layout.groups.last]), throwsArgumentError);
  });

  test('a palette can own several tabs and disappear when empty', () {
    final DockLayout initial = DockLayout(top: const ['a', 'b'], bottom: const ['c']);
    final DockLayout one = initial.detach('b');
    final String id = one.groups.last.id;
    final DockLayout two = one.move('a', destination: id, before: 'b');
    expect(two.groups.last.panels, ['a', 'b']);
    expect(two.containing('a')!.selected, 'a');
    expect(two.groups.first.panels, isEmpty);
    final DockLayout finalLayout = two.close('b').move('a', destination: DockLayout.lower, before: 'c');
    expect(finalLayout.groups.length, 2);
    expect(finalLayout.groups.last.panels, ['a', 'c']);
    expect(initial.groups.first.panels, ['a', 'b']);
    expect(() => initial.groups.first.panels.clear(), throwsUnsupportedError);
  });
  test('restores z order, selected tabs, split and bounds independently of viewport', () {
    final DockLayout layout = DockLayout(top: const ['a', 'b', 'c']).detach('b').detach('c').select('b').resize(width: 320, split: 0.32);
    final DockLayout restored = DockLayout.fromJson(jsonDecode(jsonEncode(layout.toJson())));
    expect(restored.toJson(), layout.toJson());
    expect(restored.groups.last.selected, 'b');
    expect(restored.groups.last.fit(const Size(150, 90)), const Rect.fromLTWH(0, 0, 150, 90));
  });
  test('invalid geometry, duplicate keys and unknown groups are rejected', () {
    expect(() => DockLayout(top: const ['a'], bottom: const ['a']), throwsArgumentError);
    final DockLayout layout = DockLayout(top: const ['a']);
    expect(() => layout.resize(width: double.infinity), throwsArgumentError);
    expect(() => layout.move('a', destination: 'missing'), throwsArgumentError);
    expect(() => DockLayout.fromJson({...layout.toJson(), 'split': -1}), throwsFormatException);
    expect(() => DockLayout.fromJson({...layout.toJson(), 'version': 2}), throwsFormatException);
    expect(
      () => DockLayout.fromJson({
        ...layout.toJson(),
        'groups': [...layout.groups.map((group) => group.toJson()), layout.groups.first.toJson()],
      }),
      throwsFormatException,
    );
  });
}
