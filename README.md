<p align="center">
  <img src="screenshots/overview.png" alt="PanelDock package illustration" width="180">
</p>

# PanelDock

PanelDock arranges panels the way creative applications do: tabbed groups docked beside the document, which users can reorder, resize or drag out into floating palettes.

Everything stays in a single Flutter view, so no native window or multi-view plugin is needed. Moving panels between native windows is outside its scope. The layout is an immutable value that you store and restore yourself, independently of the widgets.

![Layers, notes and palette panels docked beside a document.](screenshots/example.png)

## Supported features

- Two docked groups with an adjustable width and split.
- Reorderable tabs, and floating palettes that can be moved, resized and stacked.
- Panels that keep their state while moving between groups, with keyboard-accessible tab menus and dividers.
- Versioned JSON snapshots, validated when restored and independent of widgets, labels and storage.

## Installation

Add PanelDock to a Flutter project, together with `material_ui`, which provides the widgets used below:

```sh
flutter pub add paneldock material_ui
```

## Usage

Keep the layout in a `State` object, describe each panel by its ID, and pass the updated layout back from `onChanged`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:paneldock/paneldock.dart';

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

Give `DockWorkspace` a bounded size and keep panel IDs stable across versions of your application. Save `layout.toJson()` after `onChangeEnd` to restore the workspace on the next launch.

## More documentation

- [Usage guide](docs/usage.md): ownership, persistence, keyboard navigation and adapting an existing workspace model.
- [API reference](https://pub.dev/documentation/paneldock/latest/)

## Example and development

The [example](example/lib/main.dart) docks layers, notes and palette panels beside a document, and can save and restore the layout. Run it from a local checkout:

```sh
cd example
flutter pub get
flutter run -d linux
```

See the [contributing guidelines](CONTRIBUTING.md) for development setup and checks.

---

Built for **[Focale](https://focale-editor.app)**, an advanced local image editor. Discover what these packages make possible in a real creative workflow.
