# Configuration Paths & Architecture

Comprehensive guide to configuration files on Omarchy Quattro, their functional roles, and precise editing rules.

---

## Critical Safety Rules

1. **NEVER modify `/usr/share/omarchy/`.**
   This directory is owned by the system package manager. Any edits here will be overwritten on the next `omarchy update`. Reading is safe and encouraged for inspecting stock commands, themes, and default Lua configs.
2. **Always edit user configurations in `~/.config/`.**
   Use targeted edits (`replace_file_content`, patch, append). Never overwrite whole configuration files blindly, as this deletes existing user customizations and theme hooks.
3. **Hyprland Lua validation.**
   Hyprland on Omarchy Quattro uses Lua configuration files. After making changes, always test and validate using:
   ```bash
   hyprctl reload
   hyprctl configerrors
   ```
4. **Elevated privileges.**
   For background agent commands requiring sudo, use `pkexec <cmd>` to trigger Omarchy's graphical floating password dialog. For interactive commands, use `omarchy-launch-floating-terminal-with-presentation "<cmd>"`.

---

## Hyprland Configuration (`~/.config/hypr/`)

Omarchy Quattro loads system defaults from `/usr/share/omarchy/default/hypr/`, followed by user overrides in `~/.config/hypr/`.

| File | Purpose | Customization & Edit Rules |
|------|---------|----------------------------|
| `hyprland.lua` | Compositor entrypoint | Sources Omarchy defaults, sets cursor/repeat/window rules, then loads `bindings-common` and optional profile/local modules. |
| `bindings-common.lua` | Universal personal keybindings | Backed by `~/dotfiles/core/.config/hypr/bindings-common.lua`. Holds macOS navigation, `CTRL+Arrows` focus/swap, `SUPER+R` resize submap, `SUPER+M` minimize, `SUPER+SHIFT+Y` Stream Tube, and Copilot context menu. |
| `bindings-profile.lua` | Profile-specific keybindings | Optional hardware-specific bindings loaded via `pcall` (e.g. Surface detach/rotate). |
| `bindings.lua` | Local machine keybinding overrides | Local real file (not stowed) for tool-managed blocks like `flea --default`/`flea --picker` and local dictation bindings. |
| `omacast.lua` | Launcher override (`xps` profile) | Backed by `~/dotfiles/profiles/xps/.config/hypr/omacast.lua`. Rebinds `SUPER + Space` to `omacast:toggle`. |
| `monitors.lua` | Display panels, resolutions, and scales | Set `hl.monitor({ output = "...", mode = "...", position = "...", scale = ... })` and export `hl.env("GDK_SCALE", ...)`. |
| `input.lua` | Touchpad, mouse, gestures, cursor options | Use `hl.config({ input = { ... } })` and `hl.gesture({ fingers = N, direction = "...", action = "..." })`. |
| `looknfeel.lua` | Visual styling: gaps, borders, rounding, blur, shadows | Edit decorative values inside `hl.config({ general = { ... }, decoration = { ... } })`. |
| `autostart.lua` | User applications launched on compositor boot | Append commands to run upon session startup. |
| `hyprsunset.conf` | Blue light filter / Night light schedule | Standard config syntax. Reload via `omarchy restart hyprsunset`. |
| `xdph.conf` | XDG Desktop Portal Hyprland settings | Screen sharing and screencopy portal configuration. Reloads on session login. |

---

## Omarchy Shell & Desktop Services (`~/.config/omarchy/`)

The Omarchy Shell is built with Quickshell, providing an ultra-responsive status bar, notification center, on-screen display (OSD), and menus.

| File / Directory | Purpose | Customization & Edit Rules |
|------------------|---------|----------------------------|
| `shell.json` | Status bar layout, widgets, and idle timers | Modify widget arrays under `bar.layout` (`left`, `center`, `right`) and idle timers (`idle.lock`, `idle.screensaver`). Hot-reloads on save, or run `omarchy restart shell`. |
| `extensions/omarchy-menu.jsonc` | Application launcher and menu structure | Hot-reloads on file save. |
| `themes/<custom-theme>/` | Custom user themes | Overlay `colors.toml`, icons, wallpapers, and fonts. Apply via `omarchy theme set <custom-theme>`. |
| `themes/aether/` | Generated adaptive Aether theme | Managed by `omarchy-aether`, with regular runtime `colors.toml` and native `preview.png`; choose Aether through Appearance → Theme. Do not Stow generated files. |
| `hooks/` | Automation event hooks | Executable scripts in event subdirectories (e.g. `theme-set.d/`, `workspace-changed.d/`). Install via `omarchy hook install <event> <script>`. |
| `plugins/` | Cloned or custom Quickshell plugins | Custom plugins tracked in `~/dotfiles/core/.config/omarchy/plugins/` (`jairo.bar`, `jairo.spotify`, `jairo.minimized-windows`, `osesantos.vitals`) MUST be synced as **real files, not symlinks** (handled by `install.sh`'s `sync_omarchy_plugins`), because `omarchy plugin validate` rejects symlinks. Validate with `omarchy plugin validate ~/.config/omarchy/plugins/<id>`. |

The universal Aether menu preference lives at `~/.config/omarchy-aether/menu.json` (backed by `core/`). Explicit `omarchy-aether integrate --yes` merges it into the existing native menu file with a backup; it does not replace the Theme action. With Aether active, Appearance → Background uses cached random candidates from the indexed library at `~/Pictures/Wallpapers/walls`. Other themes keep the stock background selector/setter. The standalone source repository is `~/Projects/omarchy-aether`; generated caches are under `~/.cache/omarchy-aether/`.

---

## Terminal Emulators (`~/.config/`)

Omarchy Quattro supports multiple modern Wayland terminals.

| Path | Emulator | Reload / Apply Command |
|------|----------|------------------------|
| `~/.config/kitty/kitty.conf` | Kitty | `omarchy restart terminal` or `kill -SIGUSR1 $(pidof kitty)` |
| `~/.config/alacritty/alacritty.toml` | Alacritty | Hot-reloads on save or `omarchy restart terminal` |
| `~/.config/foot/foot.ini` | Foot | New windows read the config; native theme switches retint existing windows through `omarchy theme set-foot`. |
| `~/.config/ghostty/config` | Ghostty | Hot-reloads on save or `omarchy restart terminal` |

The universal `~/.config/omarchy/hooks/theme-set.d/20-opencode-system-refresh` hook runs `~/.local/bin/omarchy-opencode-theme-refresh` after terminal retints. It requests fresh terminal-derived colors from already-open OpenCode TUIs, including npm/mise's `opencode.exe`, without changing app settings or signaling the background service. See [gotcha 17](gotchas/17-opencode-exe-theme-refresh.md).

---

## Shell & Command Environment

| Path | Purpose | Edit Rules |
|------|---------|------------|
| `~/.config/fish/config.fish` | Interactive Fish shell configuration | Add functions, environment exports, and aliases. Keep fish-compatible syntax. |
| `~/.local/bin/` | User executable binaries & helper scripts | Must have `chmod +x`. Precedence given over system paths in user session. |
| `~/.local/share/applications/` | User desktop entry files & Webapps | Custom `.desktop` launchers (e.g. `streamtube.desktop`, `AllAnime.desktop`) and custom icons. |

---

## SSH Configuration (`~/.ssh/` & `~/.dotfiles-private`)

Shared cross-platform SSH host profiles are managed separately from the public `~/dotfiles` repository in the private `JValdivia23/dotfiles-private` repository cloned at `~/.dotfiles-private`.

| Path | Purpose | Customization & Edit Rules |
|------|---------|----------------------------|
| `~/.dotfiles-private/ssh/config` | Shared SSH connection profiles (aliases, hosts, users, ports, jump hosts, connection sharing) | Edit shared connection metadata here and sync via `git -C ~/.dotfiles-private`. Never store private keys, passwords, tokens, or `known_hosts` in this repo. |
| `~/.ssh/config` | Local OpenSSH entrypoint | Managed include block inserted by `bash ~/.dotfiles-private/install.sh` (mode `600`, not a symlink). |
| `~/.ssh/config.local` | Machine-specific `IdentityFile` and local overrides | Optional, untracked, mode `600`; included before `~/.dotfiles-private/ssh/config`. |
| `~/.ssh/sockets/` | OpenSSH connection-sharing control sockets | Created by `install.sh` with mode `700`. |

---

## User Services & Input Daemons

| Path | Purpose | Customization & Edit Rules |
|------|---------|----------------------------|
| `~/.config/edgepad/edgepad.toml` | Touchpad edge gesture configuration | Backed by `core/`. Fallback `edge_width = 0.045`; runtime width is auto-scaled to `EDGEPAD_EDGE_MM=5.0` by `~/.local/bin/edgepad-launch`. |
| `~/.config/systemd/user/edgepad.service` | User EdgePad gesture daemon | Backed by `core/`. Starts via `edgepad-launch` (`Type=notify`). Reload via `systemctl --user daemon-reload && systemctl --user restart edgepad`. |
| `~/.config/systemd/user/spotify-soloist.service` | Headless Spotify Connect receiver + local WS API (`--ws 127.0.0.1:0`) | Backed by `core/`. Feeds the `jairo.spotify` Quickshell bar widget via `soloist ctl trace`. |
| `~/.config/systemd/user/onedrive.service` | Rclone OneDrive mount (`xps` profile) | Backed by `profiles/xps/`. |
| `/etc/keyd/default.conf` | System-wide `keyd` remapping (`xps` Copilot key overload) | Deployed by `profiles/xps/setup.sh`. Validate with `keyd check /etc/keyd/default.conf`. |

---

## System Configuration (Requires Elevated Sudo)

| Path | Purpose | Safe Editing Pattern |
|------|---------|----------------------|
| `/etc/pacman.conf` | Arch Linux / Omarchy repositories | Edit with targeted diffs; preserve repository signing keys. |
| `/etc/fstab` | Filesystem mount definitions | Never overwrite; always verify UUIDs and mount options with `findmnt`. |
| `/etc/systemd/system/` | System-wide systemd services | Reload after changes using `sudo systemctl daemon-reload`. |
