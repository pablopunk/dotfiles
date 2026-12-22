-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Omarchy default bindings are on. To disable them all, set this to false;
-- add your own in hypr/bindings.lua.
omarchy_default_bindings = true
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Personal overrides, loaded after Omarchy's defaults so package updates can
-- improve the defaults without rewriting ~/.config/hypr files.
--
-- Each file is optional: a missing one is skipped instead of aborting the whole
-- config (which is what happened when monitors.lua was removed from this repo).
-- Real errors inside a file that does exist are still raised.
local function optional(mod)
  local ok, err = pcall(require, mod)
  if not ok and not tostring(err):find("module '" .. mod .. "' not found", 1, true) then
    error(err, 0)
  end
end

-- Monitors are machine-local (config/hypr/monitors.lua is gitignored), so the
-- display scaling set from Omarchy survives reloads. Without that file, use
-- Omarchy's stock config.
if package.searchpath("hypr.monitors", package.path) then
  require("hypr.monitors")
else
  pcall(dofile, (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/config/hypr/monitors.lua")
end

optional("hypr.input")
optional("hypr.bindings")
optional("hypr.looknfeel")
optional("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
hl.window_rule({
  match = { class = "^com\\.pablopunk\\.nvm$" },
  border_size = 0,
})

-- Ardia picture-in-picture (class "ardia-pip-<id>", title is localized):
-- small, floating, pinned to every workspace, bottom-right corner.
o.window({ class = "^ardia-pip-.*$" }, {
  float = true,
  pin = true,
  no_initial_focus = true,
  -- Never take focus (e.g. when switching to a workspace where it's pinned),
  -- so focus left/right etc. keep working on the real windows.
  no_focus = true,
  size = { 400, 225 },
  keep_aspect_ratio = true,
  border_size = 0,
  ["hyprbars:no_bar"] = true,
  move = { "(monitor_w-window_w-40)", "(monitor_h-window_h-40)" },
})

-- >>> omaland managed block >>>
-- Written by Omaland. Safe to hand-edit: Omaland re-reads this block
-- every time it opens, and only ever rewrites what's between the fences.
o.window(".*", { opacity = "1 1" })
-- <<< omaland managed block <<<

-- Ardia PiP opacity: after the Omaland block so its "opacity 1 1" for every
-- window doesn't override it.
o.window({ class = "^ardia-pip-.*$" }, { opacity = "0.85 0.85", no_blur = true })


-- Nevermind: shortcuts and window rules. Remove this line and the next to turn them off.
pcall(require, "nevermind")
