local function setup_telescope()
    local builtin = require("telescope.builtin")

    vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope find files" })
    vim.keymap.set("n", "<C-p>", builtin.git_files, { desc = "Telescope find git(?) files" })
    vim.keymap.set("n", "<leader>ss", function()
        builtin.live_grep({ additional_args = { "--fixed-strings" } })
    end, { desc = "Telescope grep substrings" })
end

local function setup_treesitter()
    local ok, configs = pcall(require, "nvim-treesitter.configs")
    if not ok then
        return
    end

    local function add_markdown_info_string_directive()
        local query = require("vim.treesitter.query")
        query.add_directive("set-lang-from-info-string!", function(match, _, bufnr, pred, metadata)
            local nodes = match[pred[2]]
            local node = type(nodes) == "table" and nodes[1] or nodes
            if not node or type(node.range) ~= "function" then
                return
            end

            local aliases = { ex = "elixir", pl = "perl", sh = "bash", ts = "typescript" }
            local injection_alias = vim.treesitter.get_node_text(node, bufnr):lower()
            local lang = vim.filetype.match({ filename = "a." .. injection_alias })
            metadata["injection.language"] = lang or aliases[injection_alias] or injection_alias
        end, { force = true, all = false })
    end

    add_markdown_info_string_directive()

    configs.setup({
        ensure_installed = {
            "python",
            "go",
            "bash",
            "c",
            "lua",
            "vim",
            "vimdoc",
            "query",
            "markdown",
            "markdown_inline",
        },
        sync_install = false,
        auto_install = true,
        highlight = {
            enable = true,
            additional_vim_regex_highlighting = false,
        },
    })

    add_markdown_info_string_directive()
end

local function setup_harpoon()
    local harpoon = require("harpoon")

    harpoon:setup()

    vim.keymap.set("n", "<leader>a", function()
        harpoon:list():add()
    end)
    vim.keymap.set("n", "<C-e>", function()
        harpoon.ui:toggle_quick_menu(harpoon:list())
    end)

    vim.keymap.set("n", "<C-h>", function()
        harpoon:list():select(1)
    end)
    vim.keymap.set("n", "<C-j>", function()
        harpoon:list():select(2)
    end)
    vim.keymap.set("n", "<C-k>", function()
        harpoon:list():select(3)
    end)
    vim.keymap.set("n", "<C-l>", function()
        harpoon:list():select(4)
    end)

    vim.keymap.set("n", "<C-S-P>", function()
        harpoon:list():prev()
    end)
    vim.keymap.set("n", "<C-S-N>", function()
        harpoon:list():next()
    end)
end

local function setup_fugitive()
    vim.keymap.set("n", "<leader>gs", vim.cmd.Git)
end

local function setup_import()
    vim.keymap.set("n", "<leader>i", require("lspimport").import, { noremap = true })
end

local function setup_lsp()
    local original_notify = vim.notify
    vim.notify = function(msg, level, opts)
        if type(msg) == "string" and (msg:match("Stylua quit") or msg:match("buf_ls") or msg:match("stylua.*exit code")) then
            return
        end
        return original_notify(msg, level, opts)
    end

    vim.lsp.handlers["$/fileWatch"] = function(err, result, ctx)
        if err and err.message:match("ENOENT") then
            return nil
        end
        return result
    end

    require("mason").setup()
    require("mason-lspconfig").setup({
        ensure_installed = { "pyright", "ruff", "gopls", "clangd", "bashls", "lua_ls" },
        automatic_installation = true,
    })

    local capabilities = require("cmp_nvim_lsp").default_capabilities()

    local on_attach = function(client, bufnr)
        local opts = { buffer = bufnr, noremap = true, silent = true }

        vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
        vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
        vim.keymap.set("n", "ca", vim.lsp.buf.code_action, opts)
        vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
        vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
        vim.keymap.set("n", "<leader>cn", vim.lsp.buf.rename, opts)

        vim.api.nvim_create_user_command("Format", function()
            vim.lsp.buf.format({ async = true })
        end, {})

        vim.keymap.set("n", "<leader>cd", function()
            vim.diagnostic.setqflist({ open = true })
        end, opts)
    end

    vim.lsp.config("pyright", {
        on_attach = on_attach,
        capabilities = capabilities,
        cmd = { "pyright-langserver", "--stdio" },
        settings = {
            python = {
                analysis = {
                    autoSearchPaths = true,
                    diagnosticMode = "workspace",
                    useLibraryCodeForTypes = true,
                    typeCheckingMode = "basic",
                },
            },
        },
    })

    vim.lsp.config("ruff", {
        on_attach = on_attach,
        capabilities = capabilities,
        cmd = { "ruff", "server" },
        settings = {
            ruff = {
                organizeImports = true,
                fixAll = true,
            },
        },
    })

    vim.lsp.config("gopls", {
        on_attach = on_attach,
        capabilities = capabilities,
        settings = {
            gopls = {
                semanticTokens = true,
                analyses = {
                    unusedparams = true,
                },
                staticcheck = true,
            },
        },
    })

    vim.lsp.config("clangd", {
        on_attach = on_attach,
        capabilities = capabilities,
    })

    vim.lsp.enable("pyright")
    vim.lsp.enable("ruff")
    vim.lsp.enable("gopls")
    vim.lsp.enable("clangd")

    local cmp = require("cmp")
    local luasnip = require("luasnip")

    cmp.setup({
        completion = {
            autocomplete = { require("cmp.types").cmp.TriggerEvent.TextChanged },
            keyword_length = 1,
        },
        snippet = {
            expand = function(args)
                luasnip.lsp_expand(args.body)
            end,
        },
        mapping = {
            ["<C-b>"] = cmp.mapping.scroll_docs(-4),
            ["<C-f>"] = cmp.mapping.scroll_docs(4),
            ["<C-Space>"] = cmp.mapping.complete(),
            ["<CR>"] = cmp.mapping.confirm({ select = true }),
            ["<Tab>"] = cmp.mapping(function(fallback)
                if cmp.visible() then
                    cmp.select_next_item()
                elseif luasnip.expand_or_jumpable() then
                    luasnip.expand_or_jump()
                else
                    fallback()
                end
            end, { "i", "s" }),
            ["<S-Tab>"] = cmp.mapping(function(fallback)
                if cmp.visible() then
                    cmp.select_prev_item()
                elseif luasnip.jumpable(-1) then
                    luasnip.jump(-1)
                else
                    fallback()
                end
            end, { "i", "s" }),
            ["<C-n>"] = cmp.mapping.select_next_item(),
            ["<C-p>"] = cmp.mapping.select_prev_item(),
        },
        sources = {
            { name = "nvim_lsp" },
            { name = "luasnip" },
            { name = "path" },
            { name = "buffer" },
        },
    })
end

local function setup_ufo()
    vim.o.foldcolumn = "1"
    vim.o.foldlevel = 99
    vim.o.foldlevelstart = 99
    vim.o.foldenable = true

    vim.keymap.set("n", "zR", require("ufo").openAllFolds)
    vim.keymap.set("n", "zM", require("ufo").closeAllFolds)
    vim.keymap.set("n", "zK", function()
        local winid = require("ufo").peekFoldedLinesUnderCursor()
        if not winid then
            vim.lsp.buf.hover()
        end
    end, { desc = "Peek Fold" })

    require("ufo").setup({
        provider_selector = function(bufnr, filetype, buftype)
            return { "lsp", "indent" }
        end,
    })

    vim.keymap.set("n", "fb", "za", { remap = true })
end

local function setup_supermaven()
    require("supermaven-nvim").setup({
        keymaps = {
            accept_suggestion = "\\<Tab>",
            clear_suggestion = "<C-]>",
            accept_word = "\\1",
        },
        color = {
            suggestion_color = "#808080",
            cterm = 244,
        },
        log_level = "info",
        disable_inline_completion = false,
        disable_keymaps = false,
    })
end

local function setup_inliner(plugin)
    local plugin_dir = plugin.dir .. "/inliner.nvim"
    local binary = vim.fn.stdpath("data") .. "/inliner/bin/inliner-core"

    vim.opt.runtimepath:prepend(plugin_dir)
    vim.cmd("runtime plugin/inliner.lua")

    vim.env.INLINER_PROVIDER = vim.env.INLINER_PROVIDER or "ollama"
    vim.env.INLINER_OLLAMA_MODEL = vim.env.INLINER_OLLAMA_MODEL or "qwen2.5-coder:7b"
    vim.env.INLINER_DEBUG_VERBOSE = vim.env.INLINER_DEBUG_VERBOSE or "1"
    vim.env.INLINER_DEBUG_DIR = vim.env.INLINER_DEBUG_DIR or (vim.fn.stdpath("cache") .. "/inliner-debug")

    require("inliner").setup({
        cmd = { binary, "stdio" },
        auto_start = true,
        auto_suggest = true,
        accept_key = "\\<Tab>",
        accept_word_key = "\\1",
        complete_key = "<M-i>",
        dismiss_key = "<C-]>",
        debounce_ms = 120,
    })
end

return {
    {
        "rose-pine/neovim",
        name = "rose-pine",
        priority = 1000,
        config = function()
            require("rose-pine").setup({
                highlight_groups = {
                    ["@function.call"] = { fg = "rose" },
                    ["@function.call.go"] = { fg = "rose" },
                    ["@function.method.call"] = { fg = "iris" },
                    ["@function.method.call.go"] = { fg = "iris" },
                    ["@module.go"] = { fg = "pine" },
                    ["@property.go"] = { fg = "foam" },
                    ["@variable.member.go"] = { fg = "foam" },
                    ["@variable.parameter.go"] = { fg = "gold" },

                    ["@lsp.type.function"] = { link = "@function" },
                    ["@lsp.type.method"] = { link = "@function.method.call" },
                    ["@lsp.type.namespace"] = { link = "@module" },
                    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
                    ["@lsp.type.property"] = { link = "@property" },
                    ["@lsp.type.variable.go"] = { fg = "text" },
                    ["@lsp.typemod.variable.readonly.go"] = { link = "@constant" },
                    ["@lsp.typemod.variable.defaultLibrary.go"] = { link = "@variable.builtin" },
                },
            })
            vim.cmd("colorscheme rose-pine-moon")
        end,
    },
    { "nvim-lua/plenary.nvim" },
    {
        "nvim-telescope/telescope.nvim",
        tag = "0.1.8",
        dependencies = { "nvim-lua/plenary.nvim" },
        config = setup_telescope,
    },
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "master",
        build = ":TSUpdate",
        config = setup_treesitter,
    },
    {
        "ThePrimeagen/harpoon",
        branch = "harpoon2",
        dependencies = { "nvim-lua/plenary.nvim" },
        config = setup_harpoon,
    },
    {
        "tpope/vim-fugitive",
        config = setup_fugitive,
    },
    {
        "stevanmilic/nvim-lspimport",
        config = setup_import,
    },
    {
        "lewis6991/gitsigns.nvim",
        config = function()
            require("gitsigns").setup()
        end,
    },
    {
        "VonHeikemen/lsp-zero.nvim",
        branch = "v3.x",
        dependencies = {
            { "neovim/nvim-lspconfig" },
            {
                "williamboman/mason.nvim",
                build = function()
                    pcall(vim.cmd, "MasonUpdate")
                end,
            },
            { "williamboman/mason-lspconfig.nvim" },
            { "hrsh7th/nvim-cmp" },
            { "hrsh7th/cmp-nvim-lsp" },
            { "hrsh7th/cmp-buffer" },
            { "hrsh7th/cmp-path" },
            { "saadparwaiz1/cmp_luasnip" },
            { "L3MON4D3/LuaSnip" },
        },
        config = setup_lsp,
    },
    {
        "kevinhwang91/nvim-ufo",
        dependencies = { "kevinhwang91/promise-async" },
        config = setup_ufo,
    },
    {
        "supermaven-inc/supermaven-nvim",
        cond = function()
            return vim.env.NVIM_SUPERMAVEN_ENABLED == "true"
        end,
        config = setup_supermaven,
    },
    {
        "artemkalugin01/inliner",
        build = function(plugin)
            local bin_dir = vim.fn.stdpath("data") .. "/inliner/bin"
            vim.fn.mkdir(bin_dir, "p")
            local output = vim.fn.system({ "make", "-C", plugin.dir .. "/inliner-core", "build", "BIN_DIR=" .. bin_dir })
            if vim.v.shell_error ~= 0 then
                error(output)
            end
        end,
        config = setup_inliner,
    },
}
