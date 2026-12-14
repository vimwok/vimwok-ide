local M = {}

function M.check()
    vim.health.start("VimWok packages")
    local config = vim.fn.stdpath("config")
    local lock = config .. "/profile.lock"
    if vim.fn.filereadable(lock) == 0 then
        vim.health.info("No installed profile in " .. config)
        return
    end
    local fields = {}
    for _, line in ipairs(vim.fn.readfile(lock)) do
        local key, value = line:match("^([%w_.-]+)=(.*)$")
        if key then fields[key] = value end
    end
    if fields.version ~= "1" or not fields.packages or fields.packages == "" then
        vim.health.error("Invalid profile.lock", { "Run setup.sh --sync for this profile." })
        return
    end
    vim.health.info("VimWok IDE " .. (fields.release or "unknown"))
    for _, id in ipairs(vim.split(fields.packages, ",")) do
        if not id:match("^[a-z][a-z0-9-]*$") then
            vim.health.error("Invalid package name in profile.lock")
            return
        end
        local namespace = id == "ai-mentor" and "mentor" or "nvim_" .. id:gsub("-", "_")
        local path = config .. "/pack/nvim-profile/opt/nvim-" .. id .. "/lua/" .. namespace .. "/version.lua"
        -- Read metadata without sourcing the package or triggering a lazy loader.
        local ok, lines = pcall(vim.fn.readfile, path, "", 1)
        local version = ok and lines[1] and lines[1]:match('^return "(%d+%.%d+%.%d+)"$')
        local tag = fields["tag." .. id]
        if not version then
            vim.health.error(id .. " is missing or has no valid version", { "Run setup.sh --sync for this profile." })
        elseif tag and tag ~= "v" .. version then
            vim.health.error(id .. " v" .. version .. " differs from " .. tag, { "Run setup.sh --sync for this profile." })
        else
            vim.health.ok(id .. " v" .. version .. (tag and "" or " (local)"))
        end
    end
end

return M
