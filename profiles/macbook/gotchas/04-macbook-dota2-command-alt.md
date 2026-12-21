# Left Command shows minimap portraits but misses Dota 2 tower range and camp outlines

- **ID**: `04-macbook-dota2-command-alt`
- **Category**: Input / Hyprland
- **Hardware / Target**: MacBook Pro M4 Pro, Apple MTP keyboard, Dota 2 on XWayland
- **Severity**: Warning

---

## Symptom

Holding Left Command changes the minimap icons. Tower attack range and neutral camp spawn boxes stay hidden even with `dota_alt_shows_tower_attack_range` and `dota_alt_shows_neutral_spawn_boxes` enabled. In Hero Demo, selecting a tower directly draws the green circle. With the hero selected, holding Left Option also shows the circle.

## Root Cause

The old focus hook used XKB `altwin:swap_lalt_lwin`. With Dota focused, XWayland mapped keycode 133 to `Alt_L` and 64 to `Super_L`. SDL still reported the physical positions as Left GUI and Left Alt respectively. The minimap followed the remapped symbol while tower range followed the physical Alt position.

## Solution & Fix

The MacBook profile uses `hid_apple` to swap the two left keys before XKB and SDL receive them. The driver setting applies to all keyboards handled by `hid_apple` while Dota has focus.

1. Check that `modinfo -p hid_apple` lists `swap_opt_cmd=2` as the left-only mode.
2. `profiles/macbook/setup.sh` installs `/etc/tmpfiles.d/90-hid-apple-swap-opt-cmd.conf` with the rule `z /sys/module/hid_apple/parameters/swap_opt_cmd 0664 root wheel -`. This lets the focus hook change the parameter without asking for a password on every switch.
3. `games-notch.lua` sets `swap_opt_cmd=2` while Dota is focused and restores `0` on the desktop. A held left modifier delays the change until release. The hook temporarily suspends the manual Super+Alt+K XKB swap if enabled.

## Verification

```bash
hyprctl configerrors
hyprctl getoption input:kb_options
cat /sys/module/hid_apple/parameters/{swap_opt_cmd,fnmode}
```

Run the checks from a separate session to observe the focused game. Expect `2` and `2` with Dota active and no `altwin:swap_lalt_lwin` in XKB. On focus loss expect `0` and the preferred F-key mode (`3` on this machine).

In Hero Demo, keep the hero selected and hold Left Command. Check the tower circle, minimap portrait and a neutral camp outline. All three were confirmed on 2026-12-21. Left Option acts as Super in Dota; release it after switching workspaces to restore normal desktop keys.

## Related References

- [MacBook game focus hook](../.config/hypr/games-notch.lua)
- [MacBook profile setup](../setup.sh)
- [Valve: neutral spawn indicators and tower attack range](https://www.dota2.com/springcleaning2016)
