-- Suppress lspconfig deprecation warnings
local original_deprecate = vim.deprecate
vim.deprecate = function(name, alternative, version, plugin)
    if name and name:match("require%('lspconfig'%).*framework") then
        return
    end
    return original_deprecate(name, alternative, version, plugin)
end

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

-- Import lsp-zero and extend lspconfig
local lsp_zero = require('lsp-zero')

-- Extend lspconfig with lsp-zero's recommended settings
lsp_zero.extend_lspconfig()

-- Set up capabilities for nvim-cmp
local capabilities = require('cmp_nvim_lsp').default_capabilities()

-- Define an on_attach function
local on_attach = function(client, bufnr)
    local opts = { buffer = bufnr }

    -- Key mappings
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
    vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
    vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
    vim.keymap.set('n', '<leader>cn', vim.lsp.buf.rename, opts)
    vim.api.nvim_create_user_command('Format', function()
        vim.lsp.buf.format({ async = true })
    end, {})
    vim.keymap.set("n", "<leader>ws", function() vim.lsp.buf.workspace_symbol() end, opts)
    vim.keymap.set("n", "<leader>ca", function() vim.lsp.buf.code_action() end, opts)
    vim.keymap.set("i", "<C-h>", function() vim.lsp.buf.signature_help() end, opts)
end

-- Set up LSP servers using lsp-zero's configure method
lsp_zero.configure('pyright', {
    on_attach = on_attach,
    capabilities = capabilities,
})

lsp_zero.configure('bashls', {
    on_attach = on_attach,
    capabilities = capabilities,
})

lsp_zero.configure('lua_ls', {
    on_attach = on_attach,
    capabilities = capabilities,
})

lsp_zero.configure('gopls', {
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
            { name = 'nvim_lsp' }, -- LSP source for nvim-cmp
            { name = 'luasnip' }, -- Snippet source
            -- Add more sources if needed
        },
    })

    -- (Optional) Load VSCode-style snippets
    -- require('luasnip.loaders.from_vscode').lazy_load()


    -- TEST GOPLS FIX FOR WORKSPACE
    -- General/Global LSP Configuration
    local api = vim.api
    local lsp = vim.lsp

    local make_client_capabilities = lsp.protocol.make_client_capabilities
    function lsp.protocol.make_client_capabilities()
        local caps = make_client_capabilities()
        if not (caps.workspace or {}).didChangeWatchedFiles then
            vim.notify(
            'lsp capability didChangeWatchedFiles is already disabled',
            vim.log.levels.WARN
            )
        else
            caps.workspace.didChangeWatchedFiles = nil
        end

        return caps
    end
