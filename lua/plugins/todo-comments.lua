-- ~/.config/nvim/lua/plugins/todo-comments.lua
-- Highlight and search for TODO, FIXME, NOTE, etc.

return {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = "VeryLazy",
    config = function()
        require("todo-comments").setup({
            signs = true,
            sign_priority = 8,

            keywords = {
                FIX = {
                    icon = " ",
                    color = "error",
                    alt = {"FIXME", "BUG", "FIXIT", "ISSUE"},
                },
                TODO = {
                    icon = " ",
                    color = "info",
                },
                HACK = {
                    icon = " ",
                    color = "warning",
                },
                WARN = {
                    icon = " ",
                    color = "warning",
                    alt = {"WARNING", "XXX"},
                },
                PERF = {
                    icon = " ",
                    alt = {"OPTIM", "PERFORMANCE", "OPTIMIZE"},
                },
                NOTE = {
                    icon = " ",
                    color = "hint",
                    alt = {"INFO"},
                },
                TEST = {
                    icon = "⏲ ",
                    color = "test",
                    alt = {"TESTING", "PASSED", "FAILED"},
                },
            },

            gui_style = {
                fg = "NONE",
                bg = "BOLD",
            },

            merge_keywords = true,

            highlight = {
                multiline = true,
                multiline_pattern = "^.",
                multiline_context = 10,
                before = "",
                keyword = "wide",
                after = "fg",
                pattern = [[.*<(KEYWORDS)\s*:]],
                comments_only = true,
                max_line_len = 400,
                exclude = {},
            },

            colors = {
                error = {"DiagnosticError", "ErrorMsg", "#DC2626"},
                warning = {"DiagnosticWarn", "WarningMsg", "#FBBF24"},
                info = {"DiagnosticInfo", "#2563EB"},
                hint = {"DiagnosticHint", "#10B981"},
                default = {"Identifier", "#7C3AED"},
                test = {"Identifier", "#FF00FF"}
            },

            search = {
                command = "rg",
                args = {
                    "--color=never",
                    "--no-heading",
                    "--with-filename",
                    "--line-number",
                    "--column",
                },
                pattern = [[\b(KEYWORDS):]],
            },
        })

        -- Keymaps
        vim.keymap.set("n", "]t", function()
            require("todo-comments").jump_next()
        end, {desc = "Search: Next TODO Comment"})

        vim.keymap.set("n", "[t", function()
            require("todo-comments").jump_prev()
        end, {desc = "Search: Previous TODO Comment"})

        -- Telescope integration
        vim.keymap.set("n", "<leader>st", "<cmd>TodoTelescope<cr>",
            {desc = "Search: Find All TODO Comments"})

        vim.keymap.set("n", "<leader>sT",
            "<cmd>TodoTelescope keywords=TODO,FIX,FIXME<cr>",
            {desc = "Search: Find TODO/FIX/FIXME Only"})
    end,
}