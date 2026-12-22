-- Omarchy Quattro Hyprland Master Configuration
-- Universal entrypoint deployed across all machine profiles

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Load Omarchy defaults.
-- Your own gestures replace Omarchy's defaults.
omarchy_default_gestures = false

require("default.hypr.omarchy")

-- Core cursor, desktop, and input behaviors.
hl.config({
  cursor = {
    inactive_timeout = 3, -- Hide cursor after 3 seconds of inactivity (e.g. watching video)
  },
  input = {
    repeat_rate = 12,   -- macOS factory default (~11-12 Hz, KeyRepeat = 6)
    repeat_delay = 375, -- macOS factory default (~375 ms, InitialKeyRepeat = 25)
    -- Force discrete scroll wheel click emulation globally for XWayland games (fixes G903 hi-res scroll in Dota 2)
    emulate_discrete_scroll = 2,
  },
})

-- Logitech G903 LIGHTSPEED per-device scroll rule (portable USB peripheral)
hl.device({
  name = "logitech-g903-ls-1",
  scroll_factor = 1.0,
  natural_scroll = false,
})

-- Inhibit idle (screensaver & sleep) when any window is fullscreen (e.g. YouTube, Netflix, media players, games)
o.window(".*", { idle_inhibit = "fullscreen" })

-- Float zbar barcode/QR reader window
o.window("^zbar$", { float = true, center = true })

-- Float and center Quick Spotify window (Omarchy plugin and standalone)
o.window({ class = "^(org\\.quickshell|quick-spotify)$", title = "^Quick Spotify$" }, {
  float = true,
  center = true,
  size = { 980, 720 },
})

-- Load core personal keybinding overrides.
require("hypr.bindings-common")

-- Dynamically and safely load machine profile overrides if present.
pcall(require, "hypr.monitors")
pcall(require, "hypr.input")
pcall(require, "hypr.bindings-profile")
pcall(require, "hypr.bindings")
pcall(require, "hypr.omacast")
pcall(require, "hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")



