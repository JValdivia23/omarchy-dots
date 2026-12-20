-- MacBook Pro (eDP-1) notch-safe gaming, dynamic 60Hz <-> 120Hz refresh rate,
-- and focus-aware Dota 2 keyboard mode (F1-F12 + Left Command <-> Left Alt).
--
-- 1. Omarchy's default steam.lua forces native games into true fullscreen
--    (fullscreen = 2, y = 0..1117), which draws the top HUD behind the 32px
--    logical (64px physical) camera notch on eDP-1. On eDP-1 only, convert
--    fullscreen games to maximized (fullscreen = 1) with zero gaps/borders so
--    they fill 1728x1085 cleanly below the notch strip while external monitors
--    keep normal true fullscreen.
-- 2. Keep eDP-1 at its battery-friendly saved refresh rate (60Hz) for normal
--    desktop use, automatically boost to 120Hz while any game is open on eDP-1,
--    and restore the saved rate when the last game closes or moves off eDP-1.
-- 3. While Dota 2 has focus, flip hid_apple fnmode=2 (top row sends F1-F12) and
--    enable XKB altwin:swap_lalt_lwin (Left Command acts as Left Alt, Left
--    Option acts as Super without stuck modifiers). Switching away or quitting
--    Dota 2 immediately restores the user's base fnmode and normal kb_options.

local NOTCH_MONITOR = "eDP-1"
local GAME_REFRESH_HZ = 120
local FALLBACK_IDLE_HZ = 60
local FNMODE_PATH = "/sys/module/hid_apple/parameters/fnmode"
local FNMODE_STATE_FILE = (os.getenv("XDG_STATE_HOME") or ((os.getenv("HOME") or "") .. "/.local/state"))
  .. "/macbook-fnmode-base"
local DOTA_KB_OPT = "altwin:swap_lalt_lwin"

-- Strip compositor overhead on game windows and keep display awake while focused
-- (maximized/fullscreen:1 games may not satisfy idle_inhibit = "fullscreen").
o.window({ tag = "game" }, {
  no_blur = true,
  no_shadow = true,
  border_size = 0,
  rounding = 0,
  idle_inhibit = "focus",
})

-- Edge-to-edge maximized windows with no wasted outer gaps or borders.
hl.workspace_rule({
  workspace = "f[1]",
  gaps_in = 0,
  gaps_out = 0,
  no_border = true,
})

local function is_game(window)
  return window ~= nil and (o.has_tag(window, "game") or o.has_tag(window, "steam-game"))
end

local function is_dota(window)
  if window == nil then
    return false
  end
  local cls = (window.class or ""):lower()
  if cls == "dota2" or cls == "steam_app_570" then
    return true
  end
  return cls ~= "steam" and (window.title or "") == "Dota 2"
end

local function read_trimmed(path)
  local file = io.open(path, "r")
  if not file then
    return nil
  end
  local content = file:read("*a") or ""
  file:close()
  return content:match("^%s*(.-)%s*$")
end

local function base_fnmode()
  local saved = read_trimmed(FNMODE_STATE_FILE)
  if saved == "2" or saved == "3" then
    return saved
  end
  return "3"
end

local function write_fnmode(value)
  if read_trimmed(FNMODE_PATH) == value then
    return
  end
  local file = io.open(FNMODE_PATH, "w")
  if not file then
    return
  end
  file:write(value .. "\n")
  file:close()
end

local function strip_kb_option(opts, target)
  local kept = {}
  for item in (opts or ""):gmatch("[^,]+") do
    local trimmed = item:match("^%s*(.-)%s*$")
    if trimmed ~= "" and trimmed ~= target then
      table.insert(kept, trimmed)
    end
  end
  return table.concat(kept, ",")
end

local function add_kb_option(opts, target)
  local cleaned = strip_kb_option(opts, target)
  if cleaned == "" then
    return target
  end
  return cleaned .. "," .. target
end

local dota_kb_active = false
local saved_kb_options = nil

local function sync_dota_keyboard(window)
  local current_opts = hl.get_config("input.kb_options") or ""

  if is_dota(window) then
    write_fnmode("2")
    if not dota_kb_active then
      saved_kb_options = strip_kb_option(current_opts, DOTA_KB_OPT)
      dota_kb_active = true
      local target_opts = add_kb_option(saved_kb_options, DOTA_KB_OPT)
      if target_opts ~= current_opts then
        hl.config({ input = { kb_options = target_opts } })
      end
    end
  else
    write_fnmode(base_fnmode())
    if dota_kb_active or current_opts:find(DOTA_KB_OPT, 1, true) then
      local restore_opts = saved_kb_options ~= nil and saved_kb_options or strip_kb_option(current_opts, DOTA_KB_OPT)
      dota_kb_active = false
      saved_kb_options = nil
      if restore_opts ~= current_opts then
        hl.config({ input = { kb_options = restore_opts } })
      end
    end
  end
end

local function on_notch_monitor(window)
  return window ~= nil and window.monitor ~= nil and window.monitor.name == NOTCH_MONITOR
end

local function find_edp()
  for _, monitor in ipairs(hl.get_monitors()) do
    if monitor.name == NOTCH_MONITOR then
      return monitor
    end
  end
  return nil
end

local boosted = false
local sync_pending = false

local function enforce_notch_safe(window)
  if not is_game(window) or not on_notch_monitor(window) then
    return
  end

  if (window.fullscreen or 0) == 2 then
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset", window = window }))
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set", window = window }))
  end
end

local function sync_state()
  sync_pending = false

  sync_dota_keyboard(hl.get_active_window())

  local game_on_edp = false
  for _, window in ipairs(hl.get_windows()) do
    if is_game(window) and on_notch_monitor(window) then
      game_on_edp = true
      enforce_notch_safe(window)
    end
  end

  local edp = find_edp()
  if not edp or edp.is_mirror then
    return
  end

  local current_hz = edp.refresh_rate or 0

  if game_on_edp then
    if current_hz < (GAME_REFRESH_HZ - 1) then
      boosted = true
      hl.monitor({
        output = NOTCH_MONITOR,
        mode = string.format("%dx%d@%d", edp.width, edp.height, GAME_REFRESH_HZ),
      })
    end
  elseif boosted or current_hz > (FALLBACK_IDLE_HZ + 1) then
    boosted = false
    if o.monitor_settings and o.monitor_settings.apply then
      o.monitor_settings.apply(false, NOTCH_MONITOR)
    else
      hl.monitor({
        output = NOTCH_MONITOR,
        mode = string.format("%dx%d@%d", edp.width, edp.height, FALLBACK_IDLE_HZ),
      })
    end
  end
end

local function schedule_sync(delay_ms)
  if sync_pending then
    return
  end
  sync_pending = true
  hl.timer(sync_state, { type = "oneshot", timeout = delay_ms or 50 })
end

-- Always sync briefly after window.open so dynamically tagged native Steam
-- games (tagged by default/hypr/apps/steam.lua in the same tick) are caught.
hl.on("window.open", function()
  schedule_sync(80)
end)

hl.on("window.fullscreen", function(window)
  if is_game(window) and on_notch_monitor(window) then
    enforce_notch_safe(window)
    schedule_sync(30)
  end
end)

hl.on("window.move_to_workspace", function(window)
  if is_game(window) then
    schedule_sync(50)
  end
end)

hl.on("window.active", function(window)
  sync_dota_keyboard(window)
end)

hl.on("window.destroy", function(window)
  if is_game(window) or boosted or dota_kb_active then
    schedule_sync(60)
  end
end)

hl.on("config.reloaded", function()
  dota_kb_active = false
  saved_kb_options = nil
  schedule_sync(80)
end)
