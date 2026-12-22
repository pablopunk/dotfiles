return {
    {
        "bjarneo/aether.nvim",
        branch = "v2",
        name = "aether",
        priority = 1000,
        opts = {
            transparent = false,
            colors = {
                -- Canonical Aonagi surfaces
                background = "#302270",
                foreground = "#86f3f5",
                bg = "#302270",
                dark_bg = "#2a1c68",
                darker_bg = "#221653",
                lighter_bg = "#4b3392",
                selection = "#6a55d6",
                muted = "#aa8acf",
                dark_fg = "#a39fe3",
                fg = "#86f3f5",
                light_fg = "#b8f7f9",
                bright_fg = "#e2fdff",

                -- Accents and semantic states
                accent = "#898efa",
                cursor = "#86f3f5",
                red = "#ff50cf",
                orange = "#f4c379",
                yellow = "#f3f370",
                green = "#96f47c",
                cyan = "#75c4f4",
                blue = "#898efa",
                purple = "#d084e7",
                brown = "#c56fa9",
                bright_red = "#f589c6",
                bright_yellow = "#fff3a6",
                bright_green = "#cbeec4",
                bright_cyan = "#90d6ef",
                bright_blue = "#c0bdff",
                bright_purple = "#efa8ff",
            },
        },
        config = function(_, opts)
            require("aether").setup(opts)
            vim.cmd.colorscheme("aether")

            -- Enable hot reload
            require("aether.hotreload").setup()
        end,
    },
    {
        "LazyVim/LazyVim",
        opts = {
            colorscheme = "aether",
        },
    },
}
