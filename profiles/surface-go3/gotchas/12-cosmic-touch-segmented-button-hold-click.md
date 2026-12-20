# COSMIC `libcosmic` `segmented_button` / `nav_bar` Touch Highlight-Only Bug & Short-Hold Click Helper

- **ID**: `12-cosmic-touch-segmented-button-hold-click`
- **Category**: `Wayland / Input`
- **Hardware / Target**: `Microsoft Surface Go 3 (surface-go3)` (COSMIC DE `1.12.0`)
- **Severity**: `Warning`

---

## Symptom
In COSMIC Desktop (`cosmic-comp` / `cosmic-settings 1:1.12.0-2`), tapping standard buttons (window close/maximize, settings rows, search icon) with the `ELAN9038` touchscreen clicks normally, but tapping items in the **left navigation sidebar** of `cosmic-settings` (and other `segmented_button` / tab bar widgets) only highlights/focuses the item without activating or switching pages.

## Root Cause
`cosmic-settings`'s left sidebar (`nav_bar`) is built on `libcosmic`'s custom `segmented_button` widget rather than standard `iced`/`libcosmic` `button` widgets. Its custom event handler listens for mouse pointer press/release events (`mouse::Event::ButtonPressed` / `ButtonReleased`) rather than Wayland `wl_touch` taps (`touch::Event`), so a touch updates hover/focus without firing the activation callback (tracked upstream in `pop-os/cosmic-epoch#241` and `pop-os/libcosmic#441`).

Additionally, when granting non-root session read access to `/dev/input/event*` via `TAG+="uaccess"`, the udev rule **must** be numbered before `73-seat-late.rules` (e.g. `70-surface-go3-touch-uaccess.rules`); a `99-` rule is evaluated too late for `uaccess` ACLs to apply.

## Solution & Fix
Installed a passive, COSMIC-only user daemon (`cosmic-touch-hold-click`) that watches `ELAN9038:00 04F3:2A1C` without grabbing it (preserving native touch taps, scrolling, pinch-to-zoom, and stylus). Holding a single stationary finger for `350 ms` (`COSMIC_TOUCH_HOLD_MS`) queries the current `eDP-1` transform from `cosmic-randr list` and injects a real absolute pointer move + `BTN_LEFT` click via `/dev/uinput`:

- Script: `profiles/surface-go3/.local/bin/cosmic-touch-hold-click` → `~/.local/bin/cosmic-touch-hold-click`
- User unit: `profiles/surface-go3/.config/systemd/user/cosmic-touch-hold-click.service` (`ConditionEnvironment=XDG_CURRENT_DESKTOP=COSMIC`)
- Udev rule: `profiles/surface-go3/system/70-surface-go3-touch-uaccess.rules` → `/etc/udev/rules.d/70-surface-go3-touch-uaccess.rules`

```bash
pkexec sh -c 'install -m 644 ~/dotfiles/profiles/surface-go3/system/70-surface-go3-touch-uaccess.rules /etc/udev/rules.d/70-surface-go3-touch-uaccess.rules && udevadm control --reload-rules && udevadm trigger --action=change /sys/class/input/event2'
systemctl --user daemon-reload
systemctl --user enable --now cosmic-touch-hold-click.service
```

## Verification
```bash
getfacl /dev/input/event2 | grep user:user
systemctl --user status cosmic-touch-hold-click.service --no-pager
journalctl --user -u cosmic-touch-hold-click.service -n 10 --no-pager
```
Confirm the daemon logs `Created virtual absolute pointer (uinput)` and `Watching /dev/input/event2`, and holding a finger for ~350 ms on a `cosmic-settings` left-sidebar item switches pages.

## Related References
- [`03-surface-go3-scaling-and-touch.md`](03-surface-go3-scaling-and-touch.md)
- [`06-edgepad-uaccess-uinput.md`](../../../core/.agents/skills/system-personalization/references/gotchas/06-edgepad-uaccess-uinput.md)
