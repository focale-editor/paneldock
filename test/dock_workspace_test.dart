import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paneldock/paneldock.dart';

/// Exercises docking, floating and tab gestures in the workspace.
void main() {
  testWidgets('a floating palette maintains its child state and docks back', (tester) async {
    DockLayout layout = DockLayout(top: const ['one', 'two']);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) => DockWorkspace(
              layout: layout,
              onChanged: (value) => update(() => layout = value),
              panels: const {
                'one': DockPanel(title: 'First', child: TextField()),
                'two': DockPanel(title: 'Second', child: Text('B')),
              },
              child: const Center(child: Text('Editor')),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Draft');
    await tester.tap(find.text('Second'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    await tester.tap(find.byTooltip('Panel options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Float panel'));
    await tester.pumpAndSettle();
    expect(layout.groups.length, 3);
    expect(find.text('Draft'), findsOneWidget);
    final Rect frame = layout.groups.last.bounds!;
    await tester.drag(find.byIcon(Icons.drag_indicator), const Offset(46, 34));
    await tester.pumpAndSettle();
    expect(layout.groups.last.bounds!.left, greaterThan(frame.left));
    await tester.drag(find.byIcon(Icons.open_in_full), const Offset(30, 26));
    await tester.pumpAndSettle();
    expect(layout.groups.last.bounds!.width, greaterThan(frame.width));
    await tester.tap(find.byTooltip('Panel options').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dock below'));
    await tester.pumpAndSettle();
    expect(layout.groups.length, 2);
    expect(layout.groups.last.selected, 'one');
    expect(find.text('Draft'), findsOneWidget);
  });
  testWidgets('a different workspace cannot accept a dragged panel with the same ID', (tester) async {
    final DockLayout initial = DockLayout(top: const ['one'], width: 220);
    int changes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              for (final String title in ['Left', 'Right'])
                Expanded(
                  child: DockWorkspace(
                    layout: initial,
                    panels: {'one': DockPanel(title: title, child: const SizedBox())},
                    onChanged: (_) => changes++,
                    child: const SizedBox(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final Offset left = tester.getCenter(find.text('Left'));
    final Offset right = tester.getCenter(find.text('Right'));
    await tester.dragFrom(left, right - left + const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(changes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('drop between docks and detach onto the canvas', (tester) async {
    DockLayout layout = DockLayout(top: const ['a'], bottom: const ['b']);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) => DockWorkspace(
              layout: layout,
              onChanged: (value) => update(() => layout = value),
              panels: const {
                'a': DockPanel(title: 'Alpha', child: Text('A')),
                'b': DockPanel(title: 'Beta', child: Text('B')),
              },
              child: const Center(child: Text('Editor')),
            ),
          ),
        ),
      ),
    );
    await tester.dragFrom(tester.getCenter(find.text('Alpha')), const Offset(0, 380));
    await tester.pumpAndSettle();
    expect(layout.groups.last.panels, ['b', 'a']);
    await tester.dragFrom(tester.getCenter(find.text('Alpha')), const Offset(-400, -100));
    await tester.pumpAndSettle();
    expect(layout.groups.last.bounds, isNotNull);
    expect(layout.groups.last.selected, 'a');
  });
}
