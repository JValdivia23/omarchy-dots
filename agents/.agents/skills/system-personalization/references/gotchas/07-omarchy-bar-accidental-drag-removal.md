# Omarchy Status Bar Widget Drag & Accidental Removal ("Poof")

- **ID**: `07-omarchy-bar-accidental-drag-removal`
- **Category**: `Wayland / Input`
- **Hardware / Target**: `Universal (especially Laptops with Touchpads)`
- **Severity**: `Warning`

---

## Symptom

Status bar icons/widgets suddenly disappear from the Omarchy status bar during normal trackpad or mouse navigation, clicking, or dragging. Users report losing widgets (such as CPU monitors, media controls, or system update icons) without intentionally deleting them.

## Root Cause

Omarchy shell's upstream bar implementation (`/usr/share/omarchy/shell/plugins/bar/Bar.qml`) allows widget reordering via bare left-click dragging.
1. The drag threshold is only ~16px (`Style.space(4)`).
2. If a widget is dragged 48px off the bar (`barDragRemoveDistance`), removal is armed (`barDragRemoveArmed`).
3. Releasing the mouse button triggers a macOS-style "poof" animation and calls `removeBarDrag()`, which permanently deletes the widget entry from `shell.json` without confirmation.
4. On laptops with sensitive trackpads, small finger movements or taps can easily surpass these low distance thresholds and discard widgets unintentionally. Upstream Omarchy does not provide a native `bar.locked` toggle.

## Solution & Fix

Clone the built-in bar plugin into user space via Omarchy's official plugin system and guard dragging and removal behind a lock setting and modifier requirement:

1. **Clone the bar plugin:**
   ```bash
   omarchy plugin clone omarchy.bar
   ```
   This creates `~/.config/omarchy/plugins/<user>.bar/` (version-controlled in `~/dotfiles/core/.config/omarchy/plugins/<user>.bar/`) and switches `shell.json` to use it.

2. **Add lock check and require Super for removal:**
   In `Bar.qml`:
   - Define `readonly property bool barLocked: !(root.barConfig && root.barConfig.locked === false)`
   - In `onPositionChanged`, block dragging when locked unless `hasSuper`:
     ```qml
     var hasSuper = (mouse.modifiers & Qt.MetaModifier) !== 0
     if (!canReorder || !(mouse.buttons & Qt.LeftButton) || (barLocked && !hasSuper)) return
     ```
   - Only arm removal when `hasSuper`:
     ```qml
     root.setBarDragRemoveArmed(!drop && hasSuper && root.moduleRemoveDistance(screenPoint) >= root.barDragRemoveDistance)
     ```
   - In `onReleased`, only remove when `hasSuper`:
     ```qml
     var hasSuper = (mouse.modifiers & Qt.MetaModifier) !== 0
     if (root.barDragSource === slot && root.barDragRemoveArmed && hasSuper) root.removeBarDrag(slot)
     else if (root.barDragSource === slot) root.settleBarDrag(slot)
     ```

3. **Set `"locked": true` in `shell.json`:**
   Add `"locked": true` under `"bar"` in `~/.config/omarchy/shell.json`.

## Verification

1. Left-click, hold, and attempt to drag an icon on the status bar without holding Super: the icon stays firmly locked in place and does not drag.
2. Hold `Super` + left-click and drag: the widget lifts and can be reordered on the bar.
3. Hold `Super` + drag off the bar: the ghost dims and releasing removes the widget.
4. Dragging off the bar without Super snaps the widget safely back to its position without deletion.

## Caveats & Trade-offs

- **Switching back to `omarchy.bar` silently disables the lock**: Leaving `"locked": true` in `shell.json` has no effect if `bar.id` is changed back to `"omarchy.bar"`. Upstream `omarchy.bar` ignores `"locked": true` and re-enables bare left-click drag removal.
- **Third-party widget service facade limitation**: Omarchy gives cloned/replacement bars (such as `jairo.bar`) a service-less `pluginShellForBarEntry` facade instead of `pluginShellForId` (`/usr/share/omarchy/shell/plugins/bar/Bar.qml`). Third-party bar widgets that depend on `bar.shell.serviceFor("<plugin-id>")` (for example, `quickshell.spotify`'s live track bar mini-player) cannot read their live service state inside `jairo.bar`.
- **Atomic rewrites break Stow symlinks**: Dragging/editing bar layout via the shell atomically replaces `~/.config/omarchy/shell.json` with a standalone file, detaching it from `~/dotfiles/core/.config/omarchy/shell.json`. Re-symlink (or run `~/dotfiles/install.sh --only-stow`) after intentional layout changes.
- **Rebase `jairo.bar` after upstream Omarchy shell upgrades**: Because `jairo.bar` is a full clone of `/usr/share/omarchy/shell/plugins/bar/`, upstream QML API changes (e.g., Omarchy `4.6.0rc2-1` removing `ScreenMoveRemap`) can make `jairo.bar` fail to load and fall back to stock `omarchy.bar`. Check `journalctl --user` for `bar option jairo.bar failed to load`, then recopy `/usr/share/omarchy/shell/plugins/bar/` (preserving `manifest.json` with `id: "jairo.bar"` and `clonedFrom: "omarchy.bar"`), re-apply the `barLocked` / `hasSuper` patch in `Bar.qml`, sync as real files into `~/.config/omarchy/plugins/jairo.bar/`, and run `omarchy plugin validate` + `omarchy restart shell`.

## Related References
- [`references/config-paths.md`](../config-paths.md)
- [`core/.config/omarchy/shell.json`](../../../../core/.config/omarchy/shell.json)
