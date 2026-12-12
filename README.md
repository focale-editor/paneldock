<p align="center">
  <img src="screenshots/overview.png" alt="PanelDock package illustration" width="180">
</p>

# PanelDock

PanelDock arranges resizable tab groups beside a Flutter editor. Drag a tab over the main area to create a floating palette in the same window. All content stays in a single Flutter view. Native windows and cross-window transfers are outside the scope of the package.

![Layers, notes and palette panels docked beside a document.](screenshots/example.png)

## Supported features

- Two docked groups with adjustable width and vertical split.
- Reorderable tabs and movable, resizable floating groups with stacking order.
- State retention while open, keyboard-accessible tab menus and focusable dividers.
- Versioned JSON snapshots independent of widgets, localized labels and storage.

## Getting started

```sh
flutter pub add paneldock material_ui
```

```dart
import 'package:paneldock/paneldock.dart';
import 'package:material_ui/material_ui.dart';
```

In a stateful widget, place the following members in the `State` class. The example uses a `MaterialApp` and a `Scaffold`.

```dart
DockLayout layout = DockLayout(top: ['layers'], bottom: ['notes']);

@override
Widget build(BuildContext context) => DockWorkspace(
  layout: layout,
  panels: const {
    'layers': DockPanel(title: 'Layers', child: Text('Background')),
    'notes': DockPanel(title: 'Notes', child: TextField()),
  },
  onChanged: (next) => setState(() => layout = next),
  child: const Center(child: Text('Document')),
);
```

See the [usage guide](docs/usage.md) for details and limits.

## Example

Run the [example](example/lib/main.dart) from a local checkout.

```sh
cd example
flutter pub get
flutter run -d linux
```

See the [contributing guidelines](CONTRIBUTING.md) for development setup and checks.

---

Built for **[Focale](https://focale-editor.app)**, an advanced local image editor. Discover what these packages make possible in a real creative workflow.
