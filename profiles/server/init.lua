-- A console editor: all editing and highlighting work without external tools.
if vim.fn.has("nvim-0.10") == 0 then error("VimWok IDE Server requires Neovim 0.10 or newer") end
vim.g.mapleader, vim.g.maplocalleader = " ", ","
for _, provider in ipairs({ "python3", "node", "ruby", "perl" }) do
    vim.g["loaded_" .. provider .. "_provider"] = 0
end
vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.autoindent = true
vim.opt.smartindent = false
vim.opt.wrap = false
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.termguicolors = true
if vim.fn.exists("+winborder") == 1 then vim.o.winborder = "rounded" end
vim.opt.mouse = "a"
vim.opt.mousemodel = "extend"
vim.opt.hidden = true
vim.opt.undofile = true
vim.opt.confirm = true
vim.opt.signcolumn = "yes"
vim.opt.cursorline = true
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.updatetime = 300
vim.opt.timeoutlen = 2000
vim.opt.ttimeoutlen = 50
vim.opt.colorcolumn = "79"
vim.opt.list = true
vim.opt.listchars = { trail = "·", tab = "  ", extends = " ", precedes = " ", nbsp = " " }
vim.opt.fillchars:append({ eob = " " })
vim.opt.shortmess:append("F")
vim.opt.wildmode = { "longest:full", "full" }
vim.cmd("filetype plugin indent on")
vim.cmd("syntax enable")
if vim.fn.filereadable(vim.fn.stdpath("config") .. "/profile.lock") == 1 then
    local profile = require("nvim_profile")
    profile.setup({
        is_large = require("easy.editor").is_large, search_filetype = "nvim_easy_search",
        save_buffer = function(buf, path) return require("easy.save").write_buffer(buf, path) end,
        safe_root = function(path) return require("easy.project").safe_root(path) end,
        project_tree = {
            project = {
                change = function(path) return require("easy.project").change(path) end,
                remember = function(path) return require("easy.project").remember(path) end,
                history = function() return require("easy.project").history() end,
            },
        },
        terminal = { new_shell = true },
        tabs = {
            server = true,
            move_modified = function() return vim.g.nvim_easy_move_modified_tabs ~= false end,
        },
    })
    vim.g.nvim_easy_ukrainian_layout = vim.g.nvim_easy_ukrainian_layout
        or vim.env.NVIM_EASY_UKRAINIAN_LAYOUT or "mac"
    profile.langmap(vim.g.nvim_easy_ukrainian_layout)
else
    require("easy.langmap").setup()
end
local profile = package.loaded.nvim_profile
if profile and profile.theme() then vim.cmd.colorscheme(profile.theme()) else require("easy.theme").setup() end
require("easy.theme").restore()
require("easy.editor").setup()
require("keymaps").setup()
if not profile or profile.enabled("start-screen") then require("easy.dashboard").setup() end
