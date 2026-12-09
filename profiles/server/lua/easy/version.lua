local profile = package.loaded.nvim_profile
if profile then
    local _, release = profile.product()
    if release then return release end
end
return "v1.0.0"
