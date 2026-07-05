-- Suppress stylua and buf_ls error notifications
-- These are formatters, not LSP servers, and should not be started as such
local original_notify = vim.notify
vim.notify = function(msg, level, opts)
    if type(msg) == "string" and (msg:match("Stylua quit") or msg:match("buf_ls") or msg:match("stylua.*exit code")) then
        return
    end
    return original_notify(msg, level, opts)
end

-- FIX FOR GO.WORK error with gopls
vim.lsp.handlers["$/fileWatch"] = function(err, result, ctx)
    if err and err.message:match("ENOENT") then
        return nil
    end
    return result
end

-- Setup Mason
require('mason').setup()

-- Ensure the desired LSP servers are installed
require('mason-lspconfig').setup({
    ensure_installed = { 'pyright', 'ruff', 'gopls', 'clangd', 'bashls', 'lua_ls' },
    automatic_installation = true,
})

-- Set up capabilities for nvim-cmp
local capabilities = require('cmp_nvim_lsp').default_capabilities()

-- Define an on_attach function
local on_attach = function(client, bufnr)
    local opts = { buffer = bufnr, noremap = true, silent = true }

    -- Key mappings
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
    vim.keymap.set('n', 'ca', vim.lsp.buf.code_action, opts)
    vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
    vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
    vim.keymap.set('n', '<leader>cn', vim.lsp.buf.rename, opts)

    vim.api.nvim_create_user_command('Format', function()
        vim.lsp.buf.format({ async = true })
    end, {})

    -- Open LSP diagnostics in quickfix list
    vim.keymap.set('n', '<leader>cd', function() 
        vim.diagnostic.setqflist({open = true}) 
    end, opts)
    -- vim.keymap.set("n", "<leader>ws", function() vim.lsp.buf.workspace_symbol() end, opts) -- Some kind of search?
    -- vim.keymap.set("n", "<leader>ca", function() vim.lsp.buf.code_action() end, opts)    -- Shows available code actions (e.g., quick fixes, refactoring)
    -- vim.keymap.set("i", "<C-h>", function() vim.lsp.buf.signature_help() end, opts)      -- Signature help -- some kind of docs?
end

-- Python
vim.lsp.config('pyright', {
    on_attach = on_attach,
    capabilities = capabilities,
    cmd = { 'pyright-langserver', '--stdio' },
    settings = {
        python = {
            analysis = {
                autoSearchPaths = true,
                diagnosticMode = 'workspace',
                useLibraryCodeForTypes = true,
                typeCheckingMode = 'basic',
            },
        },
    },
})

vim.lsp.config('ruff', {
    on_attach = on_attach,
    capabilities = capabilities,
    cmd = { 'ruff', 'server' },
    settings = {
        ruff = {
            organizeImports = true,
            fixAll = true,
        },
    },
})

-- Golang
vim.lsp.config('gopls', {
    on_attach = on_attach,
    capabilities = capabilities,
    settings = {
        gopls = {
            analyses = {
                unusedparams = true,
            },
            staticcheck = true,
        },
    },
})

-- C/C++
vim.lsp.config('clangd', {
    on_attach = on_attach,
    capabilities = capabilities,
})

-- Enable servers
vim.lsp.enable('pyright')
vim.lsp.enable('ruff')
vim.lsp.enable('gopls')
vim.lsp.enable('clangd')

-- Import nvim-cmp and LuaSnip
local cmp = require('cmp')
local luasnip = require('luasnip')
local minuet_virtualtext = require('minuet.virtualtext')

local function try_accept_minuet()
    if not minuet_virtualtext.action.is_visible() then
        return false
    end

    minuet_virtualtext.action.accept()
    return true
end

-- Setup nvim-cmp
cmp.setup({
    completion = {
        autocomplete = { require('cmp.types').cmp.TriggerEvent.TextChanged },
        keyword_length = 1,
    },
    snippet = {
        expand = function(args)
            luasnip.lsp_expand(args.body)
        end,
    },
    mapping = {
        ['<C-b>'] = cmp.mapping.scroll_docs(-4),
        ['<C-f>'] = cmp.mapping.scroll_docs(4),
        ['<C-Space>'] = cmp.mapping.complete(),
        ['<CR>'] = cmp.mapping.confirm({ select = true }),
        ['\\<Tab>'] = cmp.mapping(function(fallback)
            if try_accept_minuet() then
                return
            elseif cmp.visible() then
                cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
                luasnip.expand_or_jump()
            else
                fallback()
            end
        end, { 'i', 's' }),
        ['<S-Tab>'] = cmp.mapping(function(fallback)
            if cmp.visible() then
                cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
                luasnip.jump(-1)
            else
                fallback()
            end
        end, { 'i', 's' }),
        ['<C-n>'] = cmp.mapping.select_next_item(),
        ['<C-p>'] = cmp.mapping.select_prev_item(),
    },
    sources = {
        { name = 'nvim_lsp' },
        { name = 'luasnip' },
        { name = 'path' },
        { name = 'buffer' },
    },
})
