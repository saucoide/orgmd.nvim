local settings = require('orgmd.settings')

---@class orgmd.Init: orgmd.Api
local M = {}

---@class (exact) orgmd.Config: orgmd.partial.Config, orgmd.state.Config
---@field preset orgmd.config.Preset
---@field overrides orgmd.overrides.Config

---@class (exact) orgmd.partial.Config: orgmd.base.Config
---@field debounce integer
---@field anti_conceal orgmd.anti.conceal.Config
---@field bullet orgmd.bullet.Config
---@field callout orgmd.callout.Configs
---@field checkbox orgmd.checkbox.Config
---@field code orgmd.code.Config
---@field dash orgmd.dash.Config
---@field document orgmd.document.Config
---@field heading orgmd.heading.Config
---@field html orgmd.html.Config
---@field indent orgmd.indent.Config
---@field inline_highlight orgmd.inline.highlight.Config
---@field latex orgmd.latex.Config
---@field link orgmd.link.Config
---@field padding orgmd.padding.Config
---@field paragraph orgmd.paragraph.Config
---@field pipe_table orgmd.table.Config
---@field quote orgmd.quote.Config
---@field render orgmd.render.Config
---@field sign orgmd.sign.Config
---@field win_options orgmd.window.Configs
---@field yaml orgmd.yaml.Config

---@class (exact) orgmd.state.Config
---@field log_level orgmd.log.Level
---@field log_runtime boolean
---@field file_types string[]
---@field max_file_size number
---@field ignore fun(buf: integer): boolean
---@field nested boolean
---@field change_events string[]
---@field restart_highlighter boolean
---@field injections orgmd.injection.Configs
---@field patterns orgmd.pattern.Configs
---@field on orgmd.on.Config
---@field completions orgmd.completions.Config
---@field custom_handlers table<string, orgmd.Handler>

---@private
---@type boolean
M.initialized = false

---@type orgmd.Config
M.default = {
    -- Whether markdown should be rendered by default.
    enabled = true,
    -- Vim modes that will show a rendered view of the markdown file, :h mode(), for all enabled
    -- components. Individual components can be enabled for other modes. Remaining modes will be
    -- unaffected by this plugin.
    render_modes = { 'n', 'c', 't' },
    -- Milliseconds that must pass before updating marks, updates occur.
    -- within the context of the visible window, not the entire buffer.
    debounce = 100,
    -- Pre configured settings that will attempt to mimic various target user experiences.
    -- User provided settings will take precedence.
    -- | obsidian | mimic Obsidian UI                                          |
    -- | lazy     | will attempt to stay up to date with LazyVim configuration |
    -- | none     | does nothing                                               |
    preset = 'none',
    -- The level of logs to write to file: vim.fn.stdpath('state') .. '/orgmd.log'.
    -- Only intended to be used for plugin development / debugging.
    log_level = 'error',
    -- Print runtime of main update method.
    -- Only intended to be used for plugin development / debugging.
    log_runtime = false,
    -- Filetypes this plugin will run on.
    file_types = { 'markdown' },
    -- Maximum file size (in MB) that this plugin will attempt to render.
    -- File larger than this will effectively be ignored.
    max_file_size = 10.0,
    -- Takes buffer as input, if it returns true this plugin will not attach to the buffer.
    ignore = function()
        return false
    end,
    -- Whether markdown should be rendered when nested inside markdown, i.e. markdown code block
    -- inside markdown file.
    nested = true,
    -- Additional events that will trigger this plugin's render loop.
    change_events = {},
    -- Whether the treesitter highlighter should be restarted after this plugin attaches to its
    -- first buffer for the first time. May be necessary if this plugin is lazy loaded to clear
    -- highlights that have been dynamically disabled.
    restart_highlighter = false,
    injections = settings.injections.default,
    patterns = settings.patterns.default,
    anti_conceal = settings.anti_conceal.default,
    padding = settings.padding.default,
    latex = settings.latex.default,
    on = settings.on.default,
    completions = settings.completions.default,
    heading = settings.heading.default,
    paragraph = settings.paragraph.default,
    code = settings.code.default,
    dash = settings.dash.default,
    document = settings.document.default,
    bullet = settings.bullet.default,
    checkbox = settings.checkbox.default,
    quote = settings.quote.default,
    render = settings.render.default,
    pipe_table = settings.pipe_table.default,
    callout = settings.callout.default,
    link = settings.link.default,
    sign = settings.sign.default,
    inline_highlight = settings.inline_highlight.default,
    indent = settings.indent.default,
    html = settings.html.default,
    win_options = settings.win_options.default,
    overrides = settings.overrides.default,
    custom_handlers = settings.handlers.default,
    yaml = settings.yaml.default,
}

---@param opts? orgmd.UserConfig
function M.setup(opts)
    -- This handles discrepancies in initialization order of different plugin managers, some
    -- run the plugin directory first (lazy.nvim) while others run setup first (vim-plug).
    -- To support both we want to pickup the last non-empty configuration. This works because
    -- the plugin directory supplies an empty configuration which will be skipped if state
    -- has already been initialized by the user.
    if M.initialized and vim.tbl_count(opts or {}) == 0 then
        return
    end
    M.initialized = true
    local config = M.resolve_config(opts or {})
    require('orgmd.state').setup(config)
end

---@private
---@param user orgmd.UserConfig
---@return orgmd.Config
function M.resolve_config(user)
    local preset = require('orgmd.lib.presets').get(user)
    local config = vim.tbl_deep_extend('force', M.default, preset, user)

    -- override settings that are incompatible with neovim version
    local compat = require('orgmd.lib.compat')
    if config.code.border == 'hide' and not compat.has_11 then
        config.code.border = 'thin'
    end
    if config.pipe_table.wrap and not compat.has_11 then
        config.pipe_table.wrap = false
    end

    -- override settings that are incompatible with other settings
    if config.indent.enabled then
        config.pipe_table.border_virtual = true
    end
    if vim.tbl_contains({ 'raw', 'overlay' }, config.pipe_table.cell) then
        config.pipe_table.wrap = false
    end

    -- use lazy.nvim file type configuration if available and no user value is specified
    if not user.file_types then
        local lazy_file_types = require('orgmd.lib.env').lazy('ft')
        if #lazy_file_types > 0 then
            config.file_types = lazy_file_types
        end
    end

    return config
end

return setmetatable(M, {
    __index = function(_, key)
        -- Allows API methods to be accessed from top level
        return require('orgmd.api')[key]
    end,
})
