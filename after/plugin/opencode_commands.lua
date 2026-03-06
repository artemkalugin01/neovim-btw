local opencode = require('aokalugin.opencode')

vim.api.nvim_create_user_command('ValidatePRLogs', function()
    opencode.show_logs()
end, { desc = 'Show ValidatePR debug logs' })

vim.api.nvim_create_user_command('ValidatePR', function()
    local files, diff = opencode.get_diff_against_branch('dev')

    if not files or #files == 0 then
        vim.notify("No changes found compared to dev branch", vim.log.levels.INFO)
        return
    end

    local file_list = table.concat(files, "\n")

    local prompt = string.format([[You are a senior code reviewer. Review the following changes compared to the 'dev' branch.

Files changed:
%s

Git diff:
```diff
%s
```

Please analyze the code changes and provide a detailed review covering:

1. **Bugs and Logic Errors** - Identify any potential bugs, edge cases, or logical mistakes
2. **Code Quality** - Check for code smells, anti-patterns, naming issues, and maintainability concerns
3. **Test Coverage** - Determine if the changed functionality has adequate test coverage (check for corresponding test files)
4. **Security Issues** - Identify potential security vulnerabilities
5. **Performance Concerns** - Point out any performance issues or optimizations needed

Format your response as a list of findings. For each issue, include:
- File path (if applicable)
- Line number or function name (if applicable)
- Severity (Critical/High/Medium/Low)
- Description of the issue
- Suggested fix or improvement

If everything looks good, explicitly state "No issues found."
]], file_list, diff)

    vim.notify("Running opencode review against dev branch...", vim.log.levels.INFO)
    vim.notify("Commands: :copen (open qf), :cclose (close), :ValidatePROpen (view full)", vim.log.levels.INFO)

        opencode.run_with_prompt(prompt, function(result)
        if not result then
            vim.notify("No results from opencode", vim.log.levels.WARN)
            return
        end

        local lines = vim.split(result, "\n")
        local qf_items = {}

        for _, line in ipairs(lines) do
            local file, lnum, text = line:match("^(.-):(%d+):%s*(.+)$")
            if not file then
                file, text = line:match("^(.-):%s*(.+)$")
                lnum = 1
            end

            if file and text then
                table.insert(qf_items, {
                    filename = file,
                    lnum = tonumber(lnum) or 1,
                    text = text,
                    type = 'W',
                })
            end
        end

        if #qf_items == 0 then
            -- No structured items found, show full output
            table.insert(qf_items, {
                text = "Review Complete - Full Output:",
                type = 'I',
            })
            for _, line in ipairs(lines) do
                if line ~= "" then
                    table.insert(qf_items, {
                        text = line,
                        type = 'I',
                    })
                end
            end
        end

        vim.fn.setqflist(qf_items, 'r')
        vim.cmd('copen')
        vim.notify("PR Review complete! Check quickfix list.", vim.log.levels.INFO)
        
        -- Save full result to temp file for later viewing
        opencode.save_result(result)
    end)
end, { desc = 'Validate PR changes against dev branch using opencode' })

vim.api.nvim_create_user_command('ValidatePROpen', function()
    opencode.open_last_result()
end, { desc = 'Open last ValidatePR results in a split' })
