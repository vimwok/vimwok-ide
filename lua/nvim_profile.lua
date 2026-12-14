local M = {}
local settings, options, selected = {}, {}, {}
local tab_actions
local theme
local native_defaults
local product, release

function M.setup(opts)
    options, selected, settings = opts, {}, {}
    local config = vim.fn.stdpath("config")
    local lock = {}
    for _, line in ipairs(vim.fn.readfile(config .. "/profile.lock")) do
        local key, value = line:match("^([%w_.-]+)=(.*)$")
        if key then lock[key] = value end
    end
    assert(lock.version == "1" and lock.packages, "Invalid profile.lock. Run setup.sh --sync.")
    theme = lock.theme ~= "" and lock.theme or nil
    product, release = lock.product, lock.release
    for _, id in ipairs(vim.split(lock.packages, ",", { trimempty = true })) do
        assert(id:match("^[a-z][a-z0-9-]*$"), "Invalid package in profile.lock")
        -- lazy.nvim owns Mentor's command. Adding its plugin/ directory here
        -- would replace the lazy command before the profile options are applied.
        if id ~= "ai-mentor" then vim.cmd.packadd({ args = { "nvim-" .. id }, bang = true }) end
        selected[id] = true
    end
    native_defaults = require("nvim_shortcuts_manager").native_defaults()
    local user_file = config .. "/local.lua"
    if vim.fn.filereadable(user_file) == 1 then settings = dofile(user_file) or {} end
    local core = require("nvim_editor_core")
    local tabs = require("nvim_smart_tabs")
    require("nvim_picker").setup({ backend = options.picker })
    tabs.configure(options.tabs)
    core.setup({
        is_large = options.is_large, save_buffer = options.save_buffer, safe_root = options.safe_root,
        check_buffer = options.check_buffer,
        open_file = tabs.open, focus_buffer = tabs.focus_buffer,
    })
    tab_actions = setmetatable({
        open = function(path) return core.open_file(path) ~= nil end,
        focus_buffer = core.focus_buffer,
    }, { __index = tabs })
    if selected["project-tree"] then require("nvim_project_tree").setup(options.project_tree) end
    if selected["project-search"] then require("nvim_project_search").setup(options.project_search) end
    if selected["terminal-tools"] then require("nvim_terminal_tools").setup(options.terminal) end
    if selected.formatters then require("nvim_formatters").setup(options.formatters) end
    if selected["undo-browser"] then require("nvim_undo_browser").setup(options.undo) end
end

function M.tabs() return tab_actions end
function M.theme() return theme end
function M.product() return product, release end

function M.langmap(layout)
    require("nvim_shortcuts_manager.langmap").setup(layout)
end

function M.enabled(id)
    return selected[id] == true
end

function M.apply_keys(entries)
    local actions = {}
    for id in pairs(selected) do
        local namespace = "nvim_" .. id:gsub("-", "_")
        if #vim.api.nvim_get_runtime_file("lua/" .. namespace .. "/actions.lua", false) > 0 then
            for _, action in ipairs(require(namespace .. ".actions")) do
                assert(type(action.id) == "string" and type(action.key) == "string"
                    and type(action.en) == "string" and type(action.uk) == "string",
                    "Invalid shortcut metadata for " .. id)
                assert(not actions[action.id], "Duplicate action: " .. action.id)
                actions[action.id] = { spec = action, package = id }
            end
        end
    end
    local active = {}
    for _, entry in ipairs(entries) do
        local owned = actions[entry.id]
        if owned then
            assert(not entry.package or entry.package == owned.package, "Wrong owner for shortcut: " .. entry.id)
            local action = owned.spec
            active[#active + 1] = vim.tbl_extend("force", entry, {
                [1] = action.key, [3] = action.en, package = owned.package, uk = action.uk, priority = 1,
            })
        elseif not entry.id and (not entry.package or selected[entry.package]) then
            active[#active + 1] = entry
        end
    end
    return require("nvim_shortcuts_manager").apply(active, settings.keys, native_defaults)
end

function M.run(entry)
    require("nvim_shortcuts_manager").run(entry)
end

function M.open_search(replace)
    if not selected["buffer-search"] then return end
    local search = require("nvim_buffer_search")
    search.setup({ filetype = options.search_filetype, commands = false })
    search.open(replace)
end

function M.search_commands()
    if not selected["buffer-search"] then return end
    for _, action in ipairs(require("nvim_buffer_search.actions")) do
        vim.api.nvim_create_user_command(action.command, function() M.open_search(action.replace) end,
            { desc = action.en })
    end
end

return M
