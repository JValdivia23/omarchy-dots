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

echo "==> MacBook profile setup complete."
