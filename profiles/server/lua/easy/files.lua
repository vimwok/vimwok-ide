local profile = package.loaded.nvim_profile
if profile then
    local search = profile.enabled("project-search") and require("nvim_project_search") or {}
    local tree = profile.enabled("project-tree") and require("nvim_project_tree") or {}
    return {
        find = search.find, recent = search.recent, grep = search.grep, todos = search.todos,
        todo_jump = search.todo_jump, browser = tree.open, preview = tree.preview,
    }
end

local M = {}
local actions = require("easy.file-actions")
local skipped = { [".git"] = true, node_modules = true, __pycache__ = true, [".venv"] = true,
    venv = true, target = true, [".cache"] = true }
local function collect(root, ignored)
    local files, pending, dirs = {}, { root }, 0
    while #pending > 0 and #files < 5000 and dirs < 5000 do
        local dir = table.remove(pending); dirs = dirs + 1
        local scan = vim.uv.fs_scandir(dir)
        if scan then while true do
            local name, kind = vim.uv.fs_scandir_next(scan)
            if not name then break end
            local path = dir .. "/" .. name
            if kind == "directory" and name ~= ".git" and (ignored or not skipped[name]) then pending[#pending + 1] = path
            elseif kind == "file" and name ~= ".git" then
                files[#files + 1] = path
                if #files >= 5000 then break end
            end
        end end
    end
    table.sort(files)
    if #pending > 0 or #files >= 5000 then vim.notify("File list limited to 5000 entries", vim.log.levels.WARN) end
    return files
end
function M.find()
    require("easy.ui").pick(collect(vim.fn.getcwd()), { prompt = "Find files",
        format_item = function(path) return vim.fn.strtrans(vim.fn.fnamemodify(path, ":~:.")) end },
        function(path) if path then require("easy.tabs").open(path) end end)
end
function M.recent()
    local items = {}
    for _, path in ipairs(vim.v.oldfiles) do if vim.fn.filereadable(path) == 1 then items[#items + 1] = path end end
    require("easy.ui").pick(items, { prompt = "Recent files" }, function(path)
        if path then require("easy.tabs").open(path) end
    end)
end
local function read_text_lines(path)
    local ok, lines = pcall(vim.fn.readfile, path)
    if not ok then return end
    -- readfile() represents an embedded NUL as a newline inside a list item.
    for _, line in ipairs(lines) do
        if line:find("\n", 1, true) then return end
    end
    return lines
end

local function literal_matcher(query, ignore)
    if not ignore then return function(line) return line:find(query, 1, true) end end
    -- Match the original string so Unicode case folding cannot shift byte columns.
    local regex = vim.regex([[\c\V]] .. vim.fn.escape(query, [[\]]))
    return function(line)
        local offset = regex:match_str(line)
        return offset and offset + 1
    end
end

function M.grep(ignored, pattern, title)
    local cwd = vim.fn.getcwd()
    local function search(query)
        if not query or query == "" then return end
        local items, bytes = {}, 0
        local ignore = vim.o.ignorecase and not (vim.o.smartcase and query ~= vim.fn.tolower(query))
        local match = pattern or literal_matcher(query, ignore)
        for _, path in ipairs(collect(cwd, ignored)) do
            local stat = vim.uv.fs_stat(path)
            if stat and stat.size <= 1024 * 1024 and bytes + stat.size <= 16 * 1024 * 1024 then
                bytes = bytes + stat.size
                local lines = read_text_lines(path)
                if lines then for row, line in ipairs(lines) do
                    local first = match(line)
                    if first then items[#items + 1] = { filename = path, lnum = row, col = first, text = line } end
                    if #items >= 2000 then break end
                end end
            end
            if bytes >= 16 * 1024 * 1024 or #items >= 2000 then break end
        end
        vim.fn.setqflist({}, " ", { title = title or ("Find: " .. query), items = items })
        if #items > 0 then vim.cmd("copen") else vim.notify("No matches in the scanned files") end
    end
    if pattern then search(title) else vim.ui.input({ prompt = "Find project text (literal): " }, search) end
end
function M.todos(restricted)
    local allowed = restricted and { TODO = true, FIX = true, FIXME = true }
        or { TODO = true, FIX = true, FIXME = true, HACK = true, WARN = true, PERF = true, NOTE = true, TEST = true }
    M.grep(false, function(line)
        local offset = 1
        while offset <= #line do
            local first, last, word = line:find("%f[%w_]([A-Z]+)%f[^%w_]", offset)
            if not first then return end
            if allowed[word] then return first end
            offset = last + 1
        end
    end, restricted and "TODO / FIXME" or "TODO comments")
end
function M.todo_jump(backward)
    vim.fn.search([[\C\<\(TODO\|FIX\|FIXME\|HACK\|WARN\|PERF\|NOTE\|TEST\)\>]], backward and "bW" or "W")
end
function M.preview(entry)
    if not entry or entry.directory then return end
    local stat = vim.uv.fs_stat(entry.path)
    -- Opening a named pipe for reading would block the editor.
    if not stat or stat.type ~= "file" or stat.size > 1024 * 1024 then
        vim.notify("Preview limited to regular files up to 1 MiB")
        return
    end
    local buf = vim.fn.bufnr(entry.path)
    local ok, lines = pcall(function()
        if buf >= 0 and vim.api.nvim_buf_is_loaded(buf) then return vim.api.nvim_buf_get_lines(buf, 0, 500, false) end
        return vim.fn.readfile(entry.path, "", 500)
    end)
    if not ok then vim.notify(tostring(lines), vim.log.levels.ERROR); return end
    for _, line in ipairs(lines) do
        if line:find("\n", 1, true) or line:find("\0", 1, true) then
            vim.notify("Binary file preview is unavailable")
            return
        end
    end
    require("easy.ui").text("Preview: " .. entry.name, lines)
end
function M.browser(dir, hidden)
    if not dir then require("easy.project").remember(vim.fn.getcwd()) end
    dir = vim.fs.normalize(dir or vim.fn.getcwd())
    local items, scan = {}, vim.uv.fs_scandir(dir)
    if not scan then vim.notify("Cannot read directory: " .. dir, vim.log.levels.ERROR); return end
    while true do
        local name, kind = vim.uv.fs_scandir_next(scan)
        if not name then break end
        if hidden or name:sub(1, 1) ~= "." then
            items[#items + 1] = { name = name, path = dir .. "/" .. name, directory = kind == "directory" }
        end
    end
    table.sort(items, function(a, b)
        if a.directory ~= b.directory then return a.directory end
        return a.name < b.name
    end)
    local function refresh() M.browser(dir, hidden) end
    local function root(path)
        if require("easy.project").change(path) then M.browser(path, hidden) else refresh() end
    end
    local function choose(entry) root(entry and (entry.directory and entry.path or vim.fs.dirname(entry.path)) or dir) end
    local function create()
        vim.ui.input({ prompt = "New file/directory (end with /): ", completion = "file", default = dir .. "/" }, function(path)
            if path and path ~= "" then
                if path:sub(1, 1) ~= "/" and path:sub(1, 1) ~= "~" then path = dir .. "/" .. path end
                if path:sub(-1) == "/" then
                    local ok, err = pcall(vim.fn.mkdir, path, "p")
                    if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
                    refresh()
                else require("easy.tabs").open(path) end
            else refresh() end
        end)
    end
    local function remove(entry)
        if entry and vim.fn.confirm("Delete " .. entry.name .. "?", "&Delete\n&Cancel", 2) == 1 then
            local ok = vim.fn.delete(entry.path, entry.directory and "d" or "")
            if ok ~= 0 then vim.notify("Cannot delete (directories must be empty)", vim.log.levels.ERROR) end
        end
        refresh()
    end
    require("easy.ui").pick(items, { prompt = vim.fn.fnamemodify(dir, ":~"), initial_mode = "normal",
        footer = "[ Enter open | C root | P up | F filter | n new | d delete | r rename | q close ]",
        footer_compact = "[ C root | P up | F filter | q close ]",
        filter_keys = { "/", "i", "F", "f" }, clear_keys = { "X" },
        format_item = function(entry) return (entry.directory and "+ " or "  ") .. vim.fn.strtrans(entry.name) end,
        actions = {
            P = function() root(vim.fs.dirname(dir)) end,
            ["-"] = function() root(vim.fs.dirname(dir)) end,
            B = function() M.browser(vim.fn.getcwd(), hidden) end,
            H = function() M.browser(dir, not hidden) end,
            R = refresh,
            C = choose, ["<C-]>"] = choose,
            gR = function() vim.ui.input({ prompt = "New root: ", completion = "dir", default = dir }, function(path)
                if path and path ~= "" then root(path) else refresh() end
            end) end,
            n = create, a = create,
            c = function(entry) actions.mark(entry, false); refresh() end,
            x = function(entry) actions.mark(entry, true); refresh() end,
            p = function() actions.paste(dir); refresh() end,
            y = function(entry) actions.yank(entry, "name"); refresh() end,
            Y = function(entry) actions.yank(entry, "relative"); refresh() end,
            gy = function(entry) actions.yank(entry, "absolute"); refresh() end,
            ge = function(entry) actions.yank(entry, "base"); refresh() end,
            ["<C-v>"] = function(entry)
                if entry and not entry.directory then vim.cmd("vsplit " .. vim.fn.fnameescape(entry.path)) else refresh() end
            end,
            ["<C-x>"] = function(entry)
                if entry and not entry.directory then vim.cmd("split " .. vim.fn.fnameescape(entry.path)) else refresh() end
            end,
            ["<C-t>"] = function(entry)
                if entry and not entry.directory then require("easy.tabs").open(entry.path) else refresh() end
            end,
            ["<Tab>"] = M.preview,
            ["<BS>"] = function() root(vim.fs.dirname(dir)) end,
            t = function(entry) if entry and entry.directory then M.browser(entry.path, hidden) else refresh() end end,
            T = function() M.browser(vim.fn.getcwd(), hidden) end,
            ["<Del>"] = remove, d = remove,
            r = function(entry)
                if not entry then refresh(); return end
                vim.ui.input({ prompt = "Rename to: ", default = entry.path, completion = "file" }, function(path)
                    if path and path ~= "" and path ~= entry.path then
                        actions.move(entry, path)
                    end
                    refresh()
                end)
            end,
        } }, function(entry)
            if not entry then return end
            if entry.directory then M.browser(entry.path, hidden) else require("easy.tabs").open(entry.path) end
        end)
end
return M
