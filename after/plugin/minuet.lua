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
            end_point = 'http://localhost:11435/v1/completions',
            model = 'nate/instinct',
            name = 'Ollama',
            optional = {
                max_tokens = 8,
                temperature = 0,
                top_p = 1,
            },
        },
    },
})
