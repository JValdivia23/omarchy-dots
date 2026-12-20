#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"

echo "==> Setting up Apple MacBook Pro (macbook) profile..."
echo "    Display: 3456x2234@120Hz (scale 2.0, 1728x1117)"
echo "    Input:   Natural scroll + 3/4-finger touchpad gestures enabled"

# Ensure Omastorm weather radar plugin is installed and enabled
if [ ! -d "$HOME/.config/omarchy/plugins/com.omastorm.radar" ]; then
    echo "--> Installing Omastorm radar plugin..."
    omarchy plugin add https://github.com/wesleygrimes/omastorm.git --enable --yes || true
fi

# Ensure oma-cast launcher plugin is installed and enabled
if [ ! -d "$HOME/.config/omarchy/plugins/typecraft.omacast" ]; then
    echo "--> Installing oma-cast launcher plugin..."
    omarchy plugin add https://github.com/typecraft-dev/oma-cast --enable --yes || true
    if [ -x "$HOME/.config/omarchy/plugins/typecraft.omacast/bin/omacast" ]; then
        "$HOME/.config/omarchy/plugins/typecraft.omacast/bin/omacast" install || true
    fi
fi

# Ensure macOS-style press-and-hold accent picker plugin is installed and enabled
if [ ! -d "$HOME/.config/omarchy/plugins/io.github.n1c01a5.accent-hold" ]; then
    echo "--> Installing accent-hold plugin..."
    omarchy plugin add https://github.com/n1c01a5/omarchy-accent-hold --enable --yes || true
fi

# Ensure Quick-Spotify plugin is installed and enabled
if [ ! -d "$HOME/.config/omarchy/plugins/quickshell.spotify" ]; then
    echo "--> Installing Quick-Spotify plugin..."
    omarchy plugin add https://github.com/JValdivia23/Quick-Spotify.git --enable --yes || true
fi

# Ensure ~/.config/hypr/omacast.lua symlink exists for MacBook profile
if [ ! -e "$HOME/.config/hypr/omacast.lua" ] && [ -f "$DOTFILES_DIR/profiles/macbook/.config/hypr/omacast.lua" ]; then
    ln -sfn "$DOTFILES_DIR/profiles/macbook/.config/hypr/omacast.lua" "$HOME/.config/hypr/omacast.lua"
fi

# Ensure ARM64 Steam (omarchy-steam-fex) exposes x86-64/x86 steamclient.so for FEX Linux games
if [ -d "$HOME/.steam" ]; then
    if [ -d "$HOME/.local/share/Steam/linux64" ] && [ ! -e "$HOME/.steam/sdk64" ]; then
        ln -sfn "$HOME/.local/share/Steam/linux64" "$HOME/.steam/sdk64"
    fi
    if [ -d "$HOME/.local/share/Steam/linux32" ] && [ ! -e "$HOME/.steam/sdk32" ]; then
        ln -sfn "$HOME/.local/share/Steam/linux32" "$HOME/.steam/sdk32"
    fi
fi

# Mirror Apple MTP libinput palm-detection quirks onto edgepad's virtual touchpad
LIBINPUT_QUIRKS="/etc/libinput/local-overrides.quirks"
if [ ! -f "$LIBINPUT_QUIRKS" ] || ! grep -q "edgepad virtual touchpad" "$LIBINPUT_QUIRKS" 2>/dev/null; then
    echo "--> Configuring Apple MTP libinput palm quirks for edgepad virtual touchpad..."
    QUIRKS_BLOCK='[EdgePad Virtual Touchpad (Apple MTP)]
MatchUdevType=touchpad
MatchName=edgepad virtual touchpad
ModelAppleTouchpad=1
AttrTouchSizeRange=150:130
AttrPalmSizeThreshold=1600'
    if (( EUID == 0 )); then
        mkdir -p /etc/libinput
        printf '%s\n' "$QUIRKS_BLOCK" >> "$LIBINPUT_QUIRKS"
    elif [ -t 0 ] || sudo -n true 2>/dev/null; then
        sudo mkdir -p /etc/libinput
        printf '%s\n' "$QUIRKS_BLOCK" | sudo tee -a "$LIBINPUT_QUIRKS" >/dev/null
    elif command -v pkexec &>/dev/null; then
        cmd=(bash -c "mkdir -p /etc/libinput && printf '%s\n' '$QUIRKS_BLOCK' >> '$LIBINPUT_QUIRKS'")
        command -v omarchy-shell &>/dev/null && omarchy-shell -q omarchy.polkit expect "${cmd[*]}" "Configure Apple MTP palm-rejection quirks for edgepad" || true
        pkexec "${cmd[@]}" || true
    fi
fi

# Allow wheel group to toggle hid_apple fnmode live (used by games-notch.lua and macbook-fnmode-toggle)
FNMODE_TMPFILES="/etc/tmpfiles.d/90-hid-apple-fnmode.conf"
FNMODE_LINE='z /sys/module/hid_apple/parameters/fnmode 0664 root wheel -'
if [ ! -f "$FNMODE_TMPFILES" ] || ! grep -qxF "$FNMODE_LINE" "$FNMODE_TMPFILES" 2>/dev/null; then
    echo "--> Configuring systemd-tmpfiles permission for hid_apple fnmode..."
    if (( EUID == 0 )); then
        printf '%s\n' "$FNMODE_LINE" > "$FNMODE_TMPFILES"
        chmod 0644 "$FNMODE_TMPFILES"
        systemd-tmpfiles --create "$FNMODE_TMPFILES" || true
    elif [ -t 0 ] || sudo -n true 2>/dev/null; then
        printf '%s\n' "$FNMODE_LINE" | sudo tee "$FNMODE_TMPFILES" >/dev/null
        sudo chmod 0644 "$FNMODE_TMPFILES"
        sudo systemd-tmpfiles --create "$FNMODE_TMPFILES" || true
    elif command -v pkexec &>/dev/null; then
        cmd=(bash -c "printf '%s\n' '$FNMODE_LINE' > '$FNMODE_TMPFILES' && chmod 0644 '$FNMODE_TMPFILES' && systemd-tmpfiles --create '$FNMODE_TMPFILES'")
        command -v omarchy-shell &>/dev/null && omarchy-shell -q omarchy.polkit expect "${cmd[*]}" "Allow toggling MacBook F-keys (hid_apple fnmode) without sudo" || true
        pkexec "${cmd[@]}" || true
    fi
fi

# Ensure official Discord Phoenix (native ARM64 Rust client) is installed
if [ ! -d "$HOME/.local/opt/discord-phoenix/bin" ]; then
    echo "--> Installing official Discord Phoenix (arm64)..."
    if [ -x "$HOME/.local/bin/discord-phoenix-update" ]; then
        "$HOME/.local/bin/discord-phoenix-update" || true
    elif [ -x "$SCRIPT_DIR/.local/bin/discord-phoenix-update" ]; then
        "$SCRIPT_DIR/.local/bin/discord-phoenix-update" || true
    fi
fi

echo "==> MacBook profile setup complete."
