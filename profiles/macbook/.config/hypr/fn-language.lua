-- MacBook Pro (Apple MTP keyboard) macOS-style Globe/Fn tap to switch input language.
--
-- Apple MTP emits KEY_FN (evdev 464 -> XKB keycode 472) on press/release, and
-- fcitx5 forwards a duplicate press/release pair via hl-virtual-keyboard-fcitx5.
-- Trigger `omarchy-input-method cycle` ONLY when Fn is tapped and released alone
-- (within TAP_MAX_MS, with no other key or modifier pressed, outside games, and
-- debounced against duplicate virtual-keyboard events), so Fn+F1..F12,
-- Fn+BackSpace (Delete), and Fn+Arrows keep working untouched.

local prev = rawget(_G, "__macbook_fn_language")
if prev and type(prev.stop) == "function" then
  prev.stop()
end

local FN_KEYCODE = 472
local TAP_MAX_MS = 450
local COOLDOWN_MS = 180

local BLOCKING_MODS = {
  "Control_L", "Control_R",
  "Alt_L", "Alt_R",
  "Super_L", "Super_R",
  "Shift_L", "Shift_R",
  "Meta_L", "Meta_R",
}

local M = { subscriptions = {} }
_G.__macbook_fn_language = M

local fn_down = false
local fn_used = false
local cooldown = false

local function any_mod_down()
  for _, key in ipairs(BLOCKING_MODS) do
    if hl.is_key_down(key) then
      return true
    end
  end
  return false
end

local function in_game()
  local win = hl.get_active_window()
  if not win then
    return false
  end
  if type(o) == "table" and type(o.has_tag) == "function" then
    local ok, matched = pcall(o.has_tag, win, "game")
    if ok then
      return matched == true
    end
  end
  for _, tag in ipairs(win.tags or {}) do
    if tag == "game" or tag == "game*" then
      return true
    end
  end
  return false
end

M.tap_timer = hl.timer(function()
  M.tap_timer:set_enabled(false)
  fn_used = true
end, { type = "repeat", timeout = TAP_MAX_MS })
M.tap_timer:set_enabled(false)

M.cooldown_timer = hl.timer(function()
  M.cooldown_timer:set_enabled(false)
  cooldown = false
end, { type = "repeat", timeout = COOLDOWN_MS })
M.cooldown_timer:set_enabled(false)

local function on_key(keycode, _, state)
  if keycode == FN_KEYCODE then
    if state == 1 then
      if not fn_down then
        fn_down = true
        fn_used = any_mod_down()
        if not fn_used then
          M.tap_timer:set_timeout(TAP_MAX_MS)
        end
      end
    elseif state == 0 then
      if fn_down then
        local should_trigger = (not fn_used) and (not cooldown) and (not any_mod_down()) and (not in_game())
        fn_down = false
        fn_used = false
        M.tap_timer:set_enabled(false)
        if should_trigger then
          cooldown = true
          M.cooldown_timer:set_timeout(COOLDOWN_MS)
          hl.dispatch(hl.dsp.exec_cmd("omarchy-input-method cycle"))
        end
      end
    end
  elseif fn_down and state == 1 then
    fn_used = true
    M.tap_timer:set_enabled(false)
  end
end

table.insert(M.subscriptions, hl.on("input.keyboard.key", on_key))

function M.stop()
  fn_down = false
  fn_used = false
  cooldown = false
  M.tap_timer:set_enabled(false)
  M.cooldown_timer:set_enabled(false)
  for _, sub in ipairs(M.subscriptions) do
    pcall(function() sub:remove() end)
  end
  M.subscriptions = {}
  _G.__macbook_fn_language = nil
end
