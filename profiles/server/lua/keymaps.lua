-- Shared with the IDE's key groups; only actions available on a server are listed.
local M = {}
local function call(module, method, ...)
    local args = { ... }
    return function() return require(module)[method](unpack(args)) end
end
local function cmd(command) return "<Cmd>" .. command .. "<CR>" end
local function buffer_search(replace)
    return function()
        local profile = package.loaded.nvim_profile
        if profile then return profile.open_search(replace) end
        return require("easy.buffer-search").open(replace)
    end
end
local function clipboard(action)
    local register = vim.fn.has("clipboard") == 1 and "+" or '"'
    return '"' .. register .. action
end
local groups = { b = "Buffers / explorer", d = "Document / indentation", e = "Editing",
    f = "Find / replace", o = "Options", r = "Terminal", t = "Tabs", u = "Interface",
    w = "Sessions / workspaces", x = "Checks / lists" }
function M.palette(group)
    local items = {}
    for _, entry in ipairs(M.entries) do
        local modes = type(entry[4]) == "table" and entry[4] or { entry[4] or "n" }
        if vim.tbl_contains(modes, "n") and (not group or (entry.group or entry[1]:match("^<leader>([a-z])")) == group) then
            items[#items + 1] = entry
        end
    end
    require("easy.ui").pick(items, { prompt = group and groups[group] or "Commands",
        format_item = function(entry) return entry[1] .. "  " .. entry[3] end }, function(entry)
        if entry then
            local profile = package.loaded.nvim_profile
            if profile then return profile.run(entry) end
            vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(entry[1], true, false, true), "m", false)
        end
    end)
end
function M.groups()
    local available = {}
    for _, entry in ipairs(M.entries) do
        local group = entry.group or entry[1]:match("^<leader>([a-z])")
        local modes = type(entry[4]) == "table" and entry[4] or { entry[4] or "n" }
        if group and groups[group] and vim.tbl_contains(modes, "n") then available[group] = true end
    end
    local items = vim.tbl_keys(available); table.sort(items)
    require("easy.ui").pick(items, { prompt = "Key groups",
        format_item = function(key) return "Space " .. key .. "  " .. groups[key] end },
        function(key) if key then M.palette(key) end end)
end
function M.help()
    local lines = { "VimWok IDE Server " .. require("easy.version") .. " - console editor", "", "Space is the leader; keys are sequential (two seconds between keys).",
        "The same groups and shared keys are used by VimWok IDE.",
        "Native syntax highlighting, editing, navigation and completion.", "" }
    for _, entry in ipairs(M.entries) do lines[#lines + 1] = entry[1] .. "  " .. entry[3] end
    vim.list_extend(lines, { "", "Native Vim: :w :q :wq, Ctrl-W windows, Ctrl-T tag stack, Ctrl-K digraphs, gcc/gc comments.",
        "Completion: Ctrl-N/P words, Ctrl-X Ctrl-F paths. Native operators and z folds are preserved.",
        "Lists: type to filter; buffer digits match any part of the padded ID; Enter selects.",
        "Ctrl-N/P or arrows move; Esc enters the list; q/Esc close; / or i returns to filtering.",
        "Files: C/Ctrl-] selected root, B cwd, P/- parent, gR enter root, F/f filter, X reset, H hidden.",
        "Files: n/a new file/directory, d/Del delete empty directory/file, r rename, c/x/p copy/cut/paste.",
        "Files: y name, Y relative path, gy full path, ge basename; Tab preview, Ctrl-V/X splits.",
        "Space bh: project history; Enter chooses, / filters, d removes an entry, C clears after confirmation.",
        "Sessions preserve file names and layout, never unsaved text. q/Esc close this help." })
    require("easy.ui").text("Keyboard reference", lines)
end
M.entries = {
    { "<leader><leader>", function() M.palette() end, "Search commands" },
    { "<leader>?", M.groups, "Browse key groups" },
    { "<leader>h", M.help, "Keyboard reference" },
    { "<leader>:", call("easy.editor", "commands"), "Search Ex commands" },
    { "<leader>bb", call("easy.editor", "buffers"), "Buffer list" },
    { "<leader>bl", call("easy.editor", "buffers"), "Buffer list" },
    { "<leader>bn", cmd("bnext"), "Next buffer" },
    { "<leader>bp", cmd("bprevious"), "Previous buffer" },
    { "<leader>bd", cmd("confirm bdelete"), "Delete buffer" },
    { "<leader>be", call("easy.files", "browser"), "File explorer", package = "project-tree", id = "files.tree" },
    { "<leader>bh", call("easy.project", "history"), "Project history", package = "project-tree", id = "projects.history" },
    { "<leader>dx", call("easy.editor", "trim"), "Trim trailing whitespace" },
    { "<leader>d2", call("easy.editor", "indent", 2), "Use two-space indentation" },
    { "<leader>d4", call("easy.editor", "indent", 4), "Use four-space indentation" },
    { "<leader>dt", call("easy.editor", "indent", 0), "Use tab indentation" },
    { "<leader>dS", call("easy.editor", "convert_indent", true), "Convert tabs to spaces" },
    { "<leader>dT", call("easy.editor", "convert_indent", false), "Convert spaces to tabs" },
    { "<leader>dI", call("easy.editor", "indent_info"), "Show indentation settings" },
    { "<leader>ed", '"_d', "Delete without yanking", { "n", "x" } },
    { "<leader>ec", '"_c', "Change without yanking", { "n", "x" } },
    { "<leader>ey", function() return clipboard("y") end, "Copy to clipboard", { "n", "x" }, expr = true },
    { "<leader>ep", function() return clipboard("p") end, "Paste from clipboard", { "n", "x" }, expr = true },
    { "<leader>ea", function()
        vim.cmd("%yank " .. (vim.fn.has("clipboard") == 1 and "+" or '"'))
    end, "Copy entire document" },
    { "<leader>eu", call("easy.editor", "undo_history"), "Undo history", package = "undo-browser", id = "undo.history" },
    { "<leader>ej", call("easy.editor", "move_selection", 1), "Move selection down", "x" },
    { "<leader>ek", call("easy.editor", "move_selection", -1), "Move selection up", "x" },
    { "<leader>ff", call("easy.files", "find"), "Find files", package = "project-search", id = "search.files" },
    { "<leader>fg", call("easy.files", "grep"), "Search project text", package = "project-search", id = "search.project" },
    { "<leader>fG", call("easy.files", "grep", true), "Search including ignored files", package = "project-search", id = "search.project-all" },
    { "<leader>fo", call("easy.files", "recent"), "Recent files", package = "project-search", id = "search.recent" },
    { "<leader>fs", buffer_search(false), "Find text in current file", id = "search.buffer.find" },
    { "<leader>fc", buffer_search(true), "Replace text in current file", id = "search.buffer.replace" },
    { "<leader>fh", function()
        require("easy.ui").pick(vim.fn.getcompletion("", "help"), { prompt = "Neovim help" },
            function(topic) if topic then vim.cmd("help " .. vim.fn.fnameescape(topic)) end end)
    end, "Find help" },
    { "<leader>oc", function() require("easy.tabs").open(vim.fn.stdpath("config") .. "/init.lua") end, "Open editor configuration" },
    { "<leader>rf", call("easy.editor", "terminal", "float"), "Floating terminal", package = "terminal-tools", id = "terminal.float" },
    { "<leader>rh", call("easy.editor", "terminal", "horizontal"), "Horizontal terminal", package = "terminal-tools", id = "terminal.horizontal" },
    { "<leader>rv", call("easy.editor", "terminal", "vertical"), "Vertical terminal", package = "terminal-tools", id = "terminal.vertical" },
    { "<leader>tn", call("easy.tabs", "new"), "New tab", id = "tabs.new" },
    { "<leader>tq", call("easy.tabs", "close", false), "Close current tab", id = "tabs.close" },
    { "<leader>tQ", call("easy.tabs", "close", true), "Discard and close current tab" },
    { "<leader>tc", call("easy.tabs", "close_saved"), "Close saved tabs" },
    { "<leader>to", cmd("confirm tabonly"), "Close other tabs" },
    { "<leader>tl", call("easy.editor", "tabs"), "Tab list", id = "tabs.list" },
    { "<leader>th", call("easy.tabs", "move_tab_left"), "Move tab left" },
    { "<leader>tj", call("easy.tabs", "move_tab_right"), "Move tab right" },
    { "<leader>ta", cmd("confirm qall"), "Quit editor" },
    { "<leader>ut", call("easy.theme", "pick", false), "Select theme" },
    { "<leader>us", call("easy.theme", "pick", true), "Select and save theme" },
    { "<leader>ui", function() vim.notify("Theme: " .. vim.g.colors_name) end, "Current theme" },
    { "<leader>uw", function() vim.wo.wrap = not vim.wo.wrap end, "Toggle wrapping" },
    { "<leader>ul", function() vim.wo.list = not vim.wo.list end, "Toggle whitespace marks" },
    { "<leader>uc", function() vim.wo.colorcolumn = vim.wo.colorcolumn == "" and "79" or "" end, "Toggle column guide" },
    { "<leader>ws", cmd("SessionSave"), "Save session" },
    { "<leader>wr", cmd("SessionRestore"), "Restore session" },
    { "<leader>wf", cmd("SessionFind"), "Find session" },
    { "<leader>wl", cmd("SessionLast"), "Restore last session" },
    { "<leader>wL", cmd("SessionLegacy"), "Import legacy session" },
    { "<leader>wD", cmd("SessionDelete"), "Delete current session" },
    { "<leader>wa", cmd("WorkspaceAdd"), "Add workspace" },
    { "<leader>ww", cmd("WorkspaceFind"), "Find workspace" },
    { "<leader>xq", cmd("copen"), "Quickfix list" },
    { "<leader>xl", cmd("lopen"), "Location list" },
    { "<leader>xt", call("easy.files", "todos", false), "Find TODO comments", package = "project-search" },
    { "<leader>xT", call("easy.files", "todos", true), "Find TODO / FIXME", package = "project-search" },
    { "<leader>xL", call("easy.editor", "large_info"), "Buffer performance mode" },
    { "<leader>xh", cmd("checkhealth"), "Editor health" },
    { "<F2>", call("easy.save", "smart_write"), "Save file", { "n", "i" } },
    { "<F5>", cmd("tabprevious"), "Previous tab" },
    { "<F6>", cmd("tabnext"), "Next tab" },
    { "<F8>", call("easy.editor", "tabs"), "Tab list" },
    { "<F9>", call("easy.files", "browser"), "File explorer", package = "project-tree" },
    { "<F10>", call("easy.editor", "buffers"), "Buffer list" },
    { "<Esc>", cmd("nohlsearch"), "Clear search highlight" },
    { "]t", call("easy.files", "todo_jump", false), "Next TODO", package = "project-search" },
    { "[t", call("easy.files", "todo_jump", true), "Previous TODO", package = "project-search" },
    { "<A-Left>", cmd("tabprevious"), "Previous tab" },
    { "<A-Right>", cmd("tabnext"), "Next tab" },
    { "<S-Left>", call("easy.tabs", "move_tab_left"), "Move tab left" },
    { "<S-Right>", call("easy.tabs", "move_tab_right"), "Move tab right" },
    { "<", "<gv", "Indent selection left", "x" },
    { ">", ">gv", "Indent selection right", "x" },
    { "<Esc><Esc>", [[<C-\><C-n>]], "Leave terminal input mode", "t" },
    { "ZZ", function() if require("easy.save").smart_write() then require("easy.tabs").close(false) end end, "Save and close tab" },
}
for i = 1, 9 do
    M.entries[#M.entries + 1] = { "<A-" .. i .. ">", i .. "gt", "Go to tab " .. i }
end
local profile = package.loaded.nvim_profile
if profile and profile.enabled("project-search") then
    M.entries[#M.entries + 1] = { "<leader>fr", call("nvim_project_search", "replace", false),
        "Find and replace in project", id = "search.replace" }
    M.entries[#M.entries + 1] = { "<leader>fR", call("nvim_project_search", "replace", true),
        "Find and replace including ignored files", id = "search.replace-all" }
    M.entries[#M.entries + 1] = { "<leader>fw", call("nvim_project_search", "replace_word"),
        "Replace current word in project", id = "search.replace-word" }
end
if profile and profile.enabled("formatters") then
    M.entries[#M.entries + 1] = { "<leader>df", call("nvim_formatters", "format"), "Format document",
        uk = "Форматувати документ", package = "formatters", id = "format.document" }
    M.entries[#M.entries + 1] = { "<leader>ds", cmd("FormatToggle"), "Toggle format on save",
        uk = "Увімкнути / вимкнути форматування при збереженні", package = "formatters", id = "format.on-save" }
end
local entries = M.entries
function M.setup()
    local profile = package.loaded.nvim_profile
    if profile then
        vim.ui.select = require("nvim_picker").select
        M.entries = profile.apply_keys(entries)
        profile.search_commands()
    else
        vim.ui.select = function(items, opts, callback) return require("easy.ui").pick(items, opts, callback) end
        for _, entry in ipairs(entries) do
            vim.keymap.set(entry[4] or "n", entry[1], entry[2], { silent = true, desc = entry[3], expr = entry.expr })
        end
    end
    vim.api.nvim_create_user_command("KeymapHelp", M.help, {})
    vim.api.nvim_create_user_command("KeymapLegend", function() M.palette() end, {})
end
return M
