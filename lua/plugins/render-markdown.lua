-- ~/.config/nvim/lua/plugins/render-markdown.lua
-- Render Markdown directly inside Neovim without browser.

local profile = package.loaded.nvim_profile
local filetypes = { "markdown", "mentor-chat" }
return {
    "MeanderingProgrammer/render-markdown.nvim",
    enabled = not profile or profile.enabled("document-view"),
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    cmd = "RenderMarkdown",
    init = function()
        vim.treesitter.language.register("markdown", "mentor-chat")
        -- Replaying every FileType hook runs the built-in Markdown ftplugins twice.
        vim.api.nvim_create_autocmd("FileType", {
            pattern = filetypes, once = true,
            callback = function(args)
                if vim.g.loaded_render_markdown then return end
                require("lazy").load({ plugins = { "render-markdown.nvim" } })
                if vim.g.loaded_render_markdown and vim.api.nvim_buf_is_loaded(args.buf) then
                    vim.api.nvim_exec_autocmds("FileType", { group = "RenderMarkdown", buffer = args.buf, modeline = false })
                end
            end,
        })
    end,

    opts = {
        file_types = filetypes,
        ignore = function(buf) return require("config.performance").is_large(buf) end,
        max_file_size = 1,
        enabled = false,             -- start in raw mode by default
        render_modes = { "n", "v" }, -- show in normal & visual mode
        overrides = {
            filetype = {
                ["mentor-chat"] = {
                    enabled = true,
                    render_modes = true,
                    debounce = 0, -- Mentor already batches streamed updates.
                    anti_conceal = { enabled = false },
                    win_options = { concealcursor = { rendered = "nvic" } },
                },
            },
        },
        on = { attach = function(ctx)
            if vim.bo[ctx.buf].filetype == "mentor-chat" then
                pcall(vim.treesitter.start, ctx.buf)
            end
        end },
        heading = {
            icons = { "󰎥  ", "󰎨  ", "󰎫  ", "󰎲  ", "󰎯  ", "󰎴  " },
            sign = false,
            position = "inline"
        },
        code = {
            enabled = true,
            style = "minimal",        -- or "full"
            width = "block",          -- "window" or "block"
        },
        bullet = {
            icons = { "•", "◦", "▪" },
        },
        quote = {
            icon = "┃",               -- quote bar
            repeat_linebreak = false,
        },
        checkbox = {
            checked = "",
            unchecked = "",
            in_progress = "",
        },
        emphasis = {
            italic = { enabled = true, hl = "Italic" },
            bold = { enabled = true, hl = "Bold" },
            strikethrough = { enabled = true, hl = "Comment" },
        },
    },

    config = function(_, opts)
        local render = require("render-markdown")

        -- Initialize plugin.
        render.setup(opts)

        vim.api.nvim_create_autocmd("User", {
            group = vim.api.nvim_create_augroup("MentorMarkdown", { clear = true }),
            pattern = "MentorChatUpdated",
            callback = function(event)
                -- Streamed updates can arrive while another buffer has focus.
                render.render({ buf = event.data.buf, win = event.data.win, event = event.match })
            end,
        })

        local function highlights()
            local mocha = vim.g.colors_name == "catppuccin-mocha"
            local comment = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
            local title = vim.api.nvim_get_hl(0, { name = "Title", link = false })
            vim.api.nvim_set_hl(0, "RenderMarkdownCode", { fg = mocha and "#a6adc8" or comment.fg })
            vim.api.nvim_set_hl(0, "RenderMarkdownHeading", { fg = mocha and "#89b4fa" or title.fg, bold = true })
        end
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = vim.api.nvim_create_augroup("MarkdownHighlights", { clear = true }), callback = highlights,
        })
        highlights()
    end
}
