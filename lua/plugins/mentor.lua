-- Local development checkout; optional on machines without this plugin.
local directory = vim.env.NVIM_MENTOR_DIR
local profile = package.loaded.nvim_profile
if profile then
    if not profile.enabled("ai-mentor") then return {} end
    directory = directory or (vim.fn.stdpath("config") .. "/pack/nvim-profile/opt/nvim-ai-mentor")
elseif not directory then
    local workspace = vim.fn.expand("~/Workspace/tools/nvim-mentor-ai-ws")
    directory = vim.fn.isdirectory(workspace .. "/lua/mentor") == 1 and workspace
        or vim.fn.expand("~/Workspace/tools/nvim-mentor-ai")
end
return {
    name = "nvim-mentor-ai",
    dir = directory,
    enabled = vim.fn.isdirectory(directory .. "/lua/mentor") == 1,
    cmd = "Mentor",
    main = "mentor",
    opts = {
        mode = "silent",
        language = "Українська",
        provider = {
            env_file = directory .. "/.env",
        },
        context = { lsp_timeout_ms = 3000 },
        privacy = { consent = "always" },
    },
}
