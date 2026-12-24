# Known Gotchas & Troubleshooting Index

A modular directory of universal pitfalls, guardrails, and troubleshooting procedures for Omarchy Quattro. Each gotcha is stored in an individual file so agents and developers can consult only what is relevant to their current task without reading unnecessary context.

---

## Universal Guardrails (All Machines)

These gotchas represent core operating guardrails across all installations running Omarchy Quattro:

| ID / File | Title | Category | Target Hardware | Severity |
|-----------|-------|----------|-----------------|----------|
| [`01-hyprland-lua-validation.md`](01-hyprland-lua-validation.md) | Hyprland Lua Configuration Error Diagnostics | Hyprland | Universal | Critical |
| [`02-omarchy-read-only-safety.md`](02-omarchy-read-only-safety.md) | Omarchy Package Space Read-Only Safety (`/usr/share/omarchy/`) | System | Universal (Omarchy) | Critical |
| [`03-elevated-password-prompts.md`](03-elevated-password-prompts.md) | Interactive Password Authentication for Sudo Operations (`kitty -e`) | System / Security | Universal | Critical |
| [`04-omarchy-fish-quattro-integration.md`](04-omarchy-fish-quattro-integration.md) | Omarchy Quattro Fish Shell Integration & Autosuggestions | System | Universal (Omarchy) | Warning |
| [`05-omarchy-idle-inhibition-fullscreen.md`](05-omarchy-idle-inhibition-fullscreen.md) | Fullscreen Media Playback Idle Sleep & Screensaver Interruptions | Wayland / Hyprland | Universal (Omarchy) | Warning |
| [`06-edgepad-uaccess-uinput.md`](06-edgepad-uaccess-uinput.md) | EdgePad Touchpad Edge Gestures Uaccess & Uinput Permissions | Input / System | Universal (Laptops) | Warning |
| [`07-omarchy-bar-accidental-drag-removal.md`](07-omarchy-bar-accidental-drag-removal.md) | Omarchy Status Bar Widget Drag & Accidental Removal ("Poof") | Wayland / Input | Universal (Omarchy) | Warning |
| [`08-edgepad-graphical-session-target.md`](08-edgepad-graphical-session-target.md) | EdgePad Graphical Session Target & OSD Environment | Input / Wayland / System | Universal (Laptops) | Warning |
| [`09-opencode-sudo-language.md`](09-opencode-sudo-language.md) | OpenCode Sudo Plugin Hard-Coded Portuguese UI | System | Universal | Info |
| [`10-opencode-plugin-stow-symlinks.md`](10-opencode-plugin-stow-symlinks.md) | OpenCode Local Plugin Entrypoints & Stow Symlinks | System | Universal | Info |
| [`11-aether-command-name-collision.md`](11-aether-command-name-collision.md) | Custom Aether Tool vs. Packaged Aether Command Identity | System | Universal | Warning |
| [`12-native-wallpaper-picker-identity.md`](12-native-wallpaper-picker-identity.md) | Native Wallpaper Picker Identity, Thumbnail Cache, and Transient Sources | System | Universal (Omarchy 4.5) | Warning |
| [`13-makepkg-stale-debug-archives.md`](13-makepkg-stale-debug-archives.md) | Stale Split-Debug Archives Included by makepkg Installation | System | Universal (Arch / Omarchy) | Info |
| [`14-omarchy-native-menu-overrides.md`](14-omarchy-native-menu-overrides.md) | Native Appearance Menu IDs and Normalized Row Metadata | System | Universal (Omarchy 4.5) | Warning |
| [`15-shell-plugin-cached-reloads.md`](15-shell-plugin-cached-reloads.md) | Verify Plugin Code Reloads Before Debugging Click Routing | System / Wayland | Universal (Omarchy) | Warning |
| [`16-verify-minimized-restore-before-focus.md`](16-verify-minimized-restore-before-focus.md) | Verify a Minimized Window Moved Before Focusing It | Wayland / Input | Universal (Omarchy) | Warning |
| [`17-opencode-exe-theme-refresh.md`](17-opencode-exe-theme-refresh.md) | Safely Refresh OpenCode's Terminal-Derived Palette with npm/mise Executable Names | System | Universal (Omarchy / OpenCode V2) | Warning |
| [`18-spotify-soloist-login-before-wifi.md`](18-spotify-soloist-login-before-wifi.md) | Spotify Soloist Can Attempt Login Before Wi-Fi Connects | System / Network | Linux with Soloist | Warning |
| [`19-edgepad-palm-rejection-and-internal-integration.md`](19-edgepad-palm-rejection-and-internal-integration.md) | EdgePad Virtual Touchpad Palm Rejection & Internal Integration | Input / System | Universal (Laptops) | Warning |
| [`20-omarchy-ssh-connecttimeout-proxyjump.md`](20-omarchy-ssh-connecttimeout-proxyjump.md) | Omarchy System `ConnectTimeout 10` Breaks Interactive SSH `ProxyJump` | System / Network | Universal (Omarchy) | Warning |
| [`21-omarchy-plugin-shell-config-fallback.md`](21-omarchy-plugin-shell-config-fallback.md) | Omarchy `PluginShellApi` Does Not Expose `shell.json` `plugins[]` Settings | System | Universal (Omarchy) | Warning |
| [`22-logitech-g903-hires-scroll-xwayland.md`](22-logitech-g903-hires-scroll-xwayland.md) | Logitech G903 LIGHTSPEED Scroll Wheel Broken in XWayland / Wayland (`REL_WHEEL_HI_RES`) | Input / Wayland / Hyprland | Universal (Logitech G903 LS) | Warning |
| [`23-omarchy-background-reused-symlink-cache.md`](23-omarchy-background-reused-symlink-cache.md) | Reused Background Symlink Path Snaps Back to Cached Wallpaper | Display | Universal | Warning |
| [`24-edgepad-inward-swipes.md`](24-edgepad-inward-swipes.md) | Inward swipes change brightness or volume after leaving the edge | Input | Universal (Laptops) | Warning |
| [`25-cosmic-upower-kbd-backlight-nan.md`](25-cosmic-upower-kbd-backlight-nan.md) | COSMIC Battery Applet Keyboard Backlight Shows `NaN%` (UPower `1.91.5`) | Power / Wayland / System | Universal (COSMIC + UPower 1.91.5) | Info |
| [`26-gtk-test-runtime.md`](26-gtk-test-runtime.md) | Give isolated GTK tests a private runtime directory | System / Wayland | Universal (Linux) | Warning |
| [`27-sshd-effective-config.md`](27-sshd-effective-config.md) | Check OpenSSH option names across versions | System / Security | Universal (OpenSSH) | Info |

---

## Hardware-Specific Profile Gotchas

Hardware-specific workarounds live inside each profile directory under `profiles/<profile>/gotchas/` (e.g. `profiles/surface/gotchas/`). During installation (`./install.sh`), they are automatically symlinked into `~/.agents/skills/system-personalization/references/gotchas/` on machines matching that profile.

| ID / File | Title | Category | Target Hardware | Severity |
|-----------|-------|----------|-----------------|----------|
| [`01-macbook-arm64-steam-fex-and-dota2.md`](../../../../../../profiles/macbook/gotchas/01-macbook-arm64-steam-fex-and-dota2.md) | ARM64 Steam (`omarchy-steam-fex`) Missing `sdk64`/`sdk32` & Dota 2 Honeykrisp Shadow Artifacts | Hardware / System / Display | MacBook Pro M4 Pro (`macbook`) | Warning |
| [`02-macbook-arm64-discord-phoenix-channel.md`](../../../../../../profiles/macbook/gotchas/02-macbook-arm64-discord-phoenix-channel.md) | ARM64 Discord Phoenix Channel Manifests & Native Packaging | System | MacBook Pro M4 Pro (`macbook`) | Info |
| [`03-macbook-arm64-fex-16k-windows-games.md`](../../../../../../profiles/macbook/gotchas/03-macbook-arm64-fex-16k-windows-games.md) | FEX stack overflow on 16 KiB pages: Median XL and NFSMW | System | MacBook Pro M4 Pro (`macbook`) | Warning |
| [`04-macbook-dota2-command-alt.md`](../../../../../../profiles/macbook/gotchas/04-macbook-dota2-command-alt.md) | Dota 2: Left Command misses tower range and neutral camp outlines | Input / Hyprland | MacBook Pro M4 Pro (`macbook`) | Warning |
| [`01-z890-refind-dual-boot.md`](../../../../../../profiles/desktop/gotchas/01-z890-refind-dual-boot.md) | rEFInd tool icons and duplicate Windows boot entries | System | Gigabyte Z890 (`desktop`) | Info |
| [`01-xps-13-display-and-input.md`](01-xps-13-display-and-input.md) | Dell XPS 13 (DX13260) Display Scaling & Touchpad Configuration | Display / Input | Dell XPS 13 (`xps`) | Info |
| [`02-rclone-onedrive-business-drive-selection.md`](02-rclone-onedrive-business-drive-selection.md) | Rclone OneDrive Business/Education Missing Files (Drive Selection Gotcha) | System / Network | Dell XPS 13 (`xps`) | Warning |
| [`03-nanokvm-usb-serial-access.md`](03-nanokvm-usb-serial-access.md) | Device-Scoped NanoKVM Access, Native SSH, and Pre-Boot Display Limits | Input / System | NanoKVM-USB attached to XPS (`xps`) | Warning |
| [`03-surface-scaling-and-touch.md`](03-surface-scaling-and-touch.md) | Surface Book Display Scaling & Touchscreen Alignment | Display / Input | Microsoft Surface | Warning |
| [`04-surface-dtx-tablet-detach.md`](04-surface-dtx-tablet-detach.md) | Surface Book Tablet Detachment (`surface-dtx`) | Hardware / System | Microsoft Surface Book | Warning |
| [`07-fcitx5-wayland-virtual-keyboard.md`](07-fcitx5-wayland-virtual-keyboard.md) | Fcitx5 Wayland Virtual Keyboard Compatibility | Input / Wayland | Microsoft Surface | Info |
| [`08-surface-book-usb-c-charging-quirks.md`](08-surface-book-usb-c-charging-quirks.md) | Surface Book USB-C Charging Deadlocks & Power Delivery Flapping | Hardware / Power | Microsoft Surface Book | Warning |
| [`09-surface-kernel-limine-boot-default.md`](09-surface-kernel-limine-boot-default.md) | Surface Kernel Default Boot Order in Limine Bootloader | Hardware / System | Microsoft Surface | Warning |
| [`03-surface-go3-scaling-and-touch.md`](../../../../../../profiles/surface-go3/gotchas/03-surface-go3-scaling-and-touch.md) | Microsoft Surface Go 3 Display Scaling & Touch Configuration | Display / Input | Microsoft Surface Go 3 (`surface-go3`) | Info |
| [`10-surface-go3-type-cover-touchpad-suspend-wedge.md`](../../../../../../profiles/surface-go3/gotchas/10-surface-go3-type-cover-touchpad-suspend-wedge.md) | Surface Go 3 Type Cover Touchpad Wedged After Suspend/Resume | Hardware / Input / Power | Microsoft Surface Go 3 (`surface-go3`) | Warning |
| [`11-surface-go3-iio-accel-buffer-suspend-stall.md`](../../../../../../profiles/surface-go3/gotchas/11-surface-go3-iio-accel-buffer-suspend-stall.md) | Surface Go 3 Intel ISH `accel_3d` IIO Buffer Stall After `s2idle` Resume | Hardware / Display / Power | Microsoft Surface Go 3 (`surface-go3`) | Warning |
| [`12-cosmic-touch-segmented-button-hold-click.md`](../../../../../../profiles/surface-go3/gotchas/12-cosmic-touch-segmented-button-hold-click.md) | COSMIC `libcosmic` `segmented_button` / `nav_bar` Touch Highlight-Only Bug & Short-Hold Click Helper | Wayland / Input | Microsoft Surface Go 3 (`surface-go3`) | Warning |

On fresh or standard desktop systems without a specialized profile, this directory remains clean with only the universal guardrails above.

---

## Authoring New Gotchas

When discovering a new system quirk, API change, or hardware workaround:
1. Read the comprehensive authoring guide: [`HOW_TO_WRITE_A_GOTCHA.md`](HOW_TO_WRITE_A_GOTCHA.md).
2. Copy the standardized template from [`../../templates/gotcha-entry.md`](../../templates/gotcha-entry.md).
3. Place universal gotchas here or profile-specific gotchas in `profiles/<profile>/gotchas/`.
4. Update [`../changelog.md`](../changelog.md) recording the discovery and resolution.
