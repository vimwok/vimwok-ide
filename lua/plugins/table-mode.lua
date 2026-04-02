-- ~/.config/nvim/lua/plugins/table-mode.lua
-- Auto-format markdown tables on the fly.

return {
    "dhruvasagar/vim-table-mode",
    ft = { "markdown" },
    init = function()
        vim.g.table_mode_corner = "|"
    end,
    keys = {
        { "<Leader>dm", "<cmd>TableModeToggle<cr>", desc = "Document: Toggle Table Mode" },
        { "<Leader>da", "<cmd>TableModeRealign<cr>", desc = "Document: Align Table" },
    },
}
