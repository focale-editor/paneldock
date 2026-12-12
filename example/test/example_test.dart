import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paneldock_example/main.dart';

void main() {
  testWidgets('renders the PanelDock controls in desktop and compact windows', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final double width in [1024, 360]) {
      await tester.binding.setSurfaceSize(Size(width, 740));
      await tester.pumpWidget(const DemoApp());
      await tester.pump();
      expect(find.text('Workspace'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
