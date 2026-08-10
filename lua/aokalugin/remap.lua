vim.g.mapleader = " "


-- Greatest remap ever! copy into clipboard
vim.keymap.set("n", "<leader>y", "\"+y")
vim.keymap.set("v", "<leader>y", "\"+y")
vim.keymap.set("n", "<leader>Y", "\"+Y")



-- paste without losing prev buffer
vim.keymap.set("x", "<leader>p", "\"_dP")

-- neovim built-in terminal related  stuff
vim.keymap.set("n", "<leader>st", function() -- where "st" stands for "small terminal"
    vim.cmd.vnew()
    vim.cmd.term()
    vim.cmd.wincmd("J")
    vim.api.nvim_win_set_height(0, 10)
    vim.opt.number = false
    vim.opt.relativenumber = false
end)

-- go programming best keymap
vim.keymap.set("n", "<leader>ee", function()
    -- paste go basic error handling
    vim.cmd("norm oif err != nil {")
    vim.cmd("norm oreturn err")
    vim.cmd("norm o}")
    vim.cmd("norm o")
end)

-- lsp-zero shortcut to copy error message
vim.keymap.set("n", "<leader>er", [[:lua YankDiagnosticError()<CR>]], { noremap = true, silent = true, buffer = bufnr })

function YankDiagnosticError()
    vim.diagnostic.open_float()
    vim.diagnostic.open_float()
    local win_id = vim.fn.win_getid()    -- get the window ID of the floating window
    vim.cmd("normal! j")                 -- move down one row
    vim.cmd("normal! VG")                -- select everything from that row down
    vim.cmd("normal! \"+y")              -- yank selected text
    vim.api.nvim_win_close(win_id, true) -- close the floating window by its ID
end

-- log selected in visual mode string or substring in python on new line
vim.keymap.set("v", "<leader>l", function()
    -- Save current unnamed register contents
    local old_reg = vim.fn.getreg('"')
    -- Yank the visual selection into the unnamed register
    vim.cmd('normal! ""y')
    -- Get the yanked text
    local selected = vim.fn.getreg('"')
    -- Restore original register
    vim.fn.setreg('"', old_reg)
    -- Remove line breaks and extra space
    selected = selected:gsub("\n", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local line_num = vim.api.nvim_win_get_cursor(0)[1] -- current line number
    -- Create a print statement


    -- Below is old implementation for python. Changed for golang 
    -- local print_stmt = string.format('print(f"Line %s: <%s>: {%s}")',line_num, selected, selected)

    local print_stmt = string.format('fmt.Printf("Line %d: <%s>: %%v\\n", %s)', line_num, selected, selected)


    -- Get current line's indentation
    local current_line = vim.api.nvim_get_current_line()
    local indent = current_line:match("^%s*") or ""

    -- Open new line with `o`, then insert with indentation
    vim.cmd("normal! o")
    vim.api.nvim_set_current_line(indent .. print_stmt)
    print(print_stmt) -- For now, just display it
    -- Optional: Yank it, insert it, or whatever you want next
end, { noremap = true, silent = true })

-- Quickfix navigation shortcuts (vim-unimpaired style)
vim.keymap.set("n", "<leader>lp", function()
    vim.diagnostic.setqflist({ open = true })
end, { noremap = true, silent = true, desc = "List problems" })
vim.keymap.set("n", "]q", "<cmd>cnext<CR>", { noremap = true, silent = true, desc = "Next quickfix item" })
vim.keymap.set("n", "[q", "<cmd>cprev<CR>", { noremap = true, silent = true, desc = "Previous quickfix item" })
