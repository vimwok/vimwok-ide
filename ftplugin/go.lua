-- ~/.config/nvim/ftplugin/go.lua
-- Go settings: real tabs (Go convention)

vim.opt_local.colorcolumn = "79"
vim.opt_local.wrap = false
vim.opt_local.expandtab = false
vim.opt_local.tabstop = 4
vim.opt_local.shiftwidth = 4
vim.opt_local.softtabstop = 0

-- Auto organize imports + format on save.
vim.api.nvim_create_autocmd("BufWritePre", {
    buffer = 0,
    callback = function()
        -- Organize imports (adds missing, removes unused).
        local params = vim.lsp.util.make_range_params()
        params.context = { only = { "source.organizeImports" } }

        local result = vim.lsp.buf_request_sync(0, "textDocument/codeAction", params, 3000)
        for _, res in pairs(result or {}) do
            for _, action in pairs(res.result or {}) do
                if action.edit then
                    vim.lsp.util.apply_workspace_edit(action.edit, "utf-16")
                elseif action.command then
                    vim.lsp.buf.execute_command(action.command)
                end
            end
        end

        -- Format (gofumpt via gopls).
        vim.lsp.buf.format({ async = false })
    end,
})