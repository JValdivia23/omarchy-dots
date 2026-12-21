# EdgePad: inward swipes change brightness or volume after leaving the edge

- **ID**: `24-edgepad-inward-swipes`
- **Category**: `Input`
- **Hardware / Target**: `Universal (laptops with EdgePad)`
- **Severity**: `Warning`

---

## Symptom

A finger moving from either side toward the center can change brightness (left) or volume (right). The pointer may stay still until lift. With a 5% brightness command and a 2% volume command, one unwanted brightness step can be especially noticeable.

## Root Cause

EdgePad 0.4.1 assigns each contact to a zone at touchdown. A side slider then measures only Y displacement, including travel outside that zone. On the MacBook, `step = 0.04` amounts to about 3.86 mm of vertical drift. `swipe_min_distance` controls tap and swipe classification separately. Successful slider commands are counted in the daemon's shutdown summary; the live journal can be quiet while actions run.

## Solution & Fix

The shared build applies `01-palm-geometry.patch` followed by `02-side-sliders.patch` in a temporary checkout of `assembledev/edgepad` revision `14cbe9313146628408d76c8d624096c3b12d3bed`. It uses a local Git object from `EDGEPAD_SRC_DIR` (default `~/Projects/edgepad`) if available. Uncommitted work in the checkout stays separate.

- Evaluate both coordinates from the same input frame. Use the physical X/Y resolutions to compare distances; assume equal scales if either resolution is missing.
- Require at least twice as much vertical as horizontal travel for the first step. Once lateral travel reaches half a step, a stroke failing that ratio becomes pointer input. This allows about 1.93 mm of initial wobble on the MacBook and 1.33 mm on the XPS.
- Leaving the starting strip always stops further adjustments. Only that finger passes through, with its current coordinates and contact geometry, until lift. A fresh touch can start another slider.

To restore the shared build after a stock binary overwrote it, use the following commands with Cargo installed. Lift all fingers before restarting the service.

```bash
bash ~/dotfiles/core/.local/share/edgepad/build.sh
systemctl --user restart edgepad.service
```

## Verification

```bash
bash ~/dotfiles/core/.local/share/edgepad/build.sh --check
edgepad doctor
systemctl --user status edgepad.service --no-pager
```

The build check exits 0 when the binary, architecture and patches match. Check the daemon's `--edge-width` for the live fraction; `doctor` and `replay` read the TOML fallback. Test a horizontal stroke toward the center from each edge: the pointer should move without an adjustment. Then slide vertically in the strip and leave it. Adjustments should stop at the boundary and stay off until lift.

## Related References

- [EdgePad palm rejection and internal integration](19-edgepad-palm-rejection-and-internal-integration.md)
- [EdgePad session and OSD environment](08-edgepad-graphical-session-target.md)
- [Shared EdgePad build](../../../../../../core/.local/share/edgepad/build.sh)
