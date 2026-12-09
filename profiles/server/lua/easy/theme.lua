local M = {}
local state_path = vim.fn.stdpath("state") .. "/easy-theme.json"
local function apply(name)
    if name == "nvim-easy" then M.setup() else vim.cmd.colorscheme(name) end
    if name ~= "nvim-easy" then
        vim.api.nvim_set_hl(0, "EasyDashboardTitle", { link = "Title" })
        vim.api.nvim_set_hl(0, "EasyDashboardKey", { link = "Special" })
        vim.api.nvim_set_hl(0, "FooterKey", { link = "Special" })
    end
end
function M.restore()
    local state, err = require("easy.state").read_json(state_path, {})
    if not state then vim.notify(err, vim.log.levels.WARN); return end
    if type(state.theme) == "string" then
        local ok, failure = pcall(apply, state.theme)
        if not ok then vim.notify(tostring(failure), vim.log.levels.WARN) end
    end
end
function M.pick(save)
    local items = { "nvim-easy" }
    vim.list_extend(items, vim.fn.getcompletion("", "color"))
    require("easy.ui").pick(items, { prompt = save and "Select and save theme" or "Built-in themes" }, function(name)
        if not name then return end
        local ok, err = pcall(apply, name)
        if not ok then vim.notify(tostring(err), vim.log.levels.ERROR); return end
        if save then
            local saved, failure = require("easy.state").update_json(state_path, {}, function(state)
                state.theme = name; return state
            end)
            if not saved then vim.notify(tostring(failure), vim.log.levels.ERROR) end
        end
    end)
end
function M.setup()
    vim.cmd("highlight clear")
    vim.o.background = "dark"
    vim.g.colors_name = "nvim-easy"
    local colors = {
        Normal = { fg = "#cdd6f4", bg = "#1e1e2e" },
        NormalFloat = { fg = "#cdd6f4", bg = "#1e1e2e" },
        FloatBorder = { fg = "#a6adc8", bg = "#1e1e2e" },
        FloatTitle = { fg = "#cdd6f4", bg = "#1e1e2e", bold = true },
        CursorLine = { bg = "#313244" }, CursorLineNr = { fg = "#cdd6f4" },
        LineNr = { fg = "#585b70" }, SignColumn = { bg = "#1e1e2e" },
        ColorColumn = { bg = "#313244" }, Comment = { fg = "#6c7086", italic = true },
        String = { fg = "#a6e3a1" }, Character = { fg = "#a6e3a1" },
        Constant = { fg = "#fab387" }, Number = { fg = "#fab387" },
        Boolean = { fg = "#fab387" }, Float = { fg = "#fab387" },
        Identifier = { fg = "#cdd6f4" }, Function = { fg = "#89b4fa" },
        Statement = { fg = "#cba6f7" }, Keyword = { fg = "#cba6f7" },
        Type = { fg = "#f9e2af" }, PreProc = { fg = "#f5c2e7" },
        Special = { fg = "#f2cdcd" }, Delimiter = { fg = "#9399b2" },
        Visual = { bg = "#45475a" }, Search = { fg = "#1e1e2e", bg = "#f9e2af" },
        IncSearch = { fg = "#1e1e2e", bg = "#fab387" },
        StatusLine = { fg = "#cdd6f4", bg = "#313244" },
        StatusLineNC = { fg = "#6c7086", bg = "#181825" },
        TabLine = { fg = "#a6adc8", bg = "#181825" },
        TabLineSel = { fg = "#cdd6f4", bg = "#313244", bold = true },
        TabLineFill = { bg = "#181825" },
        Pmenu = { fg = "#cdd6f4", bg = "#181825" }, PmenuSel = { bg = "#45475a" },
        NonText = { fg = "#45475a" }, Whitespace = { fg = "#45475a" },
        Directory = { fg = "#89b4fa" }, ErrorMsg = { fg = "#f38ba8" },
        WarningMsg = { fg = "#f9e2af" },
        FooterKey = { fg = "#89dceb", bg = "#1e1e2e", bold = true },
        FooterDesc = { fg = "#6c7086", bg = "#1e1e2e" },
        EasyDashboardTitle = { fg = "#89b4fa", bold = true },
        EasyDashboardKey = { fg = "#89dceb", bold = true },
    }
    for group, spec in pairs(colors) do vim.api.nvim_set_hl(0, group, spec) end
end
return M
