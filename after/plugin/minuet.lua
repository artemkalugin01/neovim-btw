require('minuet').setup({
    provider = 'openai_fim_compatible',
    request_timeout = 3,
    throttle = 500,
    debounce = 100,
    notify = 'debug',
    n_completions = 1,
    context_window = 512,
    cmp = {
        enable_auto_complete = false,
    },
    virtualtext = {
        auto_trigger_ft = { '*' },
        keymap = {
            dismiss = '<C-]>',
        },
    },
    provider_options = {
        openai_fim_compatible = {
            api_key = 'TERM',
            end_point = 'http://localhost:11434/v1/completions',
            model = 'qwen2.5-coder:3b',
            name = 'Ollama',
            optional = {
                max_tokens = 16,
                temperature = 0.1,
                top_p = 0.9,
            },
        },
    },
})
