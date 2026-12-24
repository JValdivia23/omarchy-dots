# System Personalization Changelog

A dated log of all package changes, configurations, script modifications, and hardware upgrades.

## [2.86.0] - 2026-12-23
### Added
- **Surface Go 3 Wi-Fi access from the MacBook** *(device-specific pairing)*: `ssh surface-go3` and `sftp surface-go3` use the existing `~/.ssh/config.local` include, a dedicated Ed25519 identity and a pinned host key. These machine-local files stay outside the repository. The Surface accepts that key for a single account through `surface-wifi.socket` on the paired Wi-Fi profile and local subnet. The desktop guide covers disconnection and revocation.
- Documented [OpenSSH option capitalization](gotchas/27-sshd-effective-config.md) and [private runtime directories for isolated GTK tests](gotchas/26-gtk-test-runtime.md).

### Verification
- Checked `ssh -G surface-go3`, repeated SSH logins, SFTP and rejection without public-key authentication. Confirmed `systemctl is-enabled surface-wifi.socket`, the Wi-Fi device dependency, and the effective authentication settings. The standard SSH server stays disabled on the Surface.

## [surface-go3 / 2.55.0] - 2026-12-22
### Added
- **Reinstall Readiness for `surface-go3` (`install.sh`, `profiles/surface-go3/`)** *(Device-Specific Setting + General Installer Support)*:
  - Added pacman package-group expansion (`pacman -Sgq`) to `install_packages_from_files()` in `install.sh` so package groups like `cosmic` resolve cleanly into official repo batches instead of falling through to AUR.
  - Added `cosmic`, `libpam_pwdfile`, `whois` (`mkpasswd`), `python-gobject`, `libayatana-appindicator`, `dkms`, and `linux-omarchy-headers` to `profiles/surface-go3/packages.txt`.
  - Wired `install.sh` to enable `cosmic-touch-hold-click.service` when stowed and remind about running `cosmic-tablet-pin` on `surface-go3` installs missing `/etc/cosmic-pin`.
  - Updated `profiles/surface-go3/setup.sh` to deploy `70-surface-go3-tablet-switch.rules` and `70-surface-go3-touch-uaccess.rules`, enable `cosmic-greeter.service` + `cosmic-greeter-daemon.service` (disabling `greetd`/`sddm` without disrupting an active session), and automate `JValdivia23/surface-RE` hardware bring-up (clone if missing, WirePlumber `52-surface-go3-ipu3.conf`, `/etc/mkinitcpio.conf.d/zz-surface-go3-hid-multitouch.conf`, all 4 DKMS modules `surface-go3-{cameras,hid-multitouch,i2c-hid,ucsi-acpi}/0.1.0`, and `limine-mkinitcpio` UKI rebuild when needed), while keeping existing Denial/SDDM blocks intact.

### Fixed
- **Portable User Unit Paths (`profiles/surface-go3/.config/systemd/user/`)**:
  - Replaced hardcoded `/home/user/.local/bin/...` `ExecStart=` paths with `%h/.local/bin/...` in `cosmic-autorotate-tray.service` and `cosmic-touch-hold-click.service`.

### Verification
- `bash -n ~/dotfiles/install.sh ~/dotfiles/profiles/surface-go3/setup.sh` passed cleanly.
- `~/dotfiles/install.sh --dry-run </dev/null` expanded the `cosmic` group (all 15 items in `profiles/surface-go3/packages.txt` reported installed) and verified `cosmic-touch-hold-click.service` activation.
- `systemctl --user daemon-reload` validated the `%h/` unit files cleanly.

## [surface-go3 / 2.54.0] - 2026-12-22
### Removed
- **Disabled EdgePad Across All Sessions on `surface-go3`** *(Device-Specific Setting)*:
  - Stopped and disabled `edgepad.service` (`systemctl --user disable --now edgepad.service`), removing `~/.config/systemd/user/graphical-session.target.wants/edgepad.service` and `~/.config/systemd/user/edgepad.service`.
  - Added `.config/systemd/user/edgepad.service` to `profiles/surface-go3/.core-exclude` so `~/dotfiles/install.sh` neither re-stows the unit nor re-enables/starts it on `surface-go3`, while keeping `core/` untouched for other machines.
  - Intentionally kept `/etc/udev/rules.d/70-edgepad.rules` and `/etc/modules-load.d/uinput.conf` in place because `cosmic-touch-hold-click.service` relies on the `/dev/uinput` `uaccess` ACL (`user:user:rw-`).

### Verification
- `~/dotfiles/install.sh --only-stow </dev/null` and `systemctl --user daemon-reload` left `~/.config/systemd/user/edgepad.service` and `graphical-session.target.wants/edgepad.service` absent (`inactive` / `not-found`, no running `edgepad` daemon).
- `~/dotfiles/install.sh --dry-run </dev/null` confirmed Stow passes `--ignore=\.config/systemd/user/edgepad\.service$` for `core`.
- `cosmic-touch-hold-click.service` remains `active` and `getfacl /dev/uinput` retains `user:user:rw-`.

## [surface-go3 / 2.53.0] - 2026-12-22
### Fixed
- **COSMIC Battery Applet `NaN%` Keyboard Backlight (`surface-go3`)** *(Universal Upstream Package Fix; triggered on `surface-go3` because Type Cover `045e:09b5` exposes no `/sys/class/leds/*kbd_backlight*` node)*:
  - Diagnosed `cosmic-applet-battery` (`cosmic-applets 1:1.12.0-1`) displaying `NaN%` (`0 / 0`) because `upower 1.91.5-1` still exported `/org/freedesktop/UPower/KbdBacklight` with `NativePath = ""`, `GetBrightness() = 0`, and `GetMaxBrightness() = 0` while `cosmic-settings-daemon` correctly reported `KeyboardBrightness = -1`.
  - Downloaded `upower-1.91.6-1-x86_64.pkg.tar.zst` (+ `.sig`) from Arch `extra` (full-trust PGP signature from Jan Alexander Steffens `heftig@archlinux.org`; identical dependencies and `libupower-glib.so=3-64` ABI to `1.91.5-1`), installed it via `pkexec pacman -U`, restarted `upower.service`, and restarted `cosmic-applet-battery` (`1725` -> `34781`).
  - Documented the issue in `references/gotchas/25-cosmic-upower-kbd-backlight-nan.md` and indexed it in `references/gotchas/INDEX.md`.
  - Note: `stable-mirror.omarchy.org` was still on the 2026-12-04 snapshot (`upower 1.91.5-1`); future `omarchy update` runs will reconcile once the mirror advances to `>= 1.91.6-1`.

### Verification
- `pacman -Q upower` reported `upower 1.91.6-1`; `systemctl is-active upower.service` returned `active` with no errors in `journalctl -u upower`.
- `busctl tree org.freedesktop.UPower` no longer lists `/org/freedesktop/UPower/KbdBacklight` and `GetMaxBrightness` returns `Object does not exist at path “/org/freedesktop/UPower/KbdBacklight”`.

## [surface-go3 / 2.52.0] - 2026-12-22
### Changed
- **Refreshed `system-personalization` Skill & Probing Scripts for `surface-go3`** *(Device-Specific Snapshot + General Script Improvement)*:
  - Updated `agents/.agents/skills/system-personalization/scripts/init-skill.sh` to match `install.sh`'s `surface-go3` auto-detection, probe displays via `cosmic-randr list` (ANSI-stripped) when `HYPRLAND_INSTANCE_SIGNATURE` is unset, report active session/compositor/`display-manager.service`/installed `/usr/share/wayland-sessions/` (flagging when `plasma.desktop` lacks `org.kde.plasma.desktop`), detect `ELAN`/Surface/HID input devices, include COSMIC/Plasma/Droidloom/ArtCraft/streaming packages and active system/user services, and report Hyprland errors as N/A when Hyprland is not running.
  - Fixed the PCI GPU regex in both `scripts/init-skill.sh` and `scripts/snapshot.sh` from `vga|3d` to `(VGA compatible|3D|Display) controller` so Intel's `Non-VGA unclassified device` Sensor Hub is no longer reported as a GPU.
  - Updated `SKILL.md.template` to replace the stale `(e.g. 3000x2000 scale 2)` note and record `Plasma Mobile` vs. absent `plasma-desktop` under `surface-go3` session preferences.
  - Re-ran `init-skill.sh` to regenerate `SKILL.md`, `references/hardware.md`, and `references/current-state.md` from live `surface-go3` state (`Omarchy 4.6.1`, kernel `7.3.10-1-omarchy`, `Intel(R) Core(TM) i3-10100Y CPU @ 1.30GHz`, `Intel Corporation UHD Graphics 615`, `eDP-1 (1920x1280@60Hz, scale 1.5)`, `surface-go3, laptop`).
  - Added missing `03-surface-go3-scaling-and-touch.md` entry to `references/gotchas/INDEX.md` and symlinked `profiles/surface-go3/gotchas/12-cosmic-touch-segmented-button-hold-click.md` into `~/.agents/skills/system-personalization/references/gotchas/`.

### Verification
- `bash -n` passed on `init-skill.sh` and `snapshot.sh`; `init-skill.sh` auto-detected `surface-go3, laptop`, `UHD Graphics 615`, `eDP-1 (1920x1280@60Hz, scale 1.5)`, and `cosmic-greeter.service` cleanly.

## [surface-go3 / 2.51.0] - 2026-12-20
### Added
- **Droidloom Native Wayland Android Runtime with Google Apps (`surface-go3`)** *(Device-Specific Setting)*:
  - Added `/etc/pacman.d/droidloom.conf` (`[droidloom]`, `SigLevel = Never`, `https://denialwm.github.io/droidloom/x86_64` with GitHub Releases `CacheServer`) and appended `Include = /etc/pacman.d/droidloom.conf` to `/etc/pacman.conf` (backup at `/etc/pacman.conf.droidloom.bak`).
  - Installed `droidloom-runtime` (`0.1.0-67`), `droidloom-image` (`0.1.0-67`), `droidloom-base` (`0.1.0-65`), `droidloom-gapps` (`4.9.20260513-65`), `android-tools` (`37.0.0.p1-1`), and `fmt` (`12.2.0-1`) via `pacman -S --needed`.
  - Initialized Droidloom via `droidloomctl start` as user `user` (UID 1000): created `/etc/droidloom/{cell.json,runtime.env,package-state.json}`, `/etc/polkit-1/rules.d/49-droidloom.rules`, and `/var/lib/droidloom/users/1000/data`, enabled `droidloom.service` (user session autostart), and configured native Intel GPU (`i915`, `/dev/dri/renderD128` Mesa) rendering on top of `linux-omarchy`'s built-in `CONFIG_ANDROID_BINDER_IPC_RUST=y`.
- **Aurora Store in Droidloom & Sober (Roblox for Linux) (`surface-go3`)** *(Device-Specific Setting)*:
  - Installed Aurora Store (`com.aurora.store`, versionCode `76` from F-Droid) into Droidloom via `droidloomctl install` for anonymous Play Store APK downloads.
  - Added Flathub user remote (`--user`) and installed **Sober** (`org.vinegarhq.Sober` `1.8.0`) as a user Flatpak (`~/.local/share/flatpak/exports/share/applications/org.vinegarhq.Sober.desktop`) for native x86-64 Roblox on Linux.

### Verification
- `droidloomctl start` reported `Droidloom is running; Android is ready` with native Intel GPU Mesa rendering (`GPU forwarding is off`).
- `droidloomctl applications` listed `Play Store` (`com.android.vending`), `Aurora Store` (`com.aurora.store`), `Settings` (`com.android.settings`), and `Files` (`com.android.documentsui`), with matching `droidloom-*.desktop` launchers generated in `~/.local/share/applications/` for COSMIC.
- `flatpak list --app` confirmed `Sober` (`org.vinegarhq.Sober 1.8.0`, `user`) with its exported desktop launcher.

## [surface-go3 / 2.50.0] - 2026-12-20
### Added
- **Per-Profile Core Stow Exclusions (`install.sh`, `profiles/surface-go3/.core-exclude`)** *(Device-Specific Setting + General Installer Support)*:
  - Added `.core-exclude` support in `install.sh` (ignored by Stow via `^\.core-exclude$`) so active profiles can exclude specific `core/` relative paths from being stowed (both GNU Stow `--ignore` and native symlink fallback) and unlink any already-stowed matching symlinks from `$HOME`.
  - Added `profiles/surface-go3/.core-exclude` (and ignored it in `profiles/surface-go3/.stow-local-ignore`) to exclude `.local/share/applications/{XH,PH,Hanime}.desktop`, `.local/share/applications/icons/{XH,Phub,Hanime}.png`, and `.local/bin/xh-launch` on `surface-go3` while leaving `core/` intact for other machines.

### Removed
- **Adult Web Apps & Container Data on `surface-go3`** *(Device-Specific Setting)*:
  - Unlinked `~/.local/share/applications/{XH,PH,Hanime}.desktop`, `~/.local/share/applications/icons/{XH,Phub,Hanime}.png`, and `~/.local/bin/xh-launch` on `surface-go3` and refreshed the local desktop database (`update-desktop-database`).
  - Deleted the shared Brave container profile `~/.config/brave-webapps/containers/diagnostics`.
  - Removed stale `app:XH.desktop`, `app:PH.desktop`, and `app:Hanime.desktop` entries from `~/.config/denia-home/layout.json`.

### Verification
- Ran `bash -n ~/dotfiles/install.sh` and `~/dotfiles/install.sh --only-stow` on `surface-go3`: confirmed none of the excluded symlinks are recreated, `~/.config/brave-webapps/containers/diagnostics` is absent, `~/.config/denia-home/layout.json` is clean, and `dotfiles/core/` remains untouched for other machines.

## [surface-go3 / 2.49.0] - 2026-12-20
### Added
- **Tablet PIN Unlock & Passwordless Boot Helper (`surface-go3`)** *(Device-Specific Setting)*:
  - Installed `libpam_pwdfile` (`2.0-2`, Arch `extra`) for SHA-512 hashed PIN authentication via `/etc/cosmic-pin` (`root:root`, `0600`).
  - Added interactive setup/management script `profiles/surface-go3/.local/bin/cosmic-tablet-pin` (symlinked to `~/.local/bin/cosmic-tablet-pin`) supporting `setup`, `--change-pin`, and `--disable`:
    - Configures `/etc/pam.d/login` (backing up to `/etc/pam.d/login.bak`) with `pam_faillock.so preauth` + `pam_pwdfile.so pwdfile=/etc/cosmic-pin` (`sufficient`) before `system-local-login`, so COSMIC login/lock screens accept either the PIN or full password while `sudo`/`pkexec`/SSH still require the full password.
    - Enables `cosmic-osk` (`always_shown` + `ime_activation`) for the `cosmic-greeter` user (`/var/lib/cosmic-greeter/.config/cosmic/com.system76.CosmicOSK/v1/`).
    - Invokes `omarchy-setup-security-passwordless-login always` so LUKS unlocks silently at boot while preserving Omarchy's Limine/snapshot hooks.
- **COSMIC Desktop Wayland Session (`surface-go3`)** *(Device-Specific Setting)*:
  - Installed the full `cosmic` package group (`1:1.12.0-1`, 30 group members / 49 packages total including `cosmic-session`, `cosmic-comp`, `cosmic-osk`, `cosmic-panel`, `cosmic-store`, `cosmic-terminal`, `cosmic-files`, `cosmic-viewer`, `cosmic-player`, `cosmic-text-editor`, `cosmic-monitor`, `cosmic-theme-bundles`, `cosmic-wallpapers`, and `xdg-desktop-portal-cosmic`) via `pkexec pacman -S --needed --noconfirm cosmic`.
  - Added `/usr/share/wayland-sessions/cosmic.desktop` (`Exec=/usr/bin/start-cosmic`), leaving `/etc/greetd/config.toml` and the modified `linux-omarchy` (`7.3.10-1-omarchy`) UKI/Surface Go 3 initcpio hooks intact.
- **COSMIC Short-Hold Touch-to-Click Helper (`surface-go3`)** *(Device-Specific Setting)*:
  - Added passive `ELAN9038` short-hold (`350 ms`) → rotation-aware `/dev/uinput` absolute pointer `BTN_LEFT` click helper `profiles/surface-go3/.local/bin/cosmic-touch-hold-click` (symlinked to `~/.local/bin/cosmic-touch-hold-click`), COSMIC-gated user service `profiles/surface-go3/.config/systemd/user/cosmic-touch-hold-click.service` (enabled & started), and udev rule `profiles/surface-go3/system/70-surface-go3-touch-uaccess.rules` installed to `/etc/udev/rules.d/70-surface-go3-touch-uaccess.rules` (`TAG+="uaccess"`, numbered `< 73-seat-late.rules`).
  - Documented the `libcosmic` `segmented_button` / `nav_bar` touch highlight-only bug and fix in `profiles/surface-go3/gotchas/12-cosmic-touch-segmented-button-hold-click.md`.
- **COSMIC Top-Bar Tablet Controls — Auto-Rotate & Auto OSK (`surface-go3`)** *(Device-Specific Setting)*:
  - Added `profiles/surface-go3/.local/bin/cosmic-autorotate-tray` (symlinked to `~/.local/bin/cosmic-autorotate-tray`), user systemd unit `profiles/surface-go3/.config/systemd/user/cosmic-autorotate-tray.service` (symlinked to `~/.config/systemd/user/cosmic-autorotate-tray.service`, ordered after `com.system76.CosmicStatusNotifierWatcher.service`), and COSMIC-only autostart `profiles/surface-go3/.config/autostart/cosmic-autorotate-tray.desktop` (`OnlyShowIn=COSMIC;` → `systemctl --user start cosmic-autorotate-tray.service`).
  - Uses `AyatanaAppIndicator3` (`rotation-allowed-symbolic` / `rotation-locked-symbolic`) in COSMIC's top-bar Status Area with a unified menu: **Auto-Rotate** toggle (persisted in `~/.config/cosmic-autorotate/state.json`), manual orientation overrides, **Auto On-Screen Keyboard** toggle, live keyboard status, manual **Show / Hide Keyboard** toggle, and a **Stay Awake (Caffeine)** toggle (`org.freedesktop.ScreenSaver.Inhibit` + `org.freedesktop.login1.Manager.Inhibit("idle:sleep")`, always off on fresh boot).
  - Watches `net.hadess.SensorProxy` over D-Bus → `cosmic-randr` (ANSI-stripped, preserving scale & refresh) for auto-rotation, `GUdev` (`input` subsystem) for physical keyboards (`045e:09b5` Surface Type Cover vs external USB/Bluetooth), and `SW_TABLET_MODE` on `Intel HID switches` (via `profiles/surface-go3/system/70-surface-go3-tablet-switch.rules` → `/etc/udev/rules.d/70-surface-go3-tablet-switch.rules`, `TAG+="uaccess"`) to atomically toggle `~/.local/state/cosmic/com.system76.CosmicOSK/v1/ime_activation` (`false` when an external keyboard or unfolded Type Cover is active, `true` when detached or folded back; `always_shown` toggled via manual Show/Hide menu item and cleared when a physical keyboard is attached).
  - Added COSMIC-only systemd user drop-in `profiles/surface-go3/.config/systemd/user/omarchy-fcitx5.service.d/no-cosmic.conf` (`ConditionEnvironment=!XDG_CURRENT_DESKTOP=COSMIC`) so `fcitx5` does not steal Wayland's `zwp_input_method_v2` slot from `cosmic-osk` inside COSMIC while remaining active in Hyprland.

### Changed
- **Switched Display Manager to `cosmic-greeter` & Set COSMIC as Default Session (`surface-go3`)** *(Device-Specific Setting)*:
  - Disabled `greetd.service` (Omarchy password-only splash greeter) and enabled `cosmic-greeter.service` + `cosmic-greeter-daemon.service` (`/etc/systemd/system/display-manager.service` → `cosmic-greeter.service`) to provide a Wayland session selector (COSMIC, Hyprland, Plasma, etc.) across reboots without modifying `/etc/greetd/config.toml`.
  - Documented in `SKILL.md` and `SKILL.md.template` that **COSMIC** is intentionally kept as the default desktop session on `surface-go3` because tablet mode is desired (with Hyprland remaining selectable in `cosmic-greeter`).

### Removed
- **Denial Wayland Compositor (`surface-go3`)** *(Device-Specific Setting)*:
  - Removed `denial` (`0.7.5-1`) and `denial-flutter-engine` (`1:0.7.5-1`) along with unneeded dependencies (`zenity`, `xdg-desktop-portal-wlr`, `rtkit`, `adobe-source-han-sans-cn-fonts`; ~199.9 MiB freed) via `pkexec pacman -Rns --noconfirm denial denial-flutter-engine`.
  - Removed `/usr/share/wayland-sessions/denial.desktop`.

### Verification
- Verified `/usr/share/wayland-sessions/cosmic.desktop` exists and `/usr/share/wayland-sessions/denial.desktop` is removed.
- Confirmed `/etc/greetd/config.toml` remains unchanged (`omarchy-login` greeter) and `mkinitcpio` rebuilt the `linux-omarchy` UKI with `surface_device_modules.conf` and `zz-surface-go3-hid-multitouch.conf`.

## [surface-go3 / 2.48.0] - 2026-11-25
### Added
- **Plasma Mobile SDDM Wayland Session (`surface-go3`)** *(Device-Specific Setting)*:
  - Installed `plasma-mobile` (`6.8.1-1`), `plasma-settings` (`26.08.2-1`), `kscreen` (`6.8.1-1`), and `bluedevil` (`1:6.8.1-1`) via `pkexec pacman -S` (132 packages total).
  - Added `/usr/share/wayland-sessions/plasma-mobile.desktop` (`Plasma Mobile`) and `/usr/share/wayland-sessions/plasma.desktop` (`Plasma (Wayland)`), selectable in SDDM (`surface-go3-chooser`) under **Other sessions**.

### Verification
- Verified `/usr/share/wayland-sessions/plasma-mobile.desktop` (`startplasmamobile`) and `/usr/share/wayland-sessions/plasma.desktop` (`startplasma-wayland`) exist.
- Confirmed XDG portal isolation: `~/.config/xdg-desktop-portal/hyprland-portals.conf` and `/usr/share/xdg-desktop-portal/hyprland-portals.conf` remain intact alongside `/usr/share/xdg-desktop-portal/kde-portals.conf`.

## [surface-go3 / 2.45.0] - 2026-11-21
### Fixed
- **Restored Bar Vitals (`osesantos.vitals`) & Custom Bar Layout (`core/.config/omarchy/shell.json`)**:
  - Restored `~/dotfiles/core/.config/omarchy/shell.json` from `HEAD` via `git -C ~/dotfiles checkout -- core/.config/omarchy/shell.json` after it was overwritten with the stock Omarchy default at `2026-11-21 12:28`, bringing back `osesantos.vitals` (`cpu`, `memory`, `sensors`), `jairo.bar` (`locked: true`, `background: "none"`), `jairo.minimized-windows`, `com.omastorm.radar`, `superwhisper.panel`, `omarchy.media`, custom `omarchy.elsewhen` cities, and `typecraft.omacast`.
  - Ran `omarchy restart shell` to reload `jairo.bar` and the restored widget layout cleanly.

### Verification
- `omarchy plugin validate ~/.config/omarchy/plugins/osesantos.vitals` passed cleanly.
- `omarchy-shell shell debugBarGeometry` confirmed all three `osesantos.vitals` widgets in `bar.layout.left` are `visible: true` (`width: 59`, `51`, `51`, `height: 26`) alongside `superwhisper.panel` in `tray`.

## [surface-go3 / 2.44.0] - 2026-11-21
### Added
- **Universal Polkit <-> Omarchy Passwordless Sudo Bridge (System-Wide)**:
  - Added `/usr/local/bin/omarchy-polkit-sync` to mirror active Omarchy sudoers grants (`/etc/sudoers.d/99-omarchy-{permanent-,}nopasswd-*`) into `/run/omarchy-polkit-nopasswd/<user>` (`root:polkitd`, `0640`), storing either `permanent` or the `NOTAFTER` UTC timestamp.
  - Added and enabled `/etc/systemd/system/omarchy-polkit-sync.path` (`PathChanged=/etc/sudoers.d`) and `/etc/systemd/system/omarchy-polkit-sync.service` so enable, renew, disable, timer expiry, and reboot states stay synced automatically.
  - Added `/etc/polkit-1/rules.d/49-omarchy-nopasswd-sudo.rules` allowing all Polkit actions (including `pkexec`) without a password while the user's Omarchy passwordless sudo grant is active and unexpired (`Date.now() < NOTAFTER` or `permanent`), with zero modifications to `polkit.service` hardening or Omarchy package files.

### Verification
- Enabled and started `omarchy-polkit-sync.service` and `omarchy-polkit-sync.path` (`active (waiting)`), confirmed `/run/omarchy-polkit-nopasswd/user` (`root:polkitd`, `0640`) mirrored `20261122193438Z`.
- Ran `pkexec /usr/bin/id`: returned `uid=0(root) gid=0(root) groups=0(root)` immediately with no password prompt and zero errors in `journalctl -u polkit.service`.

## [2.83.0] - 2026-12-21
### Changed
- **Shared `mise` Config / `node` Bump (universal)**: Bumped `node` from `26.8.1` to `26.15.1` in `core/.config/mise/config.toml` via `MISE_MINIMUM_RELEASE_AGE=0 mise upgrade --bump`.

### Fixed
- **Shared `mise` Config / `flutter` on `linux-arm64` (universal)**: Added `os = ["linux/x64", "macos/arm64", "macos/x64", "windows/x64"]` to the `flutter` (`3.47.3`) entry in `core/.config/mise/config.toml`. Google's official Linux release feed (`releases_linux.json`) only ships `x64` builds, which caused `omarchy update mise` to fail on `linux-arm64` (`No URL for platform linux-arm64`).

### Verification
- `mise ls` no longer shows `flutter 3.47.3 (missing)` and lists `node 26.15.1` as active.
- `omarchy update mise` exited `0` (skipped `flutter`, checked `gemini`, `gh`, `node`, and `opencode`).

## [2.82.0] - 2026-12-21
### Fixed
- **Input / EdgePad (universal)**: Inward swipes starting on a side edge could change brightness or volume after reaching the center. Both sliders now require 2:1 vertical travel to activate and release the finger to the pointer on leaving the strip. Kept the 5 mm strips, `step = 0.04`, action increments, palm rejection and Hyprland settings.

### Changed
- `install.sh` uses `core/.local/share/edgepad/build.sh` with pinned upstream source and separate palm geometry and slider patches for ARM and x86-64. Added regression tests in the slider patch, updated `README.md` and documented [inward swipes](gotchas/24-edgepad-inward-swipes.md).
- Installed the tested binary on the MacBook and restarted `edgepad.service` with the touchpad idle. Saved the prior binary and local palm patch in `~/.local/state/omarchy/agent-backups/20261221-151451.edgepad.0_ds6pwe/`.

### Verification
- `cargo test --locked --offline`: 436 passed, 5 ignored. Rustfmt, Clippy, seven launcher tests and `bash -n` passed. Compared 64 raw replays across MacBook and XPS dimensions, both edges and both axis orders. Tested a clean build, repeat install and failed rebuild in isolation.
- `edgepad doctor`: 15 OK. Confirmed the running executable, `--edge-width 0.0321`, internal udev classification, eight mirrored MT axes and Hyprland device registration. Physical swipe feel and deployment on the XPS remain unverified.

## [2.81.0] - 2026-12-21
### Fixed
- **MacBook Pro M4 Pro / Dota 2**: `profiles/macbook/.config/hypr/games-notch.lua` now swaps Left Command and Left Option with `hid_apple.swap_opt_cmd=2` while Dota is focused. This lets a single Command press show the minimap portraits, tower range and neutral spawn boxes. The hook defers swapping until both left modifiers are released and preserves the existing F-key preference.

### Changed
- `profiles/macbook/setup.sh` now provisions `/etc/tmpfiles.d/90-hid-apple-swap-opt-cmd.conf` for `root:wheel` access to the swap parameter, following the existing `fnmode` rule. Added `profiles/macbook/gotchas/04-macbook-dota2-command-alt.md` and updated the shortcut reference.

### Verification
- `bash -n`, `luac -p`, `hyprctl reload` and `hyprctl configerrors` passed. Verified `swap_opt_cmd` and `fnmode` changed from `0/3` to `2/2` in Dota and back to `0/3` on the desktop. XKB retained `omarchy:shift_caps_compose`. The user confirmed all three indicators with Left Command in Luna Hero Demo.

## [2.80.0] - 2026-12-21
### Added
- **MacBook Pro M4 Pro / Arch Linux ARM:** Created a private `GE-Proton11-19-aarch64-16k` runner and a checksum-guarded build helper, `medianxl-16k.py`, in `~/Games/.runners/`. The Steam copy of GE-Proton is unchanged. Documented the fix in `profiles/macbook/gotchas/03-macbook-arm64-fex-16k-windows-games.md`.

### Changed
- Pointed the installed `~/Games/{MedianXL,NFSMW}/launch.sh` scripts at the private runner. Both still use native `umu-run` and separate prefixes. NFSMW now defaults to `FEX_SMCCHECKS=full` and `PROTON_CPU_TOPOLOGY=1:6` for race loading.
- Backed up both launchers, prefixes, Median XL's original `glide3x.dll` and the NFSMW Widescreen Fix settings in `~/.local/state/omarchy/agent-backups/20261221-130006.qo567w2r/`.

### Fixed
- Matched FEX's call/return stack guards to this kernel's 16 KiB pages. This restored the Median XL menu and resolved a stack overflow in NFSMW.
- Updated Median XL's D2GL shutdown code to return from DLL detach and bound the GPU semaphore waits. Kept `-3dfx -fullscreen true`.
- Set `HudWidescreenMode = 0` in NFSMW's `scripts/NFSMostWanted.WidescreenFix.ini` to keep the race display inside the 3456×2234 screen.

### Verification
- Both installed games exited with status 0. Median XL displayed both restored characters and accepted mouse input. A copy of Fall loaded into town, moved, saved and reloaded. The original save checksums stayed identical. The copied character logged a nonfatal `InvalidIdException` on load.
- NFSMW loaded Quick Race at 3456×2234 without creating a profile. Verified keyboard input, the map, speedometer and standings. Both games produced nonzero stereo audio in PipeWire; speaker quality and gamepad controls remain untested.

## [2.78.0] - 2026-12-21
### Fixed
- **Unique Staged Wallpaper Filenames in `omarchy-aether` (`0.2.0-2`)** *(General User Setting / Universal)*:
  - Updated `~/Projects/omarchy-aether/src/themeinstaller.cpp` (`ThemeInstaller::stage`) to name staged wallpaper entries `backgrounds/current-<sha256-12>.<ext>` (keyed by canonical path, size, and mtime ms) instead of reusing `backgrounds/current.<ext>`.
  - Works around Omarchy `4.6.0`'s `/usr/share/omarchy/shell/plugins/background/Background.qml` skipping `requestNativeSize()` / `seenPathSignatures` re-probing when a theme switch reuses the active background path, which caused same-extension wallpaper switches to snap back to the old `QQuickPixmapCache` image after the wipe transition.
  - Updated `stagingPreservesAnImageFromTheDirectoryBeingReplaced()` and added `stagingGivesDifferentWallpapersDistinctNames()` in `~/Projects/omarchy-aether/tests/aether_tests.cpp`.
  - Bumped `pkgrel` to `2` in `~/Projects/omarchy-aether/pkgbuild/PKGBUILD`, rebuilt `omarchy-aether-0.2.0-2-aarch64.pkg.tar.xz` with `makepkg -f`, and upgraded the installed package via `pkexec pacman -U`.

### Added
- Documented the bug and fix in `references/gotchas/23-omarchy-background-reused-symlink-cache.md` and indexed it in `references/gotchas/INDEX.md`.

### Verification
- `~/Projects/omarchy-aether/bin/test` passed (`Totals: 44 passed, 0 failed, 0 skipped, 0 blacklisted, 2836ms`).
- `makepkg -f` built `omarchy-aether-0.2.0-2-aarch64.pkg.tar.xz` cleanly.
- `pacman -Q omarchy-aether` reported `omarchy-aether 0.2.0-2`.
- Left active theme and wallpaper untouched per user choice.

## [2.76.0] - 2026-12-21
### Changed
- **Compact `SUPER + O` Pop-Out Window Size (`core/.config/hypr/bindings-common.lua`)** *(General User Setting)*:
  - Rebound `SUPER + O` (`Pop window out (float & pin)`) via `o.rebind` to `omarchy-hyprland-window-pop 500 380`, overriding Omarchy's stock `1300×900` default with a compact `500×380` logical pixel size (modeled on the user's `498×381` WS 1 reference window). Only affects windows manually popped out with `SUPER + O`; system `floating-window` dialogs (`875×600`) and `SUPER + T` remain unchanged.
  - Updated `references/keybindings.md` to document the `500×380` `SUPER + O` override.

### Verification
- `luac -p ~/.config/hypr/bindings-common.lua` passed and symlink into `~/dotfiles/core/.config/hypr/bindings-common.lua` remained intact.
- `hyprctl reload` returned `ok` with zero `hyprctl configerrors`.
- `hyprctl binds -j` confirmed a single `SUPER + O` (`modmask: 64`) binding for `Pop window out (float & pin)` and `omarchy menu keybindings --print` listed it cleanly.

## [2.75.0] - 2026-12-21
### Added
- **Multi-Layout Keyboard (`us` ↔ `latam`) (`core/.config/omarchy/keyboard-layouts`)** *(General User Setting)*:
  - Added `core/.config/omarchy/keyboard-layouts` (`XKBLAYOUT=us,latam`, `XKBVARIANT=,`, symlinked to `~/.config/omarchy/keyboard-layouts`) so Omarchy's native `keyboard.lua` loads English (US) first (preserving Latin keybindings) with Spanish (Latin American) as the secondary layout, switchable via `omarchy-input-method cycle` (`SUPER + I`) and visible in the bar's `omarchy.keyboard-layout` widget.
- **macOS-Style `Fn` (Globe) Tap to Switch Input Language (`profiles/macbook/.config/hypr/fn-language.lua`)** *(Device-specific: MacBook Pro M4 Pro)*:
  - Added `profiles/macbook/.config/hypr/fn-language.lua` (symlinked to `~/.config/hypr/fn-language.lua` and loaded via `pcall(require, "hypr.fn-language")` from `profiles/macbook/.config/hypr/input.lua`).
  - Listens on Hyprland `input.keyboard.key` for Apple MTP `KEY_FN` (XKB keycode `472`), deduplicating duplicate press/release events forwarded by `hl-virtual-keyboard-fcitx5` (`fn_down` guard + 180 ms reusable repeat-timer cooldown), cancelling on any chorded key/modifier or hold > 450 ms (preserving `Fn+F1–F12`, `Fn+BackSpace`, and `Fn+Arrows`), and skipping `"game"`-tagged windows.

### Verification
- Live `input.keyboard.key` probe confirmed `Apple MTP keyboard` delivers `keycode=472` (`state=1`/`state=0`) directly to Hyprland alongside duplicate `fcitx5` forwarded events.
- `luac -p` passed on `fn-language.lua` and `input.lua`; `hyprctl reload` returned `ok` with zero `hyprctl configerrors`.
- `hyprctl getoption input:kb_layout` reported `us,latam` (`kb_variant`: `,`); `omarchy-input-method cycle` toggled `apple-mtp-keyboard` cleanly between `English (US)` (index 0) and `Spanish (Latin American)` (index 1) and back.
- Verified `_G.__macbook_fn_language` loaded cleanly and reusable timer callbacks fire and re-arm across multiple cycles.

## [2.74.0] - 2026-12-21
### Added
- **Game-Safe Spanish Auto-Commit Accent Hold (`core/.config/omarchy/plugins/jairo.accent-hold/`, `core/.config/omarchy/accent-hold.json`)** *(General User Setting)*:
  - Forked `io.github.n1c01a5.accent-hold` (`v0.1.6`, MIT) into `core/.config/omarchy/plugins/jairo.accent-hold/` (`v0.1.7`, synced as real files to `~/.config/omarchy/plugins/jairo.accent-hold/`) leaving the upstream plugin repo clean and untouched.
  - Added `excludeTags` support in `Accents.js` and `hypr/accent-hold.lua` (checking `o.has_tag` with trailing-`*` fallback on `window.tags`) so Omarchy's `"game"` tag disables accent hold in all games — including native Linux Steam games like Dota 2 and maximized (`fullscreen = 1`) notch-safe windows on MacBook `eDP-1`.
  - Added `autoCommitSingle` and `accent-hold-release>>` key-release signaling (`state == 0` guard ignoring `state == 2` repeats) across `hypr/accent-hold.lua`, `Accents.js`, `Service.qml`, `AccentPopup.qml`, and `AccentRow.qml`: holding a single-variant letter briefly takes focus to stop `fcitx5` repeat, displays a compact badge without a number label, resolves Caps Lock case without racing early releases, and automatically replaces the letter on release via `wtype -k BackSpace -- <char>`.
  - Added `core/.config/omarchy/accent-hold.json` (symlinked to `~/.config/omarchy/accent-hold.json`) restricting binds strictly to Spanish accents (`a: á`, `e: é`, `i: í`, `n: ñ`, `o: ó`, `u: ú`; `c/l/s/y/z` disabled for normal repeat/gaming), with `autoCommitSingle: true`, `excludeTags: ["game"]`, and `excludeClasses` covering Proton/Steam/Dota 2/Minecraft/RetroArch/Game Vibes.

### Changed
- Switched active plugin in `core/.config/omarchy/shell.json` from `io.github.n1c01a5.accent-hold` to `jairo.accent-hold` and replaced the upstream install block in `profiles/macbook/setup.sh` with a comment noting `jairo.accent-hold` is synced from `core/.config/omarchy/plugins/`.

### Verification
- `node --test ~/.config/omarchy/plugins/jairo.accent-hold/tests/` passed (14/14).
- `luac -p` and `omarchy plugin validate ~/.config/omarchy/plugins/jairo.accent-hold` passed; `python3 -m json.tool` passed on `accent-hold.json` and `shell.json`; `bash -n ~/dotfiles/profiles/macbook/setup.sh` passed.
- `omarchy restart shell` and `hyprctl reload` loaded cleanly with zero `hyprctl configerrors` and zero QML errors in `journalctl --user`; `omarchy plugin list` confirmed `jairo.accent-hold` enabled and `io.github.n1c01a5.accent-hold` disabled; `hyprctl binds -j` confirmed only `a, e, i, n, o, u` bound.
- Verified live `__accent_hold_config` exclusion logic inside Hyprland Lua: `dota2`, `steam_app_570`, and a `"game*"`-tagged native window all evaluated `true` (excluded); `foot` evaluated `false`.

## [2.73.0] - 2026-12-20
### Added
- **Universal Logitech G903 LIGHTSPEED Hi-Res Scroll Wheel Fix (`core/`, `install.sh`)** *(General User / Portable Peripheral)*:
  - Ported the two-layer fix from `JValdivia23/hyprland-dots` (`profiles/desktop/gotchas/desktop-amd-gaming.md`, Section 4):
    - Added `emulate_discrete_scroll = 2` under `input` and `hl.device({ name = "logitech-g903-ls-1", scroll_factor = 1.0, natural_scroll = false })` in `core/.config/hypr/hyprland.lua` (keeps laptop touchpad `natural_scroll` and `scroll_factor` untouched).
    - Appended the G903 `AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;` quirk blocks (`046D:4087` / `*G903*`) to `/etc/libinput/local-overrides.quirks` (preserving `[EdgePad Virtual Touchpad (Apple MTP)]`), reloaded `udevadm`, re-enumerated USB `1-1` (`046d:c539`), and added the idempotent append step to `install.sh` (Step 4b).
    - Documented the fix in `references/gotchas/22-logitech-g903-hires-scroll-xwayland.md` and indexed it in `references/gotchas/INDEX.md`.

### Verification
- `bash -n ~/dotfiles/install.sh` passed.
- `hyprctl reload` returned `ok` and `hyprctl configerrors` was empty; `hyprctl getoption input:emulate_discrete_scroll` reported `int: 2` (`set: true`).
- `hyprctl devices` showed `logitech-g903-ls-1` re-attached with `scroll factor: 1.00`, while `apple-mtp-multi-touch` and `edgepad-virtual-touchpad` stayed unchanged (`scroll factor: -1.00`).
- Verified `/etc/libinput/local-overrides.quirks` preserved the EdgePad block and appended all 4 G903 sections cleanly with zero quirk warnings in `journalctl`.

## [2.72.0] - 2026-12-19
### Added
- **Omacast `Close Gaming` Command & Automatic `Friends List` Recovery (`profiles/macbook/`)** *(Device-specific: MacBook Pro M4 Pro)*:
  - Added `--close` (and detached `--close-cleanup`) mode to `profiles/macbook/.local/bin/gaming-session-launch`: stops any active launch watcher, closes Discord and any non-Steam windows on WS 4 via `hl.dsp.window.close`, cleanly shuts down Steam via `omarchy-launch-steam -shutdown` (so Steam preserves open `Friends List` and chat windows for recovery, with an 8-second fallback cleanup if any WS 4 Steam window lingers; if a game is currently running, closes only WS 4 UI windows without killing the active game), and switches focus away from WS 4 if currently active.
  - Updated `gaming-session-launch`'s launch/watch flow to automatically open `Friends List` (`omarchy-launch-steam steam://open/friends`) once Steam main is ready if it didn't auto-restore on its own, then arrange Discord + Steam + restored chats + Friends List into the exact 4-pane WS 4 grid.
  - Added Omacast Script Command `profiles/macbook/.config/omacast/script-commands/close-gaming.sh` (**Close Gaming**, `🛑`, stowed to `~/.config/omacast/script-commands/close-gaming.sh`).

### Verification
- Validated Bash syntax (`bash -n`), stowed `profiles/macbook` cleanly (`--no-folding`), and dry-ran `--close` and default modes against live Hyprland clients.
- Confirmed Omacast's `ScriptCommandSource` scanner and `ScriptCommands.js` parser discover all 4 MacBook commands (`Close Gaming`, `Dota 2 Setup`, `Gaming Setup`, `Toggle F-Keys`).

## [2.71.0] - 2026-12-19
### Added
- **Focus-Aware Dota 2 Keyboard Mode & Omacast `Toggle F-Keys` (`profiles/macbook/`)** *(Device-specific: MacBook Pro M4 Pro)*:
  - Installed `/etc/tmpfiles.d/90-hid-apple-fnmode.conf` (`z /sys/module/hid_apple/parameters/fnmode 0664 root wheel -`) and wired it into `profiles/macbook/setup.sh` so `wheel` can toggle `hid_apple` `fnmode` live without sudo prompts across reboots.
  - Extended `profiles/macbook/.config/hypr/games-notch.lua` with `window.active` / `window.destroy` / `config.reloaded` hooks for Dota 2 (`dota2` / `steam_app_570`): while Dota 2 has focus, sets `hid_apple` `fnmode=2` (top row sends `F1–F12`, `Fn+top row` sends media keys) and appends XKB `altwin:swap_lalt_lwin` to `input.kb_options` (Left Command acts as Left Alt, Left Option acts as Super without stuck modifiers); immediately restores the user's base `fnmode` and normal `input.kb_options` when switching away or exiting Dota 2.
  - Added `profiles/macbook/.local/bin/macbook-fnmode-toggle` and Omacast Script Command `profiles/macbook/.config/omacast/script-commands/toggle-fkeys.sh` (**Toggle F-Keys**, `⌨️`), persisting the user's preferred desktop base mode in `~/.local/state/macbook-fnmode-base` so manual toggles and Dota 2 focus overrides coexist cleanly.

### Verification
- Confirmed `/sys/module/hid_apple/parameters/fnmode` permissions (`0664 root wheel`) via `systemd-tmpfiles --create`.
- Reloaded Hyprland (`hyprctl reload`, zero `hyprctl configerrors`) and verified live focus switching: Dota 2 focus automatically applies `fnmode=2` + `omarchy:shift_caps_compose,altwin:swap_lalt_lwin`, and switching away restores `omarchy:shift_caps_compose` and `fnmode=3`.
- Verified `macbook-fnmode-toggle` syntax/live toggles (`3 -> 2 -> 3`) and confirmed Omacast's `ScriptCommandSource` scanner and `ScriptCommands.js` parser discover `Toggle F-Keys` alongside `Gaming Setup` and `Dota 2 Setup`.

## [2.70.0] - 2026-12-19
### Added
- **MacBook Pro Notch-Safe Gaming & Dynamic 60Hz↔120Hz Refresh (`profiles/macbook/.config/hypr/games-notch.lua`)** *(Device-specific: MacBook Pro M4 Pro `eDP-1`)*:
  - Added `profiles/macbook/.config/hypr/games-notch.lua` (stowed to `~/.config/hypr/games-notch.lua` and loaded via `pcall(require, "hypr.games-notch")` from `profiles/macbook/.config/hypr/monitors.lua`).
  - Automatically converts true-fullscreen (`fullscreen = 2`) game windows (`tag = "game"` / `steam-game`) on `eDP-1` to `maximized` (`fullscreen = 1`) with an `f[1]` zero-gap/zero-border workspace rule, keeping the entire game (`1728x1085`) cleanly below the `32px` logical (`64px` physical) camera notch while preserving normal true fullscreen on external monitors.
  - Strips compositor overhead on games (`no_blur = true`, `no_shadow = true`, `border_size = 0`, `rounding = 0`) and sets `idle_inhibit = "focus"` so the screen never dims or locks while playing in maximized mode.
  - Dynamically boosts `eDP-1` from its battery-saving saved refresh rate (`60 Hz` in `~/.local/state/omarchy/monitors/settings`) to `120 Hz` whenever a game is open on `eDP-1`, and restores the saved `60 Hz` setting via `o.monitor_settings.apply(false, "eDP-1")` once the last game closes or moves off `eDP-1`.

### Verification
- Stowed `profiles/macbook` cleanly (`--no-folding`), reloaded Hyprland (`hyprctl reload`), and confirmed zero errors from `hyprctl configerrors`.
- Confirmed `hyprctl workspacerules` registered `f[1]` (`gapsIn: 0`, `gapsOut: 0`, `border: false`) and verified `eDP-1` stays at `60.00000 Hz` when no games are running.

## [2.69.0] - 2026-12-19
### Fixed
- **Quick Spotify Legacy `librespot` Fallback, Omarchy `plugins[]` Settings Lookup, Soloist Auto-Start & `uris` Playback Context (`JValdivia23/Quick-Spotify` `9f5bd60`..`e625d70`)** *(General User Setting)*:
  - Stopped `omarchy-spotify.service` (legacy `librespot`, which fails with `error audio key 0 1` and kills Soloist via systemd `Conflicts=`) and restarted `quick-spotify-soloist.service`.
  - Fixed `quickshell.spotify` (`manifest.json`, `Service.qml`, `Panel.qml`, `standalone/shell.qml`, `tests/integration/AppSmoke.qml`) to default `builtInReceiver` to `"Off"`, read `plugins[]` settings from `~/.config/omarchy/shell.json` via `FileView` when Omarchy's `PluginShellApi` hides `shellConfig`, route `startEngine()` and the Devices popup controls to Soloist instead of legacy `librespot`, auto-start/activate Soloist whenever Quick Spotify opens, and fix undefined `root.soloistManager` `TypeError`s in `soloistDiscoveryTimer` and `dispatchPendingPlayback`.
  - Fixed Soloist silently ignoring `uris: [...]` playback commands (`backend/src/spotify/player.rs`, `Api.js`, `Panel.qml`, `tests/tst_api.qml`): anchored `play_command` `context.uri`/`context.url` to the target track URI instead of `""`, passed Spotify's native Liked Songs collection context (`spotify:user:<id>:collection` with `offset: { uri }`), and rebuilt/installed `~/.local/lib/omarchy-spotify/omarchy-spotify-backend`.
  - Documented the Omarchy `PluginShellApi` `plugins[]` gotcha in `references/gotchas/21-omarchy-plugin-shell-config-fallback.md` and indexed it in `references/gotchas/INDEX.md`.

### Verification
- Passed full CI suite `scripts/test.sh`: Rust `fmt --check`, `cargo test` (79/79), `cargo clippy -D warnings`, `omarchy plugin validate`, `standalone/validate-manifest.sh`, `qmllint`, `qmltestrunner` (191/191), Python tests (25/25), `tests/test-scripts.sh`, and `scripts/test-quickshell.sh` (5/5).
- Live-tested both Liked Songs (`context_uri: spotify:user:<id>:collection` + `offset.uri`) and `uris: [...]` playback against running `quick-spotify-soloist.service`: both immediately started audio playback (`status: "playing"`).

## [2.68.0] - 2026-12-19
### Added
- **Floating Window Rule for Quick Spotify (`core/.config/hypr/hyprland.lua`)** *(General User Setting)*:
  - Added universal Hyprland `o.window` rule matching `{ class = "^(org\\.quickshell|quick-spotify)$", title = "^Quick Spotify$" }` with `{ float = true, center = true, size = { 980, 720 } }` so Quick Spotify opens centered and floating instead of tiling (covering both Omarchy shell plugin mode and standalone mode, and registering with Omarchy's `o.floating_apps`).

### Changed
- **Quick Spotify Shortcut (`core/.config/hypr/bindings-common.lua`)** *(General User Setting)*:
  - Rebound `SUPER + SHIFT + M` (previously Omarchy's default `Music` / `{ omarchy = "spotify" }`) to `{ panel = "quickshell.spotify" }` (`Quick Spotify`) so pressing `SUPER + SHIFT + M` toggles the floating Quick Spotify window. Updated `references/keybindings.md`.

### Verification
- Validated with `hyprctl reload` (`ok`) and `hyprctl configerrors` (empty/clean).
- Live-tested via `omarchy-shell shell toggle quickshell.spotify` and `hyprctl clients -j`: confirmed `class: "org.quickshell"`, `title: "Quick Spotify"`, `floating: true`, `at: [374, 215]`, `size: [980, 720]`.
- Verified `omarchy menu keybindings --print` and `hyprctl binds -j` report `SUPER SHIFT + M → Quick Spotify`.

## [2.67.0] - 2026-12-19
### Added
- **Omacast Gaming & Dota 2 Workspace Launcher Scripts (`profiles/macbook/`)** *(Device-specific: MacBook Pro M4 Pro)*:
  - Added shared Hyprland session launcher `profiles/macbook/.local/bin/gaming-session-launch` (stowed to `~/.local/bin/gaming-session-launch`), supporting default mode (`Discord` web app via `omarchy-launch-webapp https://discord.com/channels/@me` + `Steam` -> WS 4, focus WS 4) and `--dota` mode (`Discord` + `Steam` -> WS 4, `Dota 2` via `omarchy-launch-steam steam://rungameid/570` -> WS 5, focusing WS 4 while loading and switching to WS 5 once Dota 2 appears).
  - Uses script-only placement (no permanent Hyprland window rules) via Hyprland 0.57+ Lua dispatcher calls (`hl.dsp.window.move` / `hl.dsp.focus`, since legacy `movetoworkspacesilent`/`workspace` syntax is rejected in Lua config mode): moves already-open windows immediately and spawns a detached, self-terminating `hyprctl` watcher with closed stdio (`setsid ... </dev/null >/dev/null 2>&1 &`) so Omacast exits immediately with a HUD toast and places newly opened Discord web app (`chrome-discord.com*`), Steam (`steam`), and Dota 2 (`dota2`/`steam_app_570`/`SteamGameId=570`) windows reliably across `omarchy-launch-webapp`, `userpages 4k`, and Steam/FEX child processes.
  - Added idempotent `arrange_ws4` layout enforcement in `gaming-session-launch`: checks WS 4 window geometry proportionally against the host monitor and, whenever windows arrive out of order or floating, reconstructs the exact `dwindle` grid (Discord full-height left 50%, Steam main top-right, Steam chat(s) bottom-mid-right, Friends List bottom-far-right, all tiled via `hl.dsp.window.float({ action = "off" })`, while leaving transient Steam popups such as `Special Offers` untouched).
  - Added two Raycast-compatible Omacast Script Commands under `profiles/macbook/.config/omacast/script-commands/` (stowed to `~/.config/omacast/script-commands/`):
    - `gaming-setup.sh` (**Gaming Setup**, `🎮`): launches/places Discord and Steam on WS 4.
    - `dota2-setup.sh` (**Dota 2 Setup**, `⚔️`): launches/places Discord and Steam on WS 4 and Dota 2 on WS 5.

### Verification
- Stowed `profiles/macbook` cleanly (`--no-folding`) into `~/.local/bin/` and `~/.config/omacast/script-commands/` (`0700`).
- Validated Bash syntax (`bash -n`), dry-ran both modes, and live-tested `gaming-session-launch` after scrambling WS 4 (moving Discord to WS 3 and floating Friends List): `arrange_ws4` recovered the exact pixel-for-pixel layout on WS 4 (`Discord [12,44] 845x1061`, `Steam [871,44] 845x524`, `JhOnMeR [871,582] 413x523`, `Friends List [1298,582] 418x523`) and behaved as a no-op when WS 4 already matched.
- Verified Omacast's `ScriptCommandSource.qml` scan script and `ScriptCommands.js` parser detect both `Gaming Setup` and `Dota 2 Setup` cleanly, and confirmed all `omacast doctor` checks report `ok`.

## [2.66.0] - 2026-12-19
### Added
- **Official Discord Phoenix Client (`profiles/macbook/`)** *(Device-specific: MacBook Pro M4 Pro / `aarch64`)*:
  - Added `profiles/macbook/.local/bin/discord-phoenix-update` (SHA-256 verified installer/updater into `~/.local/opt/discord-phoenix` that prefers official `linux/arm64` `stable` once published, and falls back to official `linux/x64` `stable` `2.0.101989` to avoid the expired `2026-12-02` `arm64` `development` build).
  - Added `profiles/macbook/.local/bin/discord-phoenix` (architecture-aware launcher running native `arm64` binaries directly, or `x64` binaries via Aurora `userpages 4k FEX`) and `profiles/macbook/.local/share/applications/com.discord.libdiscord.desktop` (preserving Omarchy's existing `Discord.desktop` web app).
  - Added `brotli` to `profiles/macbook/packages.txt` and wired automatic installation into `profiles/macbook/setup.sh`.
  - Documented ARM64 Discord Phoenix manifest availability, dev-build expiry, and `userpages 4k FEX` execution in `profiles/macbook/gotchas/02-macbook-arm64-discord-phoenix-channel.md` and indexed it in `references/gotchas/INDEX.md`.

### Verification
- Verified `userpages 4k FEXBash` enters 4 KiB page mode (`x86_64`, `4096`) with FEX RootFS audio/Wayland/Vulkan libraries present.
- Verified `sha256sum` match on official `x64/stable` `2.0.101989` (`2026-12-18` build), stowed `macbook` profile cleanly (`--no-folding`), synced hicolor icons, and validated `com.discord.libdiscord.desktop` with `desktop-file-validate`.
- Confirmed `discord-phoenix` starts the `x86_64-unknown-linux-gnu` binary under FEX (`process_arch=x86_64 native_arch=aarch64`).

## [2.65.0] - 2026-12-17
### Added
- **Windows 11 / Omarchy graphical boot picker** *(Device-specific: Gigabyte Z890 desktop, operated via NanoKVM)*: Installed rEFInd in `/boot/EFI/refind/` on the Crucial BX500. Its `refind.conf` and `icons/` show two choices, defaulting to Windows on the Samsung 990 PRO after 10 seconds. Omarchy uses its existing Limine loader and snapshot menu.

### Changed
- Put rEFInd first in the desktop's UEFI boot order after testing both loaders. Saved the previous order under `~/.local/state/refind-antes-*/efibootmgr.txt` on the PC. Documented the `showtools` workaround in `profiles/desktop/gotchas/01-z890-refind-dual-boot.md`.

### Verification
- Checked `efibootmgr`, `omarchy-boot-backend` and `findmnt -no source,fstype /` on the PC. Manual selection reached the Omarchy desktop. The next normal boot showed only the two logos and reached the Windows lock screen without input.

## [2.64.0] - 2026-12-17
### Added
- **Device-Scoped NanoKVM-USB Serial `uaccess` Rule on MacBook Pro (`/etc/udev/rules.d/70-nanokvm-usb.rules`)** *(Device-Specific Permission)*:
  - Installed `/etc/udev/rules.d/70-nanokvm-usb.rules` (`root:root`, `0644`) granting `TAG+="uaccess"` exclusively to Sipeed NanoKVM-USB serial interface `1a86:55d3` (serial `5C82073583`), matching the rule documented in `profiles/xps/gotchas/03-nanokvm-usb-serial-access.md`.
  - Reloaded udev rules and triggered only `/sys/class/tty/ttyACM0`, eliminating repeated `pkexec`/`polkit` prompts when local tools or agents access `/dev/ttyACM0` directly without elevating privileges.

### Verification
- `udevadm verify /etc/udev/rules.d/70-nanokvm-usb.rules` passed (`Success: 1, Fail: 0`).
- `getfacl --absolute-names /dev/serial/by-id/usb-1a86_USB_Single_Serial_5C82073583-if00` confirmed `user:jairo:rw-`.
- `python3` `os.access` confirmed `Readable: True Writable: True` without opening the port.

## [2.63.0] - 2026-12-08
### Added
- **Universal Gotcha Documentation (`20-omarchy-ssh-connecttimeout-proxyjump.md`)** *(General User Setting)*:
  - Documented why Omarchy's `/etc/ssh/ssh_config.d/20-omarchy-keepalive.conf` (`ConnectTimeout 10` under `Host *`) aborts interactive SSH `ProxyJump` connections at 10 seconds with `Connection timed out during banner exchange` / `Connection to UNKNOWN port 65535 timed out`, and how setting `ConnectTimeout 0` on `ProxyJump` host blocks resolves it without modifying system-managed `/etc/ssh/` files.

### Fixed
- **Overrode Omarchy `ConnectTimeout 10` for `ProxyJump` SSH Profile** *(General User Setting)*:
  - Added `ConnectTimeout 0` to the `ProxyJump` host block in the user's private SSH profile configuration so interactive jump-host authentication completes reliably across all Omarchy machines while keeping Omarchy's 10-second timeout for direct hosts.

### Verification
- `ssh -G` confirmed `connecttimeout 0` on the proxied host alias and `connecttimeout 10` on direct host aliases.
- Live `ProxyJump` SSH login succeeded without timing out, and the private SSH profile repository's offline syntax checks and 18 unit tests (`python3 -m unittest discover -s tests -v`) all passed.

## [2.62.0] - 2026-12-08
### Added
- **Cross-Architecture `streamtube-update` Script (`core/.local/bin/streamtube-update`)** *(General User Setting)*:
  - Ported `streamtube-update` (`Avaneesh-Inamdar/Stream-Tube-Desktop`) into `core/.local/bin/` (symlinked to `~/.local/bin/streamtube-update`) and extended it with automatic `aarch64` source-build support: uses SHA-256 verified GitHub release tarballs when available (`x86_64`, or `aarch64` if published upstream) and automatically clones/checks out the latest tag in `~/Projects/Stream-Tube-Desktop` and builds `cargo build --release --locked` on `aarch64`.
  - Atomically installs `~/.local/bin/streamtube`, `streamtube.desktop`, `256x256` PNG and scalable SVG icons, `x-scheme-handler/streamtube` MIME default, and tracks the installed tag in `~/.local/share/StreamTube/.installed-version`.

### Changed
- **Replaced YouTube Web App with Stream Tube Across Universal Config (`core/`)** *(General User Setting)*:
  - Updated `SUPER + SHIFT + Y` in `core/.config/hypr/bindings-common.lua` via `o.rebind` to focus/launch `~/.local/bin/streamtube` (`focus = "^streamtube$"`).
  - Replaced `"YouTube"` with `"streamtube"` in `dock.pinned` inside `core/.config/omarchy/shell.json`.
  - Removed `core/.local/share/applications/YouTube.desktop`, `core/.local/share/applications/icons/YouTube.png`, and their symlinks in `~/.local/share/applications/`, and updated `references/keybindings.md` and `references/config-paths.md`.

### Verification
- Built and installed Stream Tube `v1.0.6` natively for `aarch64` via `streamtube-update`; verified `file` (`ARM aarch64`), zero missing `ldd` shared libs, and `libmpv.so.2 (AArch64)` in `ldconfig -p`.
- `hyprctl reload && hyprctl configerrors` returned `ok` (zero errors); `omarchy menu keybindings --print` confirmed `SUPER SHIFT + Y → Stream Tube`.

## [2.61.0] - 2026-12-08
### Added
- **MacBook Profile Gotcha (`profiles/macbook/gotchas/01-macbook-arm64-steam-fex-and-dota2.md`)** *(Device-Specific Setting)*:
  - Documented ARM64 Steam (`omarchy-steam-fex` + `user4k=on`) missing x86-64/x86 `sdk64`/`sdk32` symlinks breaking `SteamAPI_Init()` for FEX-emulated Linux games, and the Dota 2 global shadow map (`Shadow Quality`) corruption on Apple M4 Pro Honeykrisp (`mesa-aurora 26.3.0_devel`).

### Fixed
- **Restored x86-64/x86 Steam SDK Symlinks for FEX Linux Games (`~/.steam/sdk64`, `~/.steam/sdk32`, `profiles/macbook/setup.sh`)** *(Device-Specific Setting)*:
  - Created `~/.steam/sdk64 -> /home/jairo/.local/share/Steam/linux64` and `~/.steam/sdk32 -> /home/jairo/.local/share/Steam/linux32` alongside native ARM64 Steam's `sdkarm64` symlink, and added an idempotent guard to `profiles/macbook/setup.sh`.
  - Resolved `SteamAPI_Init(): Failed to load module '/home/jairo/.steam/sdk64/steamclient.so'` and early `SIGSEGV` crashes in Dota 2 under Steam Linux Runtime 3.0 (`sniper`) + FEX-Emu.
- **Resolved Dota 2 Highground/Lowground Ground Noise Artifacts with Shadows Enabled** *(Device-Specific Setting)*:
  - Launching Dota 2 with `AGX_MESA_DEBUG=nopreamble %command% -novid` eliminated the terrain-transition shadow noise on the Apple M4 Pro Honeykrisp Vulkan driver (`mesa-aurora 26.3.0_devel`) while keeping **Shadow Quality** enabled (with **Shadow Quality = Off** documented as fallback).
  - Cleared Dota 2's pre-`nopreamble` Mesa shader cache (`~/.local/share/Steam/steamapps/shadercache/570/mesa_shader_cache_sf`) so cached shaders rebuild cleanly without `MESA_SHADER_CACHE_DISABLE=true`.

### Verification
- `journalctl --user` confirmed `[S_API] SteamAPI_Init(): Loaded '/home/jairo/.local/share/Steam/linux64/steamclient.so' OK.` with zero crashes.
- Dota 2 Hero Demo ran cleanly with shadows enabled (`cl_globallight_shadow_mode "1"`) and zero ground rendering noise under `AGX_MESA_DEBUG=nopreamble`.

## [2.60.0] - 2026-12-08
### Added
- **Apple MTP `libinput` Palm Quirk for EdgePad (`profiles/macbook/setup.sh`, `/etc/libinput/local-overrides.quirks`)** *(Device-Specific Setting)*:
  - Deployed `/etc/libinput/local-overrides.quirks` mirroring Apple MTP touch-size and palm thresholds (`ModelAppleTouchpad=1`, `AttrTouchSizeRange=150:130`, `AttrPalmSizeThreshold=1600`) onto `edgepad virtual touchpad`.
- **Universal Gotcha Documentation (`19-edgepad-palm-rejection-and-internal-integration.md`)** *(General User Setting)*:
  - Documented why `edgepad virtual touchpad` (`BUS_USB`) loses `libinput` DWT, edge palm zones, and contact-size palm detection without internal udev tagging, MT axis forwarding, and hardware-quirk mirroring.

### Changed
- **Patched `edgepad` to Forward MT Touch Size & Pressure Telemetry (`~/Projects/edgepad` -> `core/.local/bin/edgepad`)** *(General User Setting)*:
  - Extended `VirtualTouchpadSpec` / `PhysicalTouchpadAbsInfo` and core event routing (`Event::MtAxis`) to mirror and forward `ABS_MT_TOUCH_MAJOR`, `ABS_MT_TOUCH_MINOR`, `ABS_MT_WIDTH_MAJOR`, `ABS_MT_WIDTH_MINOR`, `ABS_MT_ORIENTATION`, and `ABS_MT_PRESSURE` for passthrough contacts while still dropping them for claimed edge contacts.
  - Added integration test `virtual_touchpad_spec_and_router_forward_palm_geometry_axes` in `tests/uinput_spec.rs`.
- **Marked `edgepad virtual touchpad` Internal in Udev (`/etc/udev/rules.d/70-edgepad.rules`, `install.sh`)** *(General User Setting)*:
  - Added `ATTRS{name}=="edgepad virtual touchpad", ENV{ID_INPUT_TOUCHPAD_INTEGRATION}="internal", ENV{ID_INTEGRATION}="internal"` so `libinput` pairs `edgepad virtual touchpad` with the internal keyboard for DWT and enables internal palm-edge zones.
- **Removed Right-Edge Tap-to-Mute Gesture (`core/.config/edgepad/edgepad.toml`)** *(General User Setting)*:
  - Removed the `zone = "right"`, `direction = "tap"` mute-toggle gesture to prevent accidental mutes when a resting palm briefly brushes the right edge of the trackpad while typing, while keeping the right-edge volume slider and left-edge brightness slider.
- **Enabled Disable-While-Typing & Native macOS Press-to-Click on MacBook Pro (`profiles/macbook/.config/hypr/input.lua`)** *(Device-Specific Setting)*:
  - Changed `input.touchpad.disable_while_typing` from `false` to `true`, and switched to native macOS press-to-click (`tap_to_click = false`, `tap_and_drag = false`, `clickfinger_behavior = true`, `middle_button_emulation = false`) so light palm brushes cannot trigger accidental tap clicks.

### Verification
- `cargo test` in `~/Projects/edgepad` passed all 159 unit tests and all integration tests (0 failed); rebuilt release binary and atomically installed to `core/.local/bin/edgepad`.
- `hyprctl reload && hyprctl configerrors` returned clean (`ok`, zero errors); `hyprctl getoption input:touchpad:disable_while_typing` reported `bool: true` (`set: true`).
- `udevadm info` on `/dev/input/event12` (`edgepad virtual touchpad`) confirmed `ID_INPUT_TOUCHPAD_INTEGRATION=internal` and `ID_INTEGRATION=internal`.
- Evdev `EVIOCGABS` inspection on `/dev/input/event12` confirmed all mirrored axes (`ABS_MT_TOUCH_MAJOR/MINOR`, `ABS_MT_WIDTH_MAJOR/MINOR`, `ABS_MT_ORIENTATION`, `ABS_MT_PRESSURE`, `ABS_MT_TOOL_TYPE`).
- Live `libinput` probe on `/dev/input/event12` confirmed `dwt_avail: 1`, `dwt_default: 1`, `size: 157.5x96.4mm`, and debug log `event12 - using size-based touch detection (150:130)`.
- `edgepad doctor` reported `ok=15 warn=0 fail=0` (`result: ready`).

## [2.59.0] - 2026-12-08
### Added
- **Apple MacBook Pro (16-inch, M4 Pro / `aarch64`) Profile (`profiles/macbook/`)** *(Device-Specific Setting)*:
  - Added dedicated `profiles/macbook/` profile with `monitors.lua` (`eDP-1` `3456x2234@120Hz` @ `2.0x` scale + auto external), `input.lua` (`apple-mtp-multi-touch` natural scroll, tap-to-click, clickfinger, and 3/4-finger gestures unsetting Omarchy 4.6 defaults first), `omacast.lua` (`Super+Space` -> `omacast:toggle`), `packages.txt` (`brightnessctl`, `rclone`), `setup.sh` (installs/enables `com.omastorm.radar`, `typecraft.omacast`, `io.github.n1c01a5.accent-hold`), `.stow-local-ignore`, and `gotchas/README.md`.
- **Architecture-Aware `edgepad` & MacBook Detection (`install.sh`, `init-skill.sh`)** *(General User Setting)*:
  - Added Apple MacBook auto-detection (`macbook,laptop`) in `install.sh` and `init-skill.sh`.
  - Updated `install.sh` to build `edgepad` from source via Cargo on `aarch64` (upstream only publishes `x86_64` binaries), added per-package AUR fallback, and added a Polkit reason banner before `pkexec`.
  - Updated `init-skill.sh` to detect Apple Silicon GPUs and `macsmc-battery` power supply entries.

- **Quick Spotify (`JValdivia23/Quick-Spotify`) Integration & Soloist Idle Fix** *(General User Setting)*:
  - Installed `JValdivia23/Quick-Spotify` (`quickshell.spotify`) natively via `omarchy plugin add https://github.com/JValdivia23/Quick-Spotify.git --enable --yes`, compiled `/home/jairo/.local/lib/omarchy-spotify/omarchy-spotify-backend` natively for `aarch64`, and added it to `profiles/macbook/setup.sh`.
  - Configured `quickshell.spotify` in `core/.config/omarchy/shell.json` (`builtInReceiver: "Off"`, `soloistReceiver: "On"`, `idleShutdownMinutes: 0`) and removed the duplicate `bar.layout.left` entry so `jairo.spotify` remains the sole Spotify bar widget.
  - Patched `Service.qml` in `JValdivia23/Quick-Spotify` so `idleTimer` does not stop an active Soloist session (`root.hasMedia || root.soloist.activeDevice`) and refreshes `lastActivityAt` when Soloist starts, activates, or emits playback updates.
  - Updated `core/.config/omarchy/plugins/jairo.spotify/BarWidget.qml` to auto-detect both `~/.local/lib/quick-spotify/soloist` (`quick-spotify-soloist.service`) and `~/.local/bin/soloist` (`spotify-soloist.service`), and synced real files to `~/.config/omarchy/plugins/jairo.spotify/`.

### Verification
- Full `./install.sh` run completed cleanly (exit 0) on `jairo-apple-macbookpro` (`Arch Linux ARM`, Omarchy `4.6.0`), installing all core/AUR/profile packages, building `omarchy-aether 0.2.0` and `edgepad 0.4.1` natively for `aarch64`, stowing `core`, `macbook`, and `agents`, syncing 1,637 wallpapers from `JValdivia23/walls`, and personalizing `system-personalization` (`SKILL.md`, `hardware.md`, `current-state.md`).
- `hyprctl reload && hyprctl configerrors` returned clean (`ok`, zero errors).
- `systemctl --user status edgepad.service` confirmed `active (running)` (`edgepad 0.4.1 ready on /dev/input/event1`).
- `omarchy plugin validate` passed on `quickshell.spotify` and `jairo.spotify`; `omarchy restart shell` loaded all plugins (`jairo.bar`, `jairo.minimized-windows`, `jairo.spotify`, `quickshell.spotify`, `osesantos.vitals`, `com.omastorm.radar`, `typecraft.omacast`, `io.github.n1c01a5.accent-hold`, `superwhisper.panel`) with zero warnings/QML errors in `journalctl --user -u omarchy-shell`.

## [2.58.0] - 2026-12-01
### Fixed
- **Rebased Locked `jairo.bar` onto Omarchy `4.6.0rc2-1` & Restored `shell.json`** *(General User Setting)*:
  - After upgrading to `omarchy 4.6.0rc2-1`, the Nov 4 `jairo.bar` clone failed to load (`ScreenMoveRemap is not a type`), causing `omarchy-shell` to fall back to `omarchy.bar`; a subsequent `omarchy refresh shell` reset `~/.config/omarchy/shell.json` to stock defaults.
  - Rebased `~/dotfiles/core/.config/omarchy/plugins/jairo.bar/` onto `/usr/share/omarchy/shell/plugins/bar/`, re-applied only the `barLocked` + `Super`-drag protection patch in `Bar.qml`, and synced real files to `~/.config/omarchy/plugins/jairo.bar/`.
  - Restored pre-refresh `~/.config/omarchy/shell.json.bak.1796108830` into `~/dotfiles/core/.config/omarchy/shell.json` (preserving `jairo.bar`, `locked: true`, custom bar widgets, plugins, `omarchy.mv7plus`, and `dock.visibility: "hidden"`) and re-symlinked `~/.config/omarchy/shell.json` → `../../dotfiles/core/.config/omarchy/shell.json`.
  - Documented the upstream bar-clone rebase caveat in `references/gotchas/07-omarchy-bar-accidental-drag-removal.md`.

### Verification
- `omarchy plugin validate ~/.config/omarchy/plugins/jairo.bar` exited 0 (`VALID`); `python3 -m json.tool ~/.config/omarchy/shell.json` passed.
- `omarchy restart shell` loaded `jairo.bar` (`omarchy plugin list`: `jairo.bar` `enabled`, `omarchy.bar` `disabled`) with zero QML errors in `journalctl --user`.
- `omarchy-shell shell debugBarGeometry` confirmed all custom left/center/right/tray widgets (`osesantos.vitals`, `jairo.spotify`, `omarchy.clock`, `omarchy.elsewhen`, `com.omastorm.radar`, `superwhisper.panel`) rendered cleanly.

## [2.57.0] - 2026-11-30
### Fixed
- **Fixed Spotify Soloist sign-in at boot** *(General User Setting)*:
  - Soloist tried to restore its session before Wi-Fi connected. The user unit at `core/.config/systemd/user/spotify-soloist.service` now waits for NetworkManager and retries if the wait times out. See the [startup issue](gotchas/18-spotify-soloist-login-before-wifi.md).

### Verification
- `systemd-analyze --user verify` passed. An isolated user-service test confirmed that the wait blocks startup while offline and a retry starts the service after connectivity returns.
- `soloist ctl status` reported `logged in: yes`. Omarchy Spotify connected to XPS Soloist and `wpctl status` showed Spotify routed to the speakers during playback.

## [2.56.0] - 2026-11-29
### Added
- **Installed `hypruse` (`0.15.3-1`) from AUR and Registered Global Agent Skill** *(General User Setting)*:
  - Installed `hypruse 0.15.3-1` (plus `python-mcp 2.3.0-2` and build/runtime deps) via `yay --sudo pkexec --sudoflags "" -S --noconfirm --needed hypruse` after running a full `omarchy update`.
  - Installed the global `hypruse` agent skill via `hypruse skill install` into `~/.agents/skills/hypruse` and linked it into all detected agents (`antigravity` at `~/.gemini/config/skills/hypruse`, `claude-code`, `codex`, `gemini`, `hermes`, `opencode`, `pi`) without registering an upfront MCP server.

### Changed
- **Enabled Chromium & Obsidian Renderer Accessibility Flags for `hypruse`** *(General User Setting)*:
  - Added `--force-renderer-accessibility` to `~/.config/chromium-flags.conf` and `~/.config/obsidian/user-flags.conf` so `hypruse` (`ui`, `click_ui`, background mode) can target UI controls by name via AT-SPI instead of falling back to screenshots.

### Verification
- `hypruse doctor` passed all 9 checks (`dependencies`, `session`, `events`, `pointer`, `screenshot`, `window shots` with `grim -T`, `accessibility`, `mode`, and `skill`).
- `hypruse desktop` returned the live Hyprland monitor, workspace, window, and layer tree cleanly.

## [2.55.0] - 2026-11-29
### Added
- **Installed `openai-codex-desktop` (`26.1111.21308-1`) from the Omarchy Repository** *(General User Setting)*:
  - Installed the official ChatGPT desktop app with Codex via `pkexec pacman -S --noconfirm --needed --disable-download-timeout openai-codex-desktop` (retried with `--disable-download-timeout` after an initial 10s connection timeout to `pkgs.omarchy.org`).
  - Provides `/usr/bin/chatgpt`, `/usr/bin/codex-desktop`, and `/usr/share/applications/chatgpt.desktop`.

### Verification
- `pacman -Q openai-codex-desktop` confirmed `openai-codex-desktop 26.1111.21308-1`.
- `pacman -Ql openai-codex-desktop` confirmed `/usr/bin/chatgpt`, `/usr/bin/codex-desktop`, and `/usr/share/applications/chatgpt.desktop`.

## [2.54.0] - 2026-11-28
### Changed
- **Updated `typecraft.omacast` Plugin (`98bd0bb` → `283fee5`)** *(XPS / Omarchy Shell Plugin)*:
  - Updated `~/.config/omarchy/plugins/typecraft.omacast` via `omarchy plugin update typecraft.omacast --yes` (+49 upstream commits from `typecraft-dev/oma-cast`, including instant-open performance improvements, `Super+HJKL` navigation, theme switching, Script Commands, and scaled/disconnected output overlay fixes).

### Verification
- `git -C ~/.config/omarchy/plugins/typecraft.omacast rev-parse --short HEAD` confirmed `283fee5`.
- `omarchy plugin validate ~/.config/omarchy/plugins/typecraft.omacast` passed (`VALID`).
- `omacast doctor` reported all checks `ok` (IPC, `system.healthPing`, zero QML errors, `/home/jairo/.config/hypr/omacast.lua` intact); `hyprctl configerrors` reported no errors.

## [2.53.0] - 2026-11-28
### Changed
- **Default Markdown Application Set to Omawrite (`~/.config/mimeapps.list`)** *(General User Setting)*:
  - Set `omawrite.desktop` as the explicit default handler for `text/markdown` and `text/x-markdown` via `xdg-mime default omawrite.desktop text/markdown text/x-markdown`.
  - Prevents `ai.storyteller.wordcraft.desktop` (from `wordcraft-bin`) from taking over `.md` files via alphabetical fallback in `/usr/share/applications/mimeinfo.cache`.

### Verification
- `xdg-mime query default text/markdown` and `xdg-mime query default text/x-markdown` both returned `omawrite.desktop`.
- `gio mime text/markdown` and `gio mime text/x-markdown` both confirmed `Default application: omawrite.desktop`.

## [2.52.0] - 2026-11-28
### Added
- **macOS-Style Press-and-Hold Accent Picker (`io.github.n1c01a5.accent-hold`)** *(General User Setting)*:
  - Installed and enabled [`n1c01a5/omarchy-accent-hold`](https://github.com/n1c01a5/omarchy-accent-hold) via `omarchy plugin add https://github.com/n1c01a5/omarchy-accent-hold --enable --yes` into `~/.config/omarchy/plugins/io.github.n1c01a5.accent-hold`.
  - Enabled `{ "id": "io.github.n1c01a5.accent-hold" }` in `core/.config/omarchy/shell.json`.
  - Provides macOS-style accent popups when holding `a, c, e, i, l, n, o, s, u, y, z` (opening 60 ms before `input.repeat_delay` = 375 ms, using `wtype`), while keeping normal auto-repeat on Backspace, arrows, Space, and unmapped keys.
  - Restarted `omarchy-fcitx5.service` so Wayland input-method sessions pick up the updated `repeat_rate = 12` / `repeat_delay = 375` settings.

### Verification
- `omarchy plugin validate ~/.config/omarchy/plugins/io.github.n1c01a5.accent-hold` exited 0.
- `hyprctl binds` confirmed `Accent Hold: ...` Lua binds loaded; `hyprctl configerrors` reported 0 errors.
- `systemctl --user is-active omarchy-fcitx5.service` reported `active`.

## [2.51.0] - 2026-11-28
### Changed
- **Set macOS-Default Keyboard Auto-Repeat Universally (`core/.config/hypr/hyprland.lua`)** *(General User Setting)*:
  - Updated `input` in `core/.config/hypr/hyprland.lua` from `repeat_rate = 0` (auto-repeat disabled) to `repeat_rate = 12` (~11–12 Hz, matching macOS `KeyRepeat = 6`) and `repeat_delay = 375` (~375 ms, matching macOS `InitialKeyRepeat = 25`).

### Verification
- `hyprctl reload` returned `ok`.
- `hyprctl configerrors` reported 0 errors.
- `hyprctl getoption input:repeat_rate` reported `int: 12` (`set: true`); `hyprctl getoption input:repeat_delay` reported `int: 375` (`set: true`).

## [2.50.0] - 2026-11-28
### Changed
- **Refreshed `system-personalization` Skill Docs, Probing Scripts & Local Sync (`xps`)** *(General User Setting + XPS Sync)*:
  - Updated `scripts/init-skill.sh` and `scripts/snapshot.sh` to probe the extended package set (`flea`, `superwhisper-bin`, `omarchy-aether`, `matugen`, `keyd`, `rclone`, `snapshot`, `ani-cli`, `ani-cli-mx`, ArtCraft suite + `artcraft-launcher-bin`, local `soloist` and `edgepad`) and active system/user daemons (`keyd`, `edgepad`, `spotify-soloist`, `onedrive`).
  - Re-ran `init-skill.sh --profiles "xps,laptop"` to refresh `SKILL.md`, `references/current-state.md` (`Omarchy 4.5.0` / `4.5.0-3` and current package versions), and `references/hardware.md`.
  - Updated `references/keybindings.md` to remove legacy Surface Book 3 header/path assumptions, document universal `SUPER + R` Interactive Resize Mode, `flea --gui` file manager bindings (`SUPER + SHIFT + F`, `SUPER + ALT + SHIFT + F`), dictation fallbacks (`SUPER + CTRL + X`, hold `F9`), and scope Surface-only keys cleanly.
  - Updated `references/config-paths.md` to document `bindings-common.lua`, `bindings-profile.lua`, `omacast.lua`, the real-files plugin sync requirement for `omarchy plugin validate`, and user services/input daemons (`edgepad`, `spotify-soloist`, `onedrive`, `/etc/keyd/default.conf`).
  - Normalized `03-nanokvm-usb-serial-access.md` link in `references/gotchas/INDEX.md` to match the active-profile symlink convention.
- **Fixed Local Symlinks & Plugin Validation on `xps`**:
  - Linked missing gotchas (`06-edgepad-uaccess-uinput.md`, `08-edgepad-graphical-session-target.md`, and XPS `03-nanokvm-usb-serial-access.md`) into `~/.agents/skills/system-personalization/references/gotchas/`.
  - Synced `~/.config/omarchy/plugins/jairo.minimized-windows` and `~/.config/omarchy/plugins/osesantos.vitals` as real files (replacing legacy Stow symlinks that failed `omarchy plugin validate`).
  - Replaced `~/.config/systemd/user/spotify-soloist.service` copy with a relative Stow symlink to `~/dotfiles/core/.config/systemd/user/spotify-soloist.service` and ran `systemctl --user daemon-reload`.

### Verification
- `bash -n` passed on `init-skill.sh` and `snapshot.sh`; both ran cleanly and refreshed `SKILL.md`, `current-state.md`, and `hardware.md`.
- Zero broken symlinks under `~/.agents/skills/system-personalization/references/gotchas/`.
- `omarchy plugin validate` passed (`VALID`) for `jairo.bar`, `jairo.minimized-windows`, `jairo.spotify`, `osesantos.vitals`, and `quickshell.spotify`.
- `systemctl --user is-active edgepad spotify-soloist onedrive` all `active`; `hyprctl configerrors` reported no errors.

## [2.49.0] - 2026-11-24
### Added
- **ArtCraft Launcher (`artcraft-launcher-bin 0.19.2-1`)** *(General User Setting)*:
  - Installed `artcraft-launcher-bin` (`0.19.2-1`, prebuilt AUR package from `storytold/craft-launcher`, SHA-256 verified) providing `/usr/bin/artcraft-launcher`, desktop entry `/usr/share/applications/ai.storyteller.artcraft-launcher.desktop`, and hicolor icons.
  - Tracked `artcraft-launcher-bin` in `~/dotfiles/core/packages.txt` alongside existing Craft suite packages (`wordcraft-bin`, `gridcraft-bin`, `deckcraft-bin`, `pdfcraft-bin`, `storytold-office`).

### Verification
- `omarchy pkg present artcraft-launcher-bin` exited 0 and `artcraft-launcher --version` reported `artcraft-launcher 0.19.2`.
- `pacman -Ql artcraft-launcher-bin` confirmed binary, `.desktop` launcher entry, icons, and metainfo installed cleanly.

## [2.48.0] - 2026-11-23
### Added
- **Custom `jairo.spotify` Bar Widget Backed by Spotify Soloist Local API** *(General User Setting)*:
  - Enabled Soloist's localhost-only WebSocket API (`--ws 127.0.0.1:0`) in `~/.config/systemd/user/spotify-soloist.service`.
  - Created `~/.config/omarchy/plugins/jairo.spotify/` (`manifest.json`, `BarWidget.qml`, `SoloistModel.js`, `i18n/en.json`, `test_model.js`) using `soloist ctl trace` (real-time event stream) and `soloist ctl` (`play`, `pause`, `next`, `prev`, `seek`, `volume`, `shuffle`, `repeat`) so live now-playing metadata, cover art, seek, transport, volume, and Soloist start/stop work natively inside locked `jairo.bar` without requiring `bar.shell.serviceFor(...)`.
  - Wired **Open full player** (and bar right-click) to `omarchy-shell shell toggle quickshell.spotify` while keeping `quickshell.spotify` (`builtInReceiver: "Off"`) enabled in `shell.json` `plugins` and swapping `jairo.spotify` into `bar.layout.left`.

### Verification
- `node ~/.config/omarchy/plugins/jairo.spotify/test_model.js` passed (including markup-neutralization and cover-URL validation checks).
- `omarchy plugin validate ~/.config/omarchy/plugins/jairo.spotify` and `qmllint` exited 0.
- `omarchy plugin list` confirms `jairo.bar`, `jairo.spotify`, and `quickshell.spotify` enabled; `soloist ctl trace` active; zero QML errors in `omarchy-shell`.

## [2.47.0] - 2026-11-23
### Fixed
- **Restored `omarchy.clock` & Re-enabled Locked `jairo.bar` (`core/.config/omarchy/shell.json`)** *(General User Setting)*:
  - Restored `omarchy.clock` (`format: "dddd HH:mm"`, `formatAlt: "d MMMM 'W'ww yyyy"`, `verticalFormat: "HH\n—\nmm"`) to `bar.layout.center` after an accidental drag-removal occurred while running stock `omarchy.bar` (which ignores `"locked": true`).
  - Switched `bar.id` back from `omarchy.bar` to `jairo.bar` so `"locked": true` + `Super`-drag protection is active again, while syncing `"background": "glassy"` and the `quickshell.spotify` (`builtInReceiver: "Off"`) layout entry into `~/dotfiles/core/.config/omarchy/shell.json` and re-symlinking `~/.config/omarchy/shell.json`.
  - Updated `references/gotchas/07-omarchy-bar-accidental-drag-removal.md` with the `omarchy.bar` silent-unlock, `pluginShellForBarEntry` service-facade trade-off, and atomic-rewrite symlink caveats.

### Verification
- `python3 -m json.tool ~/dotfiles/core/.config/omarchy/shell.json` passed; `~/.config/omarchy/shell.json` re-symlinked to `../../dotfiles/core/.config/omarchy/shell.json` (previous file backed up to `~/.config/omarchy/shell.json.bak.*`).
- Synced `~/.config/omarchy/plugins/jairo.bar` as real files (replacing the legacy Nov 4 directory symlink) so `omarchy plugin validate ~/.config/omarchy/plugins/jairo.bar` exits 0, then ran `omarchy restart shell`.
- `omarchy plugin list` reports `jairo.bar`, `omarchy.clock`, and `quickshell.spotify` `enabled` (`omarchy.bar` `disabled`).
- `omarchy-shell shell debugBarGeometry` confirms `omarchy.clock` is `visible: true` in `center` (`x: 963`, `width: 121`, `height: 30`) alongside all active left, center, and right widgets.

## [2.46.0] - 2026-11-23
### Changed
- **VeilShell login setup withdrawn** *(XPS Device Setting)*: Removed the
  experimental GPU overlay login unit and helper at the user's request,
  before it ran at login. Rendering work remains in the VeilShell project,
  not in the desktop startup configuration.

### Verification
- `veilshell-gaps.service` not loaded, no autostart link or running
  VeilShell process, and the native `resize_on_border` setting still true.

## [2.45.0] - 2026-11-23
### Added
- **EdgePad Physical-Millimeter Edge Autoscaling (`core/.local/bin/edgepad-launch`, `tests/test_edgepad_launch.py`)** *(General User Setting)*:
  - Added standard-library Python launcher `core/.local/bin/edgepad-launch` (symlinked to `~/.local/bin/edgepad-launch`) that queries the active touchpad's physical X width via Linux evdev `EVIOCGABS` (`ABS_MT_POSITION_X` / `ABS_X`) with `udevadm` `ID_INPUT_WIDTH_MM` fallback, computes the exact normalized `--edge-width` for `EDGEPAD_EDGE_MM` (default `5.0 mm`, clamped to `[0.02, 0.15]`), and replaces itself via `os.execv` with `edgepad daemon` so systemd `Type=notify` and `SIGHUP` reloads continue targeting the native daemon process directly.
  - Added 7 isolated unit tests in `tests/test_edgepad_launch.py` covering multi-device width scaling, clamping, ambiguous/explicit device discovery, `udevadm` fallback, and graceful fallback to `edgepad.toml`.

### Changed
- **Restricted EdgePad Edge Zones to ≤ 5.0 mm (`core/.config/edgepad/edgepad.toml`, `core/.config/systemd/user/edgepad.service`)**:
  - Updated `core/.config/systemd/user/edgepad.service` to start via `%h/.local/bin/edgepad-launch` with `Environment=EDGEPAD_EDGE_MM=5.0`.
  - Reduced the fallback `edge_width` in `core/.config/edgepad/edgepad.toml` from `0.10` (11.7 mm per side on the XPS 13) to `0.045` (~5 mm fallback on typical ~110 mm laptop touchpads).
  - On the XPS 13 (`117.3 mm × 66.5 mm` touchpad), EdgePad now claims `edge_width = 0.0426` (**5.00 mm** on left and right edges, down from 11.7 mm per side), freeing ~13.5 mm of center trackpad width and drastically reducing accidental horizontal/multi-finger triggers.

### Verification
- `python3 -B -m unittest discover -s ~/dotfiles/tests -p 'test_edgepad_launch.py' -v` (7/7 tests passed).
- `~/.local/bin/edgepad-launch --dry-run` resolved `/dev/input/event9` (`117.3mm`) → `--edge-width 0.0426` (`5.00mm`).
- `systemctl --user daemon-reload && systemctl --user restart edgepad.service` started cleanly (`Main PID` is native `edgepad`, `edge_widths=left=0.043 right=0.043`); `edgepad doctor` passed (`ok=15 warn=0 fail=0`).

## [2.44.0] - 2026-11-23
### Added
- **Spotify Soloist + Omarchy Spotify Combo** *(General User Setting)*:
  - Installed Spotify Soloist (`1.4.0.6`, official Linux `x86_64` headless Connect receiver) into `~/.local/lib/spotify-soloist/` with symlink `~/.local/bin/soloist`.
  - Added and enabled user systemd unit `~/.config/systemd/user/spotify-soloist.service` (`--device-name "XPS Soloist" --cache-size 256`, starts at login; stoppable anytime with `systemctl --user stop spotify-soloist`) to bypass Spotify's server-side `librespot` `error audio key 0 1` block.
  - Installed and enabled Omarchy Spotify (`quickshell.spotify` from `stappmus/Omarchy-Spotify`) at release tag `v1.1.0` (`4a97f51`) with its attested native backend (`~/.local/lib/omarchy-spotify/omarchy-spotify-backend`) for Quickshell bar mini-player, theme-synced browsing UI, and Spotify Connect control.

### Changed / Fixed
- **Patched `quickshell.spotify/Service.qml` & `manifest.json` (`v1.1.0`)**:
  - Fixed upstream `ReferenceError: localVolumePreferred is not defined` in `mergeConnectDevices()` (opened upstream PR `stappmus/Omarchy-Spotify#130`) and defaulted `supportsVolume` to `item.supports_volume !== false` so remote Connect devices like `XPS Soloist` sync and allow volume control.
  - Added `"builtInReceiver": "On" | "Off"` setting (set to `"Off"` in `~/.config/omarchy/shell.json`) so Omarchy Spotify no longer auto-starts its unused `librespot` daemon (`omarchy-spotify.service`), saving ~12 MiB PSS and keeping `XPS Soloist` as the sole local receiver.
- **Switched active bar from `jairo.bar` to built-in `omarchy.bar`**: Re-enabled `omarchy.bar` and disabled `jairo.bar` (`~/.config/omarchy/shell.json`) because Omarchy restricts third-party/cloned bars to a service-less bar entry facade (`pluginShellForBarEntry`), which prevented `quickshell.spotify`'s `BarWidget.qml` from reading live playback state.

### Verification
- `~/.local/bin/soloist --version` reports `soloist 1.4.0.6` (`linux/x86_64`); `spotify-soloist.service` active and streaming audio as `XPS Soloist`.
- `omarchy plugin list` reports `omarchy.bar` enabled, `jairo.bar` disabled, and `quickshell.spotify` enabled in `~/.config/omarchy/shell.json` (`bar.layout.left`).

## [2.43.0] - 2026-11-21
### Fixed
- **Surface Go 3 Denial Auto-Rotation `s2idle` Resume Stall (`profiles/surface-go3/`)**:
  - Added `/etc/udev/rules.d/81-surface-go3-iio-poll.rules` via `profiles/surface-go3/setup.sh` overriding `IIO_SENSOR_PROXY_TYPE="iio-poll-accel"` for Intel ISH `accel_3d`, bypassing the `iio-buffer-accel` ring buffer that stalled with `buffer/enable=1` / `data_available=0` on `s2idle` resume and wedged `iio-sensor-proxy` `ClaimAccelerometer()`.
  - Updated `profiles/surface-go3/system/steinerd-iio-bridge` to use async `ClaimAccelerometer`/`ReleaseAccelerometer` calls with automatic backoff retry (`2s` -> `4s` -> `8s` -> `10s`) while claimants are active, replaced deprecated `GLib.unix_signal_add` with `GLibUnix.signal_add`, and updated `setup.sh` to clear any stuck `accel_3d` buffer and restart `steinerd-iio-bridge.service` when updated.
  - Documented the quirk in `profiles/surface-go3/gotchas/11-surface-go3-iio-accel-buffer-suspend-stall.md` and indexed it in `references/gotchas/INDEX.md`.

### Verification
- `python3 -m py_compile` passed on `steinerd-iio-bridge`, `bash -n` passed on `setup.sh`, and `udevadm verify /etc/udev/rules.d/81-surface-go3-iio-poll.rules` reported `Success: 1, Fail: 0`.
- Executed `pkexec bash ~/dotfiles/profiles/surface-go3/setup.sh`: confirmed `IIO_SENSOR_PROXY_TYPE=iio-poll-accel`, `buffer/enable=0`, `iio-sensor-proxy.service` and `steinerd-iio-bridge.service` `active` with zero warnings, `monitor-sensor` immediately reported `orientation: normal`, and Denial automatically re-claimed `org.steinerd` and restored `eDP-1` to `transform: "normal"` (`1280x853`).

## [2.42.0] - 2026-11-20
### Added
- **Surface Go 3 Denial Mobile Omarchy-Parity Keyboard Workflow & Gesture Bridge (`profiles/surface-go3/`)**:
  - Updated `profiles/surface-go3/.config/denial/outputs.conf` to `scale=eDP-1,1.5` (`1280x853` logical).
  - Added `profiles/surface-go3/system/denial-mobile-gesturesd` (`/usr/local/bin/denial-mobile-gesturesd`, `denial-mobile-gestures.service`) and `profiles/surface-go3/system/denial-gesture` (`/usr/local/bin/denial-gesture`) exposing a persistent `uinput` virtual touchscreen (`1d6b:0105`, `ID_INPUT_TOUCHSCREEN=1`) over `/run/denial-mobile-gestures.sock` for orientation-aware Mobile Mode gestures (`home`, `recents`, `next`, `prev`, `shade`, `back`).
  - Added `profiles/surface-go3/system/denial-keybindings-help` (`/usr/local/bin/denial-keybindings-help`) bound to `Super+K` for a searchable GTK4 (`zenity`) Denial Mobile keybindings sheet matching Omarchy's `Super+K` workflow.
  - Updated `profiles/surface-go3/system/denial-shortcuts.json` (`revision: 4`) with full Omarchy-parity app bindings (`Super+Enter`, `Super+Shift+Enter/B/Alt+B/F/N/O/Y/Alt+M/A/X/Alt+G`), Mobile Mode gesture bindings (`Super/Super+Space` Home, `Super+G`/3-finger up Recents, `Super+Tab`/`Super+Shift+Tab`/3-finger left-right Next/Prev app, `Super+D` Shade, `Super+Ctrl+V` Clipboard, `Super+Ctrl+L`/`Super+L` Lock, `Super+Ctrl+D` Settings), and removed `Ctrl+Left/Right` so word navigation reaches apps cleanly.
  - Updated `profiles/surface-go3/system/keyd-default.conf` (Denial-only `keyd`) to add universal `Super+C` (`XF86Copy`), `Super+V` (`XF86Paste`), `Super+X` (`XF86Cut`), and `Super+A` (`Ctrl+A`) — matching Foot's built-in `XF86Copy`/`XF86Paste` bindings while preserving `Ctrl+C` in terminals — and updated `setup.sh` to live-reload `keyd` when active.

### Verification
- `python3 -m py_compile` passed on `denial-mobile-gesturesd` and `denial-gesture`; `bash -n` passed on `denial-keybindings-help` and `setup.sh`; `python3 -m json.tool` passed on `denial-shortcuts.json`; `keyd check` reported `No errors found.`
- Verified live `denial-mobile-gestures.service` (`active`), `ID_INPUT_TOUCHSCREEN=1`, and live `home`/`recents`/`next`/`prev` gesture delivery at `scale 1.500`.

## [2.41.0] - 2026-11-20
### Added
- **Surface Go 3 Denial Keybindings, Touchpad Tuning & Denial-Only `keyd` (`profiles/surface-go3/`)**:
  - Installed `keyd 2.6.0-5` (tracked in `profiles/surface-go3/packages.txt`) and deployed `/etc/keyd/default.conf` from `profiles/surface-go3/system/keyd-default.conf` (excluding `1d6b:0104` `Surface Go 3 Touch Wake`) with macOS-style text editing bindings (`Super+Arrows`, `Super+Shift+Arrows`, `Alt+Arrows`, `Alt+Shift+Arrows`, `Alt+BackSpace/Delete`, `Super+Z/Shift+Z`, `Super+BackSpace/Delete`).
  - Deployed `/etc/libinput/local-overrides.quirks` (`AttrKeyboardIntegration=internal` for `keyd virtual keyboard`) and `/etc/polkit-1/rules.d/50-surface-go3-denial-keyd.rules` allowing the active local user session to start/stop exclusively `keyd.service`.
  - Kept `keyd.service` **disabled at boot** and stowed `profiles/surface-go3/.config/systemd/user/denial-keyd.service` (`WantedBy=denial-session.target`, `PartOf=denial-session.target`) so `keyd` runs **only** inside Denial sessions with zero interference in Omarchy/Hyprland or SDDM.
  - Applied native Denial touchpad overrides (`naturalScrollEnabled: true`, `scrollSpeedFactor: 0.4`, `tapToClickEnabled: true`) into `~/.config/denial/settings.json` and deployed `profiles/surface-go3/system/denial-shortcuts.json` (`Super+W` close, `Super+Enter` Foot, `Super+Space` launcher, `Super+Shift+Y` YouTube, `Ctrl+Arrows` focus, `Ctrl+Shift+Arrows` swap, 3-finger horizontal swipe workspaces).

### Verification
- `keyd check /etc/keyd/default.conf` reported `No errors found.`
- Live-tested `systemctl --user start denial-keyd.service` (`keyd.service` -> `active`, passwordless via Polkit rule) and `systemctl --user stop denial-keyd.service` (`keyd.service` stopped and remains `disabled` at boot).
- Confirmed `systemctl --user is-enabled denial-keyd.service` (`enabled` under `denial-session.target.wants`) and `jq '.touchpad' ~/.config/denial/settings.json` matches `naturalScrollEnabled: true`, `scrollSpeedFactor: 0.4`, `tapToClickEnabled: true`.

## [2.40.0] - 2026-11-20
### Added
- **Surface Go 3 Denial Mobile Session, Modern SDDM Session Chooser & Hardware Bridges (`profiles/surface-go3/`)**:
  - Installed `denial 0.6.8-1` and `denial-flutter-engine 1:0.6.8-1` from the signed first-party `[denial]` Arch repository (`/etc/pacman.d/denial.conf`, GPG key `AE4108FA5E91E26BE0EE331E0F5B3AD16E023091`, `/etc/pacman.conf` backed up to `/etc/pacman.conf.pre-denial.bak`), plus `iio-sensor-proxy 3.9-1` (tracked in `profiles/surface-go3/packages.txt`).
  - Added `/usr/local/share/wayland-sessions/denial-mobile.desktop` (`Exec=env DENIAL_SHELL_PROFILE=mobile /usr/bin/denial-session`) and stowed `profiles/surface-go3/.config/denial/outputs.conf` (`scale=eDP-1,2.0` for `960x640` logical tablet scaling on the 10.5" `1920x1280` panel).
  - Created a modern, touch-friendly Qt6 QML SDDM theme (`profiles/surface-go3/sddm/surface-go3-chooser/` -> `/usr/share/sddm/themes/surface-go3-chooser/`) featuring side-by-side glassmorphic session cards for **Omarchy** and **Denial Mobile**, expandable secondary sessions, live clock/date, keyboard shortcuts (`Alt+Left/Right`, `Ctrl+Tab`), a collapsible built-in touch on-screen keyboard (`KB`), and Suspend/Reboot/Power Off controls.
  - Added `/etc/sddm.conf.d/zz-surface-go3-session-chooser.conf` via `profiles/surface-go3/setup.sh` to disable Omarchy autologin (`User=`, `Session=`), activate `surface-go3-chooser`, and remember the last user/session.
  - Added `profiles/surface-go3/system/steinerd-iio-bridge` (`/usr/local/bin/steinerd-iio-bridge`, `/etc/dbus-1/system.d/org.steinerd.conf`, `steinerd-iio-bridge.service`) bridging `iio-sensor-proxy` (`accel_3d`) to `org.steinerd.Sensors1` for Denial native auto-rotation and rotation lock.
  - Added `profiles/surface-go3/system/touch-doubletap-wake` (`/usr/local/bin/touch-doubletap-wake`, `touch-doubletap-wake.service`) passively monitoring `ELAN9038:00 04F3:2A1C` and injecting `KEY_WAKEUP` via `uinput` on single-finger double-tap while `eDP-1` is DPMS-off.
  - Updated `profiles/surface-go3/services.txt`, `profiles/surface-go3/.stow-local-ignore` (`^sddm`, `^system`), and `profiles/surface-go3/setup.sh` so the entire SDDM chooser and Denial hardware setup is tracked in the `surface-go3` dotfiles profile.

### Verification
- `bash -n ~/dotfiles/profiles/surface-go3/setup.sh` and `~/dotfiles/install.sh --dry-run </dev/null` passed cleanly.
- Executed `pkexec bash ~/dotfiles/profiles/surface-go3/setup.sh` and `~/dotfiles/install.sh --only-stow </dev/null`: installed `/usr/local/share/wayland-sessions/denial-mobile.desktop`, `/usr/share/sddm/themes/surface-go3-chooser/*`, `/etc/sddm.conf.d/zz-surface-go3-session-chooser.conf`, and stowed `~/.config/denial/outputs.conf`.
- Verified `QT_QPA_PLATFORM=offscreen sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/surface-go3-chooser` discovered both `denial-mobile.desktop` and `omarchy.desktop` and loaded `Main.qml` with zero QML errors.
- Confirmed `iio-sensor-proxy.service`, `steinerd-iio-bridge.service`, and `touch-doubletap-wake.service` are `active`, `busctl` reports `HasOrientation=true` / `Orientation="normal"`, and live double-tap-to-wake emitted `KEY_WAKEUP` while DPMS-off.

## [2.39.1] - 2026-11-15
### Added
- **Private SSH Connection Profiles (`~/.dotfiles-private` / `JValdivia23/dotfiles-private`)**:
  - Cloned private repository `https://github.com/JValdivia23/dotfiles-private.git` into `~/.dotfiles-private` (mode `0700`).
  - Ran `bash ~/.dotfiles-private/install.sh`, creating `~/.ssh/config` (mode `0600`) with the managed include block loading optional `~/.ssh/config.local` and `~/.dotfiles-private/ssh/config`, creating `~/.ssh/sockets` (mode `0700`), and enabling the repo's pre-commit staged-file safety hook (`scripts/check-staged.sh`).
  - Preserved existing device keys and host pinning in `~/.ssh/` (`nanokvm_cachy_asus_ed25519*`, `nanokvm_cachy_asus_known_hosts`) without adding any machine-local credentials to `dotfiles-private`.
  - Documented the private SSH layout in `references/config-paths.md`.

### Verification
- `bash ~/.dotfiles-private/install.sh --dry-run` and `bash ~/.dotfiles-private/install.sh` completed cleanly.
- Verified permissions (`~/.dotfiles-private`, `~/.ssh`, `~/.ssh/sockets` at `0700`; `~/.ssh/config` at `0600`).
- `python3 -m unittest discover -s tests -v` in `~/.dotfiles-private`: all 18 tests passed.
- `ssh -G casper` resolved `user jairovp`, `hostname casper.hpc.ucar.edu`, and `controlpath /home/jairo/.ssh/sockets/jairovp@casper.hpc.ucar.edu:22`.

## [2.39.0] - 2026-11-13
### Added
- **Surface Go 3 LTE (`045e:09a5`) Profile Package, Service & Initialization Fix (`/home/user/dotfiles/profiles/surface-go3/`)**:
  - Added `modemmanager`, `libmbim`, and `libqmi` to `profiles/surface-go3/packages.txt` and installed them via `/home/user/dotfiles/install.sh --only-packages`.
  - Added `ModemManager.service` to `profiles/surface-go3/services.txt` and updated `profiles/surface-go3/setup.sh` to deploy `/usr/local/bin/surface-go3-lte-init`, `/etc/udev/rules.d/78-surface-go3-lte.rules`, `/etc/systemd/system/ModemManager.service.d/surface-go3-lte.conf`, reload udev/systemd, and enable/start `ModemManager.service`.
  - Root causes addressed by `surface-go3-lte-init`:
    1. `cdc_ncm` defaults `rx_max`/`tx_max` to `16384` on cold boot and USB reset, causing `045e:09a5` to reject `MBIM_OPEN` with `Failure (0x00000002)` until set to `16383`.
    2. When both Physical slot 1 (physical SIM) and Physical slot 2 (`Is eUICC: yes`) report `Card status: present`, `ModemManager 1.24.2-2` caches Slot 2's ICCID and reprobes in an infinite loop on `SIM identifier has changed`; powering off Slot 2 via `qmicli --uim-sim-power-off=2` (only when Slot 1 is present) resolves the loop while leaving eSIM usable when no physical SIM is inserted.

### Verification
- Ran `bash /home/user/dotfiles/profiles/surface-go3/setup.sh` and simulated a USB reset (`USBDEVFS_RESET` on `2-3`): `udev` automatically set `rx_max=16383` and `tx_max=16383` on bind, `ModemManager` brought up `/org/freedesktop/ModemManager1/Modem/0` (`state: enabled`, `power state: on`), `nmcli dev` lists `cdc-wdm0 (gsm)`, LTE RF signal measured `RSSI -55 dBm` / `RSRP -83 dBm` / `SNR 8.2 dB`, and `mmcli -m 0 --3gpp-scan` listed local AT&T/Verizon networks (physical AT&T SIM currently `registration: idle` without an active plan).
- Confirmed `/home/user/dotfiles/install.sh --dry-run` succeeds cleanly with `surface-go3` active.

## [2.38.0] - 2026-11-13
### Added
- **Surface Go 3 Touchscreen `i2c-hid` Resume Reset DKMS Fix (`surface-go3-i2c-hid/0.1.0`)**:
  - Investigated overnight `s2idle` (`~7.7 h`) touchscreen loss on `ELAN9038:00` (`04F3:2A1C`): GPIO pin `103` (`INT344B:00`, IRQ `136`) and I2C `HIDIOCGFEATURE` (`rid=10`) remained functional while broken, and an ephemeral `i2c_hid_acpi` `unbind`/`bind` (issuing `SET_POWER(ON)` + `RESET`) immediately restored touch. Also checked Windows Surface Go 3 driver package (`SurfaceGo3_Win11_22631_26.100.616.0.msi`), confirming Windows uses inbox `hidi2c.sys` + `iaLPSS2_I2C.sys` (`WdfDirectedPowerTransitionEnable=1`) with no custom ELAN kernel driver.
  - Packaged out-of-tree DKMS module `surface-go3-i2c-hid/0.1.0` from `v7.2.15` `i2c-hid` sources in `/home/user/Work/surface-RE/devices/surface-go-3/i2c-hid` and installed to `/usr/src/surface-go3-i2c-hid-0.1.0`, adding `{ USB_VENDOR_ID_ELAN, 0x2a1c, I2C_HID_QUIRK_NO_WAKEUP_AFTER_RESET | I2C_HID_QUIRK_BOGUS_IRQ | I2C_HID_QUIRK_RESET_ON_RESUME }` after `{ USB_VENDOR_ID_ELAN, HID_ANY_ID, ... }` in `i2c_hid_quirks[]` so `i2c_hid_core_resume()` issues `RESET` after `SET_POWER(ON)` on resume.
  - Removed temporary Windows driver download archives (`SurfaceGo3_Win11_22631_26.100.616.0.msi`, `cab1.cab`, `cab2.cab`, ~1.4 GB freed) while keeping `local/windows-drivers/extracted/` (`28M`).

### Verification
- Checked UKI `/boot/EFI/Linux/omarchy_linux-omarchy.efi` `.initrd` with `lsinitcpio -l`: `i2c-hid` is not in initrd (`IN_UKI=none`), so no UKI rebuild was required.
- `dkms status`: `surface-go3-cameras/0.1.0`, `surface-go3-hid-multitouch/0.1.0`, `surface-go3-i2c-hid/0.1.0`, and `surface-go3-ucsi-acpi/0.1.0` all `installed` for `7.2.15-1-omarchy`.
- Reloaded `i2c_hid_acpi`/`i2c_hid` live; `modinfo -n i2c_hid` resolves to `/lib/modules/7.2.15-1-omarchy/updates/dkms/i2c-hid.ko.zst`, `modinfo -F srcversion i2c_hid` and `/sys/module/i2c_hid/srcversion` match (`D9C1DA0F275212672B82CB8`), and `0018:04F3:2A1C.0017` is bound to `hid-multitouch`.
- **Pending:** user test confirming touchscreen works now and across extended `s2idle` suspend/resume cycles.

## [2.37.0] - 2026-11-12
### Removed
- **Temporary Surface Go 3 Type Cover Suspend Workaround**:
  - Disabled and removed `/etc/systemd/system/surface-go3-touchpad-resume.service` (including `suspend.target.wants`, `hibernate.target.wants`, `hybrid-sleep.target.wants`, and `suspend-then-hibernate.target.wants` symlinks), `/etc/systemd/system/surface-go3-touchpad-resume.service.d/90-test-noop.conf`, and `/usr/local/bin/surface-go3-touchpad-recover`, followed by `systemctl daemon-reload`.

### Verification
- Post-reboot cold boot (`23:47`) loaded DKMS/UKI `hid_multitouch` (`srcversion 0C550FE4364C9359E8BD94C`) and completed the first cold-boot `s2idle` suspend/resume cycle (`23:48:11` -> `23:48:38`) with zero `usb_submit_urb(ctrl) failed: -1` or `usbhid ... suspend error -5` kernel errors, working trackpad (`edgepad.service` `active`), and `surface-go3-touchpad-resume.service` confirmed `not-found` after cleanup.
- `dkms status` confirms `surface-go3-cameras/0.1.0`, `surface-go3-hid-multitouch/0.1.0`, and `surface-go3-ucsi-acpi/0.1.0` all installed for `7.2.15-1-omarchy`.

## [2.36.0] - 2026-11-12
### Fixed
- **Surface Go 3 Type Cover `hid-multitouch` Cold-Boot Feature Report Fix (`surface-go3-hid-multitouch/0.1.0`)**:
  - Post-reboot testing on the `23:36` boot showed the trackpad survived both lid-close cycles (`90-test-noop.conf` keeping recovery disabled), **but** the first cold-boot suspend (`48.519612` -> `58.808175`) still logged `usb_submit_urb(ctrl) failed: -1` + `usbhid 1-7:1.3: suspend error -5` (10.28 s wait), while the 2nd suspend (`199.430069` -> `212.431046`, 6-function `usbhid` ftrace) completed in 0.28 ms with zero `usbhid_request`s on `1-7:1.3`.
  - Root cause: `mt_probe()` at cold boot (`1.878s`) queued Feature Reports `7` (`HID_DG_INPUTMODE`), `8` (`HID_DG_LATENCYMODE`), and `16` (`HID_DG_SURFACESWITCH`/`HID_DG_BUTTONSWITCH`); `rep=7` succeeded while `rep=8` and `rep=16` stalled in `usbhid->ctrl[]` until first suspend's `hid_cease_io()`.
  - Updated `mt_need_to_apply_feature()` in `devices/surface-go-3/hid-multitouch/src/hid-multitouch.c` to skip `HID_DG_LATENCYMODE`, `HID_DG_SURFACESWITCH`, and `HID_DG_BUTTONSWITCH` under `MT_QUIRK_NO_SUSPEND_MODES` (leaving `HID_DG_INPUTMODE`), synced to `/usr/src/surface-go3-hid-multitouch-0.1.0/src/hid-multitouch.c`, reinstalled `surface-go3-hid-multitouch/0.1.0` via DKMS, and rebuilt `/boot/EFI/Linux/omarchy_linux-omarchy.efi` via `limine-mkinitcpio`.

### Verification
- `dkms status`: `surface-go3-cameras/0.1.0`, `surface-go3-hid-multitouch/0.1.0`, and `surface-go3-ucsi-acpi/0.1.0` installed for `7.2.15-1-omarchy`.
- Reloaded `hid_multitouch` cleanly (`edgepad.service` stopped/started around `1-7:1.3` unbind/bind); `modinfo -F srcversion hid_multitouch` matches `/sys/module/hid_multitouch/srcversion` (`0C550FE4364C9359E8BD94C`), `0003:045E:09B5.000A` bound to `hid-multitouch`, and `edgepad.service` is `active`.
- Extracted `usr/lib/modules/7.2.15-1-omarchy/updates/dkms/hid-multitouch.ko.zst` from `/boot/EFI/Linux/omarchy_linux-omarchy.efi`; its SHA-256 (`0b1510289a991f390b2c52308f2a664f861de151aeadf4f1189d1f1daf5fd16b`) matches `/usr/lib/modules/7.2.15-1-omarchy/updates/dkms/hid-multitouch.ko.zst`, and `/boot/limine.conf` BLAKE2b-512 (`73889b73a701d06b42b5cc70e10263900ab727a3f62152cfcf4bf4787e5b973d24308b44f3bfaeb7aab2f837d4d712db618ded0b99a124d60968510300d38d64`) matches `/boot/EFI/Linux/omarchy_linux-omarchy.efi`.
- **Pending:** reboot and run a cold-boot first-suspend lid-close test (with `90-test-noop.conf` still active), then ask to remove the temporary `surface-go3-touchpad-resume.service` workaround once `dmesg` shows zero `suspend error -5`.

## [2.35.0] - 2026-11-12
### Changed
- **Sync Omarchy Shell Plugins as Real Files (`install.sh`)**:
  - Updated `install.sh` to ignore `.config/omarchy/plugins` during GNU Stow / symlink fallback and added `sync_omarchy_plugins()` to deploy `core/.config/omarchy/plugins/*` and active `profiles/<profile>/.config/omarchy/plugins/*` into `~/.config/omarchy/plugins/` as real files (replacing prior per-file Stow symlinks).

### Fixed
- **Restored Bar Vitals (`osesantos.vitals`) & `shell.json` Link**:
  - Backed up the standalone `~/.config/omarchy/shell.json` (`21:52` overwrite missing `osesantos.vitals` and `jairo.bar`) to `~/.dotfiles_backup_20261112_230301/.config/omarchy/shell.json`, re-stowed `~/.config/omarchy/shell.json` -> `../../dotfiles/core/.config/omarchy/shell.json`, and ran `omarchy restart shell` so `jairo.bar` and the `osesantos.vitals` (`cpu`, `memory`, `sensors`) widgets load cleanly.

### Verification
- `bash -n ~/dotfiles/install.sh` and `~/dotfiles/install.sh --dry-run </dev/null` passed cleanly.
- `~/dotfiles/install.sh --only-stow </dev/null` linked `~/.config/omarchy/shell.json` and synced `jairo.bar`, `jairo.minimized-windows`, `jmvp.power`, and `osesantos.vitals` as real files.
- `omarchy plugin validate` passed (`VALID`) for `jairo.bar`, `jairo.minimized-windows`, `jmvp.power`, and `osesantos.vitals`.
- `omarchy-shell shell debugBarGeometry` confirmed all three `osesantos.vitals` widgets in `bar.layout.left` are `visible: true` (`width: 59`, `51`, `51`).

## [2.35.0] - 2026-11-12
### Fixed
- **Surface Go 3 Type Cover `hid-multitouch` Open/Close Mode Guard (`surface-go3-hid-multitouch/0.1.0`)**:
  - First cold-boot lid-close suspend on the `23:07` boot still failed at suspend entry (`usb_submit_urb(ctrl) failed: -1`, `usbhid 1-7:1.3: suspend error -5`, 10.3 s timeout), whereas a post-recovery `23:27` lid-close suspend passed cleanly.
  - Tracing showed `mt_on_hid_hw_open()` and `mt_on_hid_hw_close()` in `hid-multitouch.c` were still calling `mt_set_modes()` (Feature Reports `7`, `8`, `16`) on every input handle open/close during boot/SDDM/Hyprland/udev transitions.
  - Added `MT_QUIRK_NO_SUSPEND_MODES` early-return guards to `mt_on_hid_hw_open()` and `mt_on_hid_hw_close()` in `devices/surface-go-3/hid-multitouch/src/hid-multitouch.c`, synced to `/usr/src/surface-go3-hid-multitouch-0.1.0/src/hid-multitouch.c`, reinstalled `surface-go3-hid-multitouch/0.1.0` via DKMS, and rebuilt `/boot/EFI/Linux/omarchy_linux-omarchy.efi` via `limine-mkinitcpio`.

### Verification
- `dkms status`: `surface-go3-cameras/0.1.0`, `surface-go3-hid-multitouch/0.1.0`, and `surface-go3-ucsi-acpi/0.1.0` all installed for `7.2.15-1-omarchy`.
- Reloaded `hid_multitouch` via `modprobe` and ran `surface-go3-touchpad-recover`; `modinfo -F srcversion hid_multitouch` matches `/sys/module/hid_multitouch/srcversion` (`E914C3E2FA6D6772A48131F`), and `edgepad.service` is `active`.
- Extracted `usr/lib/modules/7.2.15-1-omarchy/updates/dkms/hid-multitouch.ko.zst` from `/boot/EFI/Linux/omarchy_linux-omarchy.efi`; its SHA-256 (`1f3f0ca6fd777f661d3e4f779effee3a7a6712400298c93e1d05c98114f68afa`) matches the installed DKMS module, and `/boot/limine.conf` BLAKE2b-512 matches `c23f90da…`.
- **Pending:** reboot and run a cold-boot first-suspend lid-close test (with `90-test-noop.conf` still active).

## [2.34.0] - 2026-11-12
### Fixed
- **Surface Go 3 UCSI Cold-Boot Init (`surface-go3-ucsi-acpi/0.1.0`)**:
  - Post-reboot check showed `USBC000:00` unbound (`/sys/class/typec/` empty, `bind` -> `-ENODEV`), traced to two additional firmware behaviors in `ucsi_surface_go_*`:
    1. `DSDT` `_DSM(READ)` never copies `VER1`/`VER2` from `EC0` into `UBTC`, so `ucsi_acpi_read_version()` reads `0x0000` on cold boot and `ucsi_register()` exits with `-ENODEV`. Added `!*version` -> `UCSI_VERSION_1_1` (`0x0110`) fallback in `ucsi_surface_go_read_version()`.
    2. After `UCSI_PPM_RESET` and the first `_DSM(READ)` sees `0x08000000` (`UCSI_CCI_RESET_COMPLETE`), `EC0.CCI` (`0xFE708880`) still held `0x08000000` at +30 ms and cleared to `0` on a second `_DSM(READ)` at +60 ms; without draining it, the immediate `SET_NOTIFICATION_ENABLE` (`0x0000000080010005`) stalled for 10 s (`-ETIMEDOUT`). Added a post-`UCSI_PPM_RESET` drain loop (`msleep(30)` + `_DSM(READ)` up to 8 iterations until `0`) inside `ucsi_surface_go_poll_cci()`.
  - Updated `/usr/src/surface-go3-ucsi-acpi-0.1.0/src/ucsi_acpi.c` from `devices/surface-go-3/ucsi-acpi/src/ucsi_acpi.c` and reinstalled `surface-go3-ucsi-acpi/0.1.0` for `7.2.15-1-omarchy` via `dkms`.

### Verification
- `dkms status`: `surface-go3-cameras/0.1.0`, `surface-go3-hid-multitouch/0.1.0`, and `surface-go3-ucsi-acpi/0.1.0` installed for `7.2.15-1-omarchy`.
- `modinfo -n ucsi_acpi` resolves to `/lib/modules/7.2.15-1-omarchy/updates/dkms/ucsi_acpi.ko.zst`; `modprobe -r ucsi_acpi && modprobe ucsi_acpi` loaded `srcversion 54404D360C085D541D6A94B` (matching `modinfo -F srcversion ucsi_acpi`).
- `/sys/class/typec/port0` active with `usb_typec_revision: 1.3`, `usb_power_delivery_revision: 3.0`, `data_role: host [device]`, `power_role: source [sink]`, `port0.0` (`svid: ff01`), and `ucsi-source-psy-USBC000:001`.
- Post-reboot check on the `22:50` boot also confirmed `hid_multitouch` (`srcversion 2519D6F64F70642A0DC752F`, logging `skipping mode changes during system suspend`) and `surface-go3-cameras/0.1.0` (`cam -l`, dual-camera `cam` NV12 captures, `wpctl status` hiding raw IPU3 nodes).
- **Post-reboot & live USB-C PD verification (23:08):**
  - Cold-booted `7.2.15-1-omarchy` with updated `ucsi_acpi` auto-loading cleanly from `updates/dkms` (`srcversion 54404D360C085D541D6A94B`) and zero UCSI/PPM errors; `typec port0` bound `usb1-port1` and `usb2-port1`.
  - Connected USB-C PD partner/cable: `/sys/class/typec/` populated `port0`, `port0-partner`, `port0-cable`, and `port0-plug0`; `port0` reported `power_operation_mode: usb_power_delivery`, `data_role: [host] device`, `power_role: source [sink]`; `ucsi-source-psy-USBC000:001` reported `Charging`, `usb_type: C [PD] PD_PPS`, `20 V` / `2.25 A` (`3.25 A` max).
- **Pending:** one post-reboot lid-close cycle for `hid_multitouch` (with `90-test-noop.conf` still active), after which the temporary `surface-go3-touchpad-resume.service` workaround can be removed.

## [2.33.0] - 2026-11-12
### Added
- **Surface Go 3 UCSI + Type Cover DKMS Packages**:
  - Added `devices/surface-go-3/ucsi-acpi/dkms.conf` and installed `surface-go3-ucsi-acpi/0.1.0` via DKMS. The patched `ucsi_acpi.ko` now resolves from `/lib/modules/7.2.15-1-omarchy/updates/dkms/`, with the stock module archived by DKMS. `modinfo -F srcversion ucsi_acpi` matches the loaded module (`117FC7B6EFCD0778BB7DB02`).
  - Added a targeted `hid-multitouch` quirk tree at `devices/surface-go-3/hid-multitouch/` (`Makefile`, `dkms.conf`, `src/hid-multitouch.c`, `src/hid-ids.h`, `src/hid-haptic.h`, `src/Kbuild`):
    - `MT_QUIRK_NO_SUSPEND_MODES` (`BIT(27)`) and `MT_CLS_WIN_8_NO_SUSPEND_MODES` (`0x001a`), with the same base quirks as `MT_CLS_WIN_8`.
    - Specific `HID_DEVICE(BUS_USB, HID_GROUP_MULTITOUCH_WIN_8, USB_VENDOR_ID_MICROSOFT, 0x09b5)` entry ahead of the generic Win 8 entry.
    - `mt_suspend()` and `mt_resume()` both return early when the quirk is set. Skipping only `mt_suspend()` left intermittent 10 s aborts because `mt_resume()` queued three `SET_REPORT` transfers that could remain pending into the next suspend.
  - Installed `surface-go3-hid-multitouch/0.1.0` via DKMS to `/lib/modules/7.2.15-1-omarchy/updates/dkms/hid-multitouch.ko.zst`; stock module archived, and `srcversion 2519D6F64F70642A0DC752F` matches the running module.
  - Added `/etc/mkinitcpio.conf.d/zz-surface-go3-hid-multitouch.conf` (`MODULES+=(hid_multitouch)`, repo copy at `devices/surface-go-3/hid-multitouch/mkinitcpio.conf.d/zz-surface-go3-hid-multitouch.conf`) and rebuilt the boot UKI via `pkexec limine-mkinitcpio`. The `zz-` prefix is required because `99-` sorts before `surface_device_modules.conf`, whose `MODULES=(...)` assignment discards earlier appends.
  - Kept the temporary `surface-go3-touchpad-resume.service` and `/usr/local/bin/surface-go3-touchpad-recover` as a fallback, but neutralized the unit for testing with `/etc/systemd/system/surface-go3-touchpad-resume.service.d/90-test-noop.conf` (`ExecStart=/bin/true`).

### Verification
- `dkms status` lists `surface-go3-cameras/0.1.0`, `surface-go3-ucsi-acpi/0.1.0`, and `surface-go3-hid-multitouch/0.1.0` as installed for `7.2.15-1-omarchy`; `depmod` resolves `ucsi_acpi` and `hid_multitouch` to `updates/dkms`.
- Trackpad test history with the recovery unit neutralized:
  - Suspend-only quirk: 3 of 4 lid-close cycles still logged `usbhid 1-7:1.3: suspend error -5` (pending resume transfers), although the touchpad recovered.
  - Suspend+resume-skip quirk: function-graph trace showed `mt_suspend` at ~1.8–2.2 µs, `usbhid_wait_io` under 1 µs, and `mt_resume` at ~3.4–3.8 µs with no `mt_set_modes()` or `hid_hw_idle()` calls.
  - Three recorded back-to-back `s2idle` cycles after the final reload (`2600.8`, `2631.8`, `2662.7` monotonic) were clean, with zero `suspend error -5` or `usb_submit_urb(ctrl) failed` lines.
- Rebuilt `/boot/EFI/Linux/omarchy_linux-omarchy.efi` and verified with `lsinitcpio -l` that it embeds `usr/lib/modules/7.2.15-1-omarchy/updates/dkms/hid-multitouch.ko.zst` (sha256 `f9cc4e4f059d26fef81f37087646cc4e72601fb8db4027f4af4af0c0508dd8dd`, matching the installed DKMS module) and no stock `kernel/drivers/hid/hid-multitouch.ko.zst`. The Limine entry's BLAKE2b-512 hash (`e7c51fbd…`) matches `b2sum` of the new image (`b1175f59…` SHA-256).
- Updated `profiles/surface-go3/gotchas/10-surface-go3-type-cover-touchpad-suspend-wedge.md` with the installed fix, the resume finding, the UKI drop-in ordering caveat, and post-reboot verification steps.
- **Pending:** reboot to verify both DKMS modules auto-load and the touchpad survives a post-reboot lid-close cycle. The UKI now embeds the touchpad module; `ucsi_acpi` is not embedded and is expected to load from the rootfs `updates/dkms` path after boot. The recovery drop-in stays in place until that test passes.

## [2.32.0] - 2026-11-12
### Changed
- **Surface Go 3 UCSI Live Test + Type Cover Suspend Root-Cause Analysis**:
  - Built the repo-local `devices/surface-go-3/ucsi-acpi/src/ucsi_acpi.ko` against `7.2.15-1-omarchy` and live-reloaded it in RAM via `pkexec` (`rmmod ucsi_acpi` + `insmod`). The loaded module's `srcversion` (`117FC7B6EFCD0778BB7DB02`) matches the freshly built module.
  - The patched module initialized the PPM cleanly (no `-ETIMEDOUT`), registered `/sys/class/typec/port0`, reported `usb_typec_revision 1.3`, `data_role host [device]`, and `power_role source [sink]`, and re-bound `usb1-port1`/`usb2-port1`. No persistent install was performed; the stock module still lives in `/lib/modules`.
  - Finished the Type Cover touchpad suspend RCA: `mt_suspend()` queues `SET_REPORT` control transfers, the Type Cover does not complete them in the cover-closed/lid-close path, `usbhid_wait_io()` times out after 10 s, `hid_cease_io()` kills `urbctrl`, and the killed URB's completion handler resubmits the next queued report while `urb->reject` is set, producing the secondary `usb_submit_urb(ctrl) failed: -1` line. The `intel-hid ... 0xcb` message is the EC cover-closed marker, not the cause.
  - Updated `profiles/surface-go3/gotchas/10-surface-go3-type-cover-touchpad-suspend-wedge.md` with the full kernel code path and two candidate permanent fixes (targeted `MT_QUIRK_NO_SUSPEND_MODES` for `045e:09b5`, and usbhid resubmit hardening). The temporary `surface-go3-touchpad-resume.service` remains enabled; no kernel/DKMS fix was installed.

### Verification
- `srcversion` of `/home/user/Work/surface-RE/devices/surface-go-3/ucsi-acpi/src/ucsi_acpi.ko` exactly matched the loaded module; `dmesg` after reload showed only the `typec port0: bound usb1-port1/usb2-port1` messages.
- No UCSI/PPM errors appeared after the reload, and `port0` exposed the expected typec attributes.
- Trackpad analysis was read-only against `local/linux-7.2.15/hid-multitouch.c`, `usbhid-core.c`, `local/acpi/dsdt.dsl`, and the live sysfs state; no permanent trackpad change was made.

## [2.31.0] - 2026-11-12
### Added
- **Surface Go 3 Camera Stack, DKMS Fixes & WirePlumber Rules**:
  - Installed `libcamera 0.7.2-4`, `libcamera-ipa 0.7.2-4`, `libcamera-tools 0.7.2-4`, `pipewire-libcamera 1:1.6.9-1`, `gst-plugin-libcamera 0.7.2-4`, `acpica 20251212-1`, `usbutils 019-1`, and `dkms 3.4.4-1` via `pacman`.
  - Built and installed `surface-go3-cameras/0.1.0` via DKMS (`/usr/src/surface-go3-cameras-0.1.0`, installing signed `.ko.zst` modules to `/lib/modules/7.2.15-1-omarchy/updates/dkms/`):
    - `ov8865.ko.zst`: applied stream-start initialization and runtime-PM failure/stream-stop cleanup fixes (`ov8865_s_stream` / `ov8865_resume`).
    - `ov7251.ko.zst`: switched gain control to `V4L2_CID_ANALOGUE_GAIN` with optional `avdd`/`powerdown`/`reset` INT3472 GPIOs/regulators.
    - `ov5693.ko.zst`: added `ov5693_mode_configure()` in `ov5693_s_stream()` plus non-continuous CSI-2 clock gating.
    - `dw9719.ko.zst`: enabled VCM power-on write and added 10ms `regulator_enable()` delay (`fsleep(10000)`).
  - Installed `~/.config/wireplumber/wireplumber.conf.d/52-surface-go3-ipu3.conf` to hide raw `ipu3-imgu` / `ipu3-cio2` V4L2 devices and nodes and label/prioritize the `libcamera` cameras.

### Verification
- Pre-DKMS baseline on `libcamera 0.7.2`: Front `ov5693` captured 30/30 frames (`1280x720-NV12` at ~28.5 fps), while Rear `ov8865` stalled after frame 0 (`ipu3-cio2: payload length is 2585088, received 2588672`) and IR `ov7251` was hidden.
- `dkms status`: `surface-go3-cameras/0.1.0, 7.2.15-1-omarchy, x86_64: installed` and `modinfo -F filename` resolves all 4 modules to `/lib/modules/7.2.15-1-omarchy/updates/dkms/`.
- `wpctl status` confirms all 14 raw `ipu3-imgu` / `Intel IPU3 CIO2` V4L2 devices and nodes are hidden.
- Note: live runtime unloading of `ipu3_cio2` leaves `ipu_bridge` `software_node` link-frequencies incomplete (`-EINVAL`), so live capture testing of the installed DKMS `ov8865`/`ov7251`/`ov5693` modules requires a reboot to re-initialize `ipu_bridge` cleanly.
- Post-reboot verification (2026-11-12 20:46, boot `7.2.15-1-omarchy`): all four DKMS modules auto-loaded from `/lib/modules/7.2.15-1-omarchy/updates/dkms/`; `ipu3-cio2` logged `Connected 3 cameras` (`INT33BE`, `INT347A`, `INT347E`), `ov7251` detected revision `7 (1F)`, and `ov8865` instantiated the `dw9719` VCM. `cam -l` enumerated `Internal back camera` and `Internal front camera`; `cam -C30 -s role=viewfinder` captured 30/30 frames on both at ~29-30 fps, and a direct 5-frame CIO2 capture from `/dev/video0` at 1632x1224 succeeded. The rear frames looked black only because the lens was physically obstructed at night (user confirmed), not because of a pipeline failure. `wpctl status` still lists only the two named `libcamera` sources, with the 14 raw `ipu3-imgu`/`ipu3-cio2` nodes hidden.

## [2.30.0] - 2026-11-12
### Added
- **Temporary Surface Go 3 Type Cover Touchpad Wake Recovery (`surface-go3-touchpad-resume.service`)**:
  - After a second `s2idle` suspend/resume occurrence (`19:54:13`, same `hid-multitouch 0003:045E:09B5.000A: usb_submit_urb(ctrl) failed: -1` / `usbhid 1-7:1.3: suspend error -5`), installed a temporary local-only systemd wake recovery unit (`/etc/systemd/system/surface-go3-touchpad-resume.service`) and script (`/usr/local/bin/surface-go3-touchpad-recover`).
  - On resume from `suspend.target`, `hibernate.target`, `hybrid-sleep.target`, and `suspend-then-hibernate.target`, the helper dynamically locates `045e:09b5` interface `03`, stops `edgepad.service` for active user sessions, unbinds/rebinds the interface on `usbhid`, runs `udevadm settle`, and restarts `edgepad.service`.
  - Kept out of `~/dotfiles` deployment scripts as a temporary measure until the underlying kernel/driver issue is resolved; updated `profiles/surface-go3/gotchas/10-surface-go3-type-cover-touchpad-suspend-wedge.md` with exact removal steps.

### Verification
- `systemctl is-enabled surface-go3-touchpad-resume.service`: `enabled` across all four sleep targets.
- Executed `/usr/local/bin/surface-go3-touchpad-recover` live: kernel re-probed `hid-multitouch 0003:045E:09B5.000B` and `edgepad virtual touchpad`, `edgepad doctor` passed (`ok=15 warn=0 fail=0`, `result: ready`), and `edgepad.service` returned `active`.

## [2.29.0] - 2026-11-12
### Changed
- **Automatic Aether Upgrade, Live Reload & First-Boot Wallpaper Sync (`install.sh`, `core/.local/bin/omarchy-sync-wallpapers`)**:
  - Added `--init` mode to `core/.local/bin/omarchy-sync-wallpapers` so `install.sh` step 7 automatically clones/indexes `JValdivia23/walls` on fresh installs while skipping `git pull` on existing clones.
  - Both scripts now validate `~/.config/omarchy/themes/aether/colors.toml` via `omarchy-aether check`, back up unmanaged legacy `aether` folders lacking `.omarchy-aether.json`, and run `omarchy theme set aether` when `aether` is already active with a stale palette.

### Verification
- `bash -n install.sh core/.local/bin/omarchy-sync-wallpapers` and `./install.sh --dry-run </dev/null` passed cleanly.
- `omarchy-sync-wallpapers --init --no-warm` detected the stale active Aether palette and reloaded `aether`; `omarchy-aether check ~/.local/state/omarchy/current/theme/colors.toml --json` reported `valid: true`, `unique_ansi_colors: 16`, `minimum_color_distance: 8.95`, and `hyprctl configerrors` returned 0 errors.

## [2.28.0] - 2026-11-12
### Added
- **`surface-go3` Device Profile (`profiles/surface-go3/`)**:
  - Added Microsoft Surface Go 3 profile (`monitors.lua` `1920x1280@60` at scale `1.6` with `GDK_SCALE=2`, `input.lua`, `bindings-profile.lua`, `surface-rotate` at scale `1.6`, `foot.ini`, `jmvp.power`, `packages.txt` without `linux-surface` / `iptsd` / `surface-dtx-daemon-bin`, `setup.sh`, wallpapers, and Surface Go 3 gotchas).

### Changed
- **Single-Prompt Installer & Aether/`walls` Core Sync (`install.sh`, `core/.local/bin/omarchy-sync-wallpapers`)**:
  - Updated `install.sh` to auto-detect `surface-go3`, authenticate at most once per run (`ensure_privilege_session` / `run_elevated` via `sudo -v` keepalive or single `pkexec` worker), batch repo/AUR packages, build/install `JValdivia23/omarchy-aether` if absent, integrate `omarchy-aether` into `~/.config/omarchy/extensions/omarchy-menu.jsonc`, and stage `~/.config/omarchy/themes/aether/` if missing.
  - Updated `core/.local/bin/omarchy-sync-wallpapers` to sync `JValdivia23/walls` into `~/Pictures/Wallpapers/walls`, run `omarchy-aether index` and `prepare --count 35 --preload`, stage Aether when missing, and warm thumbnails in the background (`Nice=19`).

### Verification
- `bash -n install.sh core/.local/bin/omarchy-sync-wallpapers` and `./install.sh --dry-run </dev/null` passed cleanly.
- `omarchy-sync-wallpapers --no-warm` verified 1,642 indexed wallpapers and 36 prepared carousel entries.
- `omarchy-theme-switcher --print-rows | grep -i aether` listed Aether's preview row, and `hyprctl configerrors` reported 0 errors.

## [2.27.0] - 2026-11-12
### Added
- **Surface Go 3 Type Cover Touchpad Suspend/Resume Gotcha (`profiles/surface-go3/gotchas/10-surface-go3-type-cover-touchpad-suspend-wedge.md`)**:
  - Documented the observed `s2idle` suspend/resume failure where the Surface Type Cover touchpad (`045e:09b5`, USB interface `1-7:1.3`) stops sending events after `hid-multitouch 0003:045E:09B5.0004: usb_submit_urb(ctrl) failed: -1` and `usbhid 1-7:1.3: suspend error -5`, while the keyboard interfaces (`1-7:1.0`/`1-7:1.1`) keep working and Hyprland cursor auto-hide keeps the pointer hidden.
  - Indexed the profile-specific gotcha in `references/gotchas/INDEX.md` and symlinked it into `~/.agents/skills/system-personalization/references/gotchas/`.
  - Recorded the verified live recovery workaround (stop `edgepad.service`, unbind/rebind `1-7:1.3` via `usbhid`, run `udevadm settle`, restart `edgepad.service`). No permanent kernel quirk or sleep hook was applied yet per user request.

### Verification
- Immediate recovery executed and verified live: kernel re-probed `hid-multitouch 0003:045E:09B5.000A` (`Microsoft Surface Keyboard Touchpad`) and `edgepad virtual touchpad`, `edgepad doctor` passed (`ok=15 warn=0 fail=0`, `result: ready`), `hyprctl devices` listed both touchpad devices, and user confirmed the trackpad worked again.

## [2.26.0] - 2026-11-11
### Added
- **Dedicated Native SSH Repair Access to the CachyOS Laptop (Device-Specific)**:
  - With explicit user selection, generated a passphrase-free Ed25519 automation identity at `~/.ssh/nanokvm_cachy_asus_ed25519` (mode `0600`) and a dedicated pinned-host file at `~/.ssh/nanokvm_cachy_asus_known_hosts` (mode `0600`); the new controller `.ssh` directory is mode `0700`. Private material remains outside project/dotfiles source and was not displayed or copied into documentation.
  - Verified the target's Ed25519 host fingerprint against its KVM-displayed public host key before authentication. Appended only the new public key to the target user's existing `authorized_keys`, preserving its other keys and mode `0600`, with `from="10.0.0.217",restrict,pty` to limit source and disable forwarding while permitting a terminal.
  - Added project-local `~/Work/nanoKVM/targetssh` and `ssh-target.conf` for key-only, strict-pinned native SSH. No global SSH profile, target server/startup/password/sudo policy, root permission, package, or new daemon was added; sshd was already active and enabled. The source-address restriction must be reviewed if the controller's LAN address changes.

### Verification
- Authenticated native SSH commands succeeded before and after reboot, including `targetssh`; target hostname was `cachy-asus`. Key/host-file ownership and modes were checked without reading private-key contents, and the pinned server fingerprint was unchanged.
- User confirmed saved work and authorized reboot. A normal `systemctl reboot --firmware-setup` request from the target's active graphical terminal respected inhibitors and reached BIOS. User observed KVM F8 opening its boot menu, confirmed Limine after two Down taps, and then authorized Enter. Linux returned with a different boot ID; the one-shot firmware property reported false afterward.
- **Pre-boot video limitation:** BIOS/menu appeared on the built-in panel, but HDMI capture remained black; only keyboard/menu interaction was verified with the user's visual help. KVM video returned at the GUI password screen. No boot-order, Secure Boot, firmware-image, or default settings were edited, and the login screen was left untouched.
- `python -B -m unittest discover -s tests -v`: 62 passing offline tests, including native SSH profile/wrapper safety and status propagation. Updated project agent instructions, CLI/native SSH documentation, verification matrix, and the NanoKVM profile gotcha.

## [2.25.0] - 2026-11-11
### Changed
- **Disable Keyboard Auto-Repeat Universally (`core/.config/hypr/hyprland.lua`)**:
  - Configured `input = { repeat_rate = 0 }` in universal Hyprland master configuration (`core/.config/hypr/hyprland.lua`).
  - Disables repeated character output when pressing and holding down any key for an extended duration.

### Verification
- `hyprctl reload` (executed cleanly)
- `hyprctl configerrors` (clean, 0 errors reported)
- `hyprctl getoption input:repeat_rate` (`int: 0`, set: true)

## [2.24.0] - 2026-11-11
### Added
- **NanoKVM-USB Serial Permission (Device-Specific, XPS Controller)**:
  - With explicit user approval, installed `/etc/udev/rules.d/70-nanokvm-usb.rules` as `root:root`, mode `0644`, matching only USB vendor/product `1a86:55d3` and serial `5C82073583` with `TAG+="uaccess"`.
  - Grants the active local desktop user access to this unit's serial interface without adding serial-device group membership or granting world access. Native `cdc_acm` was already working; no packages or drivers were installed.
  - Recorded profile-specific gotcha `profiles/xps/gotchas/03-nanokvm-usb-serial-access.md` and indexed it in the personalization references. Updated the separate project guide in `~/Work/nanoKVM/` with verified setup status and safe diagnostic instructions.
- **Permanent Project-Local NanoKVM Tooling (`~/Work/nanoKVM/`)**:
  - Added `kvmctl` JSON CLI and a standard-library Python API for readiness/status, identity-checked serial HID input, private PNG capture, cropped/upscaled OCR, emergency release, and foreground view-only preview. Source and per-device settings remain in the dedicated workspace; no global install, third-party Python package, daemon, network listener, or target-side service was added.
  - Added CLI/API documentation, a live verification matrix, and agent-facing instructions. Input is explicitly gated, text cannot embed Enter, uncertain presses are not automatically retried, and ordinary interruption releases held toolkit input on a best-effort basis.

### Fixed
- **NanoKVM Serial Access Denied Despite Working Video**:
  - Changed effective read/write access from false to true by reloading udev rules and emitting a change event only for the verified NanoKVM serial sysfs node. No reconnect, reboot, target reset, or general device trigger was needed.

### Verification
- `udevadm verify /etc/udev/rules.d/70-nanokvm-usb.rules` passed; the installed rule is root-owned and mode `0644`.
- `getfacl` confirms `user:jairo:rw-` on the serial device; Python `os.access` confirms read/write access. Original `root:uucp` ownership and mode `0660` remain intact.
- Separately captured the real target desktop at 1920 × 1080. During the initial permission verification, no serial port was opened and no target input was sent.
- Follow-up, separately user-approved input verification: a temporary standard-library Python helper using Sipeed's documented 57600-baud HID protocol confirmed target USB connectivity, visibly positioned the pointer, opened Kitty with Super + Enter, and executed the visually checked `echo nanokvm-terminal-ok` on the CachyOS target. Captured the expected output and a new fish prompt; no target packages or system settings changed.
- Recorded the observed display-focus issue: acknowledged input initially produced no visible terminal until the pointer was placed on the captured output. Updated the profile gotcha and project instructions with focus checks, key-release requirements, and the distinction between KVM control and a native remote shell.
- Permanent toolkit acceptance: 57 offline tests passed, including partial writes/fragmented replies over a disposable PTY, plus live status/capture/OCR, left-click focus, visually checked `echo nanokvm-cli-ready`, bidirectional terminal scrolling, explicit release, and a bounded preview. The viewer uses a wall-clock stop because FFplay's media-time `-t` did not reliably terminate this live V4L2 source. BIOS input, the browser UI, and other layouts/buttons are not claimed verified.

## [2.23.0] - 2026-11-11
### Added
- **Webcam QR Code Scanner (`core/.local/bin/camera-qr`, `core/.local/share/applications/camera-qr.desktop`)**:
  - Added lightweight webcam QR scanner script utilizing the pre-installed `zbarcam` utility.
  - Automatically reads single QR codes from the webcam (`/dev/video0`), copies the decoded string to the Wayland clipboard (`wl-copy --sensitive`), and triggers an Omarchy desktop notification via `omarchy-notification-send`.
  - Added a `.desktop` application entry (`Scan QR Code`) with `Icon=camera-photo` in `~/.local/share/applications/` so it is directly launchable from the application launcher (Walker / Rofi).
  - Configured Hyprland window rule in `core/.config/hypr/hyprland.lua` (`o.window("^zbar$", { float = true, center = true })`) to float and center the camera viewfinder window rather than tiling it.
- **GNOME Snapshot Camera App (`core/packages.txt`)**:
  - Installed GNOME `snapshot` (51.0-1) via `pkexec pacman -S --needed snapshot` to provide a modern, dedicated camera photo and video recording application.
  - Tracked `snapshot` and `zbar` in `core/packages.txt` so camera and QR scanner tools are preserved across machine profiles and deployments.

## [2.22.0] - 2026-11-07
### Changed
- **Updated ArtCraft Office & PDF Suite (`core/packages.txt`)**:
  - Upgraded **WordCraft** (`wordcraft-bin`): `0.15.1-1` -> `0.16.0-1`.
  - Upgraded **GridCraft** (`gridcraft-bin`): `0.16.0-1` -> `0.17.0-1`.
  - Upgraded **DeckCraft** (`deckcraft-bin`): `0.15.1-1` -> `0.16.0-1`.
  - Upgraded **PdfCraft** (`pdfcraft-bin`): `0.18.2-1` -> `0.19.0-1`.
  - Verified that all associated headless CLIs ([`wordcraft-cli`](file:///usr/bin/wordcraft-cli), [`gridcraft-cli`](file:///usr/bin/gridcraft-cli), [`deckcraft-cli`](file:///usr/bin/deckcraft-cli), and [`pdfcraft-cli`](file:///usr/bin/pdfcraft-cli)) execute cleanly and report their upgraded versions.

## [2.21.0] - 2026-11-06
### Added
- **XPS Copilot Dual-Role Modifier via `keyd` (`profiles/xps/`)**:
  - Installed `keyd` (tracked in `profiles/xps/packages.txt`) to intercept the hardware-level `Left Super + Left Shift + F23` chord emitted by the Dell XPS 13 (`DX13260`) Copilot key.
  - Configured `/etc/keyd/default.conf` with `leftmeta+leftshift+f23 = overload(meta, compose)` and deployed `/etc/libinput/local-overrides.quirks` (`AttrKeyboardIntegration=internal`) via `profiles/xps/setup.sh` to preserve touchpad palm rejection. Used `compose` (`KEY_COMPOSE` / 127) rather than `menu` (`KEY_MENU` / 139) because XKB maps `<COMP>` (135) to keysym `Menu` (recognized by Flea, browsers, and desktop apps), whereas `KEY_MENU` maps to `XF86MenuKB`.
  - Enables clean dual-role behavior strictly isolated to the XPS profile: tapping Copilot alone sends `Menu` (pops open the active application's context menu), while holding Copilot and pressing another key cleanly acts as `Super` without physical `Shift` interference (`Copilot + Return` -> Terminal, `Copilot + Space` -> launcher, `Copilot + W` -> Close window).
  - Resource usage: ~39 MB RSS, 0% CPU idle.

### Verification
- `systemctl status keyd` (active and running)
- `ps -C keyd -o pid,%cpu,%mem,rss,vsz,cmd`
- `hyprctl configerrors` (clean, 0 errors)

## [2.20.0] - 2026-11-06
### Fixed
- **OpenCode System-Color Refresh After Theme Changes (Universal User Setting)**:
  - Confirmed Omarchy's exact-name `opencode` reload helper misses the npm/mise OpenCode 2.2.5 executable named `opencode.exe`, even though its TUI already uses the terminal-derived `system` theme.
  - Added `core/.local/bin/omarchy-opencode-theme-refresh` and the native `core/.config/omarchy/hooks/theme-set.d/20-opencode-system-refresh` hook with explicit user approval. Refreshes run after terminal retints and target only current-user interactive windows with a registered `SIGUSR2` handler, matching PTYs, and a verified executable name.
  - Excluded the same-named headless service, used Linux pidfds to avoid PID-reuse races, and treated windows closing during refresh as normal. No service restart, OpenCode configuration change, custom app palette, Aether policy change, or wallpaper/theme switch was performed.
  - Installed the hook with `omarchy hook install theme-set` and deployed it and its helper through GNU Stow. Preserved unrelated unmanaged shell/bar/service files rather than adopting or overwriting them.

### Added
- **Refresh Safety Coverage and Gotcha**:
  - Added `tests/test_opencode_theme_refresh.py` with 11 isolated passing tests for process discovery, service/other-user exclusion, handler and PTY requirements, exit/reuse handling, hook dispatch, and actual signaling of a disposable test process.
  - Documented universal gotcha `17-opencode-exe-theme-refresh.md` and the helper/hook paths in the personalization references.

### Verification
- `python -B -m unittest discover -s tests -p 'test_opencode_theme_refresh.py' -v` (11 passing tests).
- `bash -n core/.config/omarchy/hooks/theme-set.d/20-opencode-system-refresh` and `git diff --check`.
- Reapplied the existing Foot colors and requested a refresh in both running OpenCode TUI windows; the original headless service remained alive. Verified OpenCode's palette cache matches the current foreground, background, and all 16 ANSI entries, while hashes of the system palette, generated Aether palette, and OpenCode configuration and the active wallpaper path remained unchanged.
- Follow-up acceptance: passively observed a user-selected **Appearance → Background** change within Aether. The same-theme generation changed, the native refresh hook/helper ran, and OpenCode's cached teal background changed to the new plum background in about 1.1 seconds, with all 16 ANSI entries matching. The user confirmed the visible window updated. No additional system, palette, or app configuration changes were made during this check.

## [2.19.0] - 2026-11-06
### Fixed
- **Dock-Style Checked Window Restore (`core/.local/bin/hypr-restore-window`, `core/.config/omarchy/plugins/jairo.minimized-windows/`)**:
  - Matched the floating dock's move operation and verified actual normal-workspace membership before focusing. Rejected or ineffective moves cannot fall through to focusing a still-minimized window.
  - Added checked process execution, plain-text error feedback, duplicate-restore suppression, and cleanup of the temporary animation override on failure. Only an already-visible minimized overlay is conditionally dismissed; the floating dock and system tray remain unchanged.
  - Clarified that the icon toggles only the list, while selecting a row restores just that window into the current workspace. Both surfaces share Omarchy's existing minimized pool.

### Added
- **Restore Regression Coverage and Documentation**:
  - Added helper tests plus real-QML offscreen mouse tests with mocked compositor data/actions, covering failed movement, stale windows, injection rejection, list-only icon toggling, selected-window dispatch, and plain-text title/error rendering.
  - Added universal gotcha `16-verify-minimized-restore-before-focus.md`, plugin usage documentation, and an updated shortcut description.

### Verification
- `python -B -m unittest discover -s tests -p 'test_minimized_restore.py' -v` (10 passing tests, including English/Arabic offscreen interaction cases).
- Original direct restore commands and the live popup row both returned approved disposable terminals to normal workspaces. The reported original overlay was not reproduced; this change enforces the restore invariant rather than claiming its precise cause was isolated.
- `bash -n core/.local/bin/hypr-restore-window`; checked helper restores passed with both tiled and explicitly floating disposable terminals, preserving existing window memberships and leaving no minimized overlay open. Loaded the clean plugin with `omarchy restart shell`; no widget-specific QML errors. `git diff --check` passed.

## [2.18.0] - 2026-11-06
### Fixed
- **Minimized-Windows Popup Opening (Universal Shell Recovery)**:
  - Restarted the shell with user approval after successful plugin rescans failed to load current diagnostic code. The user confirmed that the minimized-windows icon opened its popup afterward; logs recorded left-clicks and popup-open transitions.
  - Verified the actual widget with an isolated offscreen mouse test, then inspected live registration, enabled state, hit testing, and popup state. Full-bar offscreen testing was blocked by its compositor-dependent `PanelWindow` backend.
  - Removed temporary diagnostic code. No permanent widget, system-tray, layout, keybinding, package, or hardware configuration changes were needed.

### Added
- **Plugin Reload Verification Gotcha (`references/gotchas/15-shell-plugin-cached-reloads.md`)**:
  - Documented the observed stale-code behavior, the limits of an enabled-plugin check, and permission-gated shell recovery. The exact stale object behind the original missed click remains unconfirmed.

### Verification
- `omarchy restart shell`, live diagnostic IPC, and user-confirmed popup opening.
- Isolated Quickshell/QtTest mouse interaction with `QT_QPA_PLATFORM=offscreen` and `QT_FORCE_STDERR_LOGGING=1`.
- `git diff --check`; confirmed the temporary diagnostic IPC target is absent after the clean restart and the minimized widget remains visible with no widget-specific QML errors.

## [2.17.0] - 2026-11-06
### Added
- **Minimized Windows in Tiled Workspaces (`core/.local/bin/hypr-minimize-window`, `core/.config/omarchy/plugins/jairo.minimized-windows/`)**:
  - Rebound `SUPER + M` to move the active window to Omarchy's existing `special:minimized` workspace from either tiled or floating workspaces, while returning focus to its source workspace.
  - Added a universal bar icon next to the system tray. It appears while windows are minimized, lists their app/window titles, and restores a selected window to the focused monitor's active workspace.
  - Kept Omarchy's existing floating-workspace dock behavior intact; no packages or hardware-specific settings were added.

### Changed
- **Bar Layout (`core/.config/omarchy/shell.json`)**:
  - Added the minimized-windows widget beside the system tray.
- **Keyboard Shortcut Reference (`agents/.agents/skills/system-personalization/references/keybindings.md`)**:
  - Documented `SUPER + M` and the bar-based restore flow for tiled and floating workspaces.

### Verification
- `bash -n core/.local/bin/hypr-minimize-window` and a mocked `hyprctl` run confirmed the script tags, parks, and unfocuses the active window.
- `hyprctl configerrors && hyprctl reload && hyprctl configerrors` (clean after reload).
- `omarchy plugin list --json` confirms the widget is enabled; the Quickshell log had no errors loading this widget.
- Interactive minimize/restore on a live window remains for manual verification.

## [2.16.0] - 2026-11-06
### Added
- **Full GitHub Wallpaper Collection (`~/Pictures/Wallpapers/walls`)**:
  - Downloaded `JValdivia23/walls` using a shallow, no-tags clone without replacing any existing wallpaper folders. Indexed 1,642 supported static/previewable images, totaling 2.93 GiB of image data, and generated persistent 1536×864 thumbnails for every indexed image at low CPU priority.
  - Prepared the native carousel with 35 shuffled candidates plus the pinned current wallpaper. The indexed library and thumbnails remain outside the dotfiles repository.
- **Aether in Omarchy's Native Theme Menu**:
  - Upgraded the standalone `omarchy-aether` package to `0.2.0-1`. Its theme staging now supplies a normal `preview.png` showing the selected image and its ANSI palette.
  - Staged the generated theme at `~/.config/omarchy/themes/aether/` using a snowy-lake landscape from the downloaded repository. It is discoverable through **Omarchy → Appearance → Theme → Aether**, without opening the optional preview app or replacing the native Theme action.
  - The initial palette validated at 9.38:1 body contrast, at least 4.80:1 text contrast on tested surfaces, and 16 distinct ANSI colors. Tokyo Night was left active; no theme activation was performed during setup.

### Changed
- **Native Background Menu Routing (Universal User Setting)**:
  - Added `core/.config/omarchy-aether/menu.json`, deployed with GNU Stow, to declare `omarchy-aether background` as the desired native Background action.
  - Installed that action into the existing `~/.config/omarchy/extensions/omarchy-menu.jsonc` using `omarchy-aether integrate --yes`. The installer preserved comments/unrelated settings, retained the native row label/icon/aliases, and created a dated `before-aether` backup. The earlier Surface implementation and unrelated unmanaged Stow targets were not changed.
  - With Aether active, **Appearance → Background** uses its cached random subset and applies matching system colors. Other themes use the standard Omarchy selector/setter with their palettes unchanged. No keybinding, bar-plugin replacement, timer, or OpenCode-specific customization was installed.
- **Menu Compatibility Coverage**:
  - Added universal gotcha `14-omarchy-native-menu-overrides.md` for `appearance` vs. the `style` alias and metadata loss in action-only overrides.
  - Verified 43 passing Qt Test results, including the installed native JavaScript menu model, JSONC merge/backups, theme preview generation, static-theme fallback, and protection against a theme changing while the picker is open.

### Verification
- `git -C ~/Pictures/Wallpapers/walls status --short` (clean)
- Confirmed all 1,642 indexed thumbnail paths exist.
- `omarchy theme switcher --print-rows` includes exactly one Aether preview row; the native Theme action remains unchanged.
- `~/Projects/omarchy-aether/bin/test`, `omarchy theme current`, and `hyprctl configerrors`

## [2.14.0] - 2026-11-06
### Changed
- **Copilot Key Context Menu Binding (`core/.config/hypr/bindings-common.lua`)**:
  - Unbound Omarchy's default `SUPER + SHIFT + code:201` root menu shortcut (`{ menu = "root" }`) and rebound `SUPER + SHIFT + code:201` (the hardware chord emitted by the physical Copilot key: `Left Super + Left Shift + F23`) to `hl.dsp.send_shortcut({ mods = "", key = "Menu", window = "activewindow" })`, opening the native right-click context menu in the active window.
  - Resolved XKB keymap gotcha where enabling `altwin:menu_win` replaced `<COMP>` (`code:135`) with `Super_R`, removing `XKB_KEY_Menu` from the active `hl-virtual-keyboard-fcitx5` keymap and causing `hl.dsp.send_shortcut({ key = "Menu" })` to fail with `send_shortcut: key not found`. Kept `kb_options = "omarchy:shift_caps_compose"` and restarted `fcitx5 -r -d`.

### Verification
- `hyprctl reload && hyprctl configerrors`
- `hyprctl eval 'return hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = "Menu", window = "activewindow" }))'` (`ok`)

## [2.13.0] - 2026-11-06
### Added
- **Standalone Omarchy Aether Palette Project (`~/Projects/omarchy-aether`)**:
  - Created and published the separate C++17 / Qt Quick application at [`JValdivia23/omarchy-aether`](https://github.com/JValdivia23/omarchy-aether), with qmake6, an Arch PKGBUILD, launcher integration, headless JSON commands, and an optional bundled agent skill. It keeps source, wallpapers, and personal dotfiles separate.
  - Installed `omarchy-aether 0.1.0-1` as **Aether Palette**, preserving the existing packaged `aether` executable and the earlier Surface-profile implementation.
  - Implemented Matugen extraction in dry-run mode, dark wallpaper-adaptive surfaces/accents, six distinct semantic color families, 16 unique ANSI entries, contrast validation, and bounded perceptual harmonization. Omarchy generates application themes from `colors.toml`; no OpenCode-specific configuration was changed.
  - Implemented the native Quickshell carousel protocol with cached 1536×864 previews, stable unique source aliases, 35-candidate shuffled batches, a pinned current wallpaper, and low-priority preparation after dismissal. No keybinding, menu override, timer, or automatic theme application was installed.
  - Verified 32 passing Qt Test results, including real-QML offscreen interaction, translated/RTL layouts, original-file preservation, cache identity, and native-shell failure handling. Twelve temporary sample wallpapers from `JValdivia23/walls` all passed, with body contrast 9.29–9.45:1, text contrast above 4.80:1 on tested surfaces, and 16 unique ANSI entries each.
- **Universal Aether Dependency (`core/packages.txt`)**:
  - Installed official Arch `matugen 4.2.0-1` through `omarchy pkg add matugen` and tracked it in `core/`, because wallpaper-driven theme generation is a general user feature rather than Surface-specific hardware configuration.
- **Universal Theme/Picker Gotchas**:
  - Added `11-aether-command-name-collision.md` and `12-native-wallpaper-picker-identity.md`, covering the existing Aether package identity, native basename deduplication, stable thumbnail cache keys, and preservation of images from replaceable theme directories.
  - Added `13-makepkg-stale-debug-archives.md` after a release rebuild reused an earlier split-debug archive. Disabled split-debug generation for the release, removed only the project's obsolete generated debug archive, and uninstalled its temporary debug package.

### Changed
- **Tokyo Night Established as the Visual Reference**:
  - Analyzed the user's selected Tokyo Night system palette: body contrast 8.10:1 and 16 unique ANSI entries, versus 9 unique entries in the modified Everforest terminal palette. Preserved Tokyo Night as the active theme throughout development; no compositor configuration, shortcuts, wallpapers, or application-specific settings were changed.

### Verification
- `pacman -Q matugen omarchy-aether aether`
- `~/Projects/omarchy-aether/bin/build` and `~/Projects/omarchy-aether/bin/test`
- `omarchy-aether --version`, `omarchy theme current`, and `hyprctl configerrors`

## [2.12.1] - 2026-11-06
### Fixed
- **OpenCode Sudo Dialog Language (`core/.config/opencode/vendor/opencode-sudo/`)**:
  - Added a local copy of the pinned upstream plugin with English dialogs, notifications, status labels, and server/helper errors to match the current OpenCode terminal interface.
  - Replaced the hard-coded `pt-BR` time formatter with the runtime's default locale. OpenCode 2.2.5's TUI API has no UI-language/translation API, so automatic language synchronization is unavailable.
  - Selected the actual source directory through `{env:HOME}/dotfiles/core/.config/opencode/vendor/opencode-sudo` so file-level Stow links cannot cause OpenCode's entrypoint containment check to omit the plugin.
  - Verified the local plugin is active with server/TUI/RPC components and both running terminal clients successfully reloaded it.
  - Documented upstream provenance, local changes, and update guidance in the plugin's `LOCAL.md`; added universal language and Stow deployment gotchas.

## [2.12.0] - 2026-11-06
### Added
- **OpenCode Sudo Password Cache (`core/.config/opencode/opencode.json`)**:
  - Installed the general-user OpenCode V2 plugin `maakhai/opencode-sudo`, pinned to commit `ec093cffd25472eec08f7097f2f53b62c10dd0cb`, using `opencode plugin add`.
  - Enabled its default masked TUI password prompt and 15-minute in-memory cache (`policy: on`, `ttl: 900`, password validation enabled, audit logging disabled).
  - `/sudo status` shows cache state; `/sudo lock` clears authentication; `/sudo ask` prompts for each command; `/sudo off` disables plugin-managed sudo.
  - Adopted the existing global OpenCode configuration into universal `core/` and linked it with GNU Stow. The pre-install configuration is backed up at `~/.config/opencode/opencode.json.before-sudo`.
  - Verified installation on OpenCode 2.2.5 with `opencode plugin list` and `/api/plugin`, which reports the plugin active with server, TUI, and RPC components.
  - Verified authentication with two successful `sudo id -u` calls (both returned `0`); plugin RPC status confirmed `cached: true`, no pending requests, and no authentication errors.

## [2.11.0] - 2026-11-04
### Added
- **ArtCraft Office & Document Suite (`core/packages.txt`)**:
  - Installed **WordCraft** (`wordcraft-bin` 0.15.1-1): Clean-room word processor alternative to Microsoft Word with `.docx`, `.odt`, `.rtf`, markdown, and PDF conversion, plus headless script execution and MCP server.
  - Installed **GridCraft** (`gridcraft-bin` 0.16.0-1): Clean-room spreadsheet alternative to Microsoft Excel with `.xlsx`/`.csv` conversion, formula calculation engine, headless execution, and MCP server.
  - Installed **DeckCraft** (`deckcraft-bin` 0.15.1-1): Clean-room presentation alternative to Microsoft PowerPoint with `.pptx` support, slide generation, headless rendering, and MCP server.
  - Installed **PdfCraft** (`pdfcraft-bin` 0.18.2-1): Native PDF workbench and Adobe Acrobat alternative with structure inspection, reading-order text extraction, page splitting/merging, redaction auditing, and MCP server.
  - Installed **Storytold Office** (`storytold-office` 1-1): AUR metapackage tying together the ArtCraft office application suite.
  - Installed and verified standalone CLI binaries: [`wordcraft-cli`](file:///usr/bin/wordcraft-cli), [`gridcraft-cli`](file:///usr/bin/gridcraft-cli), [`deckcraft-cli`](file:///usr/bin/deckcraft-cli), and [`pdfcraft-cli`](file:///usr/bin/pdfcraft-cli).
  - Tracked universal packages in `core/packages.txt`.

## [2.10.0] - 2026-11-04
### Changed
- **EdgePad Systemd User Service Bound to Graphical Session (`core/.config/systemd/user/edgepad.service`)**:
  - Bound unit to `graphical-session.target` (`After=graphical-session.target`, `PartOf=graphical-session.target`, `WantedBy=graphical-session.target`) rather than starting under early `default.target`.
  - Added explicit `Environment=OMARCHY_PATH=/usr/share/omarchy` to ensure Omarchy shell IPC commands function unconditionally.
  - Ensures EdgePad daemon inherits the active Wayland session environment (`WAYLAND_DISPLAY`, `HYPRLAND_INSTANCE_SIGNATURE`, `OMARCHY_PATH`).

### Fixed
- **EdgePad Volume & Brightness On-Screen Display (OSD) Pop-up Failure**:
  - Resolved issue where edgepad touchpad edge gestures adjusted volume and brightness levels silently without triggering the native Omarchy Quickshell OSD pop-up overlay.
  - Resolved `jq: parse error: Invalid numeric literal at line 1, column 28` caused by `omarchy-brightness-display` executing `hyprctl` before `HYPRLAND_INSTANCE_SIGNATURE` was accessible.
- **Gotcha Guide (`references/gotchas/08-edgepad-graphical-session-target.md`)**:
  - Documented EdgePad systemd target ordering, environment inheritance nuances, and OSD recovery steps.

## [2.9.0] - 2026-11-04
### Added
- **Omarchy Bar Widget Locking & Super-Drag Safety (`core/.config/omarchy/plugins/jairo.bar/Bar.qml`)**:
  - Cloned the built-in status bar into user plugin space (`jairo.bar`) using Omarchy's official plugin system.
  - Implemented bar locking mechanism respecting `"locked": true` in `shell.json`.
  - Guarded widget dragging behind the Super (`Qt.MetaModifier`) key: when the bar is locked, bare left-click dragging is completely disabled to eliminate accidental widget displacement on laptop touchpads.
  - Guarded widget removal ("poof" deletion) strictly behind `Super + drag`: widgets dragged off the bar can only be deleted if Super is held down, otherwise snapping safely back onto the bar without deletion.
- **Gotcha Guide (`references/gotchas/07-omarchy-bar-accidental-drag-removal.md`)**:
  - Documented accidental widget removal mechanics, distance thresholds, and resolution via `jairo.bar`.

### Fixed
- **Restored Lost CPU Vitals Widget (`core/.config/omarchy/shell.json`)**:
  - Re-added the missing `osesantos.vitals` CPU text monitor to the `left` section of the status bar.

## [2.8.0] - 2026-11-04
### Added
- **`oma-cast` Launcher Plugin for XPS Profile (`profiles/xps`)**:
  - Installed and enabled `typecraft.omacast` shell plugin via `omarchy plugin add https://github.com/typecraft-dev/oma-cast --enable --yes`.
  - Linked `omacast` CLI wrapper into `~/.local/bin/omacast` via `omacast install`.
  - Added safe dynamic loader `pcall(require, "hypr.omacast")` to master Hyprland configuration (`core/.config/hypr/hyprland.lua`).
  - Automated plugin installation, CLI linking, and symlink creation in the XPS profile setup script (`profiles/xps/setup.sh`).

### Changed
- **Rebound `oma-cast` to `Super + Space` (`profiles/xps/.config/hypr/omacast.lua`)**:
  - Rebound `SUPER + SPACE` from the default Omarchy root menu to `omacast launcher` (`hl.dsp.global("omacast:toggle")`), leaving `ALT + SPACE` to Omarchy's default dictation toggle (`omarchy-dictation toggle`).

## [2.7.0] - 2026-11-04
### Added
- **Ani-cli & Ani-cli-mx Core Anime Streaming Utilities (`core/packages.txt`)**:
  - Added `ani-cli` (v5.1-1) to universal core dotfiles packages for terminal anime search and playback via `mpv` and `fzf`.
  - Added `ani-cli-mx` (v3.0.10-1) to universal core dotfiles packages for Spanish/Mexico-oriented anime streaming (JKAnime, AnimeAV1, AniDB, AnimeX sources) with history tracking and auto-next support.
  - Installed both packages from the Arch User Repository (AUR) via `yay`.

## [2.6.0] - 2026-11-04
### Added
- **Rclone Cloud Storage Client for XPS Profile (`profiles/xps/packages.txt`)**: Scoped `rclone` (1.75.2) installation to the `xps` profile packages for Microsoft OneDrive files-on-demand virtual filesystem mounts.
- **Rclone OneDrive Files-on-Demand Systemd User Service (`profiles/xps/.config/systemd/user/onedrive.service`)**: Added background systemd user service in the `xps` profile mounting `onedrive:` to `~/OneDrive` with `--vfs-cache-mode full`, 15GB cache ceiling, 24h retention, and `fusermount3 -u -z` lazy unmount. Symlinked into `~/.config/systemd/user/onedrive.service`.
- **Microsoft 365 Drive Selection Gotcha Guide (`profiles/xps/gotchas/02-rclone-onedrive-business-drive-selection.md`)**: Documented SharePoint `PersonalCacheLibrary` vs primary document `OneDrive` drive selection quirk for institutional/business accounts.

### Fixed
- **OneDrive Root Directory Resolution (`~/.config/rclone/rclone.conf`)**: Corrected `drive_id` to point to the actual OneDrive document library rather than the default `PersonalCacheLibrary` (`WebPartCache`), exposing the user's full 416GB cloud document directory in `~/OneDrive`.

## [2.5.0] - 2026-10-31
### Added
- **EdgePad Core Touchpad Edge Gesture Daemon (`core/.config/edgepad/edgepad.toml`)**: Integrated `assembledev/edgepad` into core dotfiles, enabling continuous edge sliders and tap actions across laptops:
  - **Right Edge Slider**: Master Volume control (+/- 2% steps via `omarchy-audio-output-volume +2`/`-2` with native Omarchy OSD overlay).
  - **Right Edge Tap**: Toggle Audio Mute (`omarchy-audio-output-volume mute-toggle`).
  - **Left Edge Slider**: Display Brightness (+/- 5% steps via `omarchy-brightness-display +5%`/`5%-` with native Omarchy OSD overlay).
  - **Top & Bottom Edges**: Kept as passthrough (media gestures disabled) to prevent accidental triggers while navigating near edges.
- **EdgePad Systemd User Service (`core/.config/systemd/user/edgepad.service`)**: Created background user service that starts `edgepad daemon` on session login with minimal resource usage (~788 KB RAM, 0% idle CPU).
- **EdgePad Binary & Installer Automation (`install.sh`)**: Added automatic GitHub release binary downloader to `core/.local/bin/edgepad` and automated systemd user service enablement.
- **Touchpad Uaccess & Uinput Kernel Module Setup (`/etc/udev/rules.d/70-edgepad.rules` & `/etc/modules-load.d/uinput.conf`)**: Configured systemd-logind `uaccess` ACLs for `ID_INPUT_TOUCHPAD` devices and `/dev/uinput`, and configured `uinput` kernel module autoloading on boot.
- **Gotcha Guide (`references/gotchas/06-edgepad-uaccess-uinput.md`)**: Documented evdev uaccess ACL permissions, uinput module loading requirements, and `edgepad doctor` troubleshooting.

## [2.4.3] - 2026-10-31
### Added
- **`clinfo` diagnostic tool**: Installed via `pkexec pacman -S --needed clinfo` (`omarchy pkg add` needs an interactive sudo prompt, which doesn't work from a background shell). Used to query GPU compute units. It currently reports 0 OpenCL platforms because no ICD runtime (`intel-compute-runtime`) is installed. Not yet added to `core/packages.txt`.

## [2.4.2] - 2026-10-31
### Added
- **Omastorm Live Radar Shell Plugin for XPS Profile (`profiles/xps/setup.sh`)**: Added automated installation and enablement of `omastorm` (`com.omastorm.radar` from `https://github.com/wesleygrimes/omastorm.git`) in `profiles/xps/setup.sh`, providing real-time weather radar widgets and popovers in the status bar for the XPS profile.

## [2.4.1] - 2026-10-31
### Fixed
- **Restored Omarchy Status Bar Clock (`~/.config/omarchy/shell.json` & `core/.config/omarchy/shell.json`)**: Re-enabled `omarchy.clock` in the center section of the Quickshell status bar (`format = "dddd HH:mm"`, `formatAlt = "d MMMM 'W'ww yyyy"`, `verticalFormat = "HH\n—\nmm"`) after it was accidentally torn off the bar via drag-and-drop gesture. Synced active settings to core dotfiles.
- **Omarchy Vitals Sensors Panel & Suspend/Resume Crash Fix (`core/.config/omarchy/plugins/osesantos.vitals/`)**:
  - Replaced dynamic sensor model binding with static layout in `SensorsSource.qml` to prevent `quickshell` SIGSEGV in `QQmlInfo::~QQmlInfo` during suspend/resume cycles.
  - Redesigned `SensorsPanel.qml` into a scrolling list grouped by hardware chip with compact rows and thin temperature meters.
  - Updated `enumerate-sensors` script to sort naturally (e.g. `temp2` before `temp10`) and provide distinct labels for unlabelled sensors.

## [2.4.0] - 2026-10-31
### Added
- **Yazi Terminal File Manager in Core Dotfiles (`core/packages.txt`)**: Added `yazi` and `7zip` (for archive extraction and previews) to universal baseline packages in `core/packages.txt`. Installed on system via `pkexec pacman -S --needed yazi 7zip`.
- **Yazi Configuration (`core/.config/yazi/yazi.toml`)**: Created core Yazi configuration with 1:3:5 pane ratio, size linemode, directory-first sorting, preview settings, and editor integration using `omarchy-launch-editor --inline` and `xdg-open`. Symlinked to `~/.config/yazi/yazi.toml`.
- **Yazi Fish Shell Integration (`core/.config/fish/config.fish`)**: Added standard `y` shell wrapper function that launches `yazi` with `--cwd-file` and changes the active directory (`cd`) upon exit.
- **Yazi Desktop Launcher (`core/.local/share/applications/yazi.desktop`)**: Created desktop entry executing `omarchy-launch-tui yazi %u` with `inode/directory` MIME handling so Yazi appears in the Omarchy menu and application launcher. Symlinked to `~/.local/share/applications/yazi.desktop`.

### Fixed
- **Yazi 26+ Rule Syntax (`core/.config/yazi/yazi.toml`)**: Updated opener rules to use `[open.prepend_rules]` with valid `mime` and `url` matchers, replacing legacy `name = "*"` which caused strict schema validation parse errors on newer Yazi versions.

## [2.3.1] - 2026-10-29
### Added
- **Fullscreen Idle Inhibit Window Rule (`core/.config/hypr/hyprland.lua`)**: Added universal `o.window(".*", { idle_inhibit = "fullscreen" })` to inhibit idle, screensaver (150s), and DPMS screen sleep (300s) during fullscreen video playback (YouTube, media players, streaming services, games). Resolves an Omarchy upstream gap where `xdg-desktop-portal-gtk` fails to forward portal inhibit requests due to a missing `org.freedesktop.ScreenSaver` D-Bus provider. Documented in gotcha `05-omarchy-idle-inhibition-fullscreen.md`.

## [2.3.0] - 2026-10-29
### Removed
- **Unused `codex` Tool from `mise` (`core/.config/mise/config.toml`)**: Removed uninstalled `codex = "latest"` entry to eliminate 3-second GitHub version check timeouts and warnings during shell/agent initialization.

### Added
- **Ultra-Dark Everforest Theme Overlay for Dell XPS 13 (`profiles/xps/.config/omarchy/themes/everforest/colors.toml`)**: Added an Everforest palette overlay with high-contrast ultra-dark background (`#141719` vs stock `#2d353b`) calibrated specifically for the XPS 13 display, deepening terminal, bar, and application background surfaces while preserving original Everforest accents.
- **SideQuest Cross-Device Adaptation (`~/Projects/sidequest` & `profiles/xps/`)**:
  - Cloned `JValdivia23/sidequest` into `~/Projects/sidequest`.
  - Updated `is_touchscreen()` / `open_touchscreen()` in `lib/touch_mouse.py` to detect direct I2C HID touchscreens via kernel `INPUT_PROP_DIRECT` (`properties & 0x2`) in addition to `"touchscreen"` device name matching, enabling support for the XPS 13 (`LXST2024:00 1FD2:5010`) alongside Surface (`iptsd`).
  - Updated `recipes/dark-wanderer.sh` to dynamically apply `${DETECTED_RES_X}` and `${DETECTED_RES_Y}` (`2560x1600` on XPS, `3000x2000` on Surface) in `d2gl.ini`.
  - Configured `/etc/udev/rules.d/70-touchscreen-uaccess.rules` (`ENV{ID_INPUT_TOUCHSCREEN}=="1", TAG+="uaccess"`) and added idempotent setup to `profiles/xps/setup.sh` so the active seat user can open and grab `/dev/input/event5` without adding the user to the global `input` group.
  - Added automatic `.nomedia` creation in `$GAMES_ROOT/.nomedia` (`~/Games/.nomedia`) and `~/.minetest/.nomedia` in `install.sh` and `recipes/voxel-world.sh` so `localsearch-extractor-3` skips indexing internal game assets (preventing `libextract-mediainfo.so` crashes on `.mo3` tracker module audio files).
  - Updated `recipes/lawn-defense.sh` to detect when a pre-bundled `pvz-portable` binary inside `lawn-defense.enc` requires a higher CPU ISA level (`x86-64-v4` AVX-512 from Ice Lake / CachyOS) than the host CPU (`x86-64-v3` on Intel Wildcat Lake) and automatically recompile `pvz-portable` natively from source.
  - Installed SideQuest build and runtime prerequisites (`flatpak`, `clang`, `lld`, `cmake`, `ninja`, `python-pillow`, `luanti`) and provisioned all 6 catalog games.
- **Zen Profile Sync (`zen-sync`)**: Cloned `JValdivia23/zen-sync` to `~/zen-sync`, symlinked `~/.local/bin/zen-sync`, and restored encrypted Zen profile (workspaces, tabs, logins, extensions, and bookmarks) into `~/.config/zen`.
- **Zen Browser (`zen-browser-bin`)**: Installed official Omarchy package `zen-browser-bin` and added to `core/packages.txt`.
- **Dell XPS 13 (`xps`) Hardware Profile (`profiles/xps/`)**:
  - Created `profiles/xps/.config/hypr/monitors.lua` (`2560x1600@120Hz` at `scale = 1.25`, expanding viewport to `2048x1280`, plus `"auto"` fallback for external monitors).
  - Created `profiles/xps/.config/foot/foot.ini` (`font = JetBrainsMono Nerd Font:size=13`) to achieve the exact physical readability of the initial 2.0x setup.
  - Created `profiles/xps/.config/omarchy/shell.toml` (`[font] base-size = 13`) to scale Quickshell top bar and widgets strictly for XPS hardware.
  - Created `profiles/xps/.config/hypr/input.lua` (`natural_scroll = true`, `tap_to_click = true`, `clickfinger_behavior = true`, `scroll_factor = 0.4`, `drag_3fg = 0`, and 3/4-finger workspace/fullscreen/close gestures).
  - Created `profiles/xps/gotchas/01-xps-13-display-and-input.md` and `profiles/xps/gotchas/README.md` to store XPS-specific hardware progress and gotchas inside `profiles/xps/gotchas/`.
  - Updated `install.sh` and `init-skill.sh` to auto-detect Dell XPS hardware (`xps` profile).
- **Interactive Window Resize Mode (`SUPER + R`)**:
  - Ported the `resize` submap from `hyprland-dots` into `core/.config/hypr/bindings-common.lua` (supports Arrow keys, HJKL, `=` 50/50 split reset, and mouse/touch drag for tiled and floating windows).
- **Custom Webapp Icon & Desktop Database Sync**:
  - Ported XDG icon linking (`hicolor`, `pixmaps`, `gtk-update-icon-cache`) and `update-desktop-database` from `hyprland-dots` into `install.sh`.

### Changed
- **Dell XPS 13 Display & Font Scaling Calibrated to 1.25 (`profiles/xps/`)**: Updated `profiles/xps/.config/hypr/monitors.lua` to `scale = 1.25`, expanding logical resolution to an exact integer-grid `2048x1280`. Configured system interface font to `13` (`Adwaita Sans 13` in GTK and `base-size = 13` in `profiles/xps/.config/omarchy/shell.toml`) and calibrated foot terminal font to `JetBrainsMono Nerd Font:size=13` strictly in `profiles/xps/` without altering core dotfiles.
- **Default Web Browser Set to Zen (`zen.desktop`)**: Switched default web browser and XDG MIME handlers (`text/html`, `http`, `https`, `about`, `unknown`) from Chromium to Zen Browser using `omarchy default browser zen`. Configured Firefox Wayland support in `~/.config/environment.d/omarchy-firefox-wayland.conf`.
- **Isolated Surface & Aether Dynamic Theme Components into `profiles/surface/`**:
  - Moved Aether dynamic theme files (`themes/aether`, `hooks/theme-set.d/aether-dynamic.sh`, `extensions/omarchy-menu.jsonc`, `omarchy-aether-cycler.{service,timer}`, `.local/bin/omarchy` wrapper, `omarchy-precache-fast`, and `omarchy-theme-*` scripts) plus `jmvp.power`, `jmvp.background`, `foot/foot.ini`, `defaults/agent`, `lichess`, `mac-key-helper`, and `Andahuaylas*.jpg` from `core/` into `profiles/surface/`.
  - Moved `matugen` from `core/packages.txt` to `profiles/surface/packages.txt`.
- **Updated `core/.config/omarchy/shell.json` to Omarchy 4.5 Schema**:
  - Preserved `osesantos.vitals` (`cpu`, `memory`, `sensors`) in the top-left bar while adopting Omarchy 4.5's bottom `dock`, `centerBegin`/`centerEnd` (`omarchy.elsewhen`), and stock `omarchy.power` / `omarchy.background`.

### Fixed
- **Preserved `omarchy:shift_caps_compose` in `hypr-toggle-altwin`**:
  - Updated `core/.local/bin/hypr-toggle-altwin` so toggling `altwin:swap_lalt_lwin` retains Omarchy's `omarchy:shift_caps_compose` XKB option.
- **Polkit (`pkexec`) Fallback in `install.sh`**:
  - Added automatic `pkexec` fallback in `install_packages_list` when `install.sh` runs without an interactive TTY.

## [2.2.18] - 2026-09-15
### Removed
- **Waypaper & Unused Dependencies Purged**:
  - Uninstalled `waypaper` from AUR and removed 17 unused/orphaned Python runtime and build packages (`python-screeninfo`, `python-imageio`, `python-imageio-ffmpeg`, `python-numpy`, `python-pillow`, `python-setuptools`, `python-platformdirs`, `python-wheel`, `python-build`, `python-installer`, `python-pyproject-hooks`, `python-jaraco.*`, `python-autocommand`, `python-more-itertools`), freeing ~60 MB.
  - Purged obsolete `core/.config/waypaper/` directory and unlinked `~/.config/waypaper`.
  - Deleted legacy dummy stub script `core/.local/bin/hyprpaper` and unlinked `~/.local/bin/hyprpaper`.
  - Removed `waypaper` entry from `core/packages.txt`.

### Changed
- **Synchronized Documentation & Tooling Prompts**:
  - Updated `core/.local/bin/omarchy-sync-wallpapers` completion hint to reference `ALT + SPACE` instead of `waypaper`.
  - Updated `references/keybindings.md` documentation for `ALT + Space` to describe the native Omarchy Quickshell carousel and dynamic palette setter.

## [2.2.17] - 2026-09-13
### Added
- **macOS-Style Text Selection & Deletion Keybindings (`bindings-common.lua`)**:
  - Bound `SUPER + SHIFT + LEFT` / `RIGHT` to instant line selection (`SHIFT + Home` / `SHIFT + End`).
  - Bound `SUPER + SHIFT + UP` / `DOWN` to document selection (`CTRL + SHIFT + Home` / `CTRL + SHIFT + End`).
  - Bound `ALT + Delete` to forward word deletion (`CTRL + Delete`).
  - Bound `SUPER + Delete` to forward line deletion (`CTRL + K` in terminal, `SHIFT + End + BackSpace` in GUI).
- **Surface Book 3 Hardware Utility Scripts (`profiles/surface/.local/bin/`)**:
  - Created `surface-rotate`: Instant display rotation utility using `jq` to cycle `eDP-1` transform (0° -> 90° -> 270° -> 0°).
  - Created `surface-detach`: Tablet latch release helper invoking `surface dtx request` with desktop notification feedback.

### Changed
- **Resolved Window Swap vs macOS Text Selection Conflict**:
  - Unbound default `SUPER + SHIFT + ARROWS` from window swapping, eliminating accidental window tile reordering when selecting text.
  - Rebound window swapping to `CTRL + SHIFT + ARROWS` (naturally complementing `CTRL + ARROWS` for window focus navigation).
- **Cleaned Surface Profile Keybindings (`bindings-profile.lua`)**:
  - Replaced inline subshell and Python string escaping for `SUPER + D` and `SUPER + R` with direct calls to `surface-detach` and `surface-rotate`.

## [2.2.16] - 2026-09-13
### Fixed
- **Foot Terminal Missing Theme Resolution (`theme/foot.ini`)**:
  - Isolated root cause of `error: foot: foot.ini:3: [main].include: ~/.local/state/omarchy/current/theme/foot.ini: failed to open: No such file or directory`.
  - Upstream `omarchy-theme-set` copies user themes with `cp -r` without dereferencing (`-L`). When `~/.config/omarchy/themes/aether/colors.toml` was managed as a GNU Stow relative symlink (`../../../../dotfiles/...`), `cp -r` copied it into `~/.local/state/omarchy/current/next-theme/` (5 directory levels deep instead of 4), pointing to non-existent `~/.local/dotfiles/...`.
  - Because `colors.toml` was a broken link in `next-theme`, `omarchy-theme-set-templates` skipped compiling dynamic templates, leaving `foot.ini`, `alacritty.toml`, and other terminal configs missing.
  - Renamed `core/.config/omarchy/themes/aether/colors.toml` to `colors.toml.seed` in dotfiles, untracked runtime `colors.toml` from GNU Stow, and restored atomic `mv "$TMP_TOML" "$THEME_DIR/colors.toml"` in `omarchy-theme-dynamic-update` to guarantee `colors.toml` is always a regular file.
  - Added post-install step in `install.sh` to seed `colors.toml` as a regular file and ensure `foot.ini` is compiled.
  - Re-compiled active theme templates, verifying `foot --check-config` exits cleanly with zero errors.

## [2.2.15] - 2026-09-13
### Added
- **GitHub Wallpaper Library & Fast Sync Tooling**:
  - Forked full 3.3 GB wallpaper library (`1,500+` curated images across abstract, anime, calm, gruvbox, nature, stalenhag, etc.) to GitHub profile at [`JValdivia23/walls`](https://github.com/JValdivia23/walls).
  - Tracked default personalized wallpapers ([`Andahuaylas_16x9.jpg`](core/Pictures/Wallpapers/Andahuaylas_16x9.jpg), [`Andahuaylas.jpg`](core/Pictures/Wallpapers/Andahuaylas.jpg)) directly inside `core/Pictures/Wallpapers/` so that fresh installations immediately boot with the active default wallpaper without waiting for large downloads.
  - Added [`core/.local/bin/omarchy-sync-wallpapers`](core/.local/bin/omarchy-sync-wallpapers) utility: performs high-speed shallow clone (`--depth 1`) from `JValdivia23/walls` (with automatic fallback to upstream `dharmx/walls`), with idempotency, update support, and non-destructive conflict detection.
  - Integrated wallpaper status check into `install.sh` post-install and completion summaries.

### Fixed
- **Fresh Installation & Package Resolution Hardening**:
  - Rewrote `install_packages_list` in [`install.sh`](install.sh) to query `pacman -Si` for each package: official Arch/Omarchy repository packages install via `omarchy pkg add` / `pacman -S`, while AUR packages (`waypaper`, `brave-origin-bin`, `surface-dtx-daemon-bin`, `surface-control-bin`) route cleanly through `omarchy pkg aur add` or `yay -S`, preventing package manager abortions on fresh systems.
  - Added `python` to [`core/packages.txt`](core/packages.txt) to guarantee `init-skill.sh` and Hyprland display rotation utilities run out-of-the-box on minimal Arch base installs.
  - Hardened GPG key retrieval in [`profiles/surface/pre-install.sh`](profiles/surface/pre-install.sh) with `--connect-timeout 10 --retry 3`.
  - Added `sudo limine-update || true` in [`profiles/surface/setup.sh`](profiles/surface/setup.sh) so that `/etc/limine-entry-tool.d/zz-surface-kernel.conf` takes effect immediately on new installations before the initial reboot.
  - Added `pre-install.sh` to Stow ignore flags, directory sanitizers, and conflict checkers across `install.sh`.
  - Fixed `omarchy-theme-dynamic-update` to update `colors.toml` in-place (`cat > ... && rm`) rather than replacing the inode with `mv`, preserving the GNU Stow symlink back to the dotfiles repository.
  - Guaranteed `~/.bashrc` exists before checking or appending the interactive Fish auto-launch guard.
  - **Hyprland Inotify & Symlink Preservation**: Fixed `check_and_backup_path` in `install.sh` to preserve existing relative Stow symlinks. Previously, removing valid symlinks during conflict scanning caused Hyprland's inotify watcher to attempt parsing during the millisecond `hyprland.lua` was unlinked, triggering a transient `cannot open /home/jmvp/.config/hypr/hyprland.lua: No such file or directory` error.
  - **Automated Hyprland Post-Install Reload**: Added automatic `hyprctl reload` during post-install step when Hyprland is active.
  - **Limine Bootloader Idempotency**: Configured `profiles/surface/setup.sh` to verify existing `zz-surface-kernel.conf` before invoking `sudo`, preventing unnecessary password prompt stalls during non-interactive runs.

## [2.2.14] - 2026-09-13
### Added
- **Surface Profile Pre-Install Hook (`profiles/surface/pre-install.sh`)**:
  - Automatically imports and locally signs the Linux-Surface GPG repository key (`56C464BAAC421453`).
  - Idempotently adds `[linux-surface]` repository block to `/etc/pacman.conf` and refreshes databases (`pacman -Sy`), ensuring Surface kernel and drivers resolve seamlessly during fresh installs.
- **Surface Profile Packages Expansion**:
  - Added `linux-surface`, `linux-surface-headers`, `surface-control-bin`, and `fcitx5` Wayland virtual keyboard suite (`fcitx5`, `fcitx5-gtk`, `fcitx5-qt`) to `profiles/surface/packages.txt`.
- **Core Packages & Tooling Expansion**:
  - Added `matugen` (M3 palette extraction), `waypaper`, `jq`, `mise-bin`, and `brave-origin-bin` to `core/packages.txt`.
- **Omarchy Shell & Plugins Version Tracking**:
  - Tracked Omarchy status bar layout [`core/.config/omarchy/shell.json`](core/.config/omarchy/shell.json) including telemetry widgets, custom clock, and panel configuration.
  - Tracked custom plugins [`jmvp.power`](core/.config/omarchy/plugins/jmvp.power/) and [`osesantos.vitals`](core/.config/omarchy/plugins/osesantos.vitals/) with wallpaper-adaptive foreground charts.
  - Tracked default coding agent [`core/.config/omarchy/defaults/agent`](core/.config/omarchy/defaults/agent) (`agy`).
  - Tracked initial dynamic theme definition [`core/.config/omarchy/themes/aether/colors.toml`](core/.config/omarchy/themes/aether/colors.toml) and hook [`core/.config/omarchy/hooks/theme-set.d/aether-dynamic.sh`](core/.config/omarchy/hooks/theme-set.d/aether-dynamic.sh).
  - Tracked tool version definitions in [`core/.config/mise/config.toml`](core/.config/mise/config.toml).
- **WebApps, Desktop Launchers & Icons Tracking**:
  - Tracked FreeDesktop application entries in `core/.local/share/applications/` (`YouTube.desktop`, `AllAnime.desktop`, `Hanime.desktop`, `PH.desktop`, `XH.desktop`, `org.lichess.mobile.desktop`) with spec-compliant quoting.
  - Tracked application icons in `core/.local/share/applications/icons/` and `core/.local/share/icons/hicolor/256x256/apps/lichess.png`.
  - Added portable wrappers in `core/.local/bin/` (`lichess`, `xh-launch`, `omarchy-precache-fast`).
- **Automated User Timers & Fish Shell Guard**:
  - Added post-install step to `install.sh` reloading user systemd daemon and enabling `omarchy-aether-cycler.timer`.
  - Added post-install step to `install.sh` ensuring interactive Fish auto-launch guard is appended to `~/.bashrc`.

### Fixed
- **Path Portability Hardening**:
  - Replaced all hardcoded `/home/jmvp/` paths across `bindings-common.lua`, `omarchy-menu.jsonc`, `Background.qml`, `omarchy-theme-bg-set`, `omarchy-theme-dynamic-update`, `omarchy-theme-hourly-cycle`, `omarchy`, and `waypaper/config.ini` with dynamic `$HOME` resolution.
- **GNU Stow Conflict Resolution**:
  - Updated `check_and_backup_path` in `install.sh` to automatically clean up pre-existing manual absolute symlinks pointing into `$DOTFILES_DIR` before running Stow, eliminating "existing target is not owned by stow" conflicts.

## [2.2.13] - 2026-09-13
### Added
- **Surface Kernel Limine Boot Priority Drop-In**:
  - Configured `/etc/limine-entry-tool.d/zz-surface-kernel.conf` to set `BOOT_ORDER="linux-surface*, *, *fallback, Snapshots"`, making `linux-surface` the default boot option upon reboot.
  - Preserved stock Arch `linux` as a secondary fallback entry beneath `linux-surface`.
  - Added modular gotcha [`profiles/surface/gotchas/09-surface-kernel-limine-boot-default.md`](../profiles/surface/gotchas/09-surface-kernel-limine-boot-default.md) and linked it in [`references/gotchas/INDEX.md`](gotchas/INDEX.md).
  - Integrated Limine drop-in creation into `profiles/surface/setup.sh` for reproducible setup across installations.

## [2.2.12] - 2026-09-12
### Fixed
- **Surface Book 3 USB-C Charging Deadlock & Power Delivery Flapping**:
  - Diagnosed USB-C port failure triggered after disconnecting an alternate-mode display accessory (XREAL Air 2 Pro) that threw continuous xHCI bandwidth allocation errors (`-28`).
  - Identified base Power Delivery PHY controller deadlock causing 0V detection ($R_d$ pull-down failure on CC lines), resolved via DTX clipboard detachment hardware cold reboot.
  - Isolated secondary ~350ms power negotiation flapping loop on Apple 61W USB-C adapter (Model A1718): identified missing 15V rail and 3.0A Over-Current Protection (OCP) trip when attempting to fast-charge dual depleted batteries (`BAT1` and `BAT2` < 20%) while system is active (~65W–75W peak load).
  - Documented root causes, sleep/suspend charge bypass, and hardware requirements in [`profiles/surface/gotchas/08-surface-book-usb-c-charging-quirks.md`](../profiles/surface/gotchas/08-surface-book-usb-c-charging-quirks.md).

## [2.2.11] - 2026-09-12
### Added
- **Lichess Client Local Build & Desktop Integration**:
  - Forked official Flutter client (`lichess-org/mobile`) to GitHub user account (`JValdivia23/mobile`) and cloned into `~/Work/lichess-mobile`.
  - Installed build toolchain prerequisites: `cmake` and `ninja` via `pacman`, and `flutter` (v3.47.3 matching repo constraints) via `mise`.
  - Initialized dependencies and executed code generation (`dart run build_runner build`).
  - Compiled native Linux release bundle (`build/linux/x64/release/bundle/lichess_mobile`).
  - Configured production endpoints: set default hosts to `lichess.org` and `socket.lichess.org` in `lib/src/constants.dart` (resolving offline status caused by upstream dev default `lichess.dev`).
  - Added native Linux audio fallback in `lib/src/model/common/service/sound_service.dart` using PipeWire (`pw-play`) and PulseAudio (`paplay`), enabling low-latency sound effects on Linux desktop (upstream `sound_effect` plugin only supports Android and iOS; submitted upstream as PR [#3670](https://github.com/lichess-org/mobile/pull/3670)).
  - Created wrapper executable in `~/.local/bin/lichess` and registered FreeDesktop launcher in `~/.local/share/applications/org.lichess.mobile.desktop` with high-resolution Lichess icon.

## [2.2.10] - 2026-09-12
### Fixed
- **Vibrant Subject Color Extraction Over Dark Background Shadows**: Resolved issue where wallpapers featuring vivid focal subjects against large dark or night backgrounds (such as `a_car_on_fire_at_night.jpg`) extracted cold cyan/blue colors. Matugen's `--source-color-index 0` was hardcoded to pick the largest pixel cluster, which was the dark night sky shadow (`#0a191c`) rather than the blazing fire (`#e52c2a`).
- **Saturation-Aware Preference**: Updated `omarchy-theme-extract-palette` to use `--prefer saturation`, ensuring Material You selects the rich, eye-catching subject of the image (fire reds/oranges, flower pinks, sunset ambers) rather than background noise.

## [2.2.9] - 2026-09-12
### Fixed
- **Hourly Carousel Pool Shuffle & Oneshot Systemd Lifecycle**: Resolved bug where wallpapers in the `ALT + SPACE` carousel never refreshed and showed the same figures from the previous day. Because `omarchy-aether-cycler.service` is a `Type=oneshot` systemd service, background jobs spawned with `&` inside the script were immediately killed by systemd cgroup cleanup before completing.
- **Synchronous Service Execution**: Updated `omarchy-theme-hourly-cycle` to execute `omarchy-theme-shuffle-backgrounds` and `omarchy-theme-dynamic-update` synchronously in foreground so systemd waits for the complete shuffle and recolor (~10s).
- **Theme Background Accumulation Fix**: Prevented `omarchy-theme-dynamic-update` from endlessly accumulating past wallpapers in `~/.config/omarchy/themes/aether/backgrounds/`. Cleared stale symlinks so `ALT + SPACE` displays only the active wallpaper and the fresh 35 shuffled pool figures.
- **Increased Carousel Pool**: Bumped random wallpaper pool in `omarchy-theme-shuffle-backgrounds` from 24 to 35 pictures.

## [2.2.8] - 2026-09-11
### Fixed
- **Dynamic Theme Color Switching Across Desktop Menus & Shortcuts**: Resolved root-cause issue where choosing wallpapers via Omarchy menu (`SUPER + SPACE` -> Background), native Quickshell carousel (`ALT + SPACE`), or desktop double-click executed stock `/usr/bin/omarchy-theme-bg-set` due to Omarchy's system-first PATH precedence in non-interactive subshells.
- **Explicit Executable Dispatch**:
  - Updated `ALT + SPACE` in `core/.config/hypr/bindings-common.lua` to invoke `/home/jmvp/.local/bin/omarchy-theme-bg-set` directly.
  - Overrode `style.background` in `~/.config/omarchy/extensions/omarchy-menu.jsonc` (tracked in `core/.config/omarchy/extensions/`) to call `/home/jmvp/.local/bin/omarchy-theme-bg-set`.
  - Cloned `omarchy.background` to `jmvp.background` via `omarchy plugin clone` and patched `Background.qml` to invoke the custom setter.
  - Added Omarchy CLI wrapper in `core/.local/bin/omarchy` intercepting `theme bg set` commands.
- **Process Decoupling & Non-Blocking Response**: Hardened `omarchy-theme-bg-set` with `nohup ... &` and user-state logging (`~/.local/state/omarchy/dynamic-theme.log`), decoupling background palette extraction (~1.9s) and theme staging (~4s) from the caller so wallpaper switching and picker modal close remain instant (< 10ms).
- **Environment PATH Hardening**: Configured `~/.config/environment.d/10-user-bin.conf` and updated `~/.bashrc` to prepend `~/.local/bin` ahead of system directories.

## [2.2.7] - 2026-09-11
### Added
- **All-Native Quickshell Wallpaper Picker**: Eliminated external Waypaper GUI overhead and integrated directly with Omarchy's native Quickshell carousel. Bound `ALT + SPACE` directly to the native background switcher (`omarchy-theme-bg-switcher`).
- **Shuffled Wallpaper Pool & Instant Pre-Caching**: Implemented `omarchy-theme-shuffle-backgrounds` in `core/.local/bin/` to randomly sample 35 diverse wallpapers from the 1,600+ collection into `~/.config/omarchy/backgrounds/aether/`. Pre-cached thumbnails reduce picker open latency to under 40ms.
- **Hourly Dynamic Wallpaper & Palette Cycler**: Created systemd user timer and service (`omarchy-aether-cycler.timer` / `.service`) running hourly. When `aether` theme is active, it automatically selects a fresh wallpaper from the 1,600+ collection, smoothly crossfades the desktop, extracts Material You M3 colors via `matugen`, live-recolors terminals and Quickshell, and rotates the carousel pool. Skips completely when any static theme is active.
- **Background Low-Priority Thumbnail Pre-Cacher**: Deployed `omarchy-theme-precache-all-wallpapers` in the background with `nice -n 19` to progressively generate thumbnails for all 1,647 wallpapers.

## [2.2.6] - 2026-09-11
### Fixed

- **Omarchy Vitals Status Bar Color Alignment (`osesantos.vitals`)**: Fixed color mismatch between Vitals widgets and native Omarchy bar widgets. Replaced static `bar.foreground` with dynamic `bar.barForeground` across `charts/*.qml` (`Text`, `Mini`, `Line`, `Bars`, `Pie`, `Fill`, `Speed`), allowing Vitals to inherit the exact wallpaper-adaptive contrast foreground (`transparentForeground`) and smooth color transition animations used by all other icons on the bar.

## [2.2.5] - 2026-09-11
### Added
- **Dynamic Material You Theme (`aether`)**: Created dedicated dynamic theme in `~/.config/omarchy/themes/aether/` powered by `matugen` (Material Design 3 tonal-spot palette extraction).
- **Theme-Aware Wallpaper Setter (`omarchy-theme-bg-set`)**: Added unified wrapper in `~/.local/bin/omarchy-theme-bg-set` (tracked in `~/dotfiles/core/.local/bin/`). When theme is `aether`, wallpaper changes dynamically extract colors and live-recolor Omarchy Quickshell, Foot terminals (via OSC escape codes), Hyprland window borders, btop, and desktop apps. When any static theme is active (Catppuccin, Tokyo Night, etc.), wallpaper changes keep theme colors 100% stable.
- **Waypaper GUI & Shortcut (`ALT + Space`)**: Installed `waypaper` from AUR and configured `~/.config/waypaper/config.ini` with `post_command = omarchy-theme-bg-set "$wallpaper"`. Bound `ALT + Space` in `core/.config/hypr/bindings-common.lua` and added centered floating window rule (`65% x 75%`) in `core/.config/hypr/hyprland.lua`.
- **Complete Wallpaper Collection**: Synced full 3.47 GB `dharmx-walls` library from laptop `cachyos-cu` (`10.0.0.8`) into `~/Pictures/Wallpapers/` alongside local high-res `Aether` (2K–8K dark/light) collection.

## [2.2.4] - 2026-09-11
### Added

- **Omarchy Vitals Status Bar Plugin (`osesantos.vitals`)**: Installed verified community plugin from `https://github.com/osesantos/omarchy-vitals.git` into `~/.config/omarchy/plugins/osesantos.vitals`.
- **System Telemetry Widgets on Status Bar**: Configured three modular Vitals entries in the `left` section of `~/.config/omarchy/shell.json` after Workspaces:
  - **CPU**: `module: "cpu"`, `widget: "text"` (`󰻠` usage %)
  - **RAM**: `module: "memory"`, `widget: "text"` (`󰍛` usage %)
  - **Temperature**: `module: "sensors"`, `widget: "text"` (`󰔏` package temp in °C from hwmon coretemp)

## [2.2.3] - 2026-09-11
### Changed
- **Migrated to `omarchy-dev` Channel**: Upgraded Omarchy from `omarchy 4.0.3-1` to `omarchy-dev 4.0.0.r1832.g23dab9e-1` and `omarchy-settings-dev` (tracking the upstream `quattro` development branch tip).
- **Default Coding Agent Switched to Antigravity (`agy`)**: Executed Omarchy migration `1786719479.sh`, automatically transitioning default coding agent from legacy `gemini` to Google Antigravity (`agy` 1.2.1) in `~/.config/omarchy/defaults/agent`. Linked Omarchy skills to `~/.gemini/config/skills/` (`omarchy`, `diagnose-crash`), and purged dead Gemini CLI wrapper. Verified `omarchy-agent` launches `agy --dangerously-skip-permissions`.

## [2.2.2] - 2026-09-11
### Added
- **CachyOS-Style Terminal Autosuggestions**: Installed and configured `fish` and `omarchy-fish` (`omarchy/omarchy-fish`). Added Fish shell configuration in `core/.config/fish/config.fish` with `fish_default_key_bindings` (enabling standard emacs line navigation and CachyOS-style autosuggestion completion with `Right Arrow` and `Ctrl+F`), muted gray suggestions (`fish_color_autosuggestion`), Starship prompt, and user `~/.local/bin` PATH integration.
- **Foot Shell Configuration**: Configured `shell=/usr/bin/fish` in `core/.config/foot/foot.ini` so Foot terminal launches Fish directly without intermediate wrapper overhead.
- **Interactive Bash Auto-Launch Guard**: Configured a non-destructive auto-launch guard in `~/.bashrc` that transitions interactive user shells into Fish while preserving standard Bash for scripts, cron, and `-c` one-liners.
- **Universal Gotcha 04**: Authored [`04-omarchy-fish-quattro-integration.md`](gotchas/04-omarchy-fish-quattro-integration.md) documenting Omarchy Quattro environment compatibility and avoiding upstream `omarchy-setup-fish` script overwrites.
- **Core Packages Tracking**: Added `fish` and `omarchy-fish` to `core/packages.txt`.

## [2.2.1] - 2026-09-11
### Added
- **Cursor Inactivity Timeout**: Configured `cursor:inactive_timeout = 3` in `core/.config/hypr/hyprland.lua`. Automatically hides the mouse cursor after 3 seconds of inactivity while watching videos, browsing, or reading across all machine profiles. Cursor immediately reappears upon mouse or touchpad movement.

## [2.2.0] - 2026-09-10
### Removed
- **Legacy Root Directories Purged**: Deleted 15 legacy CachyOS / Noctalia folders from repository root: `alacritty/`, `bin/`, `btop/`, `fish/`, `gtk/`, `hypr/`, `kitty/`, `niri/`, `noctalia/`, `packages/`, `scripts/`, `swayimg/`, `waypaper/`, `webapps/`, and `zigoku/`.
- **ASUS ROG Purged**: Removed `profiles/asus-rog/` entirely and purged `05-asus-supergfxctl-hybrid.md`. Stripped all ASUS hardware references from `install.sh`, `AGENTS.md`, `README.md`, `snapshot.sh`, and `init-skill.sh`.
- **Redundant Core Settings Removed**: Purged `core/.config/hypr/looknfeel.lua` and old Noctalia configs (`alacritty/`, `btop/`, `fish/`, `kitty/`) from `core/`. Omarchy Quattro defaults in `/usr/share/omarchy/default/` now handle decorations, animations, themes, and windows cleanly.
- **Redundant Binds Cleaned**: Removed redundant YouTube launcher from `core/.config/hypr/bindings-common.lua`.
- **Legacy Gotchas Removed**: Removed `08-localsend-ufw-firewall.md` and `09-kitty-ssh-terminfo.md`.

### Added
- **Authoring Guide**: Created [`HOW_TO_WRITE_A_GOTCHA.md`](gotchas/HOW_TO_WRITE_A_GOTCHA.md) establishing clear rules and procedures for writing modular gotchas on fresh systems.
- **Hardware Profile Gotchas Architecture**: Moved Surface-specific gotchas (`03-surface-scaling-and-touch.md`, `04-surface-dtx-tablet-detach.md`, `07-fcitx5-wayland-virtual-keyboard.md`) to `profiles/surface/gotchas/`.
- **Dynamic Gotcha Symlinking**: Updated `install.sh` to automatically symlink `profiles/<profile>/gotchas/*` into `~/.agents/skills/system-personalization/references/gotchas/` during setup.

### Changed
- **Renumbered Elevated Prompts Gotcha**: Promoted universal sudo password wrapper to `03-elevated-password-prompts.md`.
- **Clean INDEX.md**: Streamlined `references/gotchas/INDEX.md` to link only universal guardrails (`01-hyprland-lua-validation.md`, `02-omarchy-read-only-safety.md`, `03-elevated-password-prompts.md`, and `HOW_TO_WRITE_A_GOTCHA.md`).
- **Streamlined Packages**: Simplified `core/packages.txt` to only essential tools not bundled by Omarchy (`stow`, `ripgrep`, `fd`, `wl-clipboard`, `fastfetch`, `starship`).

## [2.1.2] - 2026-09-10
### Fixed
- **FreeDesktop Desktop Entry Compliance**: Fixed `.desktop` file syntax in webapps to strictly adhere to Desktop Entry Specification.
- Verified 100% compliance with `desktop-file-validate` across all repository desktop files.

## [2.1.1] - 2026-09-10
### Fixed
- Hardened Omarchy Quattro Master Installer ([`install.sh`](file:///home/jmvp/dotfiles/install.sh)):
  - **Non-Destructive Backup Protection**: Added canonical path resolution (`realpath -q`) to ensure files and symlinks resolving inside `$DOTFILES_DIR` are never treated as conflicting paths or moved to backup.
  - **Directory Symlink Sanitization**: Implemented `sanitize_directory_symlinks` to safely convert any pre-existing package directory symlinks into regular directories, preventing GNU Stow `--no-folding` conflicts and `ln: ... are the same file` fallback errors.
  - **Conflicting Symlink Backup**: Updated conflict scanner to inspect existing symlinks pointing outside the dotfiles repository, moving them to `$BACKUP_DIR` so GNU Stow can link without aborting.
  - **Idempotent Fallback Linking**: Enhanced `link_dir_files` fallback to detect already linked targets and avoid redundant work.
  - **Bytecode Cache Filtering**: Added `__pycache__` and `\.pyc$` ignore filters across `install.sh` and all package `.stow-local-ignore` files.
  - **Dry-Run Output Clarity**: Explicitly prefixed simulated backup actions (`[dry-run] [Backup]`) and labeled `Simulated Backup: <dir>` in final summary.

- Implemented Omarchy Quattro Master Installation Orchestrator ([`install.sh`](file:///home/jmvp/dotfiles/install.sh)):
  - Strict mode execution (`set -euo pipefail`) with full CLI argument parser (`--profile`, `--profiles`, `--dry-run`, `--only-stow`, `--only-packages`, `--help`).
  - Automated hardware detection engine probing `/sys/class/dmi/id/` (product name, vendor, chassis type), `lspci`, and kernel to identify machine profile (`surface` or `desktop`) and hardware traits (`laptop`).
  - Non-destructive backup handler: automatically backs up conflicting non-symlink configuration files in `~/.config/` or `~/.local/bin/` to `~/.dotfiles_backup_<timestamp>/`.
  - Package synchronization using `omarchy pkg add` with `pacman -S --needed` fallbacks for `core/packages.txt` and active profile packages.
  - Deployment using GNU Stow with `--no-folding` and ignore filters, plus direct symlink linking fallback.
  - Post-installation execution of profile `setup.sh` and initialization of the `system-personalization` skill via `init-skill.sh --profiles "$ACTIVE_PROFILES"`.
- Implemented comprehensive repository architecture documentation in [`AGENTS.md`](file:///home/jmvp/dotfiles/AGENTS.md):
  - 3-Tier repository architecture guide (`core/`, `profiles/`, `agents/`).
  - Omarchy Quattro safety rules (read-only `/usr/share/omarchy/`, targeted edits in `~/.config/`, interactive `kitty -e` privilege escalation).
  - Hyprland Lua validation protocol (`hyprctl configerrors` and `hyprctl reload`).
  - Single-file modular gotchas protocol and `init-skill.sh` personalization protocol.
  - Step-by-step instructions for creating a new machine profile.
- Implemented user-facing documentation in [`README.md`](file:///home/jmvp/dotfiles/README.md):
  - Highlights Omarchy Quattro native integration, 3-tier architecture, and multi-machine profile model.
  - Quickstart guide and CLI options reference.
  - Hardware profiles catalog (`surface`, `desktop`).
  - New computer profile creation guide and keybinding cheat sheet.

## [2.0.0] - 2026-09-10
### Added
- Restructured `system-personalization` skill for multi-machine Omarchy Quattro support:
  - Created `SKILL.md.template` with customizable variables (`{{HOSTNAME}}`, `{{PRODUCT_NAME}}`, `{{OS}}`, `{{KERNEL}}`, `{{CPU}}`, `{{GPU}}`, `{{PRIMARY_DISPLAY}}`, `{{ACTIVE_PROFILES}}`).
  - Implemented `scripts/init-skill.sh` to automatically probe physical hardware specs, active profiles, and instantiate `SKILL.md`, `references/hardware.md`, and `references/current-state.md`.
  - Implemented modular `references/gotchas/` directory with individual documentation files and `INDEX.md`.
  - Created `templates/gotcha-entry.md` for standardized individual gotcha authoring.
  - Added `scripts/snapshot.sh` for diagnostic status capture.

### Changed
- Converted monolithic `references/gotchas.md` into modular directory structure (`references/gotchas/`).
- Modernized `references/keybindings.md` for Omarchy Quattro on Surface Book 3 (`omarchy`), documenting macOS-style text editing and Surface hardware tablet helpers from `~/.config/hypr/bindings.lua`.
- Updated `references/config-paths.md` to document Omarchy Quattro configuration architecture, rules, and commands.
- Updated `SKILL.md` to version 2.0.0 reflecting live machine specs on Surface Book 3 (`omarchy`).

## [1.16.0] - 2026-08-13
### Added
- Added multi-compositor support for **Niri** in `hyprland-dots` dotfiles repository:
  - Created `niri/.config/niri/cfg/keybinds.kdl` linking **`Alt + Space`** to toggle Noctalia's wallpaper selector (`qs -c noctalia-shell ipc call wallpaper toggle || waypaper`).
  - Added `niri` to `STOW_PKGS` in `scripts/02-stow.sh` for automatic deployment and conflict backups.
- Successfully deployed and validated `hyprland-dots` on remote MacBook Pro running CachyOS Niri (`10.0.0.2`).

## [1.15.0] - 2026-08-10
### Added
- Configured Hyprland `cursor` settings in [`~/.config/hypr/config/inputs.lua`](file:///home/user/.config/hypr/config/inputs.lua):
  - Enabled `inactive_timeout = 3` to automatically hide the mouse cursor after 3 seconds of inactivity (resolving video player cursor visibility issues on websites like Pornhub without breaking games or desktop apps).
  - Enabled `hide_on_key_press = true` to automatically hide the cursor when typing.

## [1.14.0] - 2026-07-30
### Changed
- Replaced `--incognito` flag in [`~/.local/share/applications/Hanime.desktop`](file:///home/user/.local/share/applications/Hanime.desktop) and [`~/.local/share/applications/PH.desktop`](file:///home/user/.local/share/applications/PH.desktop) with `--user-data-dir=/home/user/.config/brave-webapps/containers/diagnostics`.
- Created dedicated diagnostics profile container directory (`~/.config/brave-webapps/containers/diagnostics`) allowing persistent history, cookies, and local session data across launches while remaining completely isolated from the primary user Brave profile.

## [1.13.0] - 2026-07-28
### Added
- Installed **`swayimg`** (`5.4-2.1`) for instant Wayland image and vector previews.
- Created `~/.local/bin/hypr-quicklook` and `~/.local/bin/dolphin-key-helper` scripts to trigger floating Quick Look previews over Dolphin.
- Added KDE Service Menu [`~/.local/share/kio/servicemenus/quicklook.desktop`](file:///home/user/.local/share/kio/servicemenus/quicklook.desktop) for Quick Look context menu action in Dolphin.

### Configured
- Set **Satty** (`satty.desktop`) as the default image viewer across standard MIME types (`image/png`, `image/jpeg`, `image/webp`, `image/gif`, `image/svg+xml`, `image/bmp`) using `xdg-mime default`.
- Configured floating window rules for `swayimg` in [`~/.config/hypr/config/windowrules.lua`](file:///home/user/.config/hypr/config/windowrules.lua#L49).
- Mapped **`ALT` + `Return`** (`Alt+Enter`) in [`~/.config/hypr/config/binds.lua`](file:///home/user/.config/hypr/config/binds.lua#L130) to trigger Quick Look preview overlay ([`~/.local/bin/hypr-quicklook`](file:///home/user/.local/bin/hypr-quicklook)).
- Configured macOS-style **Arrow key navigation** (`Right`/`Down` for next file, `Left`/`Up` for previous file) in [`~/.config/swayimg/config.lua`](file:///home/user/.config/swayimg/config.lua#L6-L10).
- Configured **Kitty** (`kitty.desktop`) as default terminal in [`~/.config/kdeglobals`](file:///home/user/.config/kdeglobals#L4-L5) & [`~/.config/kiorc`](file:///home/user/.config/kiorc#L4-L5), and mapped **`F4`** in Dolphin ([`~/.config/dolphinrc`](file:///home/user/.config/dolphinrc#L15-L17)) to launch Kitty in current folder.
- Preserved Dolphin's native `Space` key behavior for multi-item selection mode.

## [1.12.0] - 2026-07-28
### Added
- Installed **LocalSend** (`cachyos/localsend` v1.17.0-4) via `pacman` for cross-platform local network file sharing.

### Configured
- Configured **UFW Firewall** rules (`53317/tcp` and `53317/udp`) to allow LocalSend discovery broadcast and file receiving across the local network.

## [1.11.0] - 2026-07-26
### Added
- Created desktop launcher `~/.local/share/applications/AniMatrix.desktop` with a custom cyberpunk neon LED matrix app icon in `~/.local/share/applications/icons/AniMatrix.png`.

## [1.2.0] - 2026-07-21
### Added
- Added `SUPER` + `CONTROL` + `I` keybinding to `~/.config/hypr/config/binds.lua` to toggle Noctalia Caffeine (`noctalia msg caffeine-toggle`), preventing automatic screen lock and system sleep during inactivity.

## [1.0.0] - 2026-07-20
### Added
- Initial setup of the `system-personalization` skill under `~/.agents/skills/system-personalization/`.
- Configured local system specs snapshot script (`snapshot.sh`).
- Documented hardware configurations and fractional scaling factors.
- Outlined edit rules for Hyprland Lua configuration modules and Noctalia Wayland Shell TOML settings.
- Documented all active keyboard shortcuts.
- Shallow-cloned the official CachyOS Wiki and Noctalia Docs to `references/` for offline searchability.

### Changed
- Customized touchpad controls in `~/.config/hypr/config/inputs.lua` for macOS-like trackpad behavior:
  - Enabled `natural_scroll`, `tap_to_click`, `clickfinger_behavior`, and `middle_button_emulation`.
  - Switched pointer acceleration profile to `adaptive`.
  - Configured 3-finger horizontal workspace gestures, 3-finger up fullscreen gesture, 3-finger down close gesture, and 4-finger horizontal workspace gesture.
- Documented full Hyprland 0.55+ Lua touchpad option keys, gesture API syntax, and `input.touchpad.tap_to_drag` pitfall in `references/config-paths.md` and `references/gotchas.md`.
- Added Core Rule 7 to `SKILL.md` requiring `hyprctl configerrors` as the first diagnostic step when users report Hyprland system/desktop errors (explaining why `journalctl` does not capture config validation errors).

## [1.1.0] - 2026-07-20
### Added
- Created native Lua `macShortcut` helper function directly in `~/.config/hypr/config/binds.lua` to inspect active window classes (`kitty`, `ghostty`, `alacritty`, etc.) and send context-appropriate key events (`Home`, `End`, `ALT+Left/Right`, `CTRL+Left/Right`, `CTRL+U`, `CTRL+Backspace`) with zero subprocess overhead or modifier bleed.
- Updated `~/.local/bin/hypr-window-pop` toggle logic to use `pinned` and `floating` window state properties directly, fixing toggle-back behavior for `SUPER + O` and `SUPER + SHIFT + O` (PiP mode).
- Added `SHIFT + Print` (Window / Pick screenshot) and `CTRL + Print` (Fullscreen screenshot), perfectly matching `jairo`'s screenshot bindings.
- Created `~/.local/bin/hypr-kbd-brightness` and bound `XF86KbdBrightnessUp` / `XF86KbdBrightnessDown` (`Fn + Up / Down`) to control keyboard backlight brightness (0-3) with custom notifications.
- Added `SHIFT` and `CONTROL` modifiers to screen brightness controls (`XF86MonBrightnessUp / Down`) for fine-tuning (1% steps) and coarse-tuning (10% steps).
- Updated default `kb_options` in `~/.config/hypr/config/inputs.lua` to `""` (Normal PC keyboard layout). Users can manually toggle to Mac layout anytime using `SUPER + ALT + K`.
- Configured `SUPER + K` to open the searchable dynamic keybindings cheat sheet file directly inside a floating, centered terminal.
- Installed Waypaper and bound `ALT + Space` to launch its GUI (with folder/subfolder scanning, random selection, auto-rotate timer, and Noctalia IPC `post_command` integration). Kept `SUPER + SHIFT + W` as the native Noctalia panel.
- Added Core Rule 8 to `SKILL.md` and documented gotcha pattern for launching interactive Kitty terminal windows (`kitty -e bash -c "sudo <command>; ...; read"`) whenever elevated password authentication is required.
- Patched Waypaper's `app.py` with a two-stage progressive rendering engine: Stage 1 renders the first 20 visible wallpapers instantly (< 0.05s) upon launch, while Stage 2 streams the remaining thumbnails asynchronously in the background.



### Changed
- Ported keybindings from `ssh jairo` into `~/.config/hypr/config/binds.lua`:
  - **Convention**: Set `SUPER + <key>` for system operations (Notifications on `SUPER+A`, Session Lock on `SUPER+L`, Float toggle on `SUPER+T`) and `SUPER + SHIFT + <key>` for applications (Zen Browser on `SUPER+SHIFT+B`, LazyGit on `SUPER+SHIFT+A`, LazyDocker on `SUPER+SHIFT+D`, Dolphin on `SUPER+SHIFT+F`, Notes on `SUPER+SHIFT+N`, Yazi on `SUPER+SHIFT+Y`).
- Changed workspace switching in `binds.lua` to match `jairo` layout: `SUPER + 1..9, 0` switches to workspace 1..10, `SUPER + SHIFT + 1..9, 0` moves active window to workspace 1..10, and monitor focus moved to `SUPER + ALT + 1..3`.
  - **Navigation**: Changed focus direction to `CTRL + Arrows`, window position swap to `SUPER + ALT + Arrows`, and workspace cycling to `SUPER + Tab` / `SUPER + SHIFT + Tab`.
  - **macOS Editing**: Enabled `SUPER+Left/Right` (HOME/END), `SUPER+Up/Down` (Doc Top/Bottom), `SUPER+Backspace` (Line backspace), `ALT+Backspace` (Word backspace), `ALT+Left/Right` (Word nav), `ALT+SHIFT+Left/Right` (Word select), `SUPER+C/V/X` (macOS Copy/Paste/Cut).
- Updated `references/keybindings.md` reference sheet with all new mappings.

## [1.2.0] - 2026-07-20
### Added
- Installed **Neovim** (v0.12.4 release) and **LazyGit** (v0.63.1 release) into `~/.local/bin`.
- Cloned and initialized **LazyVim** starter configuration in `~/.config/nvim`.
- Synchronized initial LazyVim plugins and Tree-sitter parsers via headless Neovim execution.

## [1.3.0] - 2026-07-20
### Fixed
- Fixed ZSH character duplication and line corruption (`ccd zigokucdcdd d zzziiggookku`) when SSHing to `jairo`.
- Transferred local `xterm-kitty` terminfo database to `jairo` via `infocmp -a xterm-kitty | ssh jairo "tic -x -"`.
- Added troubleshooting guide for missing terminal terminfo entries over SSH to `references/gotchas.md`.

## [1.4.0] - 2026-07-20
### Added
- Installed `brave-origin-bin` package for native Wayland standalone PWA/Web App support.
- Created Omarchy-compatible CLI scripts `~/.local/bin/cachy-webapp-install` and `cachy-webapp-remove` (with `omarchy-webapp-install` & `omarchy-webapp-remove` symlinks).
- Installed **YouTube** Web App launcher (`~/.local/share/applications/YouTube.desktop`) using Brave Origin engine in Wayland mode.
- Transferred YouTube PNG icon from `jairo` to `~/.local/share/applications/icons/YouTube.png`.
- Bound **YouTube Web App** to `SUPER + SHIFT + Y` in `~/.config/hypr/config/binds.lua` (and moved `yazi` to `SUPER + SHIFT + U`).
- Installed **PH Incognito** Web App launcher (`~/.local/share/applications/PH.desktop`) using Brave Origin engine in Wayland mode (`--incognito`).
- Transferred PH PNG icon from `jairo` to `~/.local/share/applications/icons/Phub.png`.

## [1.5.0] - 2026-07-20
### Added
- Added battery widget to Noctalia top bar in `~/.config/noctalia/config.toml`:
  - Added `"battery"` to `bar.default.end` widgets array.
  - Configured `[widget.battery]` with `display_mode = "graphic"` (animated fill level with percentage overlay).

## [1.6.0] - 2026-07-21
### Added
- Created custom fastfetch layout script `~/.local/bin/fastfetch-custom` featuring a compact layout, 2-column grid for bottom specs, logo padding pushed by 2 spaces for long CPU lines, top vertical separator removed next to logo, full ANSI color palette, bold cyan key styling, and the 16-color palette block line at the bottom.
- Updated `fish_greeting` in `~/.config/fish/config.fish` to launch `fastfetch-custom` on terminal startup, preventing text line-wrapping in split-screen tiled windows while preserving all 21 system specs.

## [1.7.0] - 2026-07-21
### Added
- Created **Hanime** Incognito Web App launcher (`~/.local/share/applications/Hanime.desktop`) using Brave Origin engine in Wayland mode (`--incognito` on `https://hanime.tv/`).
- Created **AllAnime** Web App launcher (`~/.local/share/applications/AllAnime.desktop`) using Brave Origin engine in Wayland mode (updated to `https://allmanga.to/anime`).
- Generated high-resolution custom dark-mode app icons for `Hanime.png` and `AllAnime.png` in `~/.local/share/applications/icons/`.

## [1.10.0] - 2026-07-25
### Changed
- Resolved keybinding conflict between macOS text editing shortcuts and Noctalia system panels in `~/.config/hypr/config/binds.lua`.
- Mapped `SUPER + C` (`CTRL, SHIFT, C`), `SUPER + V` (`CTRL, V`), `SUPER + X` (`CTRL, X`), `SUPER + Z` (`CTRL, Z`), and `SUPER + SHIFT + Z` (`CTRL, SHIFT, Z`) directly in `binds.lua` using native `hl.dsp.send_shortcut`. This eliminates external shell invocation latency and avoids modifier key collisions.
- Remapped Noctalia Control Center toggle to `SUPER + E` (`noctalia msg panel-toggle control-center`).
- Remapped Noctalia Settings toggle to `SUPER + ,` (`noctalia msg settings-toggle`).
- Updated keybindings reference sheet in `references/keybindings.md`.

---

## 2026-08-10 — Automated Dotfiles Repository & GNU Stow Setup

### Changes
- Installed `stow` and created the `~/dotfiles` Git repository for automated machine provisioning.
- Modularized configurations into Stow package groups:
  - `hypr`: `~/.config/hypr/` (modular Lua configs + portable monitor fallback)
  - `noctalia`: `~/.config/noctalia/` (shell panels & widgets)
  - `kitty`: `~/.config/kitty/`
  - `alacritty`: `~/.config/alacritty/`
  - `fish`: `~/.config/fish/config.fish`
  - `btop`: `~/.config/btop/`
  - `waypaper`: `~/.config/waypaper/`
  - `gtk`: `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/`, `~/.config/nwg-look/`
  - `swayimg`: `~/.config/swayimg/`
  - `bin`: `~/.local/bin/` (`mac-key-helper`, `hypr-window-pop`, `hypr-toggle-altwin`, `fastfetch-custom`, etc.)
  - `agents`: `~/.agents/` (system personalization intelligence and documentation)
  - `webapps`: `~/.local/share/applications/` (custom .desktop launchers and high-res icons)
  - `zigoku`: `~/.config/zigoku/` (anime client configuration)
- Built automated 1-command installer `install.sh` and modular provisioning scripts (`scripts/01-packages.sh`, `scripts/02-stow.sh`, `scripts/03-services.sh`, `scripts/04-shell.sh`).
- Created safe backup system in `02-stow.sh` to prevent conflict errors when stowing on existing configurations.
- Exported explicit official/CachyOS package snapshot to `packages/pacman-packages.txt`.
- Published repository to GitHub as [`JValdivia23/hyprland-dots`](https://github.com/JValdivia23/hyprland-dots).
