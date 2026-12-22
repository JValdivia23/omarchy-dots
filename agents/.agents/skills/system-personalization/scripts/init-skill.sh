#!/usr/bin/env bash
# init-skill.sh — Initialize and personalize system-personalization skill for the current machine
# Probes hardware, OS, monitors, and active profiles to generate:
#   1. references/hardware.md
#   2. references/current-state.md
#   3. SKILL.md (rendered from SKILL.md.template)
#
# Usage:
#   bash scripts/init-skill.sh
#   bash scripts/init-skill.sh --profiles "surface, laptop"
#   bash scripts/init-skill.sh --profiles "desktop"

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ACTIVE_PROFILES_ARG=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --profiles|-p)
            ACTIVE_PROFILES_ARG="$2"
            shift 2
            ;;
        --help|-h)
            echo "Usage: ./init-skill.sh [OPTIONS] [PROFILES]"
            echo ""
            echo "Options:"
            echo "  -p, --profiles <list>   Comma-separated list of active profiles (e.g. 'surface, laptop')"
            echo "  -h, --help              Show this help message"
            exit 0
            ;;
        *)
            if [ -z "$ACTIVE_PROFILES_ARG" ]; then
                ACTIVE_PROFILES_ARG="$1"
                shift
            else
                echo "Unknown argument: $1" >&2
                exit 1
            fi
            ;;
    esac
done

echo "======================================================="
echo "   Personalizing System Skill for Omarchy Quattro      "
echo "======================================================="

# --- 1. Probe Hostname ---
SYS_HOSTNAME=$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || echo "unknown-host")
echo "-> Hostname:        $SYS_HOSTNAME"

# --- 2. Probe Product Name / Model ---
SYS_PRODUCT_NAME="Generic System"
if [ -f /sys/class/dmi/id/product_name ]; then
    SYS_PRODUCT_NAME=$(cat /sys/class/dmi/id/product_name 2>/dev/null | xargs || echo "Generic System")
elif [ -f /sys/devices/virtual/dmi/id/product_name ]; then
    SYS_PRODUCT_NAME=$(cat /sys/devices/virtual/dmi/id/product_name 2>/dev/null | xargs || echo "Generic System")
fi
echo "-> Product Name:    $SYS_PRODUCT_NAME"

# --- 3. Probe OS ---
SYS_OS="Arch Linux"
if [ -f /etc/os-release ]; then
    OS_PRETTY=$(grep -E "^PRETTY_NAME=" /etc/os-release | cut -d= -f2- | tr -d '"' || true)
    OS_NAME=$(grep -E "^NAME=" /etc/os-release | cut -d= -f2- | tr -d '"' || true)
    OS_VER=$(grep -E "^VERSION_ID=" /etc/os-release | cut -d= -f2- | tr -d '"' || true)
    SYS_OS="${OS_PRETTY:-$OS_NAME}"
    if [ -n "$OS_VER" ] && [[ "$SYS_OS" != *"$OS_VER"* ]]; then
        SYS_OS="$SYS_OS $OS_VER"
    fi
fi
echo "-> Operating System: $SYS_OS"

# --- 4. Probe Kernel ---
SYS_KERNEL=$(uname -r)
echo "-> Kernel:          $SYS_KERNEL"

# --- 5. Probe CPU ---
SYS_CPU="Unknown CPU"
if command -v lscpu &>/dev/null; then
    SYS_CPU=$(lscpu 2>/dev/null | grep -i "Model name" | sed -e 's/.*:[[:space:]]*//' | head -n 1 | xargs || true)
fi
if [ -z "$SYS_CPU" ] || [ "$SYS_CPU" = "Unknown CPU" ]; then
    SYS_CPU=$(grep -m1 "model name" /proc/cpuinfo 2>/dev/null | sed -e 's/.*:[[:space:]]*//' | xargs || echo "Unknown CPU")
fi
echo "-> CPU:             $SYS_CPU"

# --- 6. Probe GPU ---
SYS_GPU=""
if command -v lspci &>/dev/null; then
    SYS_GPU=$(lspci 2>/dev/null | grep -iE "(VGA compatible|3D|Display) controller" | sed -e 's/.*controller: //;s/.*controller [0-9a-fA-F:]* //;s/ (rev .*//' | tr '\n' ';' | sed -e 's/;$//;s/;/ \/ /g' || true)
fi
if [ -z "$SYS_GPU" ]; then
    if [[ "${SYS_CPU,,}" =~ apple ]]; then
        SYS_GPU="${SYS_CPU} Integrated GPU"
    else
        SYS_GPU="Integrated Graphics"
    fi
fi
echo "-> GPU:             $SYS_GPU"

# --- 7. Probe RAM ---
SYS_RAM=$(free -h 2>/dev/null | awk '/Mem:/ {print $2}' || echo "Unknown")
echo "-> Memory (RAM):    $SYS_RAM"

# --- 8. Probe Primary Display & Monitor Details ---
SYS_PRIMARY_DISPLAY=""
MONITOR_DETAILS=""
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl &>/dev/null; then
    if command -v jq &>/dev/null; then
        SYS_PRIMARY_DISPLAY=$(hyprctl monitors -j 2>/dev/null | jq -r '.[0] | "\(.name) (\(.width)x\(.height)@\(.refreshRate | round)Hz, scale \(.scale))"' 2>/dev/null || true)
    fi
    if [ -z "$SYS_PRIMARY_DISPLAY" ] || [ "$SYS_PRIMARY_DISPLAY" = "null" ]; then
        SYS_PRIMARY_DISPLAY=$(hyprctl monitors 2>/dev/null | grep -E "^Monitor" | head -n 1 | awk '{print $2}' || true)
    fi
    MONITOR_DETAILS=$(hyprctl monitors 2>/dev/null | grep -E 'Monitor|[0-9]+x[0-9]+@|scale|transform|make|model|availableModes' || true)
elif command -v cosmic-randr &>/dev/null; then
    COSMIC_RANDR_RAW=$(cosmic-randr list 2>/dev/null | sed -E $'s/\x1B\\[[0-9;]*[mK]//g' || true)
    if [ -n "$COSMIC_RANDR_RAW" ]; then
        SYS_PRIMARY_DISPLAY=$(python3 -c '
import re, sys
text = sys.stdin.read()
blocks = re.split(r"\n(?=\S)", text.strip())
for block in blocks:
    m_hdr = re.match(r"^(\S+)\s+\(enabled\)", block)
    if not m_hdr:
        continue
    name = m_hdr.group(1)
    m_mode = re.search(r"(\d+x\d+)\s*@\s*([\d.]+)\s*Hz.*\(current\)", block)
    m_scale = re.search(r"Scale:\s*([\d.]+)%", block)
    if m_mode:
        res = m_mode.group(1)
        hz = round(float(m_mode.group(2)))
        if m_scale:
            scale_val = float(m_scale.group(1)) / 100.0
            scale_str = f"{scale_val:g}"
            print(f"{name} ({res}@{hz}Hz, scale {scale_str})")
        else:
            print(f"{name} ({res}@{hz}Hz)")
    else:
        print(name)
    break
' <<< "$COSMIC_RANDR_RAW" || true)
        MONITOR_DETAILS="$COSMIC_RANDR_RAW"
    fi
fi
if [ -z "$SYS_PRIMARY_DISPLAY" ] || [ "$SYS_PRIMARY_DISPLAY" = "null" ]; then
    SYS_PRIMARY_DISPLAY="eDP-1 (Default Display)"
fi
if [ -z "$MONITOR_DETAILS" ]; then
    MONITOR_DETAILS="Monitor details unavailable"
fi
echo "-> Primary Display: $SYS_PRIMARY_DISPLAY"

# --- 9. Determine Active Profiles ---
if [ -n "$ACTIVE_PROFILES_ARG" ]; then
    SYS_ACTIVE_PROFILES="$ACTIVE_PROFILES_ARG"
else
    DETECTED=()
    # Check for Apple MacBook
    if [[ "${SYS_PRODUCT_NAME,,}" =~ macbook ]]; then
        DETECTED+=("macbook")
    fi
    # Check for Dell XPS
    if [[ "${SYS_PRODUCT_NAME,,}" =~ xps ]]; then
        DETECTED+=("xps")
    fi
    # Check for Surface Go 3 vs general Surface (matches install.sh)
    if [[ "${SYS_PRODUCT_NAME,,}" =~ surface\ go\ 3 ]]; then
        DETECTED+=("surface-go3")
    elif [[ "${SYS_PRODUCT_NAME,,}" =~ surface ]] || [[ "${SYS_KERNEL,,}" =~ surface ]]; then
        DETECTED+=("surface")
    fi
    # Check for Laptop vs Desktop
    if [ -d /sys/class/power_supply ] && ls /sys/class/power_supply/ 2>/dev/null | grep -q -E "BAT|battery"; then
        DETECTED+=("laptop")
    else
        DETECTED+=("desktop")
    fi

    if [ ${#DETECTED[@]} -gt 0 ]; then
        SYS_ACTIVE_PROFILES=""
        for item in "${DETECTED[@]}"; do
            if [ -z "$SYS_ACTIVE_PROFILES" ]; then
                SYS_ACTIVE_PROFILES="$item"
            else
                SYS_ACTIVE_PROFILES="$SYS_ACTIVE_PROFILES, $item"
            fi
        done
    else
        SYS_ACTIVE_PROFILES="default"
    fi
fi
echo "-> Active Profiles: $SYS_ACTIVE_PROFILES"

echo ""
echo "--> Generating references/hardware.md..."

# Precompute hardware sub-sections
LSCPU_INFO=$(lscpu 2>/dev/null | grep -E "CPU max MHz|CPU min MHz|L3 cache" | sed 's/^[ \t]*/- **/' | sed 's/:[ \t]*/**: /' || true)

LSPCI_GPU_DETAILS=""
if command -v lspci &>/dev/null; then
    LSPCI_GPU_DETAILS=$(lspci -k 2>/dev/null | grep -A 2 -iE "(VGA compatible|3D|Display) controller" | sed 's/^/  /' || true)
fi

DISK_INFO=$(df -h / /home 2>/dev/null || true)

TOUCH_DETAILS=""
if systemctl is-active --quiet "iptsd@dev-hidraw4" 2>/dev/null || systemctl is-active --quiet iptsd 2>/dev/null; then
    TOUCH_DETAILS="${TOUCH_DETAILS}- **Touchscreen**: Intel Precise Touch & Stylus Daemon (iptsd) active\n"
fi
if [ -r /proc/bus/input/devices ]; then
    INPUT_MATCHES=$(grep -E '^N: Name=' /proc/bus/input/devices | sed -E 's/^N: Name="(.*)"$/\1/' | grep -iE 'ELAN|Microsoft Surface Keyboard|Intel HID switches' | awk '!seen[$0]++' || true)
    while IFS= read -r devname; do
        [ -n "$devname" ] && TOUCH_DETAILS="${TOUCH_DETAILS}- **Input Device**: \`$devname\`\n"
    done <<< "$INPUT_MATCHES"
fi

DTX_DETAILS=""
if systemctl is-active --quiet surface-dtx-daemon 2>/dev/null; then
    LATCH_STAT=$(surface dtx get-latchstatus 2>/dev/null || echo "Supported via surface-dtx-daemon")
    DTX_DETAILS="- **Surface DTX Latch**: $LATCH_STAT"
fi

BATTERY_INFO=""
if [ -d /sys/class/power_supply ]; then
    for bat in /sys/class/power_supply/BAT* /sys/class/power_supply/*battery*; do
        if [ -d "$bat" ]; then
            bname=$(basename "$bat")
            bcap=$(cat "$bat/capacity" 2>/dev/null || echo "Unknown")
            bstat=$(cat "$bat/status" 2>/dev/null || echo "Unknown")
            BATTERY_INFO="${BATTERY_INFO}- **$bname**: ${bcap}% (${bstat})\n"
        fi
    done
fi

# --- 10. Generate references/hardware.md ---
HARDWARE_FILE="$SKILL_ROOT/references/hardware.md"
cat << EOF > "$HARDWARE_FILE"
# Hardware Specifications (\`$SYS_HOSTNAME\` - $SYS_PRODUCT_NAME)

Live physical system specifications and active peripherals probed automatically.

## System & Architecture
- **Product / Model**: $SYS_PRODUCT_NAME
- **Hostname**: \`$SYS_HOSTNAME\`
- **Architecture**: $(uname -m)
- **Active Profiles**: $SYS_ACTIVE_PROFILES

## CPU & Processing
- **Processor**: $SYS_CPU
- **Physical Cores / Threads**: $(nproc 2>/dev/null || echo 'Unknown')
$LSCPU_INFO

## Graphics Processing Units (GPUs)
- **Detected GPU(s)**: $SYS_GPU
$LSPCI_GPU_DETAILS

## Memory & Swap
- **Total System RAM**: $SYS_RAM
- **Swap Space**: $(free -h 2>/dev/null | awk '/Swap:/ {print $2}' || echo 'None')

## Storage & Filesystems
\`\`\`
$DISK_INFO
\`\`\`

## Displays & Monitors
- **Primary Display**: $SYS_PRIMARY_DISPLAY
\`\`\`
$MONITOR_DETAILS
\`\`\`

## Input Devices & Peripherals
$(printf '%b' "$TOUCH_DETAILS")$([ -n "$DTX_DETAILS" ] && printf '%s\n' "$DTX_DETAILS")
$(if [ -n "$BATTERY_INFO" ]; then
    echo ""
    echo "### Batteries"
    echo -e "$BATTERY_INFO"
fi)
EOF

echo "--> Generating references/current-state.md..."

# Precompute active session, display manager, and installed Wayland sessions
SESSION_DESKTOP="${XDG_CURRENT_DESKTOP:-unknown}"
COMPOSITOR_INFO=""
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl &>/dev/null; then
    COMPOSITOR_INFO=$(hyprctl version 2>/dev/null | head -n 1 || echo "Hyprland (version query failed)")
elif [[ "${SESSION_DESKTOP,,}" == *cosmic* ]] && command -v cosmic-comp &>/dev/null; then
    COMPOSITOR_INFO=$(cosmic-comp --version 2>/dev/null | head -n 1 || echo "COSMIC (cosmic-comp)")
else
    COMPOSITOR_INFO="$SESSION_DESKTOP (${XDG_SESSION_TYPE:-unknown})"
fi

DISPLAY_MANAGER="none"
if [ -L /etc/systemd/system/display-manager.service ] || [ -e /etc/systemd/system/display-manager.service ]; then
    DM_TARGET=$(basename "$(readlink -f /etc/systemd/system/display-manager.service)")
    DM_STATE=$(systemctl is-active "$DM_TARGET" 2>/dev/null || echo "unknown")
    DISPLAY_MANAGER="\`$DM_TARGET\` (\`$DM_STATE\`)"
fi

WAYLAND_SESSIONS=""
if [ -d /usr/share/wayland-sessions ]; then
    for sfile in /usr/share/wayland-sessions/*.desktop; do
        [ -f "$sfile" ] || continue
        sbase=$(basename "$sfile")
        sname=$(grep -m1 '^Name=' "$sfile" | cut -d= -f2- || echo "$sbase")
        snote=""
        if [ "$sbase" = "plasma.desktop" ] && [ ! -d /usr/share/plasma/shells/org.kde.plasma.desktop ]; then
            snote=" — \`plasma-desktop\` not installed (missing \`org.kde.plasma.desktop\` shell)"
        fi
        WAYLAND_SESSIONS="${WAYLAND_SESSIONS}- \`$sbase\` — $sname$snote\n"
    done
fi

# Precompute key packages
PACKAGE_TABLE=""
PACKAGE_SPECS=(
    "omarchy|Core OS / Tooling"
    "hyprland|Wayland Compositor"
    "cosmic-session|COSMIC Desktop Session"
    "cosmic-comp|COSMIC Wayland Compositor"
    "cosmic-greeter|Display Manager / Session Chooser"
    "plasma-mobile|KDE Plasma Mobile Shell"
    "plasma-desktop|KDE Plasma Desktop Shell"
    "plasma-workspace|Plasma Workspace"
    "plasma-settings|Plasma Mobile Settings"
    "systemsettings|KDE System Settings"
    "kwin|KDE Wayland Compositor"
    "sddm|Display Manager (inactive if another DM enabled)"
    "kitty|Terminal Emulator"
    "alacritty|Terminal Emulator"
    "foot|Terminal Emulator"
    "ghostty|Terminal Emulator"
    "firefox|Web Browser"
    "zen-browser-bin|Web Browser"
    "brave-origin-bin|Web Browser / Webapps"
    "flea|File Manager & Picker"
    "grim|Screenshot Utility"
    "slurp|Region Selector"
    "satty|Screenshot Annotation"
    "swayimg|Image Viewer"
    "jq|JSON Processor"
    "wl-clipboard|Wayland Clipboard"
    "brightnessctl|Display Backlight Control"
    "btop|System Monitor"
    "dolphin|KDE File Manager"
    "konsole|KDE Terminal"
    "neovim|Text Editor"
    "lazygit|Git TUI"
    "surface-dtx-daemon-bin|Surface Tablet Detach Daemon"
    "iptsd|Intel Precise Touch & Stylus Daemon"
    "libpam_pwdfile|PAM PIN Auth Helper"
    "fcitx5|Input Method Framework"
    "localsend|Local File Sharing"
    "droidloom-runtime|Native Wayland Android Runtime"
    "droidloom-gapps|Droidloom Google Apps"
    "superwhisper-bin|Voice Dictation"
    "omarchy-aether|Adaptive Wallpaper Theme Engine"
    "matugen|Material Color Generator"
    "keyd|Keyboard Remapping Daemon"
    "rclone|Cloud Storage Sync / Mount"
    "snapshot|GNOME Camera App"
    "ani-cli|Anime Streaming CLI (English/Sub/Dub)"
    "ani-cli-mx|Anime Streaming CLI (Spanish/Mexico Sources)"
    "wordcraft-bin|Clean-room Word Processor & CLI (\`wordcraft\`, \`wordcraft-cli\`)"
    "gridcraft-bin|Clean-room Spreadsheet & CLI (\`gridcraft\`, \`gridcraft-cli\`)"
    "deckcraft-bin|Clean-room Presentation App & CLI (\`deckcraft\`, \`deckcraft-cli\`)"
    "pdfcraft-bin|Native PDF Workbench & CLI (\`pdfcraft\`, \`pdfcraft-cli\`)"
    "storytold-office|ArtCraft Office Suite Metapackage"
    "artcraft-launcher-bin|ArtCraft Office Suite Launcher"
)
for spec in "${PACKAGE_SPECS[@]}"; do
    pkg="${spec%%|*}"
    purpose="${spec#*|}"
    ver=$(pacman -Q "$pkg" 2>/dev/null | awk '{print $2}' || true)
    if [ -n "$ver" ]; then
        PACKAGE_TABLE="${PACKAGE_TABLE}| ${pkg} | ${ver} | ${purpose} |\n"
    fi
done

if [ -x "$HOME/.local/bin/soloist" ]; then
    soloist_ver=$("$HOME/.local/bin/soloist" --version 2>/dev/null | awk '{print $2}' || echo "installed")
    PACKAGE_TABLE="${PACKAGE_TABLE}| soloist (local) | ${soloist_ver} | Headless Spotify Connect Receiver & Local API |\n"
fi
if [ -x "$HOME/.local/bin/edgepad" ]; then
    PACKAGE_TABLE="${PACKAGE_TABLE}| edgepad (local) | local binary | Touchpad Edge Gesture Daemon |\n"
fi

DAEMON_STATUS=""
for unit in surface-dtx-daemon "iptsd@dev-hidraw4" iio-sensor-proxy cosmic-greeter cosmic-greeter-daemon greetd sddm bluetooth ufw keyd fcitx5; do
    if systemctl is-active "$unit" &>/dev/null; then
        DAEMON_STATUS="${DAEMON_STATUS}- **$unit** (system): \`active\`\n"
    fi
done
USER_DAEMON_STATUS=""
for unit in cosmic-autorotate-tray cosmic-touch-hold-click edgepad spotify-soloist onedrive omarchy-aether-cycler.timer droidloom superwhisper owed omarchy-fcitx5; do
    if systemctl --user is-active "$unit" &>/dev/null; then
        USER_DAEMON_STATUS="${USER_DAEMON_STATUS}- **$unit**: \`active\`\n"
    fi
done

HYPR_ERR_STATUS="N/A — active session is \`$SESSION_DESKTOP\` (Hyprland not running)"
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl &>/dev/null; then
    HYPR_ERRS=$(hyprctl configerrors 2>/dev/null || true)
    HYPR_ERR_STATUS="None (clean)"
    if [ -n "$HYPR_ERRS" ] && [ "$HYPR_ERRS" != "ok" ]; then
        HYPR_ERR_STATUS="Active errors detected (run 'hyprctl configerrors')"
    fi
fi

# --- 11. Generate references/current-state.md ---
CURRENT_STATE_FILE="$SKILL_ROOT/references/current-state.md"
cat << EOF > "$CURRENT_STATE_FILE"
# Current System State

Live system snapshot automatically generated on $(date).

## Operating System & Kernel
- **OS**: $SYS_OS
- **Kernel**: \`$SYS_KERNEL\`
- **Shell**: \`${SHELL:-/usr/bin/bash}\`
- **Active Session**: \`$SESSION_DESKTOP\` (\`${XDG_SESSION_TYPE:-unknown}\`)
- **Compositor**: $COMPOSITOR_INFO
- **Display Manager**: $DISPLAY_MANAGER
- **Active Profiles**: $SYS_ACTIVE_PROFILES

## System Specs & Display
- **Product**: $SYS_PRODUCT_NAME (\`$SYS_HOSTNAME\`)
- **CPU**: $SYS_CPU
- **GPU**: $SYS_GPU
- **RAM**: $SYS_RAM
- **Primary Display**: $SYS_PRIMARY_DISPLAY

## Installed Wayland Sessions
$(printf '%b' "$WAYLAND_SESSIONS")

## Key Installed Packages & Utilities

| Package | Version | Purpose |
|---------|---------|---------|
$(printf '%b' "$PACKAGE_TABLE")

## Active System Daemons & Services
$(printf '%b' "$DAEMON_STATUS")
$(if [ -n "$USER_DAEMON_STATUS" ]; then
    echo ""
    echo "## Active User Services"
    printf '%b' "$USER_DAEMON_STATUS"
fi)

## Compositor Health
- **Hyprland Errors**: $HYPR_ERR_STATUS
EOF

echo "--> Generating SKILL.md from SKILL.md.template..."

# --- 12. Substitute Variables in SKILL.md.template -> SKILL.md ---
TEMPLATE_FILE="$SKILL_ROOT/SKILL.md.template"
OUTPUT_FILE="$SKILL_ROOT/SKILL.md"

if [ ! -f "$TEMPLATE_FILE" ]; then
    echo "Error: Template file $TEMPLATE_FILE not found!" >&2
    exit 1
fi

python3 - "$TEMPLATE_FILE" "$OUTPUT_FILE" \
    "$SYS_HOSTNAME" \
    "$SYS_PRODUCT_NAME" \
    "$SYS_OS" \
    "$SYS_KERNEL" \
    "$SYS_CPU" \
    "$SYS_GPU" \
    "$SYS_PRIMARY_DISPLAY" \
    "$SYS_ACTIVE_PROFILES" << 'PYEOF'
import sys

template_path = sys.argv[1]
output_path = sys.argv[2]

replacements = {
    "{{HOSTNAME}}": sys.argv[3],
    "{{PRODUCT_NAME}}": sys.argv[4],
    "{{OS}}": sys.argv[5],
    "{{KERNEL}}": sys.argv[6],
    "{{CPU}}": sys.argv[7],
    "{{GPU}}": sys.argv[8],
    "{{PRIMARY_DISPLAY}}": sys.argv[9],
    "{{ACTIVE_PROFILES}}": sys.argv[10],
}

with open(template_path, "r", encoding="utf-8") as f:
    content = f.read()

for placeholder, val in replacements.items():
    content = content.replace(placeholder, val)

with open(output_path, "w", encoding="utf-8") as f:
    f.write(content)
PYEOF

echo "======================================================="
echo "  🎉 Skill Personalized Successfully for $SYS_HOSTNAME! "
echo "======================================================="
echo "Files updated:"
echo "  - $SKILL_ROOT/SKILL.md"
echo "  - $HARDWARE_FILE"
echo "  - $CURRENT_STATE_FILE"
echo "======================================================="
