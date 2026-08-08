# Agent Guidelines for Neovim Config

This is a Lua-based Neovim configuration repository. Plugin management has migrated from Packer to Lazy.

## Build/Lint/Test Commands

This is a Neovim configuration with no traditional build/test pipeline. Instead:

- **Install/update plugins**: Run `:Lazy sync` in Neovim
- **Update plugins only**: Run `:Lazy update` in Neovim
- **Clean unused plugins**: Run `:Lazy clean` in Neovim
- **Check plugin status**: Run `:Lazy` in Neovim
- **Update Tree-sitter parsers**: Run `:TSUpdate` in Neovim
- **Install a Tree-sitter parser**: Run `:TSInstall <language>` in Neovim, for example `:TSInstall go`
- **Install LSP servers**: Run `:Mason` or `:MasonInstall <server_name>` in Neovim
- **Format code**: Run `:Format`, defined in `setup_lsp()` in `lua/aokalugin/plugins.lua`
- **Verify startup**: Run `nvim --headless '+qa'` from this repo

No single test command exists. Configuration is primarily tested by starting Neovim and checking plugin behavior interactively.

## Project Structure

```
init.lua                    # Top-level entry point, requires lua/aokalugin/init.lua
lazy-lock.json              # Lazy lockfile for plugin revisions
lua/aokalugin/
  init.lua                  # Loads set.lua, remap.lua, lazy.lua
  set.lua                   # Editor settings with vim.opt
  remap.lua                 # General keymaps and small helper functions
  lazy.lua                  # Lazy bootstrap and plugin setup entry
  plugins.lua               # Plugin specs and plugin configuration functions
  opencode.lua              # ValidatePR opencode integration helpers
after/plugin/
  opencode_commands.lua     # ValidatePR user commands
```

## Plugin Management

- Lazy manages plugins through `require("lazy").setup("aokalugin.plugins", ...)` in `lua/aokalugin/lazy.lua`.
- Plugin specs live in `lua/aokalugin/plugins.lua` as a returned Lua table.
- Keep plugin-specific setup functions in `lua/aokalugin/plugins.lua` unless a plugin has enough custom logic to justify a separate module.
- Add plugin build hooks with Lazy syntax, for example `build = ":TSUpdate"`.
- Keep `lazy-lock.json` updated when plugin revisions or branches change.
- Do not reintroduce Packer files, `packer_compiled.lua`, `use()` specs, or `:Packer*` commands.

## Tree-sitter Notes

- `nvim-treesitter` is pinned to `branch = "master"` because this config uses the legacy `require("nvim-treesitter.configs")` API.
- The `main` branch of `nvim-treesitter` is an incompatible rewrite and requires different setup plus the external `tree-sitter` CLI.
- Go highlighting depends on the Go parser being installed. Use `:TSInstall go` or `:TSUpdate` if Go buffers only show legacy syntax groups.
- Use `:Inspect` under the cursor to diagnose highlighting. Tree-sitter captures look like `@function.method.call.go`; legacy Vim syntax may show groups like `goBlock`.

## Code Style Guidelines

### Imports and Module Structure

- Use `require()` for module imports at file top when practical.
- Module names match file paths, for example `require("aokalugin.set")` for `lua/aokalugin/set.lua`.
- Use local variables for common requires, for example `local builtin = require("telescope.builtin")`.
- Prefer local setup/helper functions in `plugins.lua`, such as `setup_treesitter()` and `setup_lsp()`.

### Indentation and Formatting

- Use 4 spaces for indentation, matching `set.lua` settings.
- Do not leave trailing whitespace.
- Keep lines reasonably close to the 120-character color column.
- Use spaces, not tabs.

### Naming Conventions

- Filenames/modules use snake_case, for example `opencode_commands.lua`.
- Functions use snake_case where possible, except existing globals like `YankDiagnosticError()`.
- Variables use snake_case, for example `old_reg`, `selected`, `print_stmt`.
- Global Vim settings use the existing Vim naming style, for example `vim.g.mapleader`.
- Keymap descriptions should be concise and descriptive when `desc` is provided.

### Keymap Patterns

- Use `vim.keymap.set()` for keybindings.
- Format keymaps as `vim.keymap.set(mode, lhs, rhs, opts)`.
- Leader is space via `vim.g.mapleader = " "`.
- Include `noremap`, `silent`, `buffer`, or `desc` options where useful.
- Use anonymous functions for multi-command keymaps.

### Error Handling

- Use `pcall()` for optional plugin/module loading or safe execution.
- Check for nil before API calls when a value may be absent.
- Use `vim.notify()` for user-facing messages.
- The LSP setup suppresses noisy formatter/server notifications in `setup_lsp()`.

### Comments

- Use `--` for single-line comments.
- Add comments only for non-obvious logic.
- Prefer clear code and keymap `desc` fields over redundant comments.

## LSP and Completion Setup

- LSP setup lives in `setup_lsp()` in `lua/aokalugin/plugins.lua`.
- Mason and mason-lspconfig manage LSP server installation.
- Configured servers include `pyright`, `ruff`, `gopls`, `clangd`, `bashls`, and `lua_ls` in Mason ensure-installed lists, though not every server is explicitly enabled yet.
- Current explicit `vim.lsp.enable()` calls enable `pyright`, `ruff`, `gopls`, and `clangd`.
- `gopls` has `semanticTokens = true` to support IDE-like semantic highlighting.
- Completion uses `nvim-cmp`, `cmp-nvim-lsp`, `cmp-buffer`, `cmp-path`, `LuaSnip`, and `cmp_luasnip`.
- Buffer-local LSP keymaps are registered in the `on_attach` callback.

## Theme and Highlighting

- The active colorscheme is `rose-pine-moon` from `rose-pine/neovim`.
- Rose Pine highlight overrides live in the Rose Pine plugin config in `lua/aokalugin/plugins.lua`.
- Go-specific highlight overrides color calls, method calls, modules, properties, members, parameters, and selected LSP semantic token groups.
- If a Go symbol is unexpectedly plain white, use `:Inspect` to identify the active Tree-sitter or LSP group before changing colors.

## AI and Opencode Integration

- `lua/aokalugin/opencode.lua` implements a custom ValidatePR integration using the external `opencode` CLI.
- The hardcoded model is `opencode-go/kimi-k2.5`.
- `:ValidatePR [branch]` reviews changes against a branch, defaulting to `dev`.
- `:ValidatePROpen` opens the last saved ValidatePR result.
- `:ValidatePRLogs` opens ValidatePR debug logs.
- ValidatePR results are saved under Neovim's cache directory.
- The old 99 AI agent configuration/keymaps are no longer part of this repo.

## Additional Plugins

- Telescope keymaps are configured in `setup_telescope()`.
- Harpoon 2 is configured in `setup_harpoon()`.
- Fugitive provides Git integration.
- Gitsigns is configured with default setup.
- nvim-ufo configures folding with LSP and indent providers.
- Supermaven is installed but currently disabled by `condition = function() return false end`.
- The `artemkalugin01/inliner` plugin builds `inliner-core` with `make` and starts its stdio integration.

## Vim API Usage

- Prefer `vim.opt` for settings, for example `vim.opt.nu = true`.
- Use `vim.cmd()` for Vimscript commands.
- Use `vim.api.nvim_*` for buffers, windows, commands, and advanced operations.
- Access the current line with `vim.api.nvim_get_current_line()`.
- Set the current line with `vim.api.nvim_set_current_line(text)`.
