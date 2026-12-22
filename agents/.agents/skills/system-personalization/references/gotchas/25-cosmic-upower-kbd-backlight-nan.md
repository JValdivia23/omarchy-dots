# COSMIC Battery Applet Keyboard Backlight Shows `NaN%` (UPower `1.91.5`)

- **ID**: `25-cosmic-upower-kbd-backlight-nan`
- **Category**: `Power / Wayland / System`
- **Hardware / Target**: `Universal (COSMIC + UPower 1.91.5 on hardware without a /sys/class/leds/*kbd_backlight* node; observed on surface-go3)`
- **Severity**: `Info`

---

## Symptom
In COSMIC (`cosmic-applets 1:1.12.0-1`), clicking the panel battery icon displays a **Keyboard backlight** row reading **`NaN%`** even on devices whose keyboard backlight is absent or firmware-only (not exposed under `/sys/class/leds/`).

On affected systems:
- `/sys/class/leds/` contains no `*kbd_backlight*` entry (e.g., on `surface-go3`, the Type Cover `045e:09b5` handles its backlight in firmware via hardware shortcut keys).
- `com.system76.CosmicSettingsDaemon` correctly reports `KeyboardBrightness = -1`.
- `org.freedesktop.UPower` still exposes `/org/freedesktop/UPower/KbdBacklight` with `NativePath = ""`, `GetBrightness() = 0`, and `GetMaxBrightness() = 0`.

## Root Cause
Two upstream bugs combine:
1. **UPower `1.91.5-1`**: Still exports the composite `/org/freedesktop/UPower/KbdBacklight` D-Bus object even when no backing hardware LED device exists, returning `0` for both `GetBrightness` and `GetMaxBrightness`. Fixed upstream in **UPower `1.91.6`** (*"Show or hide composite KbdBacklight object based on device availability"*).
2. **`cosmic-applets 1:1.12.0-1`**: `cosmic-applet-battery` queries `org.freedesktop.UPower.KbdBacklight` directly (instead of `cosmic-settings-daemon`) and divides `0 / 0`, producing `NaN%` rather than hiding the slider when max brightness is `0`. Upstream `pop-os/cosmic-applets` also added a fix to hide the slider when max brightness is zero.

## Solution & Fix
Upgrade `upower` to `1.91.6-1` or newer (when available on `stable-mirror.omarchy.org`, via `omarchy update`, or from Arch `extra` upstream if pinned behind), then restart `upower.service` and `cosmic-applet-battery`:

```bash
# Check whether UPower exposes the dummy KbdBacklight object
busctl call org.freedesktop.UPower /org/freedesktop/UPower/KbdBacklight \
  org.freedesktop.UPower.KbdBacklight GetMaxBrightness

# After upgrading upower to >= 1.91.6-1:
sudo systemctl restart upower.service
pkill -f '^cosmic-applet-battery$'   # cosmic-panel respawns it automatically
```

> [!NOTE]
> `upower 1.91.6-1` was verified to share the exact same dependencies and `libupower-glib.so=3-64` ABI as `1.91.5-1`. On `surface-go3`, it was installed directly from Arch `extra` (PGP-verified via `heftig@archlinux.org`) while Omarchy's `stable-mirror.omarchy.org` remained on the 2026-12-04 snapshot (`1.91.5-1`). Future `omarchy update` runs will reconcile normally once the mirror advances to `>= 1.91.6-1`.

## Verification
```bash
pacman -Q upower
busctl tree org.freedesktop.UPower
# Confirm /org/freedesktop/UPower/KbdBacklight is absent

busctl call org.freedesktop.UPower /org/freedesktop/UPower/KbdBacklight \
  org.freedesktop.UPower.KbdBacklight GetMaxBrightness
# Expected: Call failed: Object does not exist at path “/org/freedesktop/UPower/KbdBacklight”
```

Reopen the COSMIC battery applet popup and confirm the `NaN%` keyboard backlight row is gone.

## Related References
- [`references/gotchas/INDEX.md`](INDEX.md)
- [`references/config-paths.md`](../config-paths.md)
