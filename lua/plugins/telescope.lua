-- One setup call owns file search, previews, selection and extensions.
local profile = package.loaded.nvim_profile
local inspector = not profile or profile.enabled("code-outline")
return {
    "nvim-telescope/telescope.nvim",
    cmd = inspector and { "Telescope", "CodeInspector", "CodeInspectorGrouped" } or { "Telescope" },
    dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons",
        { "nvim-telescope/telescope-fzf-native.nvim", build = "make", cond = function() return vim.fn.executable("make") == 1 end } },
    config = function()
        local actions = require("telescope.actions")
        local search = require("config.search")
        local pickers = require("telescope.pickers")
        local state = require("telescope.state")
        local resizing = {}
        -- Telescope closes the preview on the next tick when the terminal narrows.
        -- Merge resize events so two callbacks cannot close the same preview.
        pickers.on_resize_window = function(buf)
            if resizing[buf] then return end
            resizing[buf] = true
            vim.defer_fn(function()
                resizing[buf] = nil
                local picker = state.get_status(buf).picker
                if picker and not picker.closed and vim.api.nvim_win_is_valid(picker.results_win) then
                    picker:full_layout_update()
                end
            end, 10)
        end
        require("telescope").setup({
            defaults = {
                path_display = { "truncate" },
                sorting_strategy = "ascending",
                layout_config = { prompt_position = "top", width = 0.9, height = 0.8 },
                borderchars = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
                winblend = 0,
                preview = { filesize_limit = 1, timeout = 200 },
                file_ignore_patterns = {},
                vimgrep_arguments = search.grep_args(false),
                mappings = {
                    i = { ["<C-j>"] = actions.move_selection_next, ["<C-k>"] = actions.move_selection_previous },
                    n = { q = actions.close },
                },
            },
            pickers = {
                find_files = { mappings = { i = { ["<CR>"] = actions.select_tab_drop }, n = { ["<CR>"] = actions.select_tab_drop } }, hidden = true, find_command = search.file_args() },
                live_grep = { mappings = { i = { ["<CR>"] = actions.select_tab_drop }, n = { ["<CR>"] = actions.select_tab_drop } } },
                buffers = { sort_mru = true, mappings = { i = { ["<CR>"] = actions.select_tab_drop }, n = { ["<CR>"] = actions.select_tab_drop } } },
                oldfiles = { mappings = { i = { ["<CR>"] = actions.select_tab_drop }, n = { ["<CR>"] = actions.select_tab_drop } } },
            },
        })
        vim.api.nvim_set_hl(0, "TelescopeNormal", { link = "NormalFloat", default = true })
        vim.api.nvim_set_hl(0, "TelescopeBorder", { link = "FloatBorder", default = true })
        pcall(require("telescope").load_extension, "fzf")
        if inspector then
            vim.api.nvim_create_user_command("CodeInspector", function() require("config.inspector").show(false) end, {})
            vim.api.nvim_create_user_command("CodeInspectorGrouped", function() require("config.inspector").show(true) end, {})
        end
    end,
}
