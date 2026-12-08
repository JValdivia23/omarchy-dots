# EdgePad Virtual Touchpad Palm Rejection & Internal Integration

- **ID**: `19-edgepad-palm-rejection-and-internal-integration`
- **Category**: `Input / System`
- **Hardware / Target**: `Universal (Laptops with EdgePad; Apple MTP quirks MacBook-specific)`
- **Severity**: `Warning`

---

## Symptom

When `edgepad.service` is active on a laptop, `libinput` palm rejection is degraded or missing:
- Disable-while-typing (DWT) does not engage on `edgepad virtual touchpad` even when `input.touchpad.disable_while_typing = true` in Hyprland.
- Internal touchpad palm-edge exclusion zones are skipped.
- Contact-size and pressure palm detection (e.g., Apple MTP `AttrTouchSizeRange=150:130` and `AttrPalmSizeThreshold=1600`) does not run on the proxied trackpad.

## Root Cause

1. **External USB bus classification (`BUS_USB`)**: `edgepad` creates `edgepad virtual touchpad` via `evdev::uinput::VirtualDevice::builder()` without setting a custom `InputId`, which defaults to `BUS_USB` (`0003:1234:5678`). Under `/usr/lib/udev/rules.d/65-integration.rules`, udev/libinput classifies unknown USB touchpads as **external** (`EVDEV_TAG_EXTERNAL_TOUCHPAD`), which causes `tp_init_dwt()` to disable DWT pairing with the internal keyboard and disables internal edge-palm zones.
2. **Stripped MT geometry & pressure axes**: Upstream `edgepad` only mirrors and routes `ABS_MT_SLOT`, `ABS_MT_TRACKING_ID`, `ABS_MT_POSITION_X/Y`, and `ABS_MT_TOOL_TYPE`. It omits `ABS_MT_TOUCH_MAJOR`, `ABS_MT_TOUCH_MINOR`, `ABS_MT_WIDTH_MAJOR`, `ABS_MT_WIDTH_MINOR`, `ABS_MT_ORIENTATION`, and `ABS_MT_PRESSURE`, preventing `libinput` from measuring palm contact size.
3. **Hardware quirk name/vendor mismatch**: System `libinput` quirks such as `/usr/share/libinput/50-system-apple.quirks` (`MatchName=Apple*MTP*`, `MatchVendor=0x05AC`) match only the physical trackpad, not `edgepad virtual touchpad`.

## Solution & Fix

1. **Mark `edgepad virtual touchpad` as internal in udev** *(Universal laptop setting — deployed by `~/dotfiles/install.sh`)*:
   Add to `/etc/udev/rules.d/70-edgepad.rules`:
   ```udev
   # Mark edgepad virtual proxy touchpad as internal so libinput enables DWT and edge palm rejection.
   SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="edgepad virtual touchpad", ENV{ID_INPUT_TOUCHPAD_INTEGRATION}="internal", ENV{ID_INTEGRATION}="internal"
   ```
   Reload udev (`udevadm control --reload`) and restart `edgepad.service` (with no fingers touching the pad).

2. **Forward MT geometry and pressure axes in `edgepad`** *(Universal — patched in `~/Projects/edgepad` and installed to `~/dotfiles/core/.local/bin/edgepad`)*:
   - Extend `PhysicalTouchpadAbsInfo` (`src/uinput.rs`) to mirror `ABS_MT_TOUCH_MAJOR`, `ABS_MT_TOUCH_MINOR`, `ABS_MT_WIDTH_MAJOR`, `ABS_MT_WIDTH_MINOR`, `ABS_MT_ORIENTATION`, and `ABS_MT_PRESSURE` when advertised by the physical touchpad.
   - Add `Event::MtAxis { code, value }` (`src/core/types.rs`, `frame.rs`, `routing.rs`, `slot.rs`, `src/raw/routing.rs`, `src/replay.rs`) so passthrough contacts forward these axes while claimed edge contacts continue to drop them.

3. **Mirror hardware-specific `libinput` palm quirks onto `edgepad virtual touchpad`** *(Device-specific — deployed by `profiles/macbook/setup.sh`)*:
   Create `/etc/libinput/local-overrides.quirks`:
   ```ini
   [EdgePad Virtual Touchpad (Apple MTP)]
   MatchUdevType=touchpad
   MatchName=edgepad virtual touchpad
   ModelAppleTouchpad=1
   AttrTouchSizeRange=150:130
   AttrPalmSizeThreshold=1600
   ```

4. **Enable Hyprland `disable_while_typing = true`** *(Device-specific — `profiles/macbook/.config/hypr/input.lua`)*:
   Set `disable_while_typing = true` under `input.touchpad` and run `hyprctl reload && hyprctl configerrors`.

## Verification

```bash
# 1. Confirm udev marks the virtual touchpad internal
EV=$(grep -l '^edgepad virtual touchpad$' /sys/class/input/event*/device/name | cut -d/ -f5)
udevadm info -q property -n "/dev/input/$EV" | grep -E "ID_INPUT_TOUCHPAD_INTEGRATION|ID_INTEGRATION"
# Expect: ID_INPUT_TOUCHPAD_INTEGRATION=internal and ID_INTEGRATION=internal

# 2. Confirm Hyprland DWT is enabled cleanly
hyprctl configerrors
hyprctl getoption input:touchpad:disable_while_typing
# Expect: bool: true

# 3. Confirm EdgePad health
edgepad doctor
# Expect: ok=15 warn=0 fail=0, result: ready
```

Also verify via `libinput` debug initialization that `edgepad virtual touchpad` reports `dwt_avail: 1`, `dwt_default: 1`, and `using size-based touch detection (150:130)`.

## Related References
- [`06-edgepad-uaccess-uinput.md`](06-edgepad-uaccess-uinput.md)
- [`08-edgepad-graphical-session-target.md`](08-edgepad-graphical-session-target.md)
- [`references/config-paths.md`](../config-paths.md)
