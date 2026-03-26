-- ~/.config/nvim/lua/plugins/mason.lua
-- Optimized Mason configuration with resource limits

return {
    {
        "williamboman/mason.nvim",
        config = function()
            require("mason").setup({
                ui = {
                    check_outdated_packages_on_open = false,
                    border = "rounded",
                    icons = {
                        package_installed = "✓",
                        package_pending = "➜",
                        package_uninstalled = "✗"
                    },
                    keymaps = {
                        toggle_package_expand = "<CR>",
                        install_package = "i",
                        update_package = "u",
                        check_package_version = "c",
                        update_all_packages = "U",
                        check_outdated_packages = "C",
                        uninstall_package = "X",
                        cancel_installation = "<C-c>",
                        apply_language_filter = "<C-f>",
                    },
                },
                install_root_dir = vim.fn.stdpath("data") .. "/mason",
                pip = {
                    upgrade_pip = false,
                },
                log_level = vim.log.levels.WARN,
                max_concurrent_installers = 2,
            })
        end
    },
    {
        "williamboman/mason-lspconfig.nvim",
        dependencies = {"mason.nvim"},
        config = function()
            require("mason-lspconfig").setup({
                ensure_installed = {
                    "pyright",
                    "ruff",
                    "ts_ls",
                    "html",
                    "cssls",
                    "emmet_ls",
                    "dockerls",
                    "yamlls",
                    "jsonls",
                    "lua_ls",
                    "bashls",
                    "vue_ls",
                    -- clangd: installed via system package (ARM64)
                    -- gopls: needs Go 1.22+ (go install golang.org/x/tools/gopls@latest)
                },
                automatic_installation = false,
                handlers = nil,
            })
        end
    },
}