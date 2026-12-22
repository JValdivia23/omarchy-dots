---
name: system-personalization
description: "Comprehensive system personalization tracker for surface-go3 (Surface Go 3) — OS, hardware, configs, keybindings, modular gotchas, and changelog. Self-improving: update after every change."
version: 2.0.0
tags: [system, personalization, dotfiles, desktop, hyprland, lua, omarchy, gotchas, changelog]
---

# System Personalization (`surface-go3` - Surface Go 3)

Complete documentation of this machine's configuration and personalization. This is a **self-improving skill** — after any system configuration change, software install, or gotcha discovery, update this skill's references ([`references/changelog.md`](references/changelog.md) and individual gotchas in [`references/gotchas/`](references/gotchas/INDEX.md)).

---

## Core Rules

1. **Companion to the built-in `omarchy` skill.** Omarchy ships with its own official skill at `~/.agents/skills/omarchy/`. The division of responsibility is clean:
   - **`omarchy` skill**: The **OS & Tooling Authority** (HOW to do things on Omarchy Linux). Defer to it for CLI commands (`omarchy theme`, `omarchy pkg`, `omarchy hook`, `omarchy webapp`, `omarchy refresh`), Quickshell bar layout, and upstream system conventions.
   - **`system-personalization` skill (this skill)**: The **Machine & Preference Authority** (WHO this machine is and WHAT the user prefers). Use it for live hardware specs, active profile (`surface`, etc.), personal macOS navigation bindings, touchpad sensitivity, device gotchas, and change logs.
2. **Repository Architecture & Symlink Awareness (`~/dotfiles`).**
   - The backing Git repository is located at `~/dotfiles`.
   - Configuration files in `~/.config/hypr/`, `~/.local/bin/`, and `~/.agents/skills/system-personalization/` are **live symlinks** pointing into `~/dotfiles/`. Editing them in `~/.config/` or `~/dotfiles/` modifies the exact same version-controlled files.
   - **Git Operations from ANY Working Directory**: You do NOT need to be inside `~/dotfiles` to inspect status, commit, or push. You can run:
     - `dotfiles status` / `dotfiles commit "<message>"` / `dotfiles push`
     - or standard Git: `git -C ~/dotfiles status`, `git -C ~/dotfiles commit -am "<msg>"`, `git -C ~/dotfiles push`.
3. **NEVER edit `/usr/share/omarchy/` (Omarchy package space).** This directory is owned by the `omarchy` package. Any local changes will be overwritten on `omarchy update`. Always edit user configurations in `~/.config/` or repository dotfiles.
4. **Always edit user configuration in `~/.config/` (or repository dotfiles).** Use targeted edits (`replace_file_content`, patch, append). Never overwrite entire configuration files blindly.
5. **Validate Hyprland Lua changes with `hyprctl configerrors`.** When modifying Hyprland configuration in `~/.config/hypr/`, `journalctl` does NOT capture config validation errors. ALWAYS run `hyprctl reload` followed by `hyprctl configerrors` to inspect syntax and error messages.
6. **Privilege Escalation (`pkexec` & Floating Windows).** When an agent or automated process requires elevated permissions, follow Omarchy's native privilege escalation:
   - **Background tasks**: Use `pkexec <command>`. Omarchy's Quickshell Polkit agent triggers a centered, graphical floating password dialog on screen where the user enters their password.
   - **Interactive terminal tasks**: Use `omarchy-launch-floating-terminal-with-presentation "<command>"` or `setsid uwsm-app -- xdg-terminal-exec --app-id=org.omarchy.terminal -e bash -c "<command>; read"`, which Hyprland floats automatically.
7. **Gotchas Rule (Single-File Modular Structure).** When encountering a new bug, hardware quirk, or solution:
   - If hardware-specific (e.g. Dell XPS display/input/power or Surface Book detach): place it in `profiles/<profile>/gotchas/<slug>.md` (e.g. `profiles/xps/gotchas/` or `profiles/surface/gotchas/`).
   - If universal: place it in [`references/gotchas/<slug>.md`](references/gotchas/INDEX.md).
   - Follow [`references/gotchas/HOW_TO_WRITE_A_GOTCHA.md`](references/gotchas/HOW_TO_WRITE_A_GOTCHA.md) and update [`references/gotchas/INDEX.md`](references/gotchas/INDEX.md).
8. **Changelog Rule.** After every system configuration change, package installation/removal, or hardware tuning, record the change in [`references/changelog.md`](references/changelog.md) using the format in [`templates/change-entry.md`](templates/change-entry.md).
9. **Explain -> Ask -> Act.** Always explain the situation and ask if the user agrees with the solution before making changes to the system or installing anything.
10. **Device-Specific vs. Universal Scope Identification.** Whenever installing a new feature, package, script, keybinding, or configuration setting, explicitly identify whether it is a **device-specific setting** (hardware-dependent: display scaling, touchscreen/stylus, GPU/battery hooks, machine-specific gotchas) or a **general user setting** (universal desktop apps, shell aliases, core keybindings). Place device-specific items and gotchas into `profiles/<profile>/` (e.g. `profiles/xps/` or `profiles/surface/`) and general user items into `core/`. If it is unclear whether a feature is hardware-dependent or universal, explicitly ask the user for clarification before applying.

---

## Skill Synergy Matrix

| Task | Consult Skill | Action Pattern |
|---|---|---|
| Installing packages | `omarchy` | Use `omarchy pkg add <pkg>` or `omarchy pkg aur add <pkg>` |
| Managing status bar / widgets | `omarchy` | Edit `~/.config/omarchy/shell.json` or `omarchy bar ...` |
| Switching or creating themes | `omarchy` | Use `omarchy theme set <name>` or overlay `~/.config/omarchy/themes/` |
| Creating Webapps | `omarchy` | Use `omarchy webapp install [name] [url] [icon]` |
| Checking hardware & display specs | `system-personalization` | Read [`references/hardware.md`](references/hardware.md) (live specs for this host) |
| Device quirks & tablet detach | `system-personalization` | Read [`references/gotchas/`](references/gotchas/INDEX.md) and profile binds |
| macOS navigation & user shortcuts | `system-personalization` | Read [`references/keybindings.md`](references/keybindings.md) & `bindings-common.lua` |
| Machine change tracking | `system-personalization` | Update [`references/changelog.md`](references/changelog.md) |

---

## Triggers

- Making any system configuration change
- Installing or removing packages that affect the desktop environment
- Adding or removing keyboard shortcuts
- Changing hardware or monitor settings
- Discovering a new system pitfall or gotcha
- Troubleshooting desktop, compositor, or audio issues

---

## Quick Reference

| Category | Detail |
|----------|--------|
| **Hostname** | `surface-go3` |
| **Hardware / Model** | `Surface Go 3` |
| **OS** | `Omarchy 4.6.1` |
| **Kernel** | `7.3.10-1-omarchy` |
| **CPU** | `Intel(R) Core(TM) i3-10100Y CPU @ 1.30GHz` |
| **GPU** | `Intel Corporation UHD Graphics 615` |
| **Primary Display** | `eDP-1 (1920x1280@60Hz, scale 1.5)` |
| **Active Profiles** | `surface-go3, laptop` |

---

## Device-Specific Session Preferences

| Host / Profile | Default Session & Display Manager | Rationale & Guardrail |
|----------------|-----------------------------------|-----------------------|
| `surface-go3` | **COSMIC** (`cosmic.desktop`) via `cosmic-greeter.service` | **Tablet mode is desired** (auto-rotation, `SW_TABLET_MODE`-driven auto-OSK, PIN unlock, short-hold touch-to-click). Keep COSMIC as the default session on `surface-go3`; do not revert to `greetd`/Hyprland by default unless explicitly requested. Hyprland and **Plasma Mobile** (`plasma-mobile.desktop`) remain selectable in `cosmic-greeter`; `plasma.desktop` (`Plasma (Wayland)`) is present from `plasma-workspace` without `plasma-desktop` (`org.kde.plasma.desktop` shell not installed). |

---

## Reference Files

| File | Content |
|------|---------|
| [`references/current-state.md`](references/current-state.md) | Live system snapshot (OS, kernel, active packages, version checks) |
| [`references/hardware.md`](references/hardware.md) | CPU, GPU, RAM, monitor, and system specification logs |
| [`references/config-paths.md`](references/config-paths.md) | Omarchy Quattro configuration locations, roles, and edit rules |
| [`references/keybindings.md`](references/keybindings.md) | Comprehensive list of keyboard shortcuts from `~/.config/hypr/bindings.lua` |
| [`references/changelog.md`](references/changelog.md) | Dated log of every system configuration change |
| [`references/gotchas/INDEX.md`](references/gotchas/INDEX.md) | Curated directory of modular, individual gotcha documents |
| [`templates/change-entry.md`](templates/change-entry.md) | Template for changelog updates |
| [`templates/gotcha-entry.md`](templates/gotcha-entry.md) | Template for creating individual gotcha files |
| [`scripts/init-skill.sh`](scripts/init-skill.sh) | Automated hardware probing and SKILL.md generation script |
| [`scripts/snapshot.sh`](scripts/snapshot.sh) | Diagnostic bash script to capture current system state to stdout |
