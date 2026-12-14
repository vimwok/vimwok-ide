-- Native floating selectors shared by files, buffers, tabs and the key legend.
if package.loaded.nvim_profile then return require("nvim_picker.native") end
local M = {}
local function matches(words, text)
    for _, word in ipairs(words) do
        if not text:find(word, 1, true) then return false end
    end
    return true
end
function M.pick(items, opts, callback)
    opts = opts or {}
    if M.active then M.active.close() end
    if vim.o.columns < 26 or vim.o.lines < 10 then
        vim.notify("Enlarge the terminal to open the list", vim.log.levels.WARN); return
    end
    local origin = vim.api.nvim_get_current_win()
    local state = { items = items, filtered = {}, index = 1, query = "", closed = false }
    local function geometry()
        return math.min(opts.width or 100, vim.o.columns - 6), math.min(opts.height or 20, vim.o.lines - 8)
    end
    local width, height = geometry()
    local frame = vim.api.nvim_create_buf(false, true)
    local body = vim.api.nvim_create_buf(false, true)
    local prompt = vim.api.nvim_create_buf(false, true)
    local function frame_config()
        width, height = geometry()
        local cfg = { relative = "editor", width = width, height = height + 2,
            row = math.max(0, math.floor((vim.o.lines - height - 4) / 2)),
            col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
            style = "minimal", border = "rounded", focusable = false,
            title = " " .. (opts.prompt or "Select") .. " ", title_pos = "center" }
        if vim.fn.has("nvim-0.11") == 1 then
            local hint = opts.footer or "[ Enter open | text filter | arrows move | Esc/q close ]"
            if vim.fn.strdisplaywidth(hint) > width - 2 then hint = opts.footer_compact or "[ Enter open | Esc/q close ]" end
            if vim.fn.strdisplaywidth(hint) > width - 2 then hint = "[ Enter | Esc/q ]" end
            cfg.footer = { { " " .. hint .. " ", "FooterKey" } }; cfg.footer_pos = "center"
        end
        return cfg
    end
    local win = vim.api.nvim_open_win(frame, false, frame_config())
    local results = vim.api.nvim_open_win(body, false, { relative = "win", win = win,
        row = 2, col = 1, width = width - 2, height = height, style = "minimal" })
    local input = vim.api.nvim_open_win(prompt, true, { relative = "win", win = win,
        row = 0, col = 1, width = width - 2, height = 1, style = "minimal" })
    for _, buf in ipairs({ frame, body, prompt }) do vim.bo[buf].bufhidden = "wipe" end
    vim.bo[frame].buftype, vim.bo[body].buftype = "nofile", "nofile"
    vim.bo[prompt].buftype = "prompt"
    vim.fn.prompt_setprompt(prompt, "> ")
    vim.wo[results].cursorline = true
    local group = vim.api.nvim_create_augroup("EasyPicker" .. frame, { clear = true })
    local function close(item, index)
        if state.closed then return end
        state.closed = true
        vim.api.nvim_del_augroup_by_id(group)
        vim.cmd("stopinsert")
        for _, target in ipairs({ input, results, win }) do
            if vim.api.nvim_win_is_valid(target) then pcall(vim.api.nvim_win_close, target, true) end
        end
        if vim.api.nvim_win_is_valid(origin) then vim.api.nvim_set_current_win(origin) end
        if M.active == state then M.active = nil end
        if callback then vim.schedule(function() callback(item, index) end) end
    end
    state.close, state.win, state.results, state.input = close, win, results, input
    state.body, state.prompt = body, prompt
    M.active = state
    -- A picker owns a snapshot. Filesystem lookups in format_item run once per item.
    local labels, folded = {}, {}
    local function render()
        if state.closed then return end
        local line = vim.api.nvim_buf_get_lines(prompt, 0, 1, false)[1] or ""
        local query = line:sub(1, 2) == "> " and line:sub(3) or line
        if query ~= state.query then state.index = 1 end
        state.query, state.filtered = query, {}
        local lines, words = {}, {}
        if not opts.match then
            for word in vim.fn.tolower(query):gmatch("%S+") do words[#words + 1] = word end
        end
        for i, item in ipairs(items) do
            local text = labels[i] or (opts.format_item and opts.format_item(item) or tostring(item))
            labels[i] = text
            local accepted = true
            if opts.match then
                accepted = opts.match(query, item, text)
            elseif #words > 0 then
                folded[i] = folded[i] or vim.fn.tolower(text)
                accepted = matches(words, folded[i])
            end
            if accepted then
                state.filtered[#state.filtered + 1] = { item = item, index = i }
                lines[#lines + 1] = text
            end
        end
        state.index = math.max(1, math.min(state.index, #state.filtered))
        vim.bo[body].modifiable = true
        vim.api.nvim_buf_set_lines(body, 0, -1, false, #lines > 0 and lines or { "No matches" })
        vim.bo[body].modifiable = false
        if vim.api.nvim_win_is_valid(results) then vim.api.nvim_win_set_cursor(results, { state.index, 0 }) end
        vim.api.nvim_buf_set_lines(frame, 0, -1, false,
            { string.rep(" ", width), string.rep("─", width) })
    end
    local function move(delta)
        state.index = math.max(1, math.min(#state.filtered, state.index + delta))
        if #state.filtered > 0 then vim.api.nvim_win_set_cursor(results, { state.index, 0 }) end
    end
    local function select()
        -- Re-read input so an immediate Enter cannot choose an obsolete result.
        render()
        local entry = state.filtered[state.index]
        close(entry and entry.item, entry and entry.index)
    end
    local function filter()
        vim.api.nvim_set_current_win(input); vim.cmd("startinsert")
    end
    local function bind(buf, mode, key, fn)
        vim.keymap.set(mode, key, fn, { buffer = buf, silent = true, nowait = true })
    end
    for _, buf in ipairs({ body, prompt }) do
        bind(buf, "n", "q", function() close() end)
        bind(buf, "n", "<Esc>", function() close() end)
        bind(buf, "n", "<CR>", select)
        bind(buf, "n", "j", function() move(1) end)
        bind(buf, "n", "k", function() move(-1) end)
        for _, key in ipairs(opts.filter_keys or { "/", "i", "<Tab>" }) do bind(buf, "n", key, filter) end
        for _, key in ipairs(opts.clear_keys or {}) do bind(buf, "n", key, function()
            vim.api.nvim_buf_set_lines(prompt, 0, -1, false, { "> " }); render()
        end) end
        for _, key in ipairs({ "<C-n>", "<C-j>", "<Down>" }) do bind(buf, "n", key, function() move(1) end) end
        for _, key in ipairs({ "<C-p>", "<C-k>", "<Up>" }) do bind(buf, "n", key, function() move(-1) end) end
        for key, action in pairs(opts.actions or {}) do bind(buf, "n", key, function()
            render()
            local entry = state.filtered[state.index]
            close(); vim.schedule(function() action(entry and entry.item) end)
        end) end
    end
    for _, key in ipairs({ "<C-n>", "<C-j>", "<Down>" }) do bind(prompt, "i", key, function() move(1) end) end
    for _, key in ipairs({ "<C-p>", "<C-k>", "<Up>" }) do bind(prompt, "i", key, function() move(-1) end) end
    bind(prompt, "i", "<CR>", select)
    bind(prompt, "i", "<Esc>", function() vim.cmd("stopinsert"); vim.api.nvim_set_current_win(results) end)
    bind(prompt, "i", "<Tab>", function() vim.cmd("stopinsert"); vim.api.nvim_set_current_win(results) end)
    bind(prompt, "i", "<C-c>", function() close() end)
    bind(body, "n", "G", function() move(#state.filtered) end)
    bind(body, "n", "gg", function() move(-#state.filtered) end)
    vim.api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, { group = group, buffer = prompt, callback = render })
    vim.api.nvim_create_autocmd("CursorMoved", { group = group, buffer = body,
        callback = function() state.index = vim.api.nvim_win_get_cursor(results)[1] end })
    vim.api.nvim_create_autocmd("WinClosed", { group = group,
        pattern = { tostring(win), tostring(input), tostring(results) }, callback = function() close() end })
    vim.api.nvim_create_autocmd("WinLeave", { group = group, callback = function()
        vim.schedule(function()
            if state.closed then return end
            local current = vim.api.nvim_get_current_win()
            if current ~= input and current ~= results then close() end
        end)
    end })
    vim.api.nvim_create_autocmd("VimResized", { group = group, callback = function()
        if vim.o.columns < 26 or vim.o.lines < 10 then close(); return end
        vim.api.nvim_win_set_config(win, frame_config())
        vim.api.nvim_win_set_config(input, { width = width - 2 })
        vim.api.nvim_win_set_config(results, { width = width - 2, height = height })
        render()
    end })
    render()
    if opts.initial_mode == "normal" then vim.api.nvim_set_current_win(results)
    else vim.cmd("startinsert") end
    return state
end

function M.text(title, lines)
    local content = { "" }
    for _, line in ipairs(lines) do content[#content + 1] = line ~= "" and (" " .. line) or "" end
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, content)
    vim.bo[buf].bufhidden, vim.bo[buf].buftype, vim.bo[buf].modifiable = "wipe", "nofile", false
    local width, height = math.max(1, math.min(100, vim.o.columns - 6)), math.max(1, math.min(#content, vim.o.lines - 6))
    local win = vim.api.nvim_open_win(buf, true, { relative = "editor", width = width, height = height,
        row = math.max(0, math.floor((vim.o.lines - height - 2) / 2)),
        col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
        style = "minimal", border = "rounded", title = " " .. title .. " " })
    local first = #content > 1 and 2 or 1
    vim.api.nvim_win_set_cursor(win, { first, #content[first] > 0 and 1 or 0 })
    for _, key in ipairs({ "q", "<Esc>" }) do vim.keymap.set("n", key,
        function() if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end end,
        { buffer = buf, silent = true }) end
end
return M
