# Using PanelDock

## Ownership

Give `DockWorkspace` finite dimensions. The parent owns the panel catalogue and latest `DockLayout`. Keep IDs stable across translations. Every visible ID needs a catalogue entry. Feed `onChanged` snapshots back immediately and save the latest one after `onChangeEnd`. The workspace requires no native window or multi-view plugin.

An open panel keeps its subtree while changing groups. Closing unmounts it. To reopen a closed panel use `layout.move(id, destination: DockLayout.upper)`. Detaching creates a floating group. Move additional panels into it using the group's ID. Empty floating groups disappear. The two fixed docks remain available for drops.

## Persistence and navigation

Serialize `layout.toJson()` with the host's storage layer. `DockLayout.fromJson` validates version, dimensions, selections and uniqueness. Verify restored IDs against your catalogue when upgrading the app. A smaller host constrains floating bounds for display without changing stored geometry. Save several snapshots under different names to switch workspaces.

Drag the palette handle to move it, the corner to resize it, and the dividers to change the split. Focus a grip and use arrow keys for 8-pixel increments. The selected tab's menu also offers reordering, detaching, closing and docking commands.

## Existing workspace models

Use `DockLayout.fromGroups` to adapt a layout that already has selected tabs and floating palettes. Put `DockLayout.upper` and `DockLayout.lower` first, followed by palettes from back to front. Pass `raise: false` to `select` or `move` if the host handles window stacking itself.
