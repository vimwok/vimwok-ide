# Package catalog

Run `bash setup.sh` from the root of the vimwok-ide checkout. Online setup uses Git to fetch the tagged revisions in `revisions` and checks the installed files against the bundled snapshots. AI Mentor and Copilot are optional Custom modules. Their bundled snapshots allow installation without access to the private repositories. With authorized GitHub SSH access, pass `--github-ssh` to fetch them directly. Dev and Custom use the desktop configuration at the repository root. Server uses the native configuration in `profiles/server/`. The desktop configuration restores active third-party providers at the revisions in `lazy-lock.json`.

The catalog records each module's availability, preset defaults, local dependencies, third-party providers, and recommended tool groups. The interactive checklist combines recommendations from the selected modules and their module dependencies. Modules live in separate `vimwok-<id>` repositories and expose Lua modules such as `nvim_buffer_search`. Install a module on Neovim's runtime path and see its repository README when composing another configuration. Modules can use a shared editor core, picker or another declared dependency.

The installed `profile.conf` holds the selection. To override default keys in the same app directory, create `local.lua`.

```lua
return {
    keys = {
        ["search.files"] = "<leader>fp",
        ["search.buffer.replace"] = false,
        ["tabs.list"] = "<leader>tL",
    },
}
```

`Space fr` reviews project search results before applying replacements to buffers. The server profile uses quickfix for review. The developer profile uses the Telescope provider.

## Local development

With the module checkouts alongside vimwok-ide, run `bin/build-package-bundles` to regenerate the deterministic archives and `SHA256SUMS`. Use `bash setup.sh --profile server --bundle .. --offline` to install directly from the local package checkouts, or use `bash setup.sh --profile server --offline` to test the bundled distribution.

Run `sha256sum -c SHA256SUMS` in this directory to verify the snapshots. The installed `profile.lock` records selected modules, their content hashes, and the tags and commits of official snapshots. Each package stores its version in `lua/nvim_<id>/version.lua` (replace hyphens with underscores) or `lua/mentor/version.lua` for AI Mentor. Run `:checkhealth nvim_profile` in any installed profile to check for missing or mismatched versions without loading optional plugins. Local `--bundle` checkouts have no pinned tag.

Before building bundles, run `nvim -l bin/build-key-reference.lua` from vimwok-ide to refresh both IDE references and the shortcut section of each module README from the Lua registries. Each installed module includes its README under `pack/nvim-profile/opt/nvim-<id>/`.
