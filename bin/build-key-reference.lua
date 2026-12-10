-- Run with nvim -l bin/build-key-reference.lua from the checkout.
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(debug.getinfo(1, "S").source:sub(2))))
root = vim.fn.fnamemodify(root, ":p"):gsub("/$", "")
vim.opt.rtp:prepend(root)
local packages, order, actions = { ide = {} }, { "ide" }, {}
local sources = {}
local function read(path) return table.concat(vim.fn.readfile(path), "\n") end
local function replace(path, block)
    local original = read(path)
    local text = original
    local start, finish = "<!-- package-keys -->", "<!-- /package-keys -->"
    local first = text:find(start, 1, true)
    if first then
        local _, last = text:find(finish, first, true)
        text = text:sub(1, first - 1) .. start .. "\n" .. block .. "\n" .. finish .. text:sub(assert(last) + 1)
    else
        text = text .. "\n\n" .. start .. "\n" .. block .. "\n" .. finish
    end
    if text == original then return end
    assert(vim.fn.writefile(vim.split(text, "\n", { plain = true }), path) == 0)
end
for _, line in ipairs(vim.fn.readfile(root .. "/packages/catalog")) do
    local id = line:match("^([a-z][%w-]*) ")
    if id then
        packages[id] = {}
        order[#order + 1] = id
        local source = root .. "/../vimwok-" .. id
        local legacy = root .. "/../nvim-" .. id
        if vim.fn.isdirectory(source) == 0 and vim.fn.isdirectory(legacy) == 1 then source = legacy end
        sources[id] = source
        local path = source .. "/lua/nvim_" .. id:gsub("-", "_") .. "/actions.lua"
        if vim.fn.filereadable(path) == 1 then
            for _, action in ipairs(dofile(path)) do actions[action.id] = action end
        end
    end
end
for _, entry in ipairs(require("config.keymaps").entries) do
    local action = entry.id and assert(actions[entry.id], entry.id)
    local rows = packages[entry.package or "ide"]
    rows[#rows + 1] = { action and action.key or entry[1],
        type(entry[4]) == "table" and table.concat(entry[4], "/") or entry[4] or "n",
        action and action.en or entry[3], action and action.uk or entry.uk }
end
local function table_rows(rows, uk)
    local out = { uk and "| Клавіші | Режим | Дія |" or "| Key | Mode | Action |", "| --- | --- | --- |" }
    for _, row in ipairs(rows) do
        out[#out + 1] = ("| `%s` | %s | %s |"):format(row[1], row[2], row[uk and 4 or 3])
    end
    return table.concat(out, "\n")
end
local sections = require("config.keymap-reference")
for _, uk in ipairs({ false, true }) do
    local all = {}
    for _, id in ipairs(order) do
        local block = {}
        if #packages[id] > 0 then block[#block + 1] = table_rows(packages[id], uk) end
        for _, section in ipairs(sections) do
            if section.package == id then
                block[#block + 1] = "#### " .. section[uk and "uk" or "en"]
                block[#block + 1] = table_rows(section.entries, uk)
            end
        end
        if #block == 0 then
            if id == "syntax" then
                block[1] = uk and "Підсвічування діє автоматично. Парсери встановлює команда `:ParsersInstall`."
                    or "Highlighting runs automatically. Use `:ParsersInstall` to install parsers."
            else
                block[1] = uk and "Модуль не призначає типових клавіш." or "This module has no default shortcuts."
            end
        end
        local body = table.concat(block, "\n\n")
        all[#all + 1] = "### vimwok-" .. id .. "\n\n" .. body
        if id ~= "ide" and uk == (id == "ai-mentor") then
            replace(sources[id] .. "/README.md",
                (uk and "## Клавіші у профілі розробника\n\n`<leader>` - пробіл." or
                    "## Developer profile shortcuts\n\n`<leader>` is Space.") .. "\n\n" .. body)
        end
    end
    replace(root .. (uk and "/README.UK.md" or "/README.md"), table.concat(all, "\n\n"))
end
