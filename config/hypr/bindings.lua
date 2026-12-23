-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- HYPER = SUPER + CTRL + ALT
local SUPER = "SUPER"
local SUPER_SHIFT = SUPER .. " + SHIFT"
local HYPER = SUPER .. " + CTRL + ALT"
local HYPER_SHIFT = HYPER .. " + SHIFT"

-- Bindings in this file replace Omarchy's defaults on the same keys instead of
-- running alongside them. Only the first bind of a key drops the default, so a
-- press/release pair can share it.
local claimed = {}
local function bind(keys, ...)
  if not claimed[keys] then
    hl.unbind(keys)
    claimed[keys] = true
  end
  o.bind(keys, ...)
end

local function combo(modifier, key)
  return modifier .. " + " .. key
end

local function bind_hyper(key, description, dispatcher)
  local super_key = combo(SUPER, key)
  local hyper_key = combo(HYPER, key)

  hl.unbind(super_key)
  bind(hyper_key, description, dispatcher)
end

-- Toggle Mousetrap's keyboard grid.
-- Hyprland 0.56.2 silently drops "SPACE"-keysym binds with SHIFT during
-- config load, so the bind uses the space keycode (65) instead of the keysym.
hl.unbind(combo(SUPER_SHIFT, "SPACE"))  -- was: Toggle top bar
bind("SUPER + SHIFT + code:65", "Toggle Mousetrap", hl.dsp.global("mousetrap:toggle"))

-- Omarchy menu (default disabled via omarchy_default_bindings).
-- bind(combo(SUPER, "SPACE"), "Omarchy menu", { menu = "root" })

-- Close the active window.
hl.unbind(combo(SUPER, "W"))  -- was: Close window
bind(combo(SUPER, "Q"), "Close window", hl.dsp.window.close())

-- New terminal: HYPER+T (replaces SUPER+RETURN).
hl.unbind(combo(SUPER, "RETURN"))  -- was: Terminal
bind_hyper("T", "Terminal", { omarchy = "terminal" })

-- Quake console: HYPER+SHIFT+T (alongside the default SUPER+`).
bind(combo(HYPER_SHIFT, "T"), "Toggle Quake console", hl.dsp.workspace.toggle_special("qconsole"))

-- Vim-style window focus with HYPER + h/j/k/l.
-- Only the axis matching the workspace slide animation hops workspaces when
-- no window lies in that direction; the other axis stays inside the current
-- workspace. Horizontal slide -> h/l hop, vertical slidevert -> j/k hop.
-- A hop only counts when focus actually moved along the requested axis, so a
-- sideways grab (HYPER+J landing on the window to the right) hops instead.
-- When hopping, lands on the window at the edge we entered from:
--   right -> leftmost window of the next workspace
--   left  -> rightmost window of the previous workspace
--   down  -> topmost window of the next workspace
--   up    -> bottommost window of the previous workspace

-- Single source of truth is the workspaces animation style in looknfeel.lua:
-- a "vert" style (slidevert/slidefadevert) means vertical. Read once here
-- since looknfeel.lua reloads together with this file anyway.
local function workspace_animation_is_vertical()
  if type(io) ~= "table" or type(io.open) ~= "function" then return false end
  if type(os) ~= "table" or type(os.getenv) ~= "function" then return false end
  local ok, text = pcall(function()
    local home = os.getenv("HOME") or ""
    local path = home .. "/.config/hypr/looknfeel.lua"
    local file = assert(io.open(path, "r"))
    local contents = file:read("*a") or ""
    file:close()
    return contents
  end)
  if not ok or type(text) ~= "string" then return false end
  local leaf = text:match('hl%.animation%s*%(%s*%{[^}]*leaf%s*=%s*"workspaces"[^}]*%}')
  if not leaf then return false end
  local style = leaf:match('style%s*=%s*"([^"]+)"')
  if not style then return false end
  return style:find("vert") ~= nil
end

local workspace_is_vertical = workspace_animation_is_vertical()

-- Workspace hopping follows the slide animation: l/r for a horizontal slide,
-- u/d for a vertical one.
local function hops_workspaces(direction)
  local horizontal = direction == "l" or direction == "r"
  return horizontal ~= workspace_is_vertical
end

-- A hop only counts when focus actually moved along the requested axis.
-- Hyprland's directional focus falls back to the nearest window when nothing
-- lies ahead, so with a side-by-side A|B split HYPER+J would land on B (to
-- the right) instead of hopping: B is not below A, so hop instead.
local function center_of(win)
  if not win or type(win.at) ~= "table" or type(win.size) ~= "table" then return nil end
  return win.at.x + win.size.x / 2, win.at.y + win.size.y / 2
end

local function moved_in_direction(before, after, direction)
  if not before or not after or before.address == after.address then return false end
  local x0, y0 = center_of(before)
  local x1, y1 = center_of(after)
  -- No geometry to judge by: trust the address change (previous behavior).
  if not x0 or not x1 then return true end
  if direction == "l" then return x1 < x0 end
  if direction == "r" then return x1 > x0 end
  if direction == "u" then return y1 < y0 end
  return y1 > y0
end

local function focus_or_workspace(direction)
  local before = hl.get_active_window()
  hl.dispatch(hl.dsp.focus({ direction = direction }))
  local after = hl.get_active_window()
  local moved = moved_in_direction(before, after, direction)
  if not moved and hops_workspaces(direction) then
    local fallback = (direction == "l" or direction == "u") and "e-1" or "e+1"
    hl.dispatch(hl.dsp.focus({ workspace = fallback }))

    -- Focus the edge window on the workspace we just entered.
    local horizontal = direction == "l" or direction == "r"
    -- +1 -> minimize coordinate (leftmost/topmost), -1 -> maximize (rightmost/bottommost).
    local sign = (direction == "r" or direction == "d") and 1 or -1

    local monitor = hl.get_active_monitor()
    if monitor and monitor.active_workspace then
      local ws_id = monitor.active_workspace.id
      local best = nil
      local best_key = nil
      for _, w in ipairs(hl.get_windows()) do
        if w.visible and w.workspace and w.workspace.id == ws_id
          and w.monitor and w.monitor.id == monitor.id
          and type(w.at) == "table" and type(w.size) == "table"
          -- Never land on pinned windows (Ardia PiP): they follow every workspace.
          and not w.pinned
          and not tostring(w.class or ""):match("^ardia%-pip%-")
        then
          local cx = w.at.x + w.size.x / 2
          local cy = w.at.y + w.size.y / 2
          -- Tie-break along the other axis: topmost for l/r, leftmost for u/d.
          local key = horizontal and (sign * cx + cy / 100000) or (sign * cy + cx / 100000)
          if best_key == nil or key < best_key then
            best_key = key
            best = w
          end
        end
      end
      if best then
        hl.dispatch(hl.dsp.focus({ window = "address:" .. best.address }))
      end
    end
  end
end

local directional_bindings = {
  { key = "H", direction = "l", focus_base = "Focus left", move_description = "Move/stack window left" },
  { key = "J", direction = "d", focus_base = "Focus down", move_description = "Move window down in column" },
  { key = "K", direction = "u", focus_base = "Focus up", move_description = "Move window up in column" },
  { key = "L", direction = "r", focus_base = "Focus right", move_description = "Move/stack window right" },
}

local function bind_focus(binding)
  bind_hyper(binding.key, binding.focus_description, function()
    focus_or_workspace(binding.direction)
  end)
end

for _, binding in ipairs(directional_bindings) do
  -- Keybinding menu text tracks which axis currently hops workspaces.
  local hop_word = (binding.direction == "l" or binding.direction == "u") and "previous workspace" or "next workspace"
  binding.focus_description = binding.focus_base .. (hops_workspaces(binding.direction) and (", or " .. hop_word) or "")
  bind_focus(binding)
end

-- fullscreen and floating
bind(combo(HYPER, "F"), "Toggle window floating", hl.dsp.window.float({ action = "toggle" }))
bind(combo(HYPER_SHIFT, "F"), "Zoom window to edges", hl.dsp.window.fullscreen({ mode = "maximized" }))
-- bind("SUPER + CTRL + ALT + SHIFT + F", "Full screen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

-- Toggle workspace layout (dwindle <-> scrolling) with HYPER+A.
bind_hyper("A", "Toggle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

-- Pseudo window: HYPER+P (replaces SUPER+P).
hl.unbind(combo(SUPER, "P"))  -- was: Pseudo window
bind(combo(HYPER, "P"), "Pseudo window", hl.dsp.window.pseudo())

-- Resize the active window through size presets.
-- HYPER+. steps up, HYPER+, steps down, wrapping around at the ends.
-- In the scrolling layout this cycles the native column-width presets
-- (scrolling.explicit_column_widths, set in looknfeel.lua); in other layouts
-- the window itself is resized to the preset fraction of the monitor.
local RESIZE_PRESETS = { 0.33, 0.50, 0.67, 0.85 }

-- Index of the next preset in `direction` (+1 up, -1 down) from the current
-- width fraction, skipping the preset the window is already at.
-- The epsilon absorbs the gaps/borders around the window.
local function next_preset_index(current, direction)
  local epsilon = 0.02
  if direction > 0 then
    for i, preset in ipairs(RESIZE_PRESETS) do
      if preset > current + epsilon then
        return i
      end
    end
    return 1
  end
  for i = #RESIZE_PRESETS, 1, -1 do
    if RESIZE_PRESETS[i] < current - epsilon then
      return i
    end
  end
  return #RESIZE_PRESETS
end

-- Resize toward an absolute size. Dwindle moves the split the same way for
-- both sides of it, so the right/bottom window goes the opposite way (and gets
-- stuck small). If an axis got no closer to its target, push it the other way.
local function resize_window_to(win, width, height)
  local selector = "address:" .. win.address
  local old_x, old_y = win.size.x, win.size.y
  hl.dispatch(hl.dsp.window.resize({ x = width, y = height, relative = false, window = selector }))

  local new = hl.get_window(selector)
  if not new or new.floating then
    return
  end

  local function correction(old, now, target)
    local missed = math.abs(now - target) > 2 and math.abs(now - target) >= math.abs(old - target)
    return missed and math.floor(now - target + 0.5) or 0
  end

  local x = correction(old_x, new.size.x, width)
  local y = correction(old_y, new.size.y, height)
  if x ~= 0 or y ~= 0 then
    hl.dispatch(hl.dsp.window.resize({ x = x, y = y, relative = true, window = selector }))
  end
end

local function resize_window_preset(direction)
  local win = hl.get_active_window()
  local monitor = hl.get_active_monitor()
  if not win or not win.size or not monitor then
    return
  end

  -- In the scrolling layout, absolute resizeactive gets clamped by the
  -- viewport (which made the presets creep in increments), so use the
  -- layout's own preset cycle instead.
  local workspace = monitor.active_workspace
  if not win.floating and workspace and workspace.tiled_layout == "scrolling" then
    hl.dispatch(hl.dsp.layout(direction > 0 and "colresize +conf" or "colresize -conf"))
    return
  end

  -- Window and monitor sizes use the same scaled (logical) coordinates.
  local monitor_width = monitor.width / monitor.scale
  local monitor_height = monitor.height / monitor.scale
  local preset = RESIZE_PRESETS[next_preset_index(win.size.x / monitor_width, direction)]
  resize_window_to(
    win,
    math.floor(monitor_width * preset + 0.5),
    math.floor(monitor_height * preset + 0.5)
  )
end

local resize_bindings = {
  -- Keysym names must be lower-case: xkbcommon calls this key "comma",
  -- and the upper-case "COMMA" does not match (same note in omarchy defaults).
  { key = "comma", description = "Previous size preset", direction = -1 },
  { key = "period", description = "Next size preset", direction = 1 },
}

local function bind_resize(binding)
  bind(combo(HYPER, binding.key), binding.description, function()
    resize_window_preset(binding.direction)
  end)
end

for _, binding in ipairs(resize_bindings) do
  bind_resize(binding)
end

-- Area screenshot: HYPER+S.
bind(combo(HYPER, "S"), "Area screenshot", "omarchy-capture-screenshot")

-- Fullscreen screenshot: HYPER+SHIFT+S.
bind(combo(HYPER_SHIFT, "S"), "Fullscreen screenshot", "omarchy-capture-screenshot fullscreen")

-- Switch workspaces with HYPER + 1-10.
-- Use Omarchy's per-monitor helpers, not raw ids: each monitor owns a block of
-- ten (laptop 1-10, external 11-20, ...), and raw ids from another monitor's
-- block get renumbered into the focused monitor's block on the next reconcile.
for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  bind(combo(HYPER, key), "Switch to workspace " .. workspace, o.workspaces.focus(workspace))
  bind(combo(HYPER_SHIFT, key), "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))

  -- Drop the SUPER originals (switch, move, move silently). SUPER+SHIFT+1 is
  -- 1Password (bound above, so skipped). Nevermind's SUPER+SHIFT+2 binds the
  -- "2" keysym, not the keycode, so it is unaffected.
  hl.unbind(combo(SUPER, key))
  if workspace > 1 then hl.unbind(combo(SUPER_SHIFT, key)) end
  hl.unbind(combo(SUPER .. " + SHIFT + ALT", key))
end

-- macOS-style screenshots: CMD+SHIFT+3 fullscreen, CMD+SHIFT+4 area.
-- Bound after the loop above, which unbinds SUPER+SHIFT+digits.
bind(combo(SUPER_SHIFT, "code:12"), "Fullscreen screenshot", "omarchy-capture-screenshot fullscreen")
bind(combo(SUPER_SHIFT, "code:13"), "Area screenshot", "omarchy-capture-screenshot")

-- Previously visited workspace: HYPER+TAB.
bind(combo(HYPER, "TAB"), "Former workspace", hl.dsp.focus({ workspace = "previous" }))

-- Move windows with HYPER + SHIFT + h/j/k/l.
-- In the scrolling layout, left/right walk a window across columns: it joins
-- the neighbouring column when it is alone and pops back out into its own
-- column when it is already stacked (the layout's consume_or_expel pair).
-- Up/down reorder within the column. Other layouts use the normal move.
local function move_window(direction)
  local monitor = hl.get_active_monitor()
  local layout = monitor and monitor.active_workspace and monitor.active_workspace.tiled_layout
  if layout == "scrolling" and direction == "l" then
    hl.dispatch(hl.dsp.layout("consume_or_expel prev"))
  elseif layout == "scrolling" and direction == "r" then
    hl.dispatch(hl.dsp.layout("consume_or_expel next"))
  else
    hl.dispatch(hl.dsp.window.move({ direction = direction }))
  end
end

-- On the workspace-hopping axis (see hops_workspaces) a window reorders within
-- its column first, and moves to the adjacent workspace from the column's edge.

-- Whether another tiled window on the same workspace lies that way, in line
-- with this one.
local function has_neighbor(win, direction)
  local x, y = center_of(win)
  if not x then return false end
  local horizontal = direction == "l" or direction == "r"
  local sign = (direction == "r" or direction == "d") and 1 or -1

  for _, other in ipairs(hl.get_windows()) do
    local ox, oy = center_of(other)
    if ox and other.address ~= win.address and not other.floating
      and other.workspace and other.workspace.id == win.workspace.id
    then
      local ahead, offset, span
      if horizontal then
        ahead, offset, span = (ox - x) * sign, oy - y, (win.size.y + other.size.y) / 2
      else
        ahead, offset, span = (oy - y) * sign, ox - x, (win.size.x + other.size.x) / 2
      end
      if ahead > 1 and math.abs(offset) < span then return true end
    end
  end
  return false
end

-- Takes the window along to the previous/next of this monitor's ten
-- workspaces, empty ones included. Stops at the first and last.
local function move_to_adjacent_workspace(win, step)
  local id = win.workspace.id
  if id < 1 then return end -- special workspace (scratchpad)
  local slot = (id - 1) % 10 + 1
  local target = slot + step
  if target < 1 or target > 10 then return end
  o.workspaces.move_window(target)()
end

for _, binding in ipairs(directional_bindings) do
  local direction = binding.direction
  local description = binding.move_description
  if hops_workspaces(direction) then
    local hop_word = (direction == "l" or direction == "u") and "previous workspace" or "next workspace"
    description = description .. ", or to " .. hop_word
  end

  bind(combo(HYPER_SHIFT, binding.key), description, function()
    local win = hl.get_active_window()
    if hops_workspaces(direction) and win and win.workspace
      and (win.floating or not has_neighbor(win, direction))
    then
      move_to_adjacent_workspace(win, (direction == "l" or direction == "u") and -1 or 1)
    else
      move_window(direction)
    end
  end)
end

-- Window overview: HYPER+O.
-- hyprview doesn't build on Hyprland 0.56.2 yet; binding is inert until then.
bind(combo(HYPER, "O"), "Window overview", "hyprctl dispatch hyprview:toggle")

-- Browser: HYPER+G opens a new Ardia window. ardia-new-window hands it to the
-- running Ardia over its socket (~100ms) instead of starting a second browser
-- process (~260ms), and falls back to `omarchy launch browser` when closed.
bind_hyper("G", "Browser", os.getenv("HOME") .. "/.bin/ardia-new-window")

-- 1Password: SUPER+SHIFT+1 (replaces moving a window to workspace 1).
hl.unbind(combo(SUPER_SHIFT, "code:10"))
bind(combo(SUPER_SHIFT, "code:10"), "1Password", { launch = "1password" })
o.window({ class = "^com\\.onepassword\\.OnePassword$" }, { float = true })

-- macOS-style app shortcuts: SUPER + key forwards CTRL + key to the focused
-- app, like Omarchy's universal SUPER+C/V/X clipboard bindings.
-- SUPER + SHIFT + key forwards CTRL + SHIFT + key (reopen tab, save as, ...).
-- The down/up split works around Hyprland send_shortcut sometimes leaving
-- synthetic key state stuck/repeating.
-- https://github.com/hyprwm/Hyprland/discussions/14099
local function send_ctrl(key, shift)
  return function()
    local mods = shift and "CTRL SHIFT" or "CTRL"
    -- Keep Ctrl+K for previous thread in T3. Super+K opens its palette.
    if key == "K" and not shift then
      local window = hl.get_active_window()
      if window and window.class == "com.t3tools.T3Code" then
        mods = "CTRL ALT"
      end
    end
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

-- Any default on these keys is dropped first (SUPER+F was fullscreen,
-- SUPER+SHIFT+N the editor, and so on).
local app_shortcuts = {
  { key = "T", description = "New tab", shift_description = "Reopen closed tab" },
  { key = "W", description = "Close tab", shift_description = "Close window" },
  { key = "R", description = "Reload", shift_description = "Hard reload" },
  { key = "P", description = "Print" },
  { key = "A", description = "Select all" },
  { key = "S", description = "Save", shift_description = "Save as" },
  { key = "F", description = "Find" },
  { key = "K", description = "Search" },
  { key = "L", description = "Address bar" },
  { key = "Z", description = "Undo", shift_description = "Redo" },
  { key = "N", description = "New", shift_description = "New private window" },
}

for _, shortcut in ipairs(app_shortcuts) do
  local shift_description = shortcut.shift_description or ("Ctrl+Shift+" .. shortcut.key)
  hl.unbind(combo(SUPER, shortcut.key))
  hl.unbind(combo(SUPER_SHIFT, shortcut.key))
  bind(combo(SUPER, shortcut.key), shortcut.description, send_ctrl(shortcut.key))
  bind(combo(SUPER_SHIFT, shortcut.key), shift_description, send_ctrl(shortcut.key, true))
end

-- Universal copy/paste (restored from Omarchy defaults, lost with
-- omarchy_default_bindings = false). Terminal-aware: sends Ctrl+Shift+C/V
-- in terminals, plain Ctrl+C/V elsewhere. Cut is plain Ctrl+X everywhere.
local function active_window_is_terminal()
  local window = hl.get_active_window()
  if not window then
    return false
  end
  for _, tag in ipairs(window.tags or {}) do
    if tag:gsub("%*$", "") == "terminal" then
      return true
    end
  end
  return false
end

local function universal_clipboard_shortcut(default_mods, default_key, terminal_mods, terminal_key)
  return function()
    if active_window_is_terminal() then
      send_ctrl(terminal_key, terminal_mods:find("SHIFT") ~= nil)()
    else
      -- send_ctrl only knows CTRL [+ SHIFT]; mods here are always CTRL-based.
      send_ctrl(default_key, default_mods:find("SHIFT") ~= nil)()
    end
  end
end

hl.unbind(combo(SUPER, "C"))
bind(combo(SUPER, "C"), "Universal copy", universal_clipboard_shortcut("CTRL", "C", "CTRL SHIFT", "C"))
hl.unbind(combo(SUPER, "V"))
bind(combo(SUPER, "V"), "Universal paste", universal_clipboard_shortcut("CTRL", "V", "CTRL SHIFT", "V"))
hl.unbind(combo(SUPER, "X"))
bind(combo(SUPER, "X"), "Universal cut", send_ctrl("X"))

-- Disable SUPER+SHIFT+SPACE (was: Toggle top bar).
hl.unbind(combo(SUPER_SHIFT, "SPACE"))

-- Disable monitor scaling on SUPER (+ALT) + "-" (code:61 on the Spanish
-- layout, "/" on US). Scale stays as set in monitors.lua.
hl.unbind(combo(SUPER, "code:61"))        -- was: Monitor scaling up
hl.unbind(combo(SUPER .. " + ALT", "code:61"))  -- was: Monitor scaling down

-- SUPER+S (was: Toggle scratchpad) is now the app "Save" shortcut above.

-- Dictation: HYPER+V hold-to-talk. Superwhisper registers the key itself (its
-- "hold" shortcut), so only free it from Omarchy here.
hl.unbind(combo(HYPER, "V"))

-- Clipboard manager: SUPER+SHIFT+V (same action as the default SUPER+CTRL+V).
bind(combo(SUPER_SHIFT, "V"), "Clipboard manager", "omarchy-shell shell toggle omarchy.clipboard")

-- Keybindings menu: SUPER+CTRL+K toggles it (replaces the default Herdr keybindings).
bind("SUPER + CTRL + K", "Keybindings", { menu = "learn.keybindings" })

-- Emojis
hl.unbind(combo(SUPER_SHIFT, "E"))
bind(combo(SUPER_SHIFT, "E"), "Emoji", { launch = "omarchy menu emoji" })

-- Dictation keys from before Alt + Space and Right Alt became the defaults.
-- Remove these lines to give the keys back to applications.
if o.dictation_installed and o.dictation_installed() then
  bind("SUPER + CTRL + X", "Toggle dictation", "omarchy-dictation toggle")
  o.bind_hold("F9", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
end

-- Media keys (restored from Omarchy defaults, lost with
-- omarchy_default_bindings = false in hyprland.lua).
-- Volume controls the speaker DSP sink via omarchy-audio-output-volume.
bind("XF86AudioRaiseVolume", "Volume up", { audio = "raise" }, { locked = true, repeating = true })
bind("XF86AudioLowerVolume", "Volume down", { audio = "lower" }, { locked = true, repeating = true })
bind("XF86AudioMute", "Mute", { audio = "mute-toggle" }, { locked = true })
bind("XF86AudioMicMute", "Mute microphone", "omarchy-audio-input-mute", { locked = true })
bind("ALT + XF86AudioRaiseVolume", "Volume up precise", "omarchy-audio-output-volume +1", { locked = true, repeating = true })
bind("ALT + XF86AudioLowerVolume", "Volume down precise", "omarchy-audio-output-volume -1", { locked = true, repeating = true })
bind("SHIFT + XF86AudioMute", "Switch audio output", "omarchy-audio-output-switch", { locked = true })
-- Display brightness.
bind("XF86MonBrightnessUp", "Brightness up", { brightness = "raise" }, { locked = true, repeating = true })
bind("XF86MonBrightnessDown", "Brightness down", { brightness = "lower" }, { locked = true, repeating = true })
-- MacBook Air has no keyboard-backlight keys: CTRL + display-brightness keys
-- drive the keyboard backlight instead (matches Omarchy defaults).
bind("CTRL + XF86MonBrightnessDown", "Keyboard brightness down", "omarchy-brightness-keyboard down", { locked = true, repeating = true })
bind("CTRL + XF86MonBrightnessUp", "Keyboard brightness up", "omarchy-brightness-keyboard up", { locked = true, repeating = true })
bind("XF86KbdBrightnessUp", "Keyboard brightness up", "omarchy-brightness-keyboard up", { locked = true, repeating = true })
bind("XF86KbdBrightnessDown", "Keyboard brightness down", "omarchy-brightness-keyboard down", { locked = true, repeating = true })
bind("XF86KbdLightOnOff", "Keyboard backlight cycle", "omarchy-brightness-keyboard cycle", { locked = true })
