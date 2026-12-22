-- Aonagi Hyprland theme layer.
-- Loaded by Omarchy with: require("omarchy.current.theme.hyprland")

local colors = {
	background = "302270",
	surface = "3a2b80",
	surface_alt = "4c39a0",
	border = "9368bf",
	accent = "898efa",
	active = "a39fe3",
	cyan = "75c4f4",
	foreground = "86f3f5",
	magenta = "d084e7",
	pink = "ff50cf",
	yellow = "f4c379",
	shadow = "160d3f",
}

local active_border_color = {
	colors = {
		"rgba(" .. colors.cyan .. "ee)",
		"rgba(" .. colors.active .. "f4)",
		"rgba(" .. colors.magenta .. "ee)",
	},
	angle = 48,
}

local inactive_border_color = "rgba(" .. colors.border .. "90)"
local active_shadow_color = "rgba(" .. colors.magenta .. "30)"
local inactive_shadow_color = "rgba(" .. colors.shadow .. "aa)"
local layer_blur_exclusions = "^(selection|.*(background|wallpaper|hot-zone|ghost|locator|dismiss).*)$"

hl.config({
	general = {
		gaps_in = 12,
		gaps_out = 20,
		border_size = 2,
		resize_on_border = true,
		allow_tearing = false,
		layout = "dwindle",

		col = {
			active_border = active_border_color,
			inactive_border = inactive_border_color,
		},
	},

	decoration = {
		rounding = 0,
		rounding_power = 2,
		active_opacity = 1.0,
		inactive_opacity = 0.96,
		fullscreen_opacity = 1.0,
		dim_inactive = true,
		dim_strength = 0.08,
		dim_special = 0.18,

		shadow = {
			enabled = true,
			range = 18,
			render_power = 4,
			color = active_shadow_color,
			color_inactive = inactive_shadow_color,
		},

		blur = {
			enabled = true,
			size = 4,
			passes = 3,
			special = true,
			popups = true,
			input_methods = true,
			new_optimizations = true,
			brightness = 0.86,
			contrast = 0.90,
			vibrancy = 0.16,
			vibrancy_darkness = 0.72,
			ignore_opacity = true,
		},
	},

	group = {
		col = {
			border_active = active_border_color,
			border_inactive = inactive_border_color,
		},

		groupbar = {
			enabled = true,
			blur = true,
			gradients = true,
			stacked = false,
			height = 24,
			gaps_in = 5,
			gaps_out = 0,
			indicator_height = 1,
			indicator_gap = 4,
			font_family = "monospace",
			font_size = 12,
			font_weight_active = "ultraheavy",
			font_weight_inactive = "normal",
			text_color = "rgb(" .. colors.foreground .. ")",
			text_color_inactive = "rgba(" .. colors.foreground .. "a8)",
			col = {
				active = {
					colors = {
						"rgba(" .. colors.accent .. "70)",
						"rgba(" .. colors.magenta .. "58)",
					},
					angle = 48,
				},
				inactive = "rgba(" .. colors.background .. "70)",
				locked_active = "rgba(" .. colors.yellow .. "70)",
				locked_inactive = "rgba(" .. colors.surface .. "70)",
			},
			gradient_rounding = 0,
			gradient_rounding_power = 2,
		},
	},

	dwindle = {
		preserve_split = true,
		force_split = 2,
		smart_split = false,
		smart_resizing = true,
	},

	master = {
		new_status = "master",
		mfact = 0.55,
	},

	animations = {
		enabled = true,
		workspace_wraparound = true,
	},
})

-- Blur layer-shell surfaces by default so installed plugins inherit Aonagi's
-- moon-haze treatment without maintaining a namespace allowlist. The brighter
-- blur basis preserves the bar/sidebar tone. Aonagi scrims top out at 0.58
-- alpha while cards start at 0.72, so this threshold leaves scrims crisp.
hl.layer_rule({
	name = "aonagi-layer-blur",
	match = { namespace = ".*" },
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.64,
})

-- Later matching rules win. Keep wallpaper, capture-selection, hot-zone,
-- drag-preview, locator, and click-dismiss utility layers unblurred.
hl.layer_rule({
	name = "aonagi-layer-blur-exclusions",
	match = { namespace = layer_blur_exclusions },
	blur = false,
	blur_popups = false,
})

-- Queen of Swords: sharp clarity. Ten of Wands: no ornamental burden.
-- The Tower: quick, clean rupture instead of sleepy drift.
hl.curve("aonagiCut", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("aonagiGlass", { type = "bezier", points = { { 0.22, 0.9 }, { 0.18, 1 } } })
hl.curve("aonagiFade", { type = "bezier", points = { { 0.45, 0 }, { 0.12, 1 } } })
hl.curve("aonagiTower", { type = "spring", mass = 1, stiffness = 96, dampening = 19 })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "aonagiCut" })
hl.animation({ leaf = "border", enabled = true, speed = 5.6, bezier = "aonagiGlass" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.4, spring = "aonagiTower" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.2, spring = "aonagiTower", style = "popin 88%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.6, bezier = "aonagiFade", style = "popin 88%" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.0, bezier = "aonagiFade" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.8, bezier = "aonagiFade" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4, bezier = "aonagiFade" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.6, bezier = "aonagiGlass" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3.8, bezier = "aonagiGlass", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "aonagiFade", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.8, bezier = "aonagiFade" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.3, bezier = "aonagiFade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.2, bezier = "aonagiGlass", style = "fade" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.2, bezier = "aonagiGlass", style = "slidevert" })

-- Smart no-gap treatment for single-window and fullscreen workspaces.
hl.workspace_rule({ workspace = "w[tv1]", gaps_in = 0, gaps_out = 0 })
hl.workspace_rule({ workspace = "f[1]", gaps_in = 0, gaps_out = 0 })
hl.window_rule({
	name = "aonagi-no-gaps-single-tiled",
	match = { float = false, workspace = "w[tv1]" },
	border_size = 0,
	rounding = 0,
})
hl.window_rule({
	name = "aonagi-no-gaps-fullscreen",
	match = { float = false, workspace = "f[1]" },
	border_size = 0,
	rounding = 0,
})

-- Omarchy helper rules are available when loaded through default.hypr.omarchy.
-- They keep the theme's depth system consistent without changing keybindings
-- or app launch behavior.
if o and o.window then
	o.window({ tag = "default-opacity" }, { opacity = "0.96 0.88" })
	o.window({ tag = "terminal" }, { tag = "-default-opacity", opacity = "0.95 0.86" })
	o.window({ tag = "chromium-based-browser" }, { tag = "-default-opacity", opacity = "0.99 0.95" })
	o.window({ tag = "firefox-based-browser" }, { tag = "-default-opacity", opacity = "0.99 0.95" })

	o.window("(walker|wofi|rofi)", {
		float = true,
		center = true,
		opacity = "0.96 0.90",
	})

	o.window("(org.gnome.Calculator|pavucontrol|nm-connection-editor|blueman-manager)", {
		float = true,
		center = true,
		opacity = "0.97 0.90",
	})
end
