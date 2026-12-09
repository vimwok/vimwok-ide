-- Diagnostics views load only when requested; use the current Trouble API.
local profile = package.loaded.nvim_profile
return {
    "folke/trouble.nvim", cmd = "Trouble",
    enabled = not profile or profile.enabled("diagnostics"),
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = function()
        if profile then return require("nvim_diagnostics").options() end
        return { auto_open = false, auto_close = false, focus = true,
            win = { position = "bottom", size = 0.3, border = "rounded" },
            preview = { type = "float", relative = "editor", border = "rounded" },
        }
    end,
}
