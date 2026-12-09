local M = {}
function M.is_large(buf)
    buf = buf == 0 and vim.api.nvim_get_current_buf() or buf
    local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(buf))
    return vim.api.nvim_buf_line_count(buf) > 100000 or (stat and stat.size > 2 * 1024 * 1024) or false
end
function M.buffers()
    if package.loaded.nvim_profile then return require("nvim_smart_tabs.native_lists").buffers() end
    local current, items, digits = vim.api.nvim_get_current_buf(), {}, 4
    for _, info in ipairs(vim.fn.getbufinfo()) do
        if vim.bo[info.bufnr].buftype == "" and (info.listed == 1 or info.changed == 1 or #info.windows > 0)
            and (info.name ~= "" or info.changed == 1 or #info.windows > 0) then
            digits = math.max(digits, #tostring(info.bufnr))
            items[#items + 1] = info
        end
    end
    table.sort(items, function(a, b)
        if (a.bufnr == current) ~= (b.bufnr == current) then return a.bufnr == current end
        return a.lastused == b.lastused and a.bufnr < b.bufnr or a.lastused > b.lastused
    end)
    for _, entry in ipairs(items) do entry.id = string.format("%0" .. digits .. "d", entry.bufnr) end
    require("easy.ui").pick(items, { prompt = "Open files",
        footer = "[ ID+Enter open | text filter | % current | + unsaved | h hidden | Esc/q close ]",
        match = function(query, entry, text)
            if query:match("^%d+$") then return entry.id:find(query, 1, true) ~= nil end
            return vim.fn.tolower(text):find(vim.fn.tolower(query), 1, true) ~= nil
        end,
        format_item = function(entry)
            local name = entry.name == "" and "[No Name]" or vim.fn.fnamemodify(entry.name, ":~:.")
            local flags = (entry.bufnr == current and "%" or "") .. (entry.changed == 1 and "+" or "")
                .. (#entry.windows == 0 and "h" or "")
            return entry.id .. "  " .. vim.fn.strtrans(name) .. (flags ~= "" and ("  " .. flags) or "")
        end }, function(entry) if entry then require("easy.tabs").focus_buffer(entry.bufnr) end end)
end
function M.tabs()
    if package.loaded.nvim_profile then return require("nvim_smart_tabs.native_lists").tabs() end
    local items = {}
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
        local buf = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))
        items[#items + 1] = { tab = tab, buf = buf, number = vim.api.nvim_tabpage_get_number(tab) }
    end
    require("easy.ui").pick(items, { prompt = "Open tabs", format_item = function(entry)
        local name = vim.api.nvim_buf_get_name(entry.buf)
        return entry.number .. ". " .. (name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:."))
            .. (vim.bo[entry.buf].modified and " +" or "")
    end }, function(entry)
        if entry and vim.api.nvim_tabpage_is_valid(entry.tab) then vim.api.nvim_set_current_tabpage(entry.tab) end
    end)
end
function M.trim()
    local view = vim.fn.winsaveview()
    vim.cmd([[keepjumps keeppatterns %s/\s\+$//e]])
    vim.fn.winrestview(view)
end
function M.indent(width, buf)
    buf = buf or 0
    vim.bo[buf].expandtab = width ~= 0
    vim.bo[buf].shiftwidth, vim.bo[buf].tabstop = width == 0 and 4 or width, width == 0 and 4 or width
    vim.bo[buf].softtabstop = width
end
function M.convert_indent(spaces)
    vim.bo.expandtab = spaces
    vim.cmd(spaces and "retab" or "retab!")
end
function M.indent_info()
    vim.notify(string.format("expandtab: %s | tab: %d | shift: %d | soft: %d",
        tostring(vim.bo.expandtab), vim.bo.tabstop, vim.bo.shiftwidth, vim.bo.softtabstop))
end
function M.move_selection(direction)
    local first, last = vim.fn.line("v"), vim.fn.line(".")
    first, last = math.min(first, last), math.max(first, last)
    if (direction > 0 and last == vim.api.nvim_buf_line_count(0)) or (direction < 0 and first == 1) then return end
    vim.cmd.normal({ args = { "\027" }, bang = true })
    vim.cmd(string.format("%d,%dmove %d", first, last, direction > 0 and last + 1 or first - 2))
    vim.cmd("normal! gv=gv")
end
function M.commands()
    require("easy.ui").pick(vim.fn.getcompletion("", "command"), { prompt = "Ex commands" }, function(name)
        if name then vim.api.nvim_feedkeys(":" .. name .. " ", "n", false) end
    end)
end
function M.undo_history()
    if package.loaded.nvim_profile then return require("nvim_undo_browser").open() end
    local buf, items, seen = vim.api.nvim_get_current_buf(), { { seq = 0, time = 0 } }, { [0] = true }
    local tree = vim.fn.undotree()
    local function collect(entries)
        for _, entry in ipairs(entries or {}) do
            if #items >= 2000 then return end
            if not seen[entry.seq] then items[#items + 1] = entry; seen[entry.seq] = true end
            collect(entry.alt)
        end
    end
    collect(tree.entries)
    table.sort(items, function(a, b) return a.seq > b.seq end)
    require("easy.ui").pick(items, { prompt = "Undo history", format_item = function(entry)
        return string.format("%04d  %s%s", entry.seq,
            entry.seq == 0 and "Original text" or os.date("%Y-%m-%d %H:%M:%S", entry.time),
            entry.seq == tree.seq_cur and "  %" or "")
    end }, function(entry)
        if entry and vim.api.nvim_buf_is_loaded(buf) then
            local ok, err = pcall(vim.api.nvim_buf_call, buf, function() vim.cmd("undo " .. entry.seq) end)
            if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
        end
    end)
end
function M.large_info()
    local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(0))
    vim.notify(string.format("%d lines | %s | large file: %s", vim.api.nvim_buf_line_count(0),
        stat and (stat.size .. " bytes on disk") or "unnamed buffer", tostring(M.is_large(0))))
end
function M.terminal(direction)
    if package.loaded.nvim_profile then return require("nvim_terminal_tools").toggle(direction) end
    if direction == "float" then
        local width, height = math.max(1, math.min(100, vim.o.columns - 6)), math.max(1, math.min(20, vim.o.lines - 6))
        local buf = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_open_win(buf, true, { relative = "editor", width = width, height = height,
            row = math.max(0, math.floor((vim.o.lines - height - 2) / 2)),
            col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
            style = "minimal", border = "rounded", title = " Terminal " })
    elseif direction == "vertical" then vim.cmd("vsplit") else vim.cmd("belowright split") end
    vim.cmd("terminal"); vim.cmd("startinsert")
end
function M.setup()
    vim.o.laststatus = 2
    vim.o.statusline = " %f %m%r%=%y | %l:%c | %p%% "
    require("easy.tabs").setup()
    require("easy.sessions").setup()
    require("easy.project").setup()
    local group = vim.api.nvim_create_augroup("EasyFileOptions", { clear = true })
    vim.api.nvim_create_autocmd("FileType", { group = group, callback = function(args)
        if vim.bo[args.buf].buftype ~= "" then vim.wo.colorcolumn = ""; return end
        local widths = { lua = 4, python = 4, javascript = 2, typescript = 2, json = 2,
            html = 2, css = 2, yaml = 2, sh = 2 }
        if vim.bo[args.buf].filetype == "go" or vim.bo[args.buf].filetype == "make" then M.indent(0, args.buf)
        elseif widths[vim.bo[args.buf].filetype] then M.indent(widths[vim.bo[args.buf].filetype], args.buf) end
    end })
    vim.api.nvim_create_user_command("TabsList", M.tabs, {})
    if not package.loaded.nvim_profile then
        vim.api.nvim_create_user_command("FindInBuffer", function() require("easy.buffer-search").open(false) end, {})
        vim.api.nvim_create_user_command("ReplaceInBuffer", function() require("easy.buffer-search").open(true) end, {})
    end
    vim.api.nvim_create_user_command("Indent2", function() M.indent(2) end, {})
    vim.api.nvim_create_user_command("Indent4", function() M.indent(4) end, {})
    vim.api.nvim_create_user_command("IndentTab", function() M.indent(0) end, {})
    vim.api.nvim_create_user_command("TabsToSpaces", function() M.convert_indent(true) end, {})
    vim.api.nvim_create_user_command("SpacesToTabs", function() M.convert_indent(false) end, {})
    vim.api.nvim_create_user_command("IndentInfo", M.indent_info, {})
    vim.api.nvim_create_user_command("LargeFileInfo", M.large_info, {})
    vim.api.nvim_create_user_command("Wq", function()
        if require("easy.save").smart_write() then require("easy.tabs").close(false) end
    end, {})
end
return M
