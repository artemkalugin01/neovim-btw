local opencode = require('aokalugin.opencode')

vim.api.nvim_create_user_command('ValidatePRLogs', function()
    opencode.show_logs()
end, { desc = 'Show ValidatePR debug logs' })

vim.api.nvim_create_user_command('ValidatePR', function(opts)
    local branch = opts.args ~= "" and opts.args or "dev"
    local files, diff = opencode.get_diff_against_branch(branch)

    if not files or #files == 0 then
        vim.notify("No changes found compared to " .. branch .. " branch", vim.log.levels.INFO)
        return
    end

    local file_list = table.concat(files, "\n")

    local prompt = string.format([[You are a senior code reviewer. Review the following changes compared to the '%s' branch.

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

CRITICAL: Format EACH finding EXACTLY in this pipe-delimited format (one line per issue):
filepath|linenumber severity|description

Severity must be one of: error, warning, info
Use "error" for Critical/High severity issues
Use "warning" for Medium severity issues  
Use "info" for Low/minor suggestions

Examples:
src/app.py|45 error|SQL injection vulnerability in user input - use parameterized queries instead of string concatenation
src/models.py|120 warning|Missing docstring for function 'calculate_total' - add descriptive documentation
src/utils.py|8 info|Unused import 'os' should be removed for code cleanliness

If everything looks good, state "No issues found."
]], branch, file_list, diff)

    vim.notify("Running opencode review against " .. branch .. " branch...", vim.log.levels.INFO)
    vim.notify("Commands: :copen (open qf), :cclose (close), :ValidatePROpen (view full)", vim.log.levels.INFO)

        opencode.run_with_prompt(prompt, function(result)
        if not result then
            vim.notify("No results from opencode", vim.log.levels.WARN)
            return
        end

        local lines = vim.split(result, "\n")
        local qf_items = {}
        
        -- Parse pipe-delimited format: filename|linenumber severity|description
        for _, line in ipairs(lines) do
            -- Skip empty lines and headers
            if line ~= "" and not line:match("^===") then
                -- Match format: filepath|linenumber severity|description
                -- Need to escape | as %| in Lua patterns
                local file, lnum_str, severity, text = line:match("^([^%|]+)%|(%d+)%s+(%a+)%s*%|%s*(.+)$")
                
                if not file then
                    -- Try simpler format: filepath|linenumber|description
                    file, lnum_str, text = line:match("^([^%|]+)%|(%d+)%|%s*(.+)$")
                end
                
                if file and lnum_str then
                    local lnum = tonumber(lnum_str)
                    if lnum and lnum > 0 then
                        -- Determine type from severity or defaults
                        local qf_type = 'I'
                        if severity then
                            local sev_lower = severity:lower()
                            if sev_lower:match("error") then
                                qf_type = 'E'
                            elseif sev_lower:match("warn") then
                                qf_type = 'W'
                            end
                        else
                            -- Infer from text content
                            local text_lower = (text or ""):lower()
                            if text_lower:match("critical") or text_lower:match("security") then
                                qf_type = 'E'
                            elseif text_lower:match("high") then
                                qf_type = 'E'
                            elseif text_lower:match("medium") or text_lower:match("warning") then
                                qf_type = 'W'
                            end
                        end
                        
                        table.insert(qf_items, {
                            filename = vim.trim(file),
                            lnum = lnum,
                            text = text and vim.trim(text):sub(1, 250) or "Issue found",
                            type = qf_type,
                        })
                    end
                end
            end
        end

        if #qf_items == 0 then
            -- Fallback: try to parse any line with | characters
            for _, line in ipairs(lines) do
                local parts = {}
                for part in line:gmatch("[^%|]+") do
                    table.insert(parts, vim.trim(part))
                end
                
                if #parts >= 3 then
                    local file = parts[1]
                    local lnum = tonumber(parts[2])
                    local text = parts[3]
                    
                    if lnum and lnum > 0 then
                        table.insert(qf_items, {
                            filename = file,
                            lnum = lnum,
                            text = text:sub(1, 250),
                            type = 'W',
                        })
                    end
                end
            end
        end

        vim.fn.setqflist(qf_items, 'r')
        vim.cmd('copen')
        vim.notify("PR Review complete! Found " .. #qf_items .. " issues. Press Enter to jump.", vim.log.levels.INFO)
        
        -- Save full result to temp file for later viewing
        opencode.save_result(result)
    end)
end, { nargs = '?', desc = 'Validate PR changes against branch (default: dev) using opencode' })

vim.api.nvim_create_user_command('ValidatePROpen', function()
    opencode.open_last_result()
end, { desc = 'Open last ValidatePR results in a split' })
