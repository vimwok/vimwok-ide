-- A native welcome buffer; file editing and normal startup arguments take priority.
local M = {}
local namespace = vim.api.nvim_create_namespace("EasyDashboard")
local windows, rows, layout = {}, {}, nil
local buttons = {
    { "f", "Find files", "<leader>ff" },
    { "r", "Recent files", "<leader>fo" },
    { "g", "Find text", "<leader>fg" },
    { "n", "New file", "<leader>tn" },
    { "b", "Open files", "<leader>bl" },
    { "s", "Last session", "<leader>wl" },
    { "h", "Keyboard reference", "<leader>h" },
    { "q", "Quit", "<leader>ta" },
}
local profile = package.loaded.nvim_profile
if profile and not profile.enabled("project-search") then
    buttons = vim.tbl_filter(function(button) return button[3]:sub(1, 9) ~= "<leader>f" end, buttons)
end
local title = "VimWok IDE Server " .. require("easy.version")
if profile then
    -- Use the registered actions even if local.lua moved their default keys.
    local actions = { f = "search.files", r = "search.recent", g = "search.project", n = "tabs.new" }
    for _, button in ipairs(buttons) do
        local id = actions[button[1]]
        if id then
            button[3] = function()
                for _, entry in ipairs(require("keymaps").entries) do
                    if entry.id == id then return profile.run(entry) end
                end
            end
        end
    end
    local dashboard = require("nvim_start_screen.native")
    return setmetatable({
        setup = function() dashboard.setup({ title = title, buttons = buttons }) end,
    }, { __index = dashboard })
end
local logo = {
    "██╗   ██╗ ██╗ ███╗   ███╗ ██╗    ██╗  ██████╗  ██╗  ██╗",
    "██║   ██║ ██║ ████╗ ████║ ██║    ██║ ██╔═══██╗ ██║ ██╔╝",
    "██║   ██║ ██║ ██╔████╔██║ ██║ █╗ ██║ ██║   ██║ █████╔╝",
    "╚██╗ ██╔╝ ██║ ██║╚██╔╝██║ ██║███╗██║ ██║   ██║ ██╔═██╗",
    " ╚████╔╝  ██║ ██║ ╚═╝ ██║ ╚███╔███╔╝ ╚██████╔╝ ██║  ██╗",
    "  ╚═══╝   ╚═╝ ╚═╝     ╚═╝  ╚══╝╚══╝   ╚═════╝  ╚═╝  ╚═╝",
}
local display = { number = false, relativenumber = false, signcolumn = "no", colorcolumn = "",
    list = false, spell = false, wrap = false, cursorline = false, foldcolumn = "0", scrolloff = 0, sidescrolloff = 0,
    statusline = " " .. title .. " %= Console editor " }
local function normal_window(win)
    if not vim.api.nvim_win_is_valid(win) then return false end
    local config = vim.api.nvim_win_get_config(win)
    return config.relative == "" and not config.external
end
local function remember(win)
    if windows[win] then return end
    -- A split of the welcome window inherits its hidden editor columns.
    if vim.wo[win].statusline == display.statusline then
        for other, options in pairs(windows) do
            if other ~= win and vim.api.nvim_win_is_valid(other) then windows[win] = vim.deepcopy(options); return end
        end
    end
    windows[win] = {}
    for name in pairs(display) do windows[win][name] = vim.wo[win][name] end
end
local function restore(win)
    if vim.api.nvim_win_is_valid(win) then
        for name, value in pairs(windows[win] or {}) do vim.wo[win][name] = value end
    end
    windows[win] = nil
end
local function blank()
    return vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) == "" and not vim.bo.modified
        and vim.api.nvim_buf_line_count(0) == 1 and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == ""
end
local function activate(button)
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(button[3], true, false, true), "m", false)
end
function M.render(win)
    win = win or vim.api.nvim_get_current_win()
    if not M.buf or not vim.api.nvim_buf_is_valid(M.buf) or not normal_window(win)
        or vim.api.nvim_win_get_buf(win) ~= M.buf then return end
    local content, styles = {}, {}
    local width, height = vim.api.nvim_win_get_width(win), vim.api.nvim_win_get_height(win)
    if layout and layout.buf == M.buf and layout.width == width and layout.height == height then return end
    local panel = math.max(1, math.min(60, width - 4))
    local function fit(text, limit)
        while vim.fn.strdisplaywidth(text) > limit do text = vim.fn.strcharpart(text, 0, vim.fn.strchars(text) - 1) end
        return text
    end
    local function center(text, limit)
        text = fit(text, limit)
        return string.rep(" ", math.max(0, math.floor((limit - vim.fn.strdisplaywidth(text)) / 2))) .. text
    end
    local function add(text, style)
        content[#content + 1], styles[#content + 1] = center(text, width), style or "Comment"
    end
    if width >= 46 then
        add("╭" .. string.rep("─", panel - 2) .. "╮", "FloatBorder")
        local function box(text, style)
            local inside = center(text, panel - 4)
            add("│ " .. inside .. string.rep(" ", panel - 4 - vim.fn.strdisplaywidth(inside)) .. " │", style)
        end
        if height >= 32 and width >= 62 then
            box("")
            for _, line in ipairs(logo) do box(line, "EasyDashboardTitle") end
            box("")
        end
        box(title, "EasyDashboardTitle")
        box("Your console editor", "Comment")
        add("╰" .. string.rep("─", panel - 2) .. "╯", "FloatBorder")
    else add(title, "EasyDashboardTitle") end
    add("")
    local first = #content + 1
    for _, button in ipairs(buttons) do
        add(string.format("[%s]  %-20s", button[1], button[2]), "Normal")
    end
    add("")
    local v = vim.version()
    add(string.format("Neovim v%d.%d.%d", v.major, v.minor, v.patch), "Comment")
    if height >= 20 then add("Press a key or Enter  |  Space h: all shortcuts", "Comment") end
    local top = math.max(0, math.floor((height - #content) / 2))
    local lines = {}
    for _ = 1, top do lines[#lines + 1] = "" end
    vim.list_extend(lines, content)
    local selected = rows[vim.api.nvim_win_get_cursor(win)[1]] or buttons[1]
    rows = {}
    vim.bo[M.buf].modifiable = true
    vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
    vim.bo[M.buf].modifiable, vim.bo[M.buf].modified = false, false
    vim.api.nvim_buf_clear_namespace(M.buf, namespace, 0, -1)
    for index, style in ipairs(styles) do
        vim.api.nvim_buf_set_extmark(M.buf, namespace, top + index - 1, 0,
            { end_col = #content[index], hl_group = style })
    end
    for index, button in ipairs(buttons) do
        local row = top + first + index - 1
        rows[row] = button
        local col = (lines[row]:find("[", 1, true) or 1) - 1
        vim.api.nvim_buf_set_extmark(M.buf, namespace, row - 1, col,
            { end_col = math.min(col + 3, #lines[row]), hl_group = "EasyDashboardKey" })
        if button == selected then vim.api.nvim_win_set_cursor(win, { row, math.min(col + 1, #lines[row]) }) end
    end
    layout = { buf = M.buf, width = width, height = height }
end
function M.show(startup)
    if startup and (vim.fn.argc() > 0 or vim.v.this_session ~= "" or not blank()
        or #vim.api.nvim_list_tabpages() > 1 or #vim.api.nvim_tabpage_list_wins(0) > 1) then return end
    if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
        local wins = vim.fn.win_findbuf(M.buf)
        for _, win in ipairs(wins) do
            if normal_window(win) then vim.api.nvim_set_current_win(win); return end
        end
    end
    if not blank() then vim.cmd("tabnew") end
    local win = vim.api.nvim_get_current_win()
    remember(win)
    M.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[M.buf].buftype, vim.bo[M.buf].bufhidden = "nofile", "wipe"
    vim.bo[M.buf].swapfile, vim.bo[M.buf].undolevels = false, -1
    vim.bo[M.buf].filetype = "dashboard"
    vim.api.nvim_set_current_buf(M.buf)
    for _, button in ipairs(buttons) do vim.keymap.set("n", button[1], function() activate(button) end,
        { buffer = M.buf, silent = true, nowait = true, desc = button[2] }) end
    vim.keymap.set("n", "<CR>", function()
        local button = rows[vim.api.nvim_win_get_cursor(0)[1]]
        if button then activate(button) end
    end, { buffer = M.buf, silent = true })
    local function move(delta)
        local current = vim.api.nvim_win_get_cursor(0)[1]
        local first, last
        for row in pairs(rows) do first, last = math.min(first or row, row), math.max(last or row, row) end
        if not first then return end
        local row = math.max(first, math.min(last, current + delta))
        local line = vim.api.nvim_buf_get_lines(M.buf, row - 1, row, false)[1]
        local col = math.min(line:find("[", 1, true) or 0, #line)
        vim.api.nvim_win_set_cursor(0, { row, col })
    end
    for _, key in ipairs({ "j", "<Down>" }) do vim.keymap.set("n", key, function() move(1) end, { buffer = M.buf }) end
    for _, key in ipairs({ "k", "<Up>" }) do vim.keymap.set("n", key, function() move(-1) end, { buffer = M.buf }) end
    M.render()
end
function M.setup()
    vim.opt.shortmess:append("I")
    vim.api.nvim_create_user_command("Dashboard", function() M.show(false) end, {})
    local group = vim.api.nvim_create_augroup("EasyDashboard", { clear = true })
    vim.api.nvim_create_autocmd("VimEnter", { group = group, once = true,
        callback = function() vim.schedule(function() M.show(true) end) end })
    vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
        group = group, callback = function()
            local win = vim.api.nvim_get_current_win()
            -- New floats briefly inherit the welcome buffer before their own is assigned.
            if not normal_window(win) then return end
            if vim.api.nvim_get_current_buf() ~= M.buf then restore(win); return end
            remember(win)
            for name, value in pairs(display) do vim.wo[win][name] = value end
            M.render()
        end,
    })
    vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, { group = group, callback = function()
        if not M.buf or not vim.api.nvim_buf_is_valid(M.buf) then return end
        for _, win in ipairs(vim.fn.win_findbuf(M.buf)) do
            if normal_window(win) then M.render(win); break end
        end
    end })
    vim.api.nvim_create_autocmd("BufWinLeave", { group = group, callback = function(args)
        if args.buf == M.buf then restore(vim.api.nvim_get_current_win()) end
    end })
    vim.api.nvim_create_autocmd("BufWipeout", { group = group, callback = function(args)
        if args.buf ~= M.buf then return end
        for win in pairs(windows) do restore(win) end
        M.buf, rows, layout = nil, {}, nil
    end })
end
return M
