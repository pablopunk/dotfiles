-- Soft Echoes: coral-to-slate borders and opaque, readable windows.
local active_border_color = {
  colors = {
    "rgba(576274bf)", "rgba(696373bf)", "rgba(7b6471bf)",
    "rgba(8b646fbf)", "rgba(9b636dbf)", "rgba(ab626bbf)",
  },
  angle = 270,
}
local inactive_border_color = "rgba(3d4555bf)"

hl.config({
  general = {
    border_size = 2,
    col = {
      active_border = active_border_color,
      inactive_border = inactive_border_color,
    },
  },
  decoration = {
    rounding = 4,
    shadow = {
      enabled = true,
      range = 16,
      render_power = 2,
      color = "rgba(00000070)",
      color_inactive = "rgba(00000045)",
      offset = { 0, 1 },
      scale = 1.0,
    },
  },
  group = {
    col = {
      border_active = active_border_color,
      border_inactive = inactive_border_color,
    },
  },
})

hl.animation({ leaf = "fadeShadow", enabled = false })
