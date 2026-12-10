-- Core options must be ready before plugins register events or mappings.
if vim.fn.has("nvim-0.11.3") == 0 then
    error("VimWok IDE requires Neovim 0.11.3 or newer")
end
-- This configuration uses Lua plugins; language servers run as separate processes.
local enabled_providers = vim.g.nvim_ide_enabled_providers or {}
for _, provider in ipairs({ "python3", "perl", "ruby", "node" }) do
    local name = "loaded_" .. provider .. "_provider"
    if not enabled_providers[provider] and vim.g[name] == nil then vim.g[name] = 0 end
end
vim.g.mapleader = " "
vim.g.maplocalleader = ","
vim.opt.termguicolors = true
vim.o.winborder = "rounded"
vim.opt.background = "dark"
vim.opt.mouse = "a"
vim.opt.mousemodel = "extend"
vim.opt.clipboard = "unnamedplus"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.signcolumn = "yes"
vim.opt.updatetime = 300
vim.opt.timeoutlen = 2000
vim.opt.ttimeoutlen = 50
vim.opt.undofile = true
vim.opt.confirm = true
vim.opt.wildmode = { "longest:full", "full" }
vim.opt.list = true
vim.opt.listchars = { trail = "⋅", tab = "  ", extends = " ", precedes = " ", nbsp = " " }
vim.opt.fillchars:append({ eob = " " })
vim.opt.shortmess:append("F")
vim.g.format_on_save = vim.g.format_on_save == true

-- Keyboard positions: mac (U+0456=b, U+0438=s) or windows (U+0456=s, U+0438=b).
vim.g.nvim_ide_ukrainian_layout = vim.g.nvim_ide_ukrainian_layout
    or vim.env.NVIM_IDE_UKRAINIAN_LAYOUT or "mac"
if vim.fn.filereadable(vim.fn.stdpath("config") .. "/profile.lock") == 1 then
    local profile = require("nvim_profile")
    profile.setup({
        is_large = function(buf) return require("config.performance").is_large(buf) end,
        search_filetype = "nvim_ide_search",
        save_buffer = function(buf, path) return require("config.safe-save").write_buffer(buf, path) end,
        safe_root = require("config.project").safe_root,
        check_buffer = function(buf) return require("config.performance").check(buf) end,
        picker = "telescope",
        project_tree = {
            backend = "nvim-tree",
            load = function() require("lazy").load({ plugins = { "nvim-tree.lua" } }) end,
        },
        project_search = { backend = "telescope" },
        terminal = { python = function() return require("config.python-venv").python() end },
        undo = { backend = "undotree" },
        formatters = {
            python = function() return vim.g.nvim_ide_python_formatter end,
            web = function() return vim.g.nvim_ide_web_formatter end,
        },
        tabs = {
            on_last_close = function()
                if vim.fn.exists(":Dashboard") == 2 then vim.cmd("Dashboard") end
            end,
            move_modified = function() return vim.g.nvim_ide_move_modified_tabs ~= false end,
        },
    })
    profile.langmap(vim.g.nvim_ide_ukrainian_layout)
else
    require("config.langmap").setup()
end
-- Tool discovery does not require loading Mason's registry on the first file.
local profile = package.loaded.nvim_profile
local tools = require("config.tools")
if profile then tools.configure({ python = require("config.python-venv").python }) end
tools.setup_path()
require("config.performance").setup(profile and {
    bytes = function() return vim.g.nvim_ide_large_file_bytes end,
    lines = function() return vim.g.nvim_ide_large_file_lines end,
} or nil)
if profile then
    require("nvim_editor_settings").setup()
    if profile.enabled("editor-ui") then require("nvim_editor_ui").setup() end
else
    require("config.filetype-settings").setup()
    require("config.filetype-settings").setup_commands()
    require("config.line-numbers").setup()
    require("config.highlights").setup()
    require("config.floating-windows").setup()
end
require("config.nvim-tabs").setup()
if not profile or profile.enabled("language-tools") then require("config.python-venv").setup() end
require("config.sessions").setup()
if not profile then require("config.formatting").setup() end
require("config.keymaps").setup()

-- Bootstrap once; ordinary starts use the installed plugin cache.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
local allow_install = not package.loaded.nvim_profile or vim.env.NVIM_PROFILE_INSTALL == "1"
if not vim.uv.fs_stat(lazypath) then
    if not allow_install then error("IDE plugins are missing. Run setup.sh --sync for this profile.") end
    local result = vim.fn.system({ "git", "clone", "--filter=blob:none",
        "--branch=stable", "https://github.com/folke/lazy.nvim.git", lazypath })
    if vim.v.shell_error ~= 0 then error("Cannot install lazy.nvim: " .. result) end
    local lockpath = vim.fn.stdpath("config") .. "/lazy-lock.json"
    if vim.fn.filereadable(lockpath) == 1 then
        local lock = vim.json.decode(table.concat(vim.fn.readfile(lockpath), "\n"))
        local revision = lock["lazy.nvim"] and lock["lazy.nvim"].commit
        if revision then
            local checked = vim.fn.system({ "git", "-C", lazypath, "checkout", "--detach", revision })
            if vim.v.shell_error ~= 0 then error("Cannot restore lazy.nvim revision: " .. checked) end
        end
    end
end
vim.opt.rtp:prepend(lazypath)
-- Detect a new file before lazy plugins replay BufNewFile or FileType.
vim.cmd("filetype on")
require("lazy").setup("plugins", {
    defaults = { lazy = true },
    install = { missing = allow_install },
    -- A second editor can read a half-written bytecode file on a cold 0.11 cache.
    performance = {
        cache = { enabled = false },
        reset_packpath = not package.loaded.nvim_profile,
        rtp = { reset = not package.loaded.nvim_profile },
    },
    rocks = { enabled = false },
    checker = { enabled = false },
    change_detection = { enabled = false, notify = false },
})
require("config.theme").setup()
