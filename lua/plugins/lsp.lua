-- ~/.config/nvim/lua/plugins/lsp.lua
-- Language Server Protocol configuration with clean signature help.

return {
    "neovim/nvim-lspconfig",
    dependencies = {
        "mason.nvim",
        "williamboman/mason-lspconfig.nvim",
        "hrsh7th/cmp-nvim-lsp"
    },
    config = function()
        local float_config = require("config.floating-windows")
        local cmp_nvim_lsp = require("cmp_nvim_lsp")

        -- Enhanced capabilities with autocompletion.
        local capabilities = cmp_nvim_lsp.default_capabilities()

        -- Enable incremental sync for better performance.
        capabilities.textDocument.synchronization = {
            willSave = true,
            willSaveWaitUntil = false,
            didSave = true,
            change = 2, -- incremental sync
        }

        -- Disable signature help from cmp to prevent conflicts.
        capabilities.textDocument.signatureHelp = nil

        -- Custom signature help with word wrapping and title.
        local function custom_signature_help()
            local params = vim.lsp.util.make_position_params()

            vim.lsp.buf_request(0, "textDocument/signatureHelp", params,
                function(err, result)
                    if err or not result or not result.signatures or
                       #result.signatures == 0 then
                        return
                    end

                    local sig = result.signatures[1]
                    if not sig or not sig.label then
                        return
                    end

                    local func_name = sig.label:match("([%w_]+)%(") or "Function Signature"
                    local max_width = 78
                    local lines = {}
                    local text = sig.label

                    if #text > max_width then
                        local words = vim.split(text, " ")
                        local current_line = ""
                        for _, word in ipairs(words) do
                            if #current_line + #word + 1 <= max_width then
                                current_line = current_line == "" and word or (current_line .. " " .. word)
                            else
                                if current_line ~= "" then
                                    table.insert(lines, " " .. current_line .. " ")
                                end
                                current_line = word
                            end
                        end
                        if current_line ~= "" then
                            table.insert(lines, " " .. current_line .. " ")
                        end
                    else
                        table.insert(lines, " " .. text .. " ")
                    end

                    vim.lsp.util.open_floating_preview(lines, "plaintext", {
                        border = "rounded",
                        title = func_name,
                        title_pos = "center",
                        focusable = false,
                        close_events = {
                            "CursorMoved", "CursorMovedI",
                            "InsertLeave", "BufHidden", "WinScrolled"
                        },
                        max_width = 80,
                        max_height = math.min(#lines + 2, 6),
                        style = "minimal",
                        wrap = false,
                    })
                end)
        end

        -- Apply custom signature help override.
        vim.lsp.buf.signature_help = custom_signature_help

        -- Hover handler with unified floating window config.
        vim.lsp.handlers["textDocument/hover"] = vim.lsp.with(
            vim.lsp.handlers.hover, float_config.lsp_config
        )

        -- Python virtual environment detection.
        local function get_python_path()
            local venv_path = vim.fn.getenv("VIRTUAL_ENV")
            if venv_path ~= vim.NIL and venv_path ~= "" then
                return venv_path .. "/bin/python"
            end
            if vim.fn.isdirectory(".venv") == 1 then
                return vim.fn.getcwd() .. "/.venv/bin/python"
            end
            if vim.fn.isdirectory("venv") == 1 then
                return vim.fn.getcwd() .. "/venv/bin/python"
            end
            return "python3"
        end

        -- Open location in a tab (reuse tab if file is already open).
        local function open_lsp_location_in_tab(loc)
            local uri = loc.uri or loc.targetUri
            local range = loc.range or loc.targetSelectionRange or loc.targetRange
            if not (uri and range) then return end

            local fname = vim.uri_to_fname(uri)
            local lnum = (range.start and range.start.line or 0) + 1
            local col = (range.start and range.start.character or 0)

            local cur_name = vim.api.nvim_buf_get_name(vim.api.nvim_get_current_buf())

            -- Same file: just jump.
            if cur_name == fname then
                pcall(vim.api.nvim_win_set_cursor, 0, {lnum, col})
                vim.cmd("normal! zz")
                return
            end

            -- Look for an existing tab showing this file.
            for tab_nr = 1, vim.fn.tabpagenr("$") do
                for _, b in ipairs(vim.fn.tabpagebuflist(tab_nr)) do
                    if vim.fn.bufname(b) == fname then
                        vim.cmd(tab_nr .. "tabnext")
                        pcall(vim.api.nvim_win_set_cursor, 0, {lnum, col})
                        vim.cmd("normal! zz")
                        return
                    end
                end
            end

            -- Open in a new tab.
            vim.cmd("tab drop " .. vim.fn.fnameescape(fname))
            pcall(vim.api.nvim_win_set_cursor, 0, {lnum, col})
            vim.cmd("normal! zz")
        end

        -- Generic handler for LSP locations -> open in tabs.
        local function handle_locations_in_tabs(err, result, ctx, _)
            if err then
                vim.notify("LSP error: " .. (err.message or ""),
                    vim.log.levels.ERROR)
                return
            end
            if not result or (type(result) == "table" and
                vim.tbl_isempty(result)) then
                vim.notify("No locations found", vim.log.levels.INFO)
                return
            end

            local loc = vim.tbl_islist(result) and result[1] or result
            if not loc then
                vim.notify("No locations found", vim.log.levels.INFO)
                return
            end
            open_lsp_location_in_tab(loc)
        end

        -- Pick correct offset encoding for make_position_params.
        local function make_pos_params(bufnr)
            bufnr = bufnr or vim.api.nvim_get_current_buf()
            local row, col = unpack(vim.api.nvim_win_get_cursor(0))
            return {
                textDocument = vim.lsp.util.make_text_document_params(bufnr),
                position = { line = row - 1, character = col }
            }
        end

        -- Enforce tab behavior for LSP navigation.
        vim.lsp.handlers["textDocument/definition"] = handle_locations_in_tabs
        vim.lsp.handlers["textDocument/declaration"] = handle_locations_in_tabs
        vim.lsp.handlers["textDocument/typeDefinition"] = handle_locations_in_tabs
        vim.lsp.handlers["textDocument/implementation"] = handle_locations_in_tabs

        -- Key mappings for LSP with tab navigation.
        local function on_attach(client, bufnr)
            local opts = {buffer = bufnr, silent = true}

            vim.keymap.set({"n", "i"}, "<C-k>", custom_signature_help, {
                buffer = bufnr, silent = true,
                desc = "LSP: Show Signature Help"
            })

            local function show_references()
                vim.lsp.buf.references(nil, {
                    on_list = function(options)
                        vim.fn.setqflist({}, " ", options)
                        vim.cmd("copen")
                        vim.wo.cursorline = true
                        vim.wo.number = true
                        vim.wo.relativenumber = false
                    end
                })
            end

            -- Tab navigation helpers.
            local function lsp_request_in_tab(method, label)
                local params = make_pos_params()
                vim.lsp.buf_request(0, method, params,
                    function(err, result)
                        if err then
                            vim.notify("LSP error: " .. (err.message or ""),
                                vim.log.levels.ERROR)
                            return
                        end
                        if not result or vim.tbl_isempty(result) then
                            vim.notify("No " .. label .. " found",
                                vim.log.levels.INFO)
                            return
                        end
                        open_lsp_location_in_tab(result[1] or result)
                    end)
            end

            local function definition_in_tab() lsp_request_in_tab("textDocument/definition", "definition") end
            local function declaration_in_tab() lsp_request_in_tab("textDocument/declaration", "declaration") end
            local function implementation_in_tab() lsp_request_in_tab("textDocument/implementation", "implementation") end

            _G.LspDefinitionInTab = definition_in_tab

            vim.keymap.set("n", "gd", definition_in_tab,
                vim.tbl_extend("force", opts, {desc = "LSP: Go to Definition"}))
            vim.keymap.set("n", "gD", declaration_in_tab,
                vim.tbl_extend("force", opts, {desc = "LSP: Go to Declaration"}))
            vim.keymap.set("n", "gi", implementation_in_tab,
                vim.tbl_extend("force", opts, {desc = "LSP: Go to Implementation"}))
            vim.keymap.set("n", "gr", show_references,
                vim.tbl_extend("force", opts, {desc = "LSP: Go to References"}))
            vim.keymap.set("n", "<C-LeftMouse>", definition_in_tab,
                vim.tbl_extend("force", opts, {desc = "LSP: Go to Definition (mouse)"}))

            vim.keymap.set("n", "K", vim.lsp.buf.hover,
                vim.tbl_extend("force", opts, {desc = "LSP: Hover Documentation"}))
            vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action,
                vim.tbl_extend("force", opts, {desc = "LSP: Code Action (fix/refactor)"}))
            vim.keymap.set("n", "<leader>cn", vim.lsp.buf.rename,
                vim.tbl_extend("force", opts, {desc = "LSP: Rename Symbol"}))

            vim.keymap.set("n", "[d", vim.diagnostic.goto_prev,
                vim.tbl_extend("force", opts, {desc = "Diagnostics: Previous"}))
            vim.keymap.set("n", "]d", vim.diagnostic.goto_next,
                vim.tbl_extend("force", opts, {desc = "Diagnostics: Next"}))

            local function show_line_diagnostics()
                vim.diagnostic.open_float(nil, vim.tbl_extend("force",
                    float_config.lsp_config, { scope = "line" }))
            end

            vim.keymap.set("n", "<leader>xx", show_line_diagnostics,
                vim.tbl_extend("force", opts, {desc = "Diagnostics: Show Line Errors"}))
            vim.keymap.set("n", "gl", show_line_diagnostics,
                vim.tbl_extend("force", opts, {desc = "Diagnostics: Show Line Errors"}))

            vim.keymap.set("n", "<leader>f", function()
                vim.lsp.buf.format({async = true})
            end, vim.tbl_extend("force", opts, {desc = "LSP: Format Buffer"}))

            -- Disable hover from ruff (keep pyright's).
            if client.name == "ruff" then
                client.server_capabilities.hoverProvider = false
            end
        end -- end on_attach

        -- Disable underlines for diagnostic types.
        for _, group in ipairs({
            "DiagnosticUnderlineError", "DiagnosticUnderlineWarn",
            "DiagnosticUnderlineInfo", "DiagnosticUnderlineHint",
        }) do
            vim.api.nvim_set_hl(0, group, {
                underline = false, undercurl = false, sp = "NONE"
            })
        end

        vim.diagnostic.config({
            virtual_text = false,
            signs = {
                text = {
                    [vim.diagnostic.severity.ERROR] = "",
                    [vim.diagnostic.severity.WARN]  = "",
                    [vim.diagnostic.severity.HINT]  = "",
                    [vim.diagnostic.severity.INFO]  = "",
                },
            },
            underline = false,
            update_in_insert = false,
            severity_sort = true,
            float = float_config.lsp_config,
        })

        -- Force enable signcolumn and refresh diagnostics.
        vim.api.nvim_create_autocmd("LspAttach", {
            callback = function()
                vim.wo.signcolumn = "yes"
                vim.diagnostic.show()
            end
        })

        -- Server configurations using modern vim.lsp.config API.
        local servers = {
            pyright = {
                settings = {
                    python = {
                        pythonPath = get_python_path(),
                        analysis = {
                            autoSearchPaths = true,
                            useLibraryCodeForTypes = true,
                            extraPaths = {"."}
                        },
                        workspace = {
                            symbols = { maxSymbols = 500 }
                        }
                    }
                },
                root_markers = {
                    "pyrightconfig.json", ".git", "pyproject.toml",
                    "setup.py", "setup.cfg", "requirements.txt"
                }
            },
            ts_ls = {
                settings = {
                    typescript = {
                        inlayHints = {
                            includeInlayParameterNameHints = "literal",
                            includeInlayParameterNameHintsWhenArgumentMatchesName = false,
                            includeInlayFunctionParameterTypeHints = true,
                            includeInlayVariableTypeHints = false,
                            includeInlayPropertyDeclarationTypeHints = true,
                            includeInlayFunctionLikeReturnTypeHints = true
                        }
                    }
                },
                root_markers = {"package.json", "tsconfig.json", ".git"}
            },
            vue_ls = {
                filetypes = {"vue"},
                init_options = {
                    typescript = {
                        tsdk = vim.fn.stdpath("data") ..
                            "/mason/packages/vue-language-server" ..
                            "/node_modules/typescript/lib"
                    }
                },
                root_markers = {"package.json", "vue.config.js", ".git"}
            },
            html = {
                filetypes = {"html", "htmldjango"},
                settings = {
                    html = {
                        format = {
                            templating = true,
                            wrapLineLength = 79,
                            wrapAttributes = "auto"
                        },
                        hover = { documentation = true, references = true }
                    }
                },
                root_markers = {".git"}
            },
            cssls = {
                settings = {
                    css = { validate = true, lint = { unknownAtRules = "ignore" } },
                    scss = { validate = true },
                    less = { validate = true }
                },
                root_markers = {"package.json", ".git"}
            },
            emmet_ls = {
                filetypes = {
                    "html", "css", "scss", "javascript",
                    "typescript", "vue", "htmldjango"
                },
                init_options = {
                    html = { options = { ["bem.enabled"] = true } }
                },
                root_markers = {".git"}
            },
            ruff = {
                init_options = {
                    settings = {
                        lineLength = 79,
                        lint = { select = { "F", "I", "E", "W" } },
                    },
                },
                filetypes = { "python" },
                root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml", ".git" },
            },
            gopls = {
                settings = {
                    gopls = {
                        analyses = {
                            unusedparams = true,
                            unusedwrite = true,
                            nilness = true,
                            useany = true,
                        },
                        staticcheck = true,
                        gofumpt = true,
                        completeUnimported = true,
                        usePlaceholders = true,
                    }
                },
                root_markers = {"go.mod", ".git"}
            },
            clangd = {
                cmd = {
                    "clangd", "--background-index", "--clang-tidy",
                    "--header-insertion=iwyu", "--completion-style=detailed",
                    "--function-arg-placeholders", "--fallback-style=llvm"
                },
                init_options = { usePlaceholders = true },
                root_markers = {"compile_commands.json", "platformio.ini", ".git"}
            },
            dockerls = { root_markers = {"Dockerfile", ".git"} },
            yamlls = {
                settings = {
                    yaml = {
                        schemas = {
                            ["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
                            ["https://raw.githubusercontent.com/compose-spec/compose-spec/master/schema/compose-spec.json"] = "docker-compose*.yml"
                        }
                    }
                },
                root_markers = {".git"}
            },
            jsonls = {
                settings = {
                    json = {
                        schemas = require("schemastore").json.schemas(),
                        validate = {enable = true}
                    }
                },
                root_markers = {"package.json", ".git"}
            },
            lua_ls = {
                settings = {
                    Lua = {
                        runtime = {version = "LuaJIT"},
                        diagnostics = {globals = {"vim"}},
                        workspace = {
                            library = { vim.env.VIMRUNTIME },
                            checkThirdParty = false
                        },
                        telemetry = {enable = false}
                    }
                },
                root_markers = {".luarc.json", ".git"}
            },
            bashls = {
                filetypes = {"sh", "bash"},
                root_markers = {".git"}
            },
            marksman = {
                filetypes = {"markdown", "markdown.mdx"},
                settings = {
                    marksman = {
                        completion = { enabled = true },
                        hover = { enabled = true },
                    }
                },
                root_markers = {".git", ".marksman.toml"}
            },
        }

        -- Setup servers using modern vim.lsp.config API.
        for server_name, config in pairs(servers) do
            vim.lsp.config(server_name, {
                cmd = config.cmd,
                root_markers = config.root_markers or {".git"},
                capabilities = capabilities,
                settings = config.settings or {},
                init_options = config.init_options or {},
                filetypes = config.filetypes,
                on_attach = on_attach
            })
        end

        -- Enable LSP only when relevant filetype is opened.
        vim.api.nvim_create_autocmd("FileType", {
            callback = function(args)
                local ft = vim.bo[args.buf].filetype
                for name, cfg in pairs(servers) do
                    if cfg.filetypes and vim.tbl_contains(cfg.filetypes, ft) then
                        if #vim.lsp.get_clients({ name = name, bufnr = args.buf }) == 0 then
                            vim.lsp.enable(name)
                        end
                        break
                    end
                end
            end,
        })

        -- Auto-stop unused LSP clients when buffer is deleted.
        vim.api.nvim_create_autocmd("BufDelete", {
            callback = function(args)
                vim.defer_fn(function()
                    for _, client in ipairs(vim.lsp.get_clients({ bufnr = args.buf })) do
                        if #vim.lsp.get_buffers_by_client_id(client.id) == 0 then
                            vim.lsp.stop_client(client.id)
                        end
                    end
                end, 200)
            end,
        })

        -- Re-apply handlers and deduplicate clients on LspAttach.
        vim.api.nvim_create_autocmd("LspAttach", {
            callback = function(args)
                local client = vim.lsp.get_client_by_id(args.data.client_id)
                if client then
                    local root = client.config.root_dir
                    for _, c in pairs(vim.lsp.get_clients()) do
                        if c.name == client.name and
                           c.config.root_dir == root and
                           c.id ~= client.id then
                            vim.schedule(function()
                                vim.lsp.stop_client(client.id)
                            end)
                            break
                        end
                    end
                end

                -- Re-apply custom handlers.
                vim.lsp.handlers["textDocument/definition"] = handle_locations_in_tabs
                vim.lsp.handlers["textDocument/declaration"] = handle_locations_in_tabs
                vim.lsp.handlers["textDocument/typeDefinition"] = handle_locations_in_tabs
                vim.lsp.handlers["textDocument/implementation"] = handle_locations_in_tabs

                -- Re-apply custom signature help.
                vim.lsp.buf.signature_help = custom_signature_help
            end
        })
    end
}
