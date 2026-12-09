local M = {}
local uv = vim.uv
function M.move(entry, path)
    if path:sub(1, 1) ~= "/" and path:sub(1, 1) ~= "~" then path = vim.fs.dirname(entry.path) .. "/" .. path end
    path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
    if path == entry.path then return true end
    if uv.fs_lstat(path) then vim.notify("Destination already exists", vim.log.levels.WARN); return false end
    local buffers = {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local name = vim.api.nvim_buf_get_name(buf)
        if name == entry.path or (entry.directory and name:sub(1, #entry.path + 1) == entry.path .. "/") then
            local destination = path .. name:sub(#entry.path + 1)
            if vim.fn.bufnr(destination) >= 0 then
                vim.notify("Close the destination buffer before renaming", vim.log.levels.WARN); return false
            end
            buffers[#buffers + 1] = { buf = buf, before = name, after = destination }
        end
    end
    local renamed, err = uv.fs_rename(entry.path, path)
    if not renamed then vim.notify(tostring(err), vim.log.levels.ERROR); return false end
    local ok, failure = pcall(function()
        for _, buffer in ipairs(buffers) do vim.api.nvim_buf_set_name(buffer.buf, buffer.after) end
    end)
    if not ok then
        uv.fs_rename(path, entry.path)
        for _, buffer in ipairs(buffers) do pcall(vim.api.nvim_buf_set_name, buffer.buf, buffer.before) end
        vim.notify(tostring(failure), vim.log.levels.ERROR)
    end
    return ok
end
function M.yank(entry, kind)
    if not entry then return end
    local path = kind == "name" and entry.name or kind == "relative" and vim.fn.fnamemodify(entry.path, ":.")
        or kind == "base" and vim.fn.fnamemodify(entry.name, ":r") or entry.path
    vim.fn.setreg('"', path)
    if vim.fn.has("clipboard") == 1 then pcall(vim.fn.setreg, "+", path) end
end
function M.mark(entry, cut)
    if entry then M.marked = { path = entry.path, name = entry.name, directory = entry.directory, cut = cut } end
end
function M.paste(dir)
    local entry = M.marked
    if not entry then vim.notify("Copy or cut a file first"); return false end
    local target = dir .. "/" .. entry.name
    if uv.fs_lstat(target) then vim.notify("Destination already exists", vim.log.levels.WARN); return false end
    if target:sub(1, #entry.path + 1) == entry.path .. "/" then
        vim.notify("Cannot paste a directory inside itself", vim.log.levels.WARN); return false
    end
    if entry.cut then
        if M.move(entry, target) then M.marked = nil; return true end
        return false
    end
    local count, bytes, owned, directories = 0, 0, false, {}
    local function copy(source, destination)
        local stat, err = uv.fs_lstat(source); assert(stat, err)
        count = count + 1; assert(count <= 5000, "Copy limited to 5000 entries")
        if stat.type == "directory" then
            local made, failure = uv.fs_mkdir(destination, 448); assert(made, failure)
            directories[#directories + 1] = destination
            if destination == target then owned = true end
            local scan, scan_err = uv.fs_scandir(source); assert(scan, scan_err)
            while true do
                local name = uv.fs_scandir_next(scan)
                if not name then break end
                copy(source .. "/" .. name, destination .. "/" .. name)
            end
            assert(uv.fs_chmod(destination, stat.mode % 512))
        elseif stat.type == "file" then
            bytes = bytes + stat.size; assert(bytes <= 64 * 1024 * 1024, "Copy limited to 64 MiB")
            local copied, failure = uv.fs_copyfile(source, destination, 1); assert(copied, failure)
        elseif stat.type == "link" then
            local link, failure = uv.fs_readlink(source); assert(link, failure)
            assert(uv.fs_symlink(link, destination))
        else error("Unsupported file type: " .. stat.type) end
    end
    local ok, err = pcall(copy, entry.path, target)
    if not ok then
        if owned then
            for _, path in ipairs(directories) do uv.fs_chmod(path, 448) end
            vim.fn.delete(target, "rf")
        end
        vim.notify(tostring(err), vim.log.levels.ERROR)
    end
    return ok
end
return M
