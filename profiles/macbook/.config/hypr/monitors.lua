-- Apple MacBook Pro (16-inch, M4 Pro / Apple Silicon) Display Configuration
-- Internal display: Apple Panel 3456x2234@120Hz with 2.0x integer scaling (1728x1117 viewport)
-- External displays: fallback to preferred mode and auto scale

hl.monitor({ output = "eDP-1", mode = "3456x2234@120", position = "0x0", scale = 2 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- MacBook Pro notch-safe game layout (maximized below 32px notch) and dynamic 60Hz <-> 120Hz refresh on eDP-1
pcall(require, "hypr.games-notch")
