# Agent Guidelines for Neovim Config

This is a Lua-based Neovim configuration repository. This file helps agentic coding assistants understand project conventions.

## Build/Lint/Test Commands

This is a Neovim configuration with no traditional build/test pipeline. Instead:

- **Install plugins**: Run `:PackerInstall` in Neovim
- **Update plugins**: Run `:PackerUpdate` in Neovim
- **Clean unused plugins**: Run `:PackerClean` in Neovim
- **Compile packer**: Run `:PackerCompile` in Neovim (generates plugin/packer_compiled.lua)
- **Update TreeSitter parsers**: Run `:TSUpdate` in Neovim
- **Install LSP servers**: Run `:Mason` or `:MasonInstall <server_name>` in Neovim
- **Format code**: Run `:Format` command (defined in lsp.lua) to format with LSP
- **Verify config**: Restart Neovim with `nvim --clean` then source config manually

No single test command exists - configuration is tested interactively in Neovim.

## Project Structure

```
lua/aokalugin/       # Core configuration modules
  init.lua           # Entry point (requires remap, set)
  set.lua            # Editor settings (vim.opt)
  remap.lua          # Keymaps (vim.keymap.set)
  packer.lua         # Plugin declarations
after/plugin/        # Plugin-specific configurations
  lsp.lua            # LSP, Mason, nvim-cmp setup
  telescope.lua      # Telescope keymaps
  treesitter.lua     # TreeSitter configuration
  harpoon.lua        # Harpoon navigation
  ufo.lua            # Code folding
  gitsigns.lua       # Git integration
init.lua             # Top-level entry point
```

## Code Style Guidelines

### Imports and Module Structure
- Use `require()` for module imports at file top
- Module name matches file path: `require("aokalugin.set")` for `lua/aokalugin/set.lua`
- Return plugin config from modules: `return require('packer').startup(function(use) ... end)`
- Local variables for common requires: `local builtin = require('telescope.builtin')`

### Indentation and Formatting
- **4 spaces** for indentation (see set.lua: tabstop=4, shiftwidth=4)
- No trailing whitespace
- Use 120-character column guide (colorcolumn = "120")
- Expand tabs to spaces (expandtab = true)

### Naming Conventions
- **Filenames/modules**: snake_case (`remap.lua`, `telescope.lua`)
- **Functions**: snake_case (`YankDiagnosticError`, `on_attach`)
- **Variables**: snake_case (`old_reg`, `selected`, `print_stmt`)
- **Constants**: UPPER_SNAKE_CASE for globals (`vim.g.mapleader`)
- **Keymaps**: Descriptive in mapping desc (`{ desc = 'Telescope find files' }`)

### Keymap Patterns
- Use `vim.keymap.set()` for all keybindings (not `vim.api.nvim_set_keymap()`)
- Format: `vim.keymap.set(mode, lhs, rhs, opts)`
- Modes: `"n"` (normal), `"v"` (visual), `"i"` (insert), `"x"` (xselect)
- Leader is space (`vim.g.mapleader = " "`)
- Include silent/noremap in opts where appropriate
- Use anonymous functions for multi-command keymaps
- Examples from codebase:
  - `vim.keymap.set("n", "<leader>y", "\"+y")`
  - `vim.keymap.set("n", "<leader>st", function() ... end)`
  - `vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)`

### Error Handling
- Use `pcall()` for safe execution (see packer.lua:50)
- LSP handlers can intercept errors (see lsp.lua:2-7 for fileWatch fix)
- Check for nil before API calls
- Use `vim.notify()` for user-facing messages
- Global LSP error handler example for gopls workspace errors

### Comments
- Use `--` for single-line comments
- Add comments above complex logic
- Keep comments minimal; code should be self-explanatory
- Document keymap purposes with inline comments or desc field

### LSP and Completion Setup
- Use lsp-zero v3.x as LSP wrapper
- Mason for LSP server installation
- nvim-cmp for autocompletion with LuaSnip
- Define `on_attach` callback for buffer-specific keymaps
- Server-specific settings go in setup_handlers
- Disable `didChangeWatchedFiles` capability for Go workspaces
- Use `vim.deprecate` wrapper to suppress nvim-lspconfig framework deprecation warnings (see lsp.lua:4-9)
- Suppress stylua/buf_ls error notifications - these are formatters, not LSP servers (see lsp.lua:11-18)

### 99 AI Agent Configuration
- Provider: OpenCodeProvider (default)
- Model: zai-coding-plan/glm-4.7-flash (hardcoded)
- Temp directory: ./tmp
- Logger: DEBUG level with per-session log file

### 99 AI Agent Keymaps
- `<leader>9s` - Search across project with AI prompt
- `<leader>9v` - Replace visual selection with AI-generated content
- `<leader>9b` - Open vibe mode (exploratory AI chat)
- `<leader>9o` - Open previous 99 results (quickfix window)
- `<leader>9x` - Stop all in-flight 99 requests
- `<leader>9m` - Select AI model via Telescope picker
- `<leader>9p` - Select AI provider via Telescope picker
- `<leader>9f` (visual mode) - Complete function with AI (selects function body, uses specific prompt about type hints)
- `<leader>9d` - Debug current file (find bugs and issues)
- `<leader>9l` - View 99 debug logs for recent requests

### 99 Configuration Options
- `provider` - Choose AI provider: _99.Providers.OpenCodeProvider, _99.Providers.ClaudeCodeProvider, _99.Providers.CursorAgentProvider, _99.Providers.GeminiCLIProvider
- `model` - Hardcode specific model to use (overrides provider default)
- `tmp_dir` - Temporary directory for 99 operations
- `logger` - Logging configuration (level, path, print_on_error)
- `md_files` - List of AGENT.md files to auto-load for context
- `completion` - Configure #rules and @files completion in prompts
  - `custom_rules` - List of directories containing SKILL.md files
  - `files` - Configure @file completion (max_file_size, max_files, exclude)

### Plugin Configuration
- Packer manages plugins with `use()` syntax
- Plugin configs go in `after/plugin/<plugin>.lua`
- Setup functions in config blocks: `config = function() require("plugin").setup({}) end`
- Run hooks for parsers: `run = ':TSUpdate'` for TreeSitter

### Function Definitions
- Prefer local functions for helper utilities
- Define custom commands with `vim.api.nvim_create_user_command()`
- Use closures for keymap functions that need state
- Example: `function YankDiagnosticError() ... end`

### Vim API Usage
- Prefer `vim.opt` for settings: `vim.opt.nu = true` not `vim.o.nu = true`
- Use `vim.cmd()` for Vimscript commands
- Use `vim.api.nvim_*` for advanced operations (buffers, windows, commands)
- Access current line with `vim.api.nvim_get_current_line()`
- Set line with `vim.api.nvim_set_current_line(text)`
