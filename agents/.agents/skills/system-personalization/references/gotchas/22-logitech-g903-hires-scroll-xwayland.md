# Logitech G903 LIGHTSPEED Scroll Wheel Broken in XWayland / Wayland (`REL_WHEEL_HI_RES`)

- **ID**: `22-logitech-g903-hires-scroll-xwayland`
- **Category**: `Input / Wayland / Hyprland`
- **Hardware / Target**: `Universal (Logitech G903 LS, 046D:4087 via Lightspeed Receiver 046D:C539)`
- **Severity**: `Warning`

---

## Symptom
- The Logitech G903 LIGHTSPEED (`logitech-g903-ls-1`, `046D:4087`) scroll wheel fails to register or drops inputs under Wayland / XWayland (notably in Dota 2 and other XWayland apps/games).

## Root Cause
- Under `logitech-hidpp-device`, the G903 LS advertises both standard and high-resolution wheel axes (`REL=1943`: `REL_WHEEL`, `REL_HWHEEL`, `REL_WHEEL_HI_RES`, `REL_HWHEEL_HI_RES`).
- `libinput` smooth high-resolution scrolling (`REL_WHEEL_HI_RES`) conflicts with Hyprland / XWayland discrete scroll click translation (X11 Button 4/5).

## Solution & Fix
Match the proven two-layer universal fix from `JValdivia23/hyprland-dots`:

1. **Hyprland universal input config (`core/.config/hypr/hyprland.lua`)**:
   - Set `emulate_discrete_scroll = 2` inside `input`.
   - Pin the G903 per-device rule:
     ```lua
     hl.device({
       name = "logitech-g903-ls-1",
       scroll_factor = 1.0,
       natural_scroll = false,
     })
     ```
2. **System `libinput` quirk (`/etc/libinput/local-overrides.quirks`, appended idempotently by `install.sh`)**:
   - Use modern `libinput >= 1.23` syntax (`AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;`, not the invalid `AttrScrollWheelHiRes=0`) while preserving existing blocks such as `[EdgePad Virtual Touchpad (Apple MTP)]`:
     ```ini
     # Logitech G903 Lightspeed — disable hi-res scroll wheel
     # Hi-res scroll events (REL_WHEEL_HI_RES) break scroll in XWayland games (Dota 2)
     # This forces traditional REL_WHEEL events that games understand
     [Logitech G903 Lightspeed]
     MatchName=*G903*
     AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;

     [Logitech G903 LS]
     MatchName=*G903*LS*
     AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;

     [Logitech G903 LS Wireless Receiver]
     MatchName=*g903*
     AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;

     [Logitech G903 Wireless Vendor/Product]
     MatchVendor=0x046D
     MatchProduct=0x4087
     AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;
     ```
   - Note: `libinput` loads `/etc/libinput/local-overrides.quirks` when the compositor initializes its `libinput` context, so a full logout/login (or reboot) may be needed in addition to replugging the receiver for the quirk file itself to take effect.

```bash
hyprctl reload && hyprctl configerrors
hyprctl getoption input:emulate_discrete_scroll
hyprctl devices | sed -n '/^mice:/,/^Keyboards:/p'
```

## Verification
- `hyprctl configerrors` is empty.
- `hyprctl getoption input:emulate_discrete_scroll` reports `int: 2` (`set: true`).
- `hyprctl devices` lists `logitech-g903-ls-1` with `scroll factor: 1.00`.
- `/etc/libinput/local-overrides.quirks` retains `[EdgePad Virtual Touchpad (Apple MTP)]` and includes the G903 `AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;` blocks.

## Related References
- [`references/gotchas/19-edgepad-palm-rejection-and-internal-integration.md`](19-edgepad-palm-rejection-and-internal-integration.md)
- [`references/changelog.md`](../changelog.md)
- Upstream reference: `JValdivia23/hyprland-dots` (`profiles/desktop/gotchas/desktop-amd-gaming.md`, Section 4)
