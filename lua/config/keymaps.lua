-- Single source for global mappings, the command palette and the key reference.
local M = {}
M.groups = {
    b = "Buffers / explorer", c = "Code / language", d = "Document / formatting",
    e = "Editing", f = "Find / replace", g = "Git", m = "Mentor", o = "Options / tools",
    r = "Run / terminal", t = "Tabs", u = "Interface", w = "Workspaces / sessions",
    x = "Checks / diagnostics",
}
M.groups_uk = {
    b = "Буфери / дерево файлів", c = "Код / мовні інструменти", d = "Документ / форматування",
    e = "Редагування", f = "Пошук / заміна", g = "Git", m = "Ментор", o = "Параметри / інструменти",
    r = "Запуск / термінал", t = "Вкладки", u = "Інтерфейс", w = "Робочі простори / сесії",
    x = "Перевірки / діагностика",
}

local function command(cmd) return "<Cmd>" .. cmd .. "<CR>" end
local function clipboard_register()
    return vim.fn.has("clipboard") == 1 and "+" or '"'
end
local function call(module, method, ...)
    local args = { ... }
    return function() return require(module)[method](unpack(args)) end
end
local function buffer_search(replace)
    return function()
        local profile = package.loaded.nvim_profile
        if profile then return profile.open_search(replace) end
        return require("config.buffer-search").open(replace)
    end
end
local function telescope(method, opts)
    return function() require("telescope.builtin")[method](opts or {}) end
end
local function project_search(method, legacy, arg)
    return function()
        if package.loaded.nvim_profile then return require("nvim_project_search")[method](arg) end
        return legacy()
    end
end
local function tree_history()
    if package.loaded.nvim_profile then return require("nvim_project_tree").history() end
    require("lazy").load({ plugins = { "nvim-tree.lua" } })
    _G.NvimTreeHistory.show_history()
end
local function git_action(action, ...)
    if package.loaded.nvim_profile then return require("nvim_git_signs").invoke(action, ...) end
    return require("gitsigns")[action](...)
end
local function git_call(action, ...)
    local args = { ... }
    return function() return git_action(action, unpack(args)) end
end
local function git_hunk(action)
    return function()
        local mode = vim.fn.mode()
        local range
        if mode == "v" or mode == "V" then
            local a, b = vim.fn.line("v"), vim.fn.line(".")
            range = { math.min(a, b), math.max(a, b) }
        end
        git_action(action, range)
    end
end
local function render()
    if package.loaded.nvim_profile then return require("nvim_document_view").toggle() end
    local ft = vim.bo.filetype
    if require("config.performance").is_large(0) then
        vim.notify("Rendering is disabled for large files", vim.log.levels.WARN)
    elseif ft == "markdown" or ft == "mentor-chat" then
        require("lazy").load({ plugins = { "render-markdown.nvim" } })
        require("render-markdown").buf_toggle()
    elseif ft == "rst" then
        require("config.rst").toggle()
    else
        vim.notify("Rendering is available for Markdown and RST")
    end
end

local function move_selection(direction)
    local first, last = vim.fn.line("v"), vim.fn.line(".")
    first, last = math.min(first, last), math.max(first, last)
    if (direction > 0 and last == vim.api.nvim_buf_line_count(0)) or (direction < 0 and first == 1) then return end
    vim.cmd.normal({ args = { "\027" }, bang = true })
    vim.cmd(string.format("%d,%dmove %d", first, last, direction > 0 and last + 1 or first - 2))
    vim.cmd("normal! gv=gv")
end

function M.palette(group)
    local entries = {}
    for _, entry in ipairs(M.entries) do
        -- The palette opens in Normal mode; visual-only actions stay on their keys.
        local modes = type(entry[4]) == "table" and entry[4] or { entry[4] or "n" }
        if vim.tbl_contains(modes, "n") and (not group or (entry.group or entry[1]:match("^<leader>([a-z])")) == group) then
            entries[#entries + 1] = entry
        end
    end
    vim.ui.select(entries, { prompt = group and M.groups[group] or "Commands",
        format_item = function(entry) return entry[1] .. "  " .. entry[3] end }, function(entry)
        if not entry then return end
        local profile = package.loaded.nvim_profile
        if profile then return profile.run(entry) end
        -- Replay the English mapping; langremap is off so its output stays literal.
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(entry[1], true, false, true), "m", false)
    end)
end

function M.browse()
    local available = {}
    for _, entry in ipairs(M.entries) do
        local group = entry.group or entry[1]:match("^<leader>([a-z])")
        local modes = type(entry[4]) == "table" and entry[4] or { entry[4] or "n" }
        if group and M.groups[group] and vim.tbl_contains(modes, "n") then available[group] = true end
    end
    local groups = vim.tbl_keys(available)
    table.sort(groups)
    vim.ui.select(groups, { prompt = "Key groups", format_item = function(key)
        return "<leader>" .. key .. "  " .. M.groups[key]
    end }, function(key) if key then M.palette(key) end end)
end

M.entries = {
    { "<leader><leader>", function() M.palette() end, "Search commands", uk = "Пошук команд", package = "shortcuts-manager" },
    { "<leader>?", function() M.browse() end, "Browse key groups", uk = "Переглянути групи клавіш", package = "shortcuts-manager" },
    { "<leader>h", call("config.keymap-help", "open"), "Keyboard reference", uk = "Довідка з комбінацій клавіш", package = "shortcuts-manager" },
    { "<leader>:", telescope("commands"), "Search Ex commands", uk = "Пошук Ex-команд", package = "picker" },
    { "<leader>bb", call("config.buffer-list", "open"), "Buffer list", uk = "Список буферів", package = "smart-tabs" },
    { "<leader>bl", call("config.buffer-list", "open"), "Buffer list", uk = "Список буферів", package = "smart-tabs" },
    { "<leader>bn", command("bnext"), "Next buffer", uk = "Наступний буфер" },
    { "<leader>bp", command("bprevious"), "Previous buffer", uk = "Попередній буфер" },
    { "<leader>bd", command("confirm bdelete"), "Delete buffer", uk = "Закрити буфер" },
    { "<leader>be", command("NvimTreeModal"), "File explorer", uk = "Дерево файлів", package = "project-tree", id = "files.tree" },
    { "<leader>bh", tree_history, "Project history", uk = "Історія проєктів", package = "project-tree", id = "projects.history" },
    { "<leader>ca", call("vim.lsp.buf", "code_action"), "Code action", { "n", "x" }, uk = "Дія над кодом", package = "language-tools" },
    { "<leader>cr", call("vim.lsp.buf", "rename"), "Rename symbol", uk = "Перейменувати символ", package = "language-tools" },
    { "<leader>cd", call("config.lsp", "jump", "definition"), "Go to definition in tab", uk = "Перейти до визначення у вкладці", package = "language-tools" },
    { "<leader>cD", call("config.lsp", "jump", "declaration"), "Go to declaration in tab", uk = "Перейти до оголошення у вкладці", package = "language-tools" },
    { "<leader>ci", call("config.lsp", "jump", "implementation"), "Go to implementation in tab", uk = "Перейти до реалізації у вкладці", package = "language-tools" },
    { "<leader>ct", call("config.lsp", "jump", "type_definition"), "Go to type definition in tab", uk = "Перейти до визначення типу у вкладці", package = "language-tools" },
    { "<leader>ch", function() vim.lsp.buf.signature_help({ border = "rounded" }) end, "Signature help", uk = "Підказка параметрів функції", package = "language-tools" },
    { "<leader>cs", command("CodeInspector"), "Document symbols", uk = "Символи документа", package = "code-outline", id = "outline.symbols" },
    { "<leader>cS", command("CodeInspectorGrouped"), "Grouped document symbols", uk = "Згруповані символи документа", package = "code-outline", id = "outline.grouped-symbols" },
    { "<leader>cw", telescope("lsp_workspace_symbols"), "Workspace symbols", uk = "Символи робочого простору", package = "language-tools" },
    { "<leader>co", call("aerial", "toggle", { focus = false }), "Toggle code outline", uk = "Показати / сховати структуру коду", package = "code-outline", id = "outline.toggle" },
    { "<leader>cO", call("aerial", "nav_toggle"), "Outline navigation", uk = "Навігація структурою коду", package = "code-outline", id = "outline.navigation" },
    { "<leader>cva", command("VenvActivate"), "Detect Python environment", uk = "Визначити віртуальне середовище Python", package = "language-tools" },
    { "<leader>cvc", command("VenvSelect"), "Select Python environment", uk = "Вибрати віртуальне середовище Python", package = "language-tools" },
    { "<leader>cvd", command("VenvDeactivate"), "Use system Python", uk = "Використовувати системний Python", package = "language-tools" },
    { "<leader>cvs", command("VenvStatus"), "Python environment status", uk = "Стан середовища Python", package = "language-tools" },
    { "<leader>cvf", command("VenvFind"), "Refresh Python environment", uk = "Оновити середовище Python", package = "language-tools" },
    { "<leader>cpt", command("CopilotToggle"), "Toggle Copilot", uk = "Увімкнути / вимкнути Copilot", package = "copilot", id = "copilot.toggle" },
    { "<leader>cps", command("Copilot status"), "Copilot status", uk = "Стан Copilot", package = "copilot", id = "copilot.status" },
    { "<leader>cpa", command("Copilot setup"), "Copilot setup", uk = "Налаштувати Copilot", package = "copilot", id = "copilot.setup" },
    { "<leader>cpx", command("Copilot signout"), "Copilot sign out", uk = "Вийти з облікового запису Copilot", package = "copilot", id = "copilot.signout" },
    { "<leader>cmh", command("Mentor hint"), "Mentor guiding question", uk = "Навідне запитання ментора", package = "ai-mentor" },
    { "<leader>cmh", ":Mentor hint<CR>", "Mentor question about selection", "x", uk = "Запитання ментора про виділення", package = "ai-mentor" },
    { "<leader>cmr", command("Mentor review"), "Mentor code review", uk = "Рев’ю коду з ментором", package = "ai-mentor" },
    { "<leader>cmr", ":Mentor review<CR>", "Mentor review selection", "x", uk = "Рев’ю виділення з ментором", package = "ai-mentor" },
    { "<leader>cme", command("Mentor explain"), "Mentor explain code", uk = "Пояснення коду від ментора", package = "ai-mentor" },
    { "<leader>cme", ":Mentor explain<CR>", "Mentor explain selection", "x", uk = "Пояснення виділення від ментора", package = "ai-mentor" },
    { "<leader>cml", command("Mentor local"), "Mentor local diagnostics", uk = "Локальні підказки ментора", package = "ai-mentor" },
    { "<leader>mm", command("Mentor toggle"), "Open or hide Mentor chat", uk = "Відкрити або сховати чат ментора", package = "ai-mentor" },
    { "<leader>mf", command("Mentor function"), "Explain the enclosing function and its callers", uk = "Пояснити поточну функцію та її виклики", package = "ai-mentor" },
    { "<leader>mf", ":Mentor function<CR>", "Explain the selected lines in chat", "x", uk = "Пояснити виділені рядки в чаті", package = "ai-mentor" },
    { "<leader>ms", command("Mentor symbol"), "Explain the symbol under the cursor and its uses", uk = "Пояснити символ під курсором та його використання", package = "ai-mentor" },
    { "<leader>mr", command("Mentor function-review"), "Review the enclosing function", uk = "Зробити рев’ю поточної функції", package = "ai-mentor" },
    { "<leader>mr", ":Mentor function-review<CR>", "Review the selected lines in chat", "x", uk = "Зробити рев’ю виділених рядків у чаті", package = "ai-mentor" },
    { "<leader>mt", command("Mentor tests"), "Suggest tests for the enclosing function", uk = "Запропонувати тести для поточної функції", package = "ai-mentor" },
    { "<leader>mt", ":Mentor tests<CR>", "Suggest tests for the selected lines", "x", uk = "Запропонувати тести для виділених рядків", package = "ai-mentor" },
    { "<leader>mw", command("Mentor write"), "Propose code for the current file", uk = "Запропонувати код для поточного файла", package = "ai-mentor" },
    { "<leader>mi", command("Mentor insert"), "Preview inserting proposed code", uk = "Переглянути вставлення запропонованого коду", package = "ai-mentor" },
    { "<leader>mn", command("Mentor new"), "Start a new Mentor conversation", uk = "Почати нову розмову з ментором", package = "ai-mentor" },
    { "<leader>mx", command("Mentor cancel"), "Cancel the pending Mentor request", uk = "Скасувати поточний запит до ментора", package = "ai-mentor" },
    { "<leader>df", call("config.formatting", "format"), "Format document", uk = "Форматувати документ", package = "formatters", id = "format.document" },
    { "<leader>di", call("config.formatting", "format", { only = "isort" }), "Sort Python imports", uk = "Впорядкувати імпорти Python", package = "formatters", id = "format.imports" },
    { "<leader>db", call("config.formatting", "format", { only = "black" }), "Format Python with Black", uk = "Форматувати Python через Black", package = "formatters", id = "format.black" },
    { "<leader>ds", command("FormatToggle"), "Toggle format on save", uk = "Увімкнути / вимкнути форматування при збереженні", package = "formatters", id = "format.on-save" },
    { "<leader>dx", call("config.formatting", "trim"), "Trim trailing whitespace", uk = "Видалити пробіли наприкінці рядків", package = "formatters" },
    { "<leader>d2", command("Indent2"), "Use two-space indentation", uk = "Відступ двома пробілами", package = "editor-settings" },
    { "<leader>d4", command("Indent4"), "Use four-space indentation", uk = "Відступ чотирма пробілами", package = "editor-settings" },
    { "<leader>dt", command("IndentTab"), "Use tab indentation", uk = "Відступ табуляцією", package = "editor-settings" },
    { "<leader>dS", command("TabsToSpaces"), "Convert tabs to spaces", uk = "Перетворити табуляцію на пробіли", package = "editor-settings" },
    { "<leader>dT", command("SpacesToTabs"), "Convert spaces to tabs", uk = "Перетворити пробіли на табуляцію", package = "editor-settings" },
    { "<leader>dI", command("IndentInfo"), "Show indentation settings", uk = "Показати налаштування відступів", package = "editor-settings" },
    { "<leader>dr", render, "Toggle Markdown / RST rendering", uk = "Увімкнути / вимкнути оформлення Markdown / RST", package = "document-view" },
    { "<leader>ed", '"_d', "Delete without yanking", { "n", "x" }, uk = "Видалити без копіювання" },
    { "<leader>ec", '"_c', "Change without yanking", { "n", "x" }, uk = "Замінити без копіювання" },
    { "<leader>ey", function() return '"' .. clipboard_register() .. "y" end, "Copy to clipboard", { "n", "x" },
        expr = true, uk = "Копіювати до буфера обміну" },
    { "<leader>ep", function() return '"' .. clipboard_register() .. "p" end, "Paste from clipboard", { "n", "x" },
        expr = true, uk = "Вставити з буфера обміну" },
    { "<leader>ea", function() vim.cmd("%yank " .. clipboard_register()) end, "Copy entire document",
        uk = "Копіювати весь документ" },
    { "<leader>eu", command("UndotreeToggle"), "Undo history", uk = "Історія скасування змін", package = "undo-browser", id = "undo.history" },
    { "<leader>ej", function() move_selection(1) end, "Move selection down", "x", uk = "Перемістити виділення вниз" },
    { "<leader>ek", function() move_selection(-1) end, "Move selection up", "x", uk = "Перемістити виділення вгору" },
    { "<leader>ff", project_search("find", telescope("find_files")), "Find files", uk = "Знайти файли", package = "project-search", id = "search.files" },
    { "<leader>fg", project_search("grep", telescope("live_grep")), "Search project text", uk = "Пошук тексту в проєкті", package = "project-search", id = "search.project" },
    { "<leader>fG", project_search("grep", telescope("live_grep", { vimgrep_arguments = require("config.search").grep_args(true) }), true), "Search including ignored files", uk = "Пошук тексту включно з ігнорованими файлами", package = "project-search", id = "search.project-all" },
    { "<leader>fo", project_search("recent", telescope("oldfiles")), "Recent files", uk = "Нещодавні файли", package = "project-search", id = "search.recent" },
    { "<leader>fh", telescope("help_tags"), "Find help", uk = "Знайти довідку Neovim", package = "picker" },
    { "<leader>fs", buffer_search(false), "Find text in current file", uk = "Знайти текст у поточному файлі", id = "search.buffer.find", package = "buffer-search" },
    { "<leader>fc", buffer_search(true), "Replace text in current file", uk = "Замінити текст у поточному файлі", id = "search.buffer.replace", package = "buffer-search" },
    { "<leader>fr", project_search("replace", call("config.replace", "search", false), false), "Find and replace in project", uk = "Знайти й замінити в проєкті", package = "project-search", id = "search.replace" },
    { "<leader>fR", project_search("replace", call("config.replace", "search", true), true), "Find and replace including ignored files", uk = "Знайти й замінити включно з ігнорованими файлами", package = "project-search", id = "search.replace-all" },
    { "<leader>fw", project_search("replace_word", call("config.replace", "word")), "Replace current word in project", uk = "Замінити поточне слово в проєкті", package = "project-search", id = "search.replace-word" },
    { "<leader>fj", call("flash", "jump"), "Flash jump", { "n", "x", "o" }, uk = "Швидкий перехід Flash", package = "jump", id = "jump.find" },
    { "<leader>fJ", call("flash", "treesitter"), "Flash syntax selection", { "n", "x", "o" }, uk = "Виділити синтаксичний об’єкт через Flash", package = "jump", id = "jump.syntax" },
    { "<leader>gs", git_hunk("stage_hunk"), "Stage Git hunk", { "n", "x" }, uk = "Додати фрагмент змін до індексу Git", package = "git-signs", id = "git.stage" },
    { "<leader>gr", git_hunk("reset_hunk"), "Reset Git hunk", { "n", "x" }, uk = "Скинути фрагмент змін Git", package = "git-signs", id = "git.reset" },
    { "<leader>gp", git_call("preview_hunk"), "Preview Git hunk", uk = "Переглянути фрагмент змін Git", package = "git-signs", id = "git.preview" },
    { "<leader>gb", git_call("blame_line", { full = true }), "Blame current line", uk = "Показати автора поточного рядка", package = "git-signs", id = "git.blame" },
    { "<leader>gd", git_call("diffthis"), "Diff current file", uk = "Показати зміни поточного файлу", package = "git-signs", id = "git.diff" },
    { "<leader>gt", git_call("toggle_current_line_blame"), "Toggle line blame", uk = "Показати / сховати автора рядка", package = "git-signs", id = "git.toggle-blame" },
    { "<leader>ol", command("Lazy"), "Plugin manager", uk = "Менеджер плагінів" },
    { "<leader>om", command("Mason"), "Language tool manager", uk = "Менеджер мовних інструментів" },
    { "<leader>oc", function() require("config.nvim-tabs").open(vim.fn.stdpath("config") .. "/init.lua") end, "Open editor configuration", uk = "Відкрити налаштування редактора" },
    { "<leader>rf", call("config.terminal", "toggle", "float"), "Floating terminal", uk = "Термінал у плавучому вікні", package = "terminal-tools", id = "terminal.float" },
    { "<leader>rh", call("config.terminal", "toggle", "horizontal"), "Horizontal terminal", uk = "Термінал у горизонтальному розділенні", package = "terminal-tools", id = "terminal.horizontal" },
    { "<leader>rv", call("config.terminal", "toggle", "vertical"), "Vertical terminal", uk = "Термінал у вертикальному розділенні", package = "terminal-tools", id = "terminal.vertical" },
    { "<leader>rp", call("config.terminal", "run", "python"), "Python REPL", uk = "Інтерактивна консоль Python", package = "terminal-tools", id = "terminal.python" },
    { "<leader>rn", call("config.terminal", "run", "node"), "Node REPL", uk = "Інтерактивна консоль Node", package = "terminal-tools", id = "terminal.node" },
    { "<leader>rd", call("config.terminal", "run", "django"), "Django shell", uk = "Консоль Django", package = "terminal-tools", id = "terminal.django" },
    { "<leader>rr", call("config.terminal", "run", "runserver"), "Django development server", uk = "Сервер розробки Django", package = "terminal-tools", id = "terminal.runserver" },
    { "<leader>tn", call("config.nvim-tabs", "new"), "New tab", uk = "Нова вкладка", id = "tabs.new", package = "smart-tabs" },
    { "<leader>tq", call("config.nvim-tabs", "close", false), "Close current tab", uk = "Закрити поточну вкладку", id = "tabs.close", package = "smart-tabs" },
    { "<leader>tQ", call("config.nvim-tabs", "close", true), "Discard and close current tab", uk = "Відкинути зміни й закрити поточну вкладку", package = "smart-tabs" },
    { "<leader>tc", call("config.nvim-tabs", "close_saved"), "Close saved tabs", uk = "Закрити збережені вкладки", package = "smart-tabs" },
    { "<leader>to", command("confirm tabonly"), "Close other tabs", uk = "Закрити інші вкладки", package = "smart-tabs" },
    { "<leader>tl", call("config.tabs-list", "show_tabs_window"), "Tab list", uk = "Список вкладок", id = "tabs.list", package = "smart-tabs" },
    { "<leader>th", call("config.nvim-tabs", "move_tab_left"), "Move tab left", uk = "Перемістити вкладку ліворуч", package = "smart-tabs" },
    { "<leader>tj", call("config.nvim-tabs", "move_tab_right"), "Move tab right", uk = "Перемістити вкладку праворуч", package = "smart-tabs" },
    { "<leader>ta", command("confirm qall"), "Quit editor", uk = "Вийти з редактора", package = "smart-tabs" },
    { "<leader>ut", call("config.theme", "pick", false), "Select theme", uk = "Вибрати тему", package = "skin-pack" },
    { "<leader>us", call("config.theme", "pick", true), "Select and save theme", uk = "Вибрати й зберегти тему", package = "skin-pack" },
    { "<leader>ui", command("ThemeInfo"), "Current theme", uk = "Поточна тема", package = "skin-pack" },
    { "<leader>uI", function() require("ibl").setup_buffer(0, { enabled = not require("ibl.config").get_config(0).enabled }) end, "Toggle indent guides", uk = "Показати / сховати напрямні відступів", package = "editor-ui" },
    { "<leader>uw", function() vim.wo.wrap = not vim.wo.wrap end, "Toggle wrapping", uk = "Увімкнути / вимкнути перенесення рядків" },
    { "<leader>ul", function() vim.wo.list = not vim.wo.list end, "Toggle whitespace marks", uk = "Показати / сховати позначки пробілів" },
    { "<leader>uc", function() require("config.line-width").toggle() end, "Toggle column guide", uk = "Показати / сховати межу колонки", package = "editor-settings" },
    { "<leader>ws", command("SessionSave"), "Save session", uk = "Зберегти сесію", package = "workspaces" },
    { "<leader>wr", command("SessionRestore"), "Restore session", uk = "Відновити сесію", package = "workspaces" },
    { "<leader>wl", command("SessionLast"), "Restore last session", uk = "Відновити останню сесію", package = "workspaces" },
    { "<leader>wD", command("SessionDelete"), "Delete current session", uk = "Видалити поточну сесію", package = "workspaces" },
    { "<leader>wf", command("SessionFind"), "Find session", uk = "Знайти сесію", package = "workspaces" },
    { "<leader>wL", command("SessionLegacy"), "Import legacy session", uk = "Імпортувати сесію попереднього формату", package = "workspaces" },
    { "<leader>ww", command("WorkspaceFind"), "Find workspace", uk = "Знайти робочий простір", package = "workspaces" },
    { "<leader>wa", command("WorkspaceAdd"), "Add workspace", uk = "Додати робочий простір", package = "workspaces" },
    { "<leader>xx", function() vim.diagnostic.open_float({ scope = "line" }) end, "Line diagnostics", uk = "Показати проблеми поточного рядка" },
    { "<leader>xb", command("Trouble diagnostics toggle filter.buf=0"), "Buffer diagnostics", uk = "Проблеми поточного буфера", package = "diagnostics", id = "diagnostics.buffer" },
    { "<leader>xw", command("Trouble diagnostics toggle"), "Workspace diagnostics", uk = "Проблеми робочого простору", package = "diagnostics", id = "diagnostics.workspace" },
    { "<leader>xq", command("Trouble qflist toggle"), "Quickfix list", uk = "Список Quickfix", package = "diagnostics", id = "diagnostics.quickfix" },
    { "<leader>xl", command("Trouble loclist toggle"), "Location list", uk = "Список Location", package = "diagnostics", id = "diagnostics.location-list" },
    { "<leader>xt", command("TodoTelescope"), "Find TODO comments", uk = "Знайти коментарі TODO", package = "project-search" },
    { "<leader>xT", command("TodoTelescope keywords=TODO,FIX,FIXME"), "Find TODO / FIXME", uk = "Знайти TODO / FIXME", package = "project-search" },
    { "<leader>xp", command("PythonToolsStatus"), "Python tools status", uk = "Стан інструментів Python", package = "formatters" },
    { "<leader>xi", command("checkhealth vim.lsp"), "LSP health", uk = "Перевірити стан LSP" },
    { "<leader>xh", command("checkhealth nvim_ide"), "Editor health", uk = "Перевірити стан редактора" },
    { "<leader>xH", call("config.ide-health", "open"), "Language tools and feature health", uk = "Діагностика інструментів і можливостей редактора", package = "diagnostics" },
    { "<leader>xL", command("LargeFileInfo"), "Buffer performance mode", uk = "Режим швидкодії поточного буфера", package = "editor-core" },
    { "<F2>", call("config.safe-save", "smart_write"), "Save file", { "n", "i" }, uk = "Зберегти файл", package = "editor-core" },
    { "<F5>", command("tabprevious"), "Previous tab", uk = "Попередня вкладка", package = "smart-tabs" },
    { "<F6>", command("tabnext"), "Next tab", uk = "Наступна вкладка", package = "smart-tabs" },
    { "<F7>", command("CodeInspector"), "Document symbols", uk = "Символи документа", package = "code-outline" },
    { "<F8>", call("config.tabs-list", "show_tabs_window"), "Tab list", uk = "Список вкладок", package = "smart-tabs" },
    { "<F9>", command("NvimTreeModal"), "File explorer", uk = "Дерево файлів", package = "project-tree" },
    { "<F10>", call("config.buffer-list", "open"), "Buffer list", uk = "Список буферів", package = "smart-tabs" },
    { "gd", call("config.lsp", "jump", "definition", "gd"), "Go to definition in tab", uk = "Перейти до визначення у вкладці", package = "language-tools" },
    { "gD", call("config.lsp", "jump", "declaration", "gD"), "Go to declaration in tab", uk = "Перейти до оголошення у вкладці", package = "language-tools" },
    { "gri", call("config.lsp", "jump", "implementation"), "Go to implementation in tab", uk = "Перейти до реалізації у вкладці", package = "language-tools" },
    { "grt", call("config.lsp", "jump", "type_definition"), "Go to type definition in tab", uk = "Перейти до визначення типу у вкладці", package = "language-tools" },
    { "gl", function() vim.diagnostic.open_float({ scope = "line" }) end, "Line diagnostics", uk = "Показати проблеми поточного рядка" },
    { "<C-LeftMouse>", call("config.lsp", "jump", "definition", "<C-]>"), "Go to definition in tab", uk = "Перейти до визначення у вкладці", package = "language-tools" },
    { "zR", call("ufo", "openAllFolds"), "Open all folds", uk = "Розгорнути всі згортки", package = "folding" },
    { "zM", call("ufo", "closeAllFolds"), "Close all folds", uk = "Згорнути всі згортки", package = "folding" },
    { "zr", command("normal! zr"), "Reduce fold level", uk = "Зменшити рівень згортання", package = "folding" },
    { "zm", command("normal! zm"), "Fold one more level", uk = "Згорнути ще один рівень", package = "folding" },
    { "zp", function() if not require("ufo").peekFoldedLinesUnderCursor() then vim.lsp.buf.hover() end end, "Preview fold", uk = "Переглянути вміст згортки", package = "folding" },
    { "]t", call("todo-comments", "jump_next"), "Next TODO", uk = "Наступний TODO", package = "project-search" },
    { "[t", call("todo-comments", "jump_prev"), "Previous TODO", uk = "Попередній TODO", package = "project-search" },
    { "]c", function() if vim.wo.diff then vim.cmd("normal! ]c") else git_action("nav_hunk", "next") end end, "Next Git hunk", uk = "Наступний фрагмент змін Git", package = "git-signs" },
    { "[c", function() if vim.wo.diff then vim.cmd("normal! [c") else git_action("nav_hunk", "prev") end end, "Previous Git hunk", uk = "Попередній фрагмент змін Git", package = "git-signs" },
    { "<", "<gv", "Indent selection left", "x", uk = "Зменшити відступ виділення" },
    { ">", ">gv", "Indent selection right", "x", uk = "Збільшити відступ виділення" },
    { "<Esc>", command("nohlsearch"), "Clear search highlight", uk = "Прибрати підсвічування пошуку" },
}
local entries = M.entries

function M.setup()
    vim.ui.select = require("config.picker").select
    local profile = package.loaded.nvim_profile
    if profile then
        M.entries = profile.apply_keys(entries)
        profile.search_commands()
    else
        for _, entry in ipairs(entries) do
            vim.keymap.set(entry[4] or "n", entry[1], entry[2], { silent = true, desc = entry[3], expr = entry.expr })
        end
        vim.api.nvim_create_user_command("FindInBuffer", buffer_search(false),
            { desc = "Find literal text in the current buffer" })
        vim.api.nvim_create_user_command("ReplaceInBuffer", buffer_search(true),
            { desc = "Replace literal text in the current buffer" })
    end
    -- Keep native operators, Ctrl-W windows, Ctrl-T tags, Ctrl-K digraphs and z folds.
    vim.api.nvim_create_user_command("TabsList", call("config.tabs-list", "show_tabs_window"), {})
    vim.api.nvim_create_user_command("KeymapLegend", function() M.palette() end, {})
    vim.api.nvim_create_user_command("KeymapHelp", function(opts)
        require("config.keymap-help").open(opts.args ~= "" and opts.args or nil)
    end, { nargs = "?", complete = function() return { "en", "uk" } end,
        desc = "Open the English or Ukrainian keyboard reference" })
    if not profile or profile.enabled("diagnostics") then
        vim.api.nvim_create_user_command("IdeHealth", function(opts)
            require("config.ide-health").open(opts.args ~= "" and opts.args or nil)
        end, { nargs = "?", complete = function() return { "en", "uk" } end,
            desc = "Inspect language tools and feature availability" })
    end
end
return M
