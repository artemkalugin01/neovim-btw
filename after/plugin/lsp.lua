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
    ensure_installed = { 'pyright', 'bashls', 'lua_ls', 'gopls'},
    automatic_installation = true,
})

-- Set up capabilities for nvim-cmp
local capabilities = require('cmp_nvim_lsp').default_capabilities()

-- Define an on_attach function
local on_attach = function(client, bufnr)
    local opts = { buffer = bufnr }

    -- Key mappings
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)   -- Go to definition
    vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)         -- Hover documentation
    vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts) -- Go to implementation
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)   -- List references
    vim.keymap.set('n', '<leader>cn', vim.lsp.buf.rename, opts) -- Rename symbol
    vim.api.nvim_create_user_command('Format', function() -- Format code
        vim.lsp.buf.format({ async = true })
    end, {})
    vim.keymap.set("n", "<leader>ws", function() vim.lsp.buf.workspace_symbol() end, opts) -- Some kind of search?
    vim.keymap.set("n", "<leader>ca", function() vim.lsp.buf.code_action() end, opts)    -- Shows available code actions (e.g., quick fixes, refactoring)
    vim.keymap.set("i", "<C-h>", function() vim.lsp.buf.signature_help() end, opts)      -- Signature help -- some kind of docs?
end

-- Use native vim.lsp.config for Neovim 0.11+
vim.lsp.config('pyright', {
    on_attach = on_attach,
    capabilities = capabilities,
})

vim.lsp.config('bashls', {
    on_attach = on_attach,
    capabilities = capabilities,
})

vim.lsp.config('lua_ls', {
    on_attach = on_attach,
    capabilities = capabilities,
})

vim.lsp.config('gopls', {
    on_attach = on_attach,
    capabilities = capabilities,
})

-- Import nvim-cmp and LuaSnip
local cmp = require('cmp')
local luasnip = require('luasnip')

-- Setup nvim-cmp
cmp.setup({
    completion = {
        autocomplete = { require('cmp.types').cmp.TriggerEvent.TextChanged },
        keyword_length = 1,
    },
    snippet = {
        expand = function(args)
            luasnip.lsp_expand(args.body) -- For LuaSnip users
        end,
    },
    mapping = {
        ['<C-b>'] = cmp.mapping.scroll_docs(-4),       -- Scroll up in documentation
        ['<C-f>'] = cmp.mapping.scroll_docs(4),        -- Scroll down in documentation
        ['<C-Space>'] = cmp.mapping.complete(),        -- Manually trigger completion
        ['<CR>'] = cmp.mapping.confirm({ select = true }), -- Accept completion
        ['<Tab>'] = cmp.mapping(function(fallback)
            if cmp.visible() then
                cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
                luasnip.expand_or_jump()
            else
                fallback() -- Fallback to default Tab behavior
            end
        end, { 'i', 's' }),
        ['<S-Tab>'] = cmp.mapping(function(fallback)
            if cmp.visible() then
                cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
                luasnip.jump(-1)
            else
                fallback() -- Fallback to default Shift-Tab behavior
            end
        end, { 'i', 's' }),
        ['<C-n>'] = cmp.mapping.select_next_item(), -- Alternative navigation
        ['<C-p>'] = cmp.mapping.select_prev_item(),
    },
    sources = {
        { name = 'nvim_lsp', duplicates = false }, -- LSP source for nvim-cmp
        { name = 'luasnip' }, -- Snippet source
    },
})
