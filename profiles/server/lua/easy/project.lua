local M = {}
local store = require("easy.state")
local history_path = vim.fn.stdpath("data") .. "/.last_projects.json"
local changing = false
local function normalize(path) return vim.fs.normalize(vim.fn.fnamemodify(path, ":p")) end
local function update(change)
    local value, err = store.update_json(history_path, {}, change)
    if not value then vim.notify(err, vim.log.levels.WARN) end
    return value
end
function M.remember(path)
    path = normalize(path)
    if vim.fn.isdirectory(path) ~= 1 then return false end
    return update(function(history)
        for i = #history, 1, -1 do
            if normalize(history[i].path) == path then table.remove(history, i) end
        end
        table.insert(history, 1, { path = path, name = vim.fn.fnamemodify(path, ":t"),
            parent = vim.fn.fnamemodify(path, ":h:t"), ts = os.time() })
        while #history > 20 do table.remove(history) end
        return history
    end) ~= nil
end
function M.change(path)
    path = normalize(path)
    if vim.fn.isdirectory(path) ~= 1 then
        vim.notify("Directory not found: " .. path, vim.log.levels.WARN); return false
    end
    changing = true
    local ok, err = pcall(vim.cmd, "cd " .. vim.fn.fnameescape(path))
    changing = false
    if not ok then vim.notify(tostring(err), vim.log.levels.ERROR); return false end
    M.remember(path)
    return true
end
function M.history()
    local history, err = store.read_json(history_path, {})
    if not history then vim.notify(err, vim.log.levels.WARN); return end
    local items = {}
    for _, entry in ipairs(history) do
        if type(entry) == "table" and type(entry.path) == "string" then items[#items + 1] = entry end
    end
    require("easy.ui").pick(items, { prompt = "Root Directories History", initial_mode = "normal",
        footer = "[ Enter choose | / filter | d remove | C clear | q close ]",
        format_item = function(entry)
            return vim.fn.strtrans(vim.fn.fnamemodify(entry.path, ":~"))
                .. (vim.fn.isdirectory(entry.path) == 1 and "" or " [missing]")
        end,
        actions = {
            d = function(entry)
                if entry then update(function(value)
                    for i = #value, 1, -1 do
                        if normalize(value[i].path) == normalize(entry.path) then table.remove(value, i) end
                    end
                    return value
                end) end
                M.history()
            end,
            C = function()
                vim.ui.input({ prompt = "Clear history? (y/N): " }, function(answer)
                    if answer and answer:lower() == "y" then update(function() return {} end)
                    else M.history() end
                end)
            end,
        } }, function(entry) if entry and not M.change(entry.path) then M.history() end end)
end
function M.setup()
    local group = vim.api.nvim_create_augroup("EasyProjectHistory", { clear = true })
    vim.api.nvim_create_autocmd("DirChanged", { group = group, callback = function()
        if not changing and vim.v.event.scope == "global" then M.remember(vim.v.event.cwd) end
    end })
    vim.api.nvim_create_user_command("ProjectHistory", M.history, {})
end
function M.safe_root(path)
    path = vim.fs.normalize(path)
    return path ~= "/" and path ~= vim.fs.normalize(vim.env.HOME or "")
        and path ~= "/home" and path ~= "/tmp" and path ~= "/var" and path ~= "/usr"
end
return M
