local M = {}

M.model = "opencode-go/kimi-k2.5"
M.debug_log = {}
M.last_result_file = vim.fn.stdpath('cache') .. '/validate_pr_last_result.md'

-- Log to debug table only (safe in fast events)
function M.log_debug(msg)
    table.insert(M.debug_log, os.date("%H:%M:%S") .. " " .. msg)
end

-- Log with notification (only call from main thread)
function M.log(msg)
    M.log_debug(msg)
    vim.notify("[ValidatePR] " .. msg, vim.log.levels.INFO)
end

function M.run_with_prompt(prompt, callback)
    local Job = require('plenary.job')
    local results = {}
    local errors = {}
    local job_done = false
    
    M.log("Starting opencode job...")
    M.log("Prompt length: " .. #prompt .. " chars")
    
    local job = Job:new({
        command = 'opencode',
        args = { 'run', '--model', M.model, 'Review code changes' },
        writer = prompt,
        on_stdout = function(_, data)
            if data and data ~= "" then
                table.insert(results, data)
                -- Log in scheduled context to avoid fast event error
                vim.schedule(function()
                    M.log_debug("stdout: " .. data:sub(1, 100))
                end)
            end
        end,
        on_stderr = function(_, data)
            if data and data ~= "" then
                table.insert(errors, data)
            end
        end,
        on_exit = function(j, return_val)
            job_done = true
            vim.schedule(function()
                M.log("Job exited with code: " .. return_val)
                M.log("Results count: " .. #results)
                
                if return_val ~= 0 then
                    M.log("ERROR: Exit code " .. return_val)
                    if #errors > 0 then
                        M.log("Errors: " .. table.concat(errors, "\n"))
                    end
                end
                
                if #results > 0 then
                    local output = table.concat(results, "\n")
                    M.log("Output length: " .. #output .. " chars")
                    callback(output)
                else
                    M.log("WARNING: No output received")
                    callback(nil)
                end
            end)
        end,
    })
    
    -- Start job
    job:start()
    M.log("Job started")
    
    -- Set longer timeout (120 seconds for LLM)
    vim.defer_fn(function()
        if not job_done then
            vim.schedule(function()
                M.log("TIMEOUT: Job running > 120 seconds, shutting down...")
            end)
            job:shutdown(500, 500)
            vim.defer_fn(function()
                if not job_done then
                    vim.schedule(function()
                        M.log("FORCE KILL: Job still running, killing...")
                    end)
                    job:kill('sigkill')
                end
            end, 1000)
            vim.schedule(function()
                callback(nil)
            end)
        end
    end, 120000)
end

function M.get_diff_against_branch(branch)
    M.log("Getting diff against branch: " .. branch)
    
    local handle = io.popen('git diff --name-only ' .. branch .. '...HEAD 2>/dev/null')
    if not handle then
        M.log("ERROR: Could not run git diff --name-only")
        return nil, nil
    end

    local files = handle:read("*a")
    handle:close()

    if files == "" then
        M.log("No changes found")
        return nil, nil
    end

    M.log("Files changed: " .. files:gsub("\n", ", "))

    handle = io.popen('git diff ' .. branch .. '...HEAD 2>/dev/null')
    if not handle then
        M.log("ERROR: Could not run git diff")
        return nil, nil
    end

    local diff = handle:read("*a")
    handle:close()

    M.log("Diff size: " .. #diff .. " chars")

    return vim.split(files, "\n"), diff
end

function M.show_logs()
    local lines = { "ValidatePR Debug Logs:", string.rep("=", 50) }
    for _, log in ipairs(M.debug_log) do
        table.insert(lines, log)
    end
    
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.api.nvim_buf_set_option(buf, 'modifiable', false)
    vim.api.nvim_buf_set_option(buf, 'buftype', 'nofile')
    vim.api.nvim_buf_set_name(buf, "ValidatePR Logs")
    
    vim.cmd('vsplit')
    local win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
end

function M.save_result(result)
    local f = io.open(M.last_result_file, "w")
    if f then
        f:write("# ValidatePR Results\n\n")
        f:write("Generated: " .. os.date("%Y-%m-%d %H:%M:%S") .. "\n\n")
        f:write(result)
        f:close()
        M.log("Results saved to: " .. M.last_result_file)
    end
end

function M.open_last_result()
    if vim.fn.filereadable(M.last_result_file) == 0 then
        vim.notify("No previous ValidatePR results found", vim.log.levels.WARN)
        return
    end
    vim.cmd('vsplit ' .. M.last_result_file)
end

return M
