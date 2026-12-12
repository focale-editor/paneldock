import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:paneldock/paneldock.dart';

/// Starts the standalone PanelDock playground.
void main() => runApp(const DemoApp());

/// Demonstrates a host application with an independent layout and theme.
class DemoApp extends StatelessWidget {
  /// Creates the sample application.
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PanelDock',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff315995)),
      scaffoldBackgroundColor: const Color(0xffebeff6),
    ),
    home: const Scaffold(body: SafeArea(child: _Demo())),
  );
}

/// Holds the editable example data.
class _Demo extends StatefulWidget {
  /// Creates the interactive example.
  const _Demo();

  @override
  State<_Demo> createState() => _DemoState();
}

/// Rebuilds the example on each user edit.
class _DemoState extends State<_Demo> {
  /// Restorable, host-owned layout.
  DockLayout _layout = DockLayout(top: const ['layers', 'notes'], bottom: const ['palette'], width: 240);

  /// JSON snapshot for the restore action.
  String? _saved;

  /// Available panels remain addressable after closing.
  static final Map<String, DockPanel> _panels = {
    'layers': DockPanel(
      title: 'Layers',
      child: ListView(
        children: [
          for (final String title in ['Highlights', 'Artwork', 'Background'])
            ListTile(
              leading: const Icon(Icons.layers_outlined),
              title: Text(title, overflow: .ellipsis),
            ),
        ],
      ),
    ),
    'notes': const DockPanel(
      title: 'Notes',
      child: Padding(
        padding: EdgeInsets.all(12),
        child: TextField(maxLines: 3, decoration: InputDecoration(labelText: 'Notes')),
      ),
    ),
    'palette': DockPanel(
      title: 'Palette',
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final Color color in [const Color(0xff18243c), const Color(0xff596cbe), const Color(0xffef895d), const Color(0xffe9b880)])
              SizedBox(width: 32, height: 32, child: ColoredBox(color: color)),
          ],
        ),
      ),
    ),
  };

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 500 ? 14 : 28),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                const Text(
                  'PanelDock',
                  style: TextStyle(color: Color(0xff335ca1), fontWeight: .w700, letterSpacing: 1.2),
                ),
                const SizedBox(height: 8),
                Text('Workspace', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: .w700)),
                const SizedBox(height: 6),
                const Text('Drag tabs onto the canvas to float them. Use the tab menu to dock them again.', style: TextStyle(color: Color(0xff475675), height: 1.5)),
                const SizedBox(height: 22),
                Column(
                  children: [
                    Wrap(
                      spacing: 6,
                      children: [
                        TextButton(onPressed: () => setState(() => _saved = jsonEncode(_layout.toJson())), child: const Text('Save layout')),
                        TextButton(onPressed: _saved == null ? null : () => setState(() => _layout = DockLayout.fromJson(jsonDecode(_saved!))), child: const Text('Restore layout')),
                        for (final String id in _panels.keys)
                          if (_layout.containing(id) == null)
                            TextButton(
                              onPressed: () => setState(() => _layout = _layout.move(id, destination: DockLayout.upper)),
                              child: Text('Show ${_panels[id]!.title}'),
                            ),
                      ],
                    ),
                    SizedBox(
                      height: 410,
                      child: DockWorkspace(
                        layout: _layout,
                        panels: _panels,
                        onChanged: (layout) => setState(() => _layout = layout),
                        child: const ColoredBox(
                          color: Color(0xffd5e0f1),
                          child: Center(child: Icon(Icons.landscape_outlined, color: Color(0xff395fa5), size: 60)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
