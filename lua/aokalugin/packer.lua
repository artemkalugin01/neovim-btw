-- Only required if you have packer configured as `opt`
vim.cmd [[packadd packer.nvim]]

return require('packer').startup(function(use)
    -- Packer can manage itself
    use 'wbthomason/packer.nvim'

    -- Telescope plugin
    use {
        'nvim-telescope/telescope.nvim',
        tag = '0.1.8',
        requires = { 'nvim-lua/plenary.nvim' }
    }

    -- Rose Pine color scheme
    use {
        'rose-pine/neovim',
        as = 'rose-pine',
        config = function()
            vim.cmd('colorscheme rose-pine-moon')
        end
    }

    -- Treesitter for better syntax highlighting
    use { 'nvim-treesitter/nvim-treesitter', run = ':TSUpdate' }

    -- Plenary (utility functions required by many plugins)
    use 'nvim-lua/plenary.nvim'

    -- Harpoon plugin for quick file navigation (v2)
    use {
        'theprimeagen/harpoon',
        branch = 'harpoon2',
        requires = { 'nvim-lua/plenary.nvim' }
    }

    -- Git integration
    use 'tpope/vim-fugitive'

    use 'stevanmilic/nvim-lspimport'

    use 'lewis6991/gitsigns.nvim'

    -- LSP Configuration & Plugins
    use {
        'VonHeikemen/lsp-zero.nvim',
        branch = 'v3.x',
        requires = {
            -- LSP Support
            { 'neovim/nvim-lspconfig' }, -- Required
            {
                'williamboman/mason.nvim', -- Optional
                run = function()
                    pcall(vim.cmd, 'MasonUpdate')
                end,
            },
            { 'williamboman/mason-lspconfig.nvim' }, -- Optional

            -- Autocompletion
            { 'hrsh7th/nvim-cmp' }, -- Required
            { 'hrsh7th/cmp-nvim-lsp' }, -- Required
            { 'hrsh7th/cmp-buffer' }, -- Buffer source
            { 'hrsh7th/cmp-path' }, -- Path source
            { 'saadparwaiz1/cmp_luasnip' }, -- Snippet source
            { 'L3MON4D3/LuaSnip' }, -- Required
        }
    }

    -- folding block of code plugin
    use { 'kevinhwang91/nvim-ufo', requires = 'kevinhwang91/promise-async' }

    -- AI Autocompletion
    use "supermaven-inc/supermaven-nvim"
    use "milanglacier/minuet-ai.nvim"

    -- 99 AI agent plugin
    use "ThePrimeagen/99"

end)
