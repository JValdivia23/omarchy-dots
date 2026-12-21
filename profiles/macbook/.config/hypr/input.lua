-- Apple MacBook Pro (16-inch, M4 Pro) Touchpad & Input Configuration
-- Touchpad: apple-mtp-multi-touch
-- Keyboard: apple-mtp-keyboard

hl.config({
  input = {
    touchpad = {
      -- Natural (inverse) scrolling
      natural_scroll = true,

      -- Native macOS press-to-click (1-finger press = left, 2-finger press = right, 3-finger press = middle)
      tap_to_click = false,
      tap_and_drag = false,
      clickfinger_behavior = true,
      middle_button_emulation = false,

      -- Smooth touchpad scroll speed
      scroll_factor = 0.4,

      -- Enable palm rejection while typing (libinput DWT)
      disable_while_typing = true,

      -- Disable 3-finger drag so 3-finger swipe gestures respond immediately
      drag_3fg = 0,
    },
  },
})

-- Unset Omarchy 4.6 default gestures before defining custom overrides
hl.gesture({ fingers = 3, direction = "left",  action = "unset" })
hl.gesture({ fingers = 3, direction = "right", action = "unset" })
hl.gesture({ fingers = 3, direction = "up",    action = "unset" })
hl.gesture({ fingers = 3, direction = "down",  action = "unset" })
hl.gesture({ fingers = 4, direction = "left",  action = "unset" })
hl.gesture({ fingers = 4, direction = "right", action = "unset" })

-- Multi-finger Touchpad Gestures (aligned with laptop profiles)
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up",         action = "fullscreen" })
hl.gesture({ fingers = 3, direction = "down",       action = "close" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })

-- MacBook Pro Globe/Fn tap to cycle input language (us <-> latam)
pcall(require, "hypr.fn-language")
