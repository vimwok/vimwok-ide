-- ~/.config/nvim/lua/plugins/formatting.lua
-- Formatting: ruff for Python, stylua for Lua, prettier for JS/TS, gopls for Go.

-- Helper: run ruff LSP code action by name.
local function ruff_code_action(action_kind)
    local clients = vim.lsp.get_clients({ bufnr = 0, name = "ruff" })
    if #clients == 0 then
        vim.notify("Ruff LSP not attached", vim.log.levels.WARN)
        return false
    end

    vim.lsp.buf.code_action({
        context = { only = { action_kind }, diagnostics = {} },
        apply = true,
    })
    return true
end

-- Get python executable.
local function get_python_executable()
    local venv = vim.fn.getenv("VIRTUAL_ENV")
    if venv ~= vim.NIL and venv ~= "" then
        return venv .. "/bin/python"
    end
    if vim.fn.isdirectory(".venv") == 1 then
        return vim.fn.getcwd() .. "/.venv/bin/python"
    end
    if vim.fn.isdirectory("venv") == 1 then
        return vim.fn.getcwd() .. "/venv/bin/python"
    end
    return "python3"
end

-- Settings.
vim.g.format_on_save = false

vim.keymap.set("n", "<leader>xf", function()
    vim.g.format_on_save = not vim.g.format_on_save
    vim.notify("Format on save: " .. (vim.g.format_on_save and "ON" or "OFF"), vim.log.levels.INFO)
end, {desc = "System: Toggle Format on Save"})

-- Organize imports via ruff LSP.
vim.keymap.set("n", "<leader>ci", function()
    if vim.bo.filetype ~= "python" then
        vim.notify("Not a Python file", vim.log.levels.WARN)
        return
    end
    ruff_code_action("source.organizeImports")
end, {desc = "Python: Organize Imports (ruff)", silent = true})

-- Python: Format Code (ruff) — handled by <leader>df dispatcher below.

-- Remove unused imports via ruff fixAll.
vim.keymap.set("n", "<leader>cu", function()
    if vim.bo.filetype ~= "python" then
        vim.notify("Not a Python file", vim.log.levels.WARN)
        return
    end
    ruff_code_action("source.fixAll")
end, {desc = "Python: Remove Unused Imports (ruff)", silent = true})

-- Manual format for different languages.
vim.keymap.set("n", "<leader>df", function()
    local ft = vim.bo.filetype

    if ft == "python" then
        -- Ruff: organize imports + fix unused + format.
        local clients = vim.lsp.get_clients({ bufnr = 0, name = "ruff" })
        if #clients == 0 then
            vim.notify("Ruff LSP not attached", vim.log.levels.WARN)
            return
        end

        vim.lsp.buf.code_action({
            context = { only = { "source.organizeImports" }, diagnostics = {} },
            apply = true,
        })

        vim.defer_fn(function()
            vim.lsp.buf.code_action({
                context = { only = { "source.fixAll" }, diagnostics = {} },
                apply = true,
            })

            vim.defer_fn(function()
                vim.lsp.buf.format({ name = "ruff", async = false })
                vim.notify("Python: imports organized + formatted", vim.log.levels.INFO)
            end, 200)
        end, 200)

    elseif ft == "go" then
        -- Go: LSP format (gopls/gofumpt).
        vim.lsp.buf.format({ async = false })
        vim.notify("Go formatted", vim.log.levels.INFO)

    elseif ft == "lua" and vim.fn.executable("stylua") == 1 then
        if vim.bo.modified then vim.cmd("silent write") end
        local cursor_pos = vim.api.nvim_win_get_cursor(0)

        vim.fn.system({"stylua", "--column-width", "79", vim.fn.expand("%:p")})
        if vim.v.shell_error == 0 then
            vim.cmd("silent! edit!")
            pcall(vim.api.nvim_win_set_cursor, 0, cursor_pos)
            vim.notify("Lua formatted", vim.log.levels.INFO)
        else
            vim.notify("stylua failed", vim.log.levels.ERROR)
        end

    elseif (ft == "c" or ft == "cpp") then
        local clients = vim.lsp.get_clients({ bufnr = 0, name = "clangd" })
        if #clients > 0 then
            vim.lsp.buf.format({ name = "clangd", async = false })
            vim.notify("C/C++ formatted", vim.log.levels.INFO)
        elseif vim.fn.executable("clang-format") == 1 then
            if vim.bo.modified then vim.cmd("silent write") end
            local cursor_pos = vim.api.nvim_win_get_cursor(0)
            vim.fn.system({"clang-format", "-i", vim.fn.expand("%:p")})
            if vim.v.shell_error == 0 then
                vim.cmd("silent! edit!")
                pcall(vim.api.nvim_win_set_cursor, 0, cursor_pos)
                vim.notify("C/C++ formatted", vim.log.levels.INFO)
            else
                vim.notify("clang-format failed", vim.log.levels.ERROR)
            end
        else
            vim.notify("No C/C++ formatter (clangd/clang-format)", vim.log.levels.WARN)
        end

    elseif ft == "sh" or ft == "bash" or ft == "zsh" then
        if vim.fn.executable("shfmt") == 1 then
            if vim.bo.modified then vim.cmd("silent write") end
            local cursor_pos = vim.api.nvim_win_get_cursor(0)
            vim.fn.system({"shfmt", "-i", "2", "-w", vim.fn.expand("%:p")})
            if vim.v.shell_error == 0 then
                vim.cmd("silent! edit!")
                pcall(vim.api.nvim_win_set_cursor, 0, cursor_pos)
                vim.notify("Bash formatted", vim.log.levels.INFO)
            else
                vim.notify("shfmt failed", vim.log.levels.ERROR)
            end
        else
            vim.notify("shfmt not installed (go install mvdan.cc/sh/v3/cmd/shfmt@latest)", vim.log.levels.WARN)
        end

    elseif ft == "markdown" then
        if vim.fn.executable("prettier") == 1 then
            if vim.bo.modified then vim.cmd("silent write") end
            local cursor_pos = vim.api.nvim_win_get_cursor(0)
            vim.fn.system({"prettier", "--write", "--prose-wrap", "always", "--print-width", "80", vim.fn.expand("%:p")})
            if vim.v.shell_error == 0 then
                vim.cmd("silent! edit!")
                pcall(vim.api.nvim_win_set_cursor, 0, cursor_pos)
                vim.notify("Markdown formatted", vim.log.levels.INFO)
            else
                vim.notify("prettier failed", vim.log.levels.ERROR)
            end
        else
            vim.notify("prettier not installed (npm i -g prettier)", vim.log.levels.WARN)
        end

    elseif (ft == "javascript" or ft == "typescript" or ft == "json") and vim.fn.executable("prettier") == 1 then
        if vim.bo.modified then vim.cmd("silent write") end
        local cursor_pos = vim.api.nvim_win_get_cursor(0)

        vim.fn.system({"prettier", "--write", "--print-width", "79", vim.fn.expand("%:p")})
        if vim.v.shell_error == 0 then
            vim.cmd("silent! edit!")
            pcall(vim.api.nvim_win_set_cursor, 0, cursor_pos)
            vim.notify(ft:upper() .. " formatted", vim.log.levels.INFO)
        else
            vim.notify("prettier failed", vim.log.levels.ERROR)
        end

    elseif ft == "htmldjango" then
        if vim.fn.executable("djlint") == 1 then
            if vim.bo.modified then vim.cmd("silent write") end
            local cursor_pos = vim.api.nvim_win_get_cursor(0)
            vim.fn.system({"djlint", "--reformat", vim.fn.expand("%:p")})
            if vim.v.shell_error == 0 then
                vim.cmd("silent! edit!")
                pcall(vim.api.nvim_win_set_cursor, 0, cursor_pos)
                vim.notify("Django template formatted (djlint)", vim.log.levels.INFO)
            else
                vim.notify("djlint failed", vim.log.levels.ERROR)
            end
        else
            vim.notify("djlint not installed: pip install djlint", vim.log.levels.WARN)
        end

    else
        vim.notify("No formatter available for " .. ft, vim.log.levels.INFO)
    end
end, {desc = "Document: Format (LSP)"})

-- Commands.
vim.api.nvim_create_user_command("InstallPythonTools", function()
    local py = get_python_executable()
    vim.notify("Installing Python tools...", vim.log.levels.INFO)
    vim.fn.system(py .. " -m pip install -U ruff mypy")
    vim.notify("Tools installed", vim.log.levels.INFO)
end, {desc = "Linter: Install Python Tools"})

vim.api.nvim_create_user_command("PythonToolsStatus", function()
    local py = get_python_executable()
    local tools = {"ruff", "mypy"}

    print("Python: " .. py)
    for _, tool in ipairs(tools) do
        local exe = py:gsub("/python$", "/" .. tool)
        local available = vim.fn.executable(tool) == 1 or vim.fn.executable(exe) == 1
        print("  " .. tool .. ": " .. (available and "OK" or "missing"))
    end

    local ruff_clients = vim.lsp.get_clients({ name = "ruff" })
    print("  ruff LSP: " .. (#ruff_clients > 0 and "attached" or "not attached"))
end, {desc = "Linter: Python Tools Status"})

vim.api.nvim_create_user_command("CreatePyprojectToml", function()
    local content = [[
# Fix the [project] section before installing.
# Activate virtual environment and run `pip install -e .`

[project]
name = "project-name"
version = "0.0.1"

[build-system]
requires = ["setuptools>=61.0"]
build-backend = "setuptools.build_meta"

[tool.setuptools]
package-dir = {"" = "src"}

[tool.setuptools.packages.find]
where = ["src"]
include = [
    "apps.*",
]

[tool.ruff]
line-length = 79

[tool.ruff.lint]
select = ["F", "I", "E", "W"]

[tool.ruff.lint.isort]
known-first-party = ["apps"]

]]
    if vim.fn.filereadable("pyproject.toml") == 1 then
        vim.notify("pyproject.toml already exists", vim.log.levels.WARN)
    else
        local file = io.open("pyproject.toml", "w")
        if file then
            file:write(content)
            file:close()
            vim.notify("Created pyproject.toml", vim.log.levels.INFO)
        end
    end
end, {desc = "Linter: Create pyproject.toml"})

vim.api.nvim_create_user_command("CreatePyrightConfig", function()
    local content = [[
{
// Pyright configuration for Django project with src/ and src/apps.
"typeCheckingMode": "basic",
"reportAttributeAccessIssue": "none",
"executionEnvironments": [
    {
    "root": "./src",
    "extraPaths": [
        "./src/apps"
    ]
    }
]
}
]]
    if vim.fn.filereadable("pyrightconfig.json") == 1 then
        vim.notify("pyrightconfig.json already exists", vim.log.levels.WARN)
    else
        local file = io.open("pyrightconfig.json", "w")
        if file then
            file:write(content)
            file:close()
            vim.notify("Created pyrightconfig.json", vim.log.levels.INFO)
        else
            vim.notify("Failed to create pyrightconfig.json", vim.log.levels.ERROR)
        end
    end
end, { desc = "Linter: Create pyrightconfig.json" })

-- No plugin dependency needed - standalone formatting module.
return {}
