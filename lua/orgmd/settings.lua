---@class orgmd.Settings
local M = {}

---@class orgmd.anti.conceal.Settings
M.anti_conceal = {}

---@class (exact) orgmd.anti.conceal.Config
---@field enabled boolean
---@field disabled_modes orgmd.Modes
---@field above integer
---@field below integer
---@field ignore orgmd.conceal.Ignore

---@alias orgmd.conceal.Ignore table<orgmd.Element, orgmd.Modes>

---@enum orgmd.Element
M.anti_conceal.element = {
    bullet = 'bullet',
    callout = 'callout',
    check_icon = 'check_icon',
    check_scope = 'check_scope',
    code_background = 'code_background',
    code_border = 'code_border',
    code_language = 'code_language',
    dash = 'dash',
    head_background = 'head_background',
    head_border = 'head_border',
    head_icon = 'head_icon',
    indent = 'indent',
    link = 'link',
    quote = 'quote',
    sign = 'sign',
    table_border = 'table_border',
    virtual_lines = 'virtual_lines',
}

---@type orgmd.anti.conceal.Config
M.anti_conceal.default = {
    -- This enables hiding added text on the line the cursor is on.
    enabled = true,
    -- Modes to disable anti conceal feature.
    disabled_modes = false,
    -- Number of lines above cursor to show.
    above = 0,
    -- Number of lines below cursor to show.
    below = 0,
    -- Which elements to always show, ignoring anti conceal behavior. Values can either be
    -- booleans to fix the behavior or string lists representing modes where anti conceal
    -- behavior will be ignored. Valid values are:
    --   bullet
    --   callout
    --   check_icon, check_scope
    --   code_background, code_border, code_language
    --   dash
    --   head_background, head_border, head_icon
    --   indent
    --   link
    --   quote
    --   sign
    --   table_border
    --   virtual_lines
    ignore = {
        code_background = true,
        indent = true,
        sign = true,
        virtual_lines = true,
    },
}

---@return orgmd.Schema
function M.anti_conceal.schema()
    ---@type orgmd.Schema
    local modes = {
        union = { { list = { type = 'string' } }, { type = 'boolean' } },
    }
    ---@type orgmd.Schema
    return {
        record = {
            enabled = { type = 'boolean' },
            disabled_modes = modes,
            above = { type = 'number' },
            below = { type = 'number' },
            ignore = { map = { { enum = M.anti_conceal.element }, modes } },
        },
    }
end

---@class orgmd.base.Settings
M.base = {}

---@class (exact) orgmd.base.Config
---@field enabled boolean
---@field render_modes orgmd.Modes

---@alias orgmd.Modes boolean|string[]

---@param child orgmd.schema.Record
---@return orgmd.Schema
function M.base.schema(child)
    ---@type orgmd.schema.Record
    local parent = {
        enabled = { type = 'boolean' },
        render_modes = {
            union = { { list = { type = 'string' } }, { type = 'boolean' } },
        },
    }
    ---@type orgmd.Schema
    return { record = vim.tbl_deep_extend('error', parent, child) }
end

---@class orgmd.bullet.Settings
M.bullet = {}

---@class (exact) orgmd.bullet.Config: orgmd.base.Config
---@field icons orgmd.bullet.String
---@field ordered_icons orgmd.bullet.String
---@field left_pad orgmd.bullet.Integer
---@field right_pad orgmd.bullet.Integer
---@field highlight orgmd.bullet.String
---@field scope_highlight orgmd.bullet.String
---@field scope_priority? integer

---@class (exact) orgmd.bullet.Context
---@field level integer
---@field index integer
---@field value string

---@alias orgmd.bullet.String
---| string
---| string[]
---| string[][]
---| fun(ctx: orgmd.bullet.Context): string?

---@alias orgmd.bullet.Integer
---| integer
---| fun(ctx: orgmd.bullet.Context): integer

---@type orgmd.bullet.Config
M.bullet.default = {
    -- Useful context to have when evaluating values.
    -- | level | how deeply nested the list is, 1-indexed          |
    -- | index | how far down the item is at that level, 1-indexed |
    -- | value | text value of the marker node                     |

    -- Turn on / off list bullet rendering
    enabled = true,
    -- Additional modes to render list bullets
    render_modes = false,
    -- Replaces '-'|'+'|'*' of 'list_item'.
    -- If the item is a 'checkbox' a conceal is used to hide the bullet instead.
    -- Output is evaluated depending on the type.
    -- | function   | `value(context)`                                    |
    -- | string     | `value`                                             |
    -- | string[]   | `cycle(value, context.level)`                       |
    -- | string[][] | `clamp(cycle(value, context.level), context.index)` |
    icons = { '●', '○', '◆', '◇' },
    -- Replaces 'n.'|'n)' of 'list_item'.
    -- Output is evaluated using the same logic as 'icons'.
    ordered_icons = function(ctx)
        local value = vim.trim(ctx.value)
        local index = tonumber(value:sub(1, #value - 1)) or 0
        return ('%d.'):format(index > 1 and index or ctx.index)
    end,
    -- Padding to add to the left of bullet point.
    -- Output is evaluated depending on the type.
    -- | function | `value(context)` |
    -- | integer  | `value`          |
    left_pad = 0,
    -- Padding to add to the right of bullet point.
    -- Output is evaluated using the same logic as 'left_pad'.
    right_pad = 0,
    -- Highlight for the bullet icon.
    -- Output is evaluated using the same logic as 'icons'.
    highlight = 'OrgmdBullet',
    -- Highlight for item associated with the bullet point.
    -- Output is evaluated using the same logic as 'icons'.
    scope_highlight = {},
    -- Priority to assign to scope highlight.
    scope_priority = nil,
}

---@return orgmd.Schema
function M.bullet.schema()
    ---@type orgmd.Schema
    local string_provider = {
        union = {
            { type = 'string' },
            { list = { type = 'string' } },
            { list = { list = { type = 'string' } } },
            { type = 'function' },
        },
    }
    ---@type orgmd.Schema
    local integer_provider = {
        union = { { type = 'number' }, { type = 'function' } },
    }
    return M.base.schema({
        icons = string_provider,
        ordered_icons = string_provider,
        left_pad = integer_provider,
        right_pad = integer_provider,
        highlight = string_provider,
        scope_highlight = string_provider,
        scope_priority = { optional = true, type = 'number' },
    })
end

---@class (exact) orgmd.raw.Config
---@field raw string

---@class orgmd.callout.Settings
M.callout = {}

---@alias orgmd.callout.Configs table<string, orgmd.callout.Config>

---@class (exact) orgmd.callout.Config: orgmd.raw.Config
---@field rendered string
---@field highlight string
---@field quote_icon? string
---@field category? string

-- stylua: ignore
---@type orgmd.callout.Configs
M.callout.default = {
    -- Callouts are a special instance of a 'block_quote' that start with a 'shortcut_link'.
    -- The key is for healthcheck and to allow users to change its values, value type below.
    -- | raw        | matched against the raw text of a 'shortcut_link', case insensitive |
    -- | rendered   | replaces the 'raw' value when rendering                             |
    -- | highlight  | highlight for the 'rendered' text and quote markers                 |
    -- | quote_icon | optional override for quote.icon value for individual callout       |
    -- | category   | optional metadata useful for filtering                              |

    note      = { raw = '[!NOTE]',      rendered = '󰋽 Note',      highlight = 'OrgmdInfo',    category = 'github'   },
    tip       = { raw = '[!TIP]',       rendered = '󰌶 Tip',       highlight = 'OrgmdSuccess', category = 'github'   },
    important = { raw = '[!IMPORTANT]', rendered = '󰅾 Important', highlight = 'OrgmdHint',    category = 'github'   },
    warning   = { raw = '[!WARNING]',   rendered = '󰀪 Warning',   highlight = 'OrgmdWarn',    category = 'github'   },
    caution   = { raw = '[!CAUTION]',   rendered = '󰳦 Caution',   highlight = 'OrgmdError',   category = 'github'   },
    -- Obsidian: https://help.obsidian.md/Editing+and+formatting/Callouts
    abstract  = { raw = '[!ABSTRACT]',  rendered = '󰨸 Abstract',  highlight = 'OrgmdInfo',    category = 'obsidian' },
    summary   = { raw = '[!SUMMARY]',   rendered = '󰨸 Summary',   highlight = 'OrgmdInfo',    category = 'obsidian' },
    tldr      = { raw = '[!TLDR]',      rendered = '󰨸 Tldr',      highlight = 'OrgmdInfo',    category = 'obsidian' },
    info      = { raw = '[!INFO]',      rendered = '󰋽 Info',      highlight = 'OrgmdInfo',    category = 'obsidian' },
    todo      = { raw = '[!TODO]',      rendered = '󰗡 Todo',      highlight = 'OrgmdInfo',    category = 'obsidian' },
    hint      = { raw = '[!HINT]',      rendered = '󰌶 Hint',      highlight = 'OrgmdSuccess', category = 'obsidian' },
    success   = { raw = '[!SUCCESS]',   rendered = '󰄬 Success',   highlight = 'OrgmdSuccess', category = 'obsidian' },
    check     = { raw = '[!CHECK]',     rendered = '󰄬 Check',     highlight = 'OrgmdSuccess', category = 'obsidian' },
    done      = { raw = '[!DONE]',      rendered = '󰄬 Done',      highlight = 'OrgmdSuccess', category = 'obsidian' },
    question  = { raw = '[!QUESTION]',  rendered = '󰘥 Question',  highlight = 'OrgmdWarn',    category = 'obsidian' },
    help      = { raw = '[!HELP]',      rendered = '󰘥 Help',      highlight = 'OrgmdWarn',    category = 'obsidian' },
    faq       = { raw = '[!FAQ]',       rendered = '󰘥 Faq',       highlight = 'OrgmdWarn',    category = 'obsidian' },
    attention = { raw = '[!ATTENTION]', rendered = '󰀪 Attention', highlight = 'OrgmdWarn',    category = 'obsidian' },
    failure   = { raw = '[!FAILURE]',   rendered = '󰅖 Failure',   highlight = 'OrgmdError',   category = 'obsidian' },
    fail      = { raw = '[!FAIL]',      rendered = '󰅖 Fail',      highlight = 'OrgmdError',   category = 'obsidian' },
    missing   = { raw = '[!MISSING]',   rendered = '󰅖 Missing',   highlight = 'OrgmdError',   category = 'obsidian' },
    danger    = { raw = '[!DANGER]',    rendered = '󱐌 Danger',    highlight = 'OrgmdError',   category = 'obsidian' },
    error     = { raw = '[!ERROR]',     rendered = '󱐌 Error',     highlight = 'OrgmdError',   category = 'obsidian' },
    bug       = { raw = '[!BUG]',       rendered = '󰨰 Bug',       highlight = 'OrgmdError',   category = 'obsidian' },
    example   = { raw = '[!EXAMPLE]',   rendered = '󰉹 Example',   highlight = 'OrgmdHint' ,   category = 'obsidian' },
    quote     = { raw = '[!QUOTE]',     rendered = '󱆨 Quote',     highlight = 'OrgmdQuote',   category = 'obsidian' },
    cite      = { raw = '[!CITE]',      rendered = '󱆨 Cite',      highlight = 'OrgmdQuote',   category = 'obsidian' },
}

---@return orgmd.Schema
function M.callout.schema()
    ---@type orgmd.Schema
    local callout = {
        record = {
            raw = { type = 'string' },
            rendered = { type = 'string' },
            highlight = { type = 'string' },
            quote_icon = { optional = true, type = 'string' },
            category = { optional = true, type = 'string' },
        },
    }
    ---@type orgmd.Schema
    return { map = { { type = 'string' }, callout } }
end

---@class orgmd.checkbox.Settings
M.checkbox = {}

---@class (exact) orgmd.checkbox.Config: orgmd.base.Config
---@field bullet boolean
---@field left_pad number
---@field right_pad integer
---@field unchecked orgmd.checkbox.component.Config
---@field checked orgmd.checkbox.component.Config
---@field custom table<string, orgmd.checkbox.custom.Config>
---@field scope_priority? integer

---@class (exact) orgmd.checkbox.component.Config
---@field icon string
---@field highlight string
---@field scope_highlight? string

---@class (exact) orgmd.checkbox.custom.Config: orgmd.raw.Config
---@field rendered string
---@field highlight string
---@field scope_highlight? string

---@type orgmd.checkbox.Config
M.checkbox.default = {
    -- Checkboxes are a special instance of a 'list_item' that start with a 'shortcut_link'.
    -- There are two special states for unchecked & checked defined in the markdown grammar.

    -- Turn on / off checkbox state rendering.
    enabled = true,
    -- Additional modes to render checkboxes.
    render_modes = false,
    -- Render the bullet point before the checkbox.
    bullet = false,
    -- Padding to add to the left of checkboxes.
    left_pad = 0,
    -- Padding to add to the right of checkboxes.
    right_pad = 1,
    unchecked = {
        -- Replaces '[ ]' of 'task_list_marker_unchecked'.
        icon = '󰄱 ',
        -- Highlight for the unchecked icon.
        highlight = 'OrgmdUnchecked',
        -- Highlight for item associated with unchecked checkbox.
        scope_highlight = nil,
    },
    checked = {
        -- Replaces '[x]' of 'task_list_marker_checked'.
        icon = '󰱒 ',
        -- Highlight for the checked icon.
        highlight = 'OrgmdChecked',
        -- Highlight for item associated with checked checkbox.
        scope_highlight = nil,
    },
    -- Define custom checkbox states, more involved, not part of the markdown grammar.
    -- As a result this requires neovim >= 0.10.0 since it relies on 'inline' extmarks.
    -- The key is for healthcheck and to allow users to change its values, value type below.
    -- | raw             | matched against the raw text of a 'shortcut_link'           |
    -- | rendered        | replaces the 'raw' value when rendering                     |
    -- | highlight       | highlight for the 'rendered' icon                           |
    -- | scope_highlight | optional highlight for item associated with custom checkbox |
    -- stylua: ignore
    custom = {
        todo = { raw = '[-]', rendered = '󰥔 ', highlight = 'OrgmdTodo', scope_highlight = nil },
    },
    -- Priority to assign to scope highlight.
    scope_priority = nil,
}

---@return orgmd.Schema
function M.checkbox.schema()
    ---@type orgmd.Schema
    local component = {
        record = {
            icon = { type = 'string' },
            highlight = { type = 'string' },
            scope_highlight = { optional = true, type = 'string' },
        },
    }
    ---@type orgmd.Schema
    local custom = {
        record = {
            raw = { type = 'string' },
            rendered = { type = 'string' },
            highlight = { type = 'string' },
            scope_highlight = { optional = true, type = 'string' },
        },
    }
    return M.base.schema({
        bullet = { type = 'boolean' },
        left_pad = { type = 'number' },
        right_pad = { type = 'number' },
        unchecked = component,
        checked = component,
        custom = { map = { { type = 'string' }, custom } },
        scope_priority = { optional = true, type = 'number' },
    })
end

---@class orgmd.code.Settings
M.code = {}

---@class (exact) orgmd.code.Config: orgmd.base.Config
---@field sign boolean
---@field conceal_delimiters boolean
---@field language boolean
---@field position orgmd.code.Position
---@field language_icon boolean
---@field language_name boolean
---@field language_info boolean
---@field language_pad number
---@field disable string[]
---@field disable_background boolean|string[]
---@field background_inset integer
---@field width orgmd.code.Width
---@field left_margin number
---@field left_pad number
---@field right_pad number
---@field min_width integer
---@field border orgmd.code.Border
---@field language_border string
---@field language_left string
---@field language_right string
---@field above string
---@field below string
---@field inline boolean
---@field inline_left string
---@field inline_right string
---@field inline_pad integer
---@field priority integer
---@field highlight string
---@field highlight_info string
---@field highlight_language? string
---@field highlight_border false|string
---@field highlight_fallback string
---@field highlight_inline string
---@field highlight_inline_left? string
---@field highlight_inline_right? string
---@field style orgmd.code.Style

---@enum orgmd.code.Position
M.code.position = {
    left = 'left',
    right = 'right',
    center = 'center',
}

---@enum orgmd.code.Width
M.code.width = {
    full = 'full',
    block = 'block',
}

---@enum orgmd.code.Border
M.code.border = {
    hide = 'hide',
    thin = 'thin',
    thick = 'thick',
    none = 'none',
}

---@enum orgmd.code.Style
M.code.style = {
    full = 'full',
    normal = 'normal',
    language = 'language',
    none = 'none',
}

---@type orgmd.code.Config
M.code.default = {
    -- Turn on / off code block & inline code rendering.
    enabled = true,
    -- Additional modes to render code blocks.
    render_modes = false,
    -- Turn on / off sign column related rendering.
    sign = true,
    -- Whether to conceal nodes at the top and bottom of code blocks.
    conceal_delimiters = true,
    -- Turn on / off language heading related rendering.
    language = true,
    -- Determines where language icon is rendered.
    -- | center | center of code block |
    -- | right  | right of code block  |
    -- | left   | left of code block   |
    position = 'left',
    -- Whether to include the language icon above code blocks.
    language_icon = true,
    -- Whether to include the language name above code blocks.
    language_name = true,
    -- Whether to include the language info above code blocks.
    language_info = true,
    -- Amount of padding to add around the language.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    language_pad = 0,
    -- A list of language names for which rendering will be disabled.
    disable = {},
    -- A list of language names for which background highlighting will be disabled.
    -- Likely because that language has background highlights itself.
    -- Use a boolean to make behavior apply to all languages.
    -- Borders above & below blocks will continue to be rendered.
    disable_background = { 'diff' },
    -- Number of lines from start/end to skip rendering background.
    background_inset = 1,
    -- Width of the code block background.
    -- | block | width of the code block  |
    -- | full  | full width of the window |
    width = 'full',
    -- Amount of margin to add to the left of code blocks.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    -- Margin available space is computed after accounting for padding.
    left_margin = 0,
    -- Amount of padding to add to the left of code blocks.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    left_pad = 0,
    -- Amount of padding to add to the right of code blocks when width is 'block'.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    right_pad = 0,
    -- Minimum width to use for code blocks when width is 'block'.
    min_width = 0,
    -- Determines how the top / bottom of code block are rendered.
    -- | none  | do not render a border                               |
    -- | thick | use the same highlight as the code body              |
    -- | thin  | when lines are empty overlay the above & below icons |
    -- | hide  | conceal lines unless language name or icon is added  |
    border = 'hide',
    -- Used above code blocks to fill remaining space around language.
    language_border = '█',
    -- Added to the left of language.
    language_left = '',
    -- Added to the right of language.
    language_right = '',
    -- Used above code blocks for thin border.
    above = '▄',
    -- Used below code blocks for thin border.
    below = '▀',
    -- Turn on / off inline code related rendering.
    inline = true,
    -- Icon to add to the left of inline code.
    inline_left = '',
    -- Icon to add to the right of inline code.
    inline_right = '',
    -- Padding to add to the left & right of inline code.
    inline_pad = 0,
    -- Priority to assign to code background highlight.
    priority = 140,
    -- Highlight for code blocks.
    highlight = 'OrgmdCode',
    -- Highlight for code info section, after the language.
    highlight_info = 'OrgmdCodeInfo',
    -- Highlight for language, overrides icon provider value.
    highlight_language = nil,
    -- Highlight for border, use false to add no highlight.
    highlight_border = 'OrgmdCodeBorder',
    -- Highlight for language, used if icon provider does not have a value.
    highlight_fallback = 'OrgmdCodeFallback',
    -- Highlight for inline code.
    highlight_inline = 'OrgmdCodeInline',
    -- Highlight for inline code left icon, default to reverse of highlight_inline.
    highlight_inline_left = nil,
    -- Highlight for inline code right icon, default to reverse of highlight_inline.
    highlight_inline_right = nil,
    -- Determines how code blocks & inline code are rendered.
    -- | none     | { enabled = false }                           |
    -- | normal   | { language = false }                          |
    -- | language | { disable_background = true, inline = false } |
    -- | full     | uses all default values                       |
    style = 'full',
}

---@return orgmd.Schema
function M.code.schema()
    return M.base.schema({
        sign = { type = 'boolean' },
        conceal_delimiters = { type = 'boolean' },
        language = { type = 'boolean' },
        position = { enum = M.code.position },
        language_icon = { type = 'boolean' },
        language_name = { type = 'boolean' },
        language_info = { type = 'boolean' },
        language_pad = { type = 'number' },
        disable = { list = { type = 'string' } },
        disable_background = {
            union = { { list = { type = 'string' } }, { type = 'boolean' } },
        },
        background_inset = { type = 'number' },
        width = { enum = M.code.width },
        left_margin = { type = 'number' },
        left_pad = { type = 'number' },
        right_pad = { type = 'number' },
        min_width = { type = 'number' },
        border = { enum = M.code.border },
        language_border = { type = 'string' },
        language_left = { type = 'string' },
        language_right = { type = 'string' },
        above = { type = 'string' },
        below = { type = 'string' },
        inline = { type = 'boolean' },
        inline_left = { type = 'string' },
        inline_right = { type = 'string' },
        inline_pad = { type = 'number' },
        priority = { type = 'number' },
        highlight = { type = 'string' },
        highlight_info = { type = 'string' },
        highlight_language = { optional = true, type = 'string' },
        highlight_border = {
            union = { { enum = { false } }, { type = 'string' } },
        },
        highlight_fallback = { type = 'string' },
        highlight_inline = { type = 'string' },
        highlight_inline_left = { optional = true, type = 'string' },
        highlight_inline_right = { optional = true, type = 'string' },
        style = { enum = M.code.style },
    })
end

---@class orgmd.dash.Settings
M.dash = {}

---@class (exact) orgmd.dash.Config: orgmd.base.Config
---@field icon string
---@field width orgmd.dash.Width
---@field left_margin number
---@field priority? integer
---@field highlight string

---@class (exact) orgmd.dash.Context
---@field width integer

---@alias orgmd.dash.Width
---| 'full'
---| number
---| fun(ctx: orgmd.dash.Context): integer

---@type orgmd.dash.Config
M.dash.default = {
    -- Useful context to have when evaluating values.
    -- | width | width of the current window |

    -- Turn on / off thematic break rendering.
    enabled = true,
    -- Additional modes to render dash.
    render_modes = false,
    -- Replaces '---'|'***'|'___'|'* * *' of 'thematic_break'.
    -- The icon gets repeated across the window's width.
    icon = '─',
    -- Width of the generated line.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    -- Output is evaluated depending on the type.
    -- | function | `value(context)`    |
    -- | number   | `value`             |
    -- | full     | width of the window |
    width = 'full',
    -- Amount of margin to add to the left of dash.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    left_margin = 0,
    -- Priority to assign to dash.
    priority = nil,
    -- Highlight for the whole line generated from the icon.
    highlight = 'OrgmdDash',
}

---@return orgmd.Schema
function M.dash.schema()
    return M.base.schema({
        icon = { type = 'string' },
        width = {
            union = {
                { enum = { 'full' } },
                { type = 'number' },
                { type = 'function' },
            },
        },
        left_margin = { type = 'number' },
        priority = { optional = true, type = 'number' },
        highlight = { type = 'string' },
    })
end

---@class orgmd.document.Settings
M.document = {}

---@class (exact) orgmd.document.Config: orgmd.base.Config
---@field conceal orgmd.document.conceal.Config

---@class (exact) orgmd.document.conceal.Config
---@field char_patterns string[]
---@field line_patterns string[]

---@type orgmd.document.Config
M.document.default = {
    -- Turn on / off document rendering.
    enabled = true,
    -- Additional modes to render document.
    render_modes = false,
    -- Ability to conceal arbitrary ranges of text based on lua patterns, @see :h lua-patterns.
    -- Relies entirely on user to set patterns that handle their edge cases.
    conceal = {
        -- Matched ranges will be concealed using character level conceal.
        char_patterns = {},
        -- Matched ranges will be concealed using line level conceal.
        line_patterns = {},
    },
}

---@return orgmd.Schema
function M.document.schema()
    return M.base.schema({
        conceal = {
            record = {
                char_patterns = { list = { type = 'string' } },
                line_patterns = { list = { type = 'string' } },
            },
        },
    })
end

---@class orgmd.heading.Settings
M.heading = {}

---@class (exact) orgmd.heading.Config: orgmd.base.Config
---@field atx boolean
---@field setext boolean
---@field sign boolean
---@field icons orgmd.heading.String
---@field position orgmd.heading.Position
---@field signs string[]
---@field width orgmd.heading.Width|(orgmd.heading.Width)[]
---@field left_margin number|number[]
---@field left_pad number|number[]
---@field right_pad number|number[]
---@field min_width integer|integer[]
---@field border boolean|boolean[]
---@field border_virtual boolean
---@field border_prefix boolean
---@field above string
---@field below string
---@field show_underline boolean
---@field backgrounds string[]
---@field foregrounds string[]
---@field custom table<string, orgmd.heading.Custom>

---@class (exact) orgmd.heading.Context
---@field level integer
---@field sections integer[]

---@alias orgmd.heading.String
---| string[]
---| fun(ctx: orgmd.heading.Context): string?

---@enum orgmd.heading.Position
M.heading.position = {
    overlay = 'overlay',
    inline = 'inline',
    right = 'right',
    eol = 'eol',
}

---@enum orgmd.heading.Width
M.heading.width = {
    full = 'full',
    block = 'block',
}

---@class (exact) orgmd.heading.Custom
---@field pattern string
---@field icon? string
---@field background? string
---@field foreground? string

---@type orgmd.heading.Config
M.heading.default = {
    -- Useful context to have when evaluating values.
    -- | level    | the number of '#' in the heading marker         |
    -- | sections | for each level how deeply nested the heading is |

    -- Turn on / off heading icon & background rendering.
    enabled = true,
    -- Additional modes to render headings.
    render_modes = false,
    -- Turn on / off atx heading rendering.
    atx = true,
    -- Turn on / off setext heading rendering.
    setext = true,
    -- Turn on / off sign column related rendering.
    sign = true,
    -- Replaces '#+' of 'atx_h._marker'.
    -- Output is evaluated depending on the type.
    -- | function | `value(context)`              |
    -- | string[] | `cycle(value, context.level)` |
    icons = { '󰲡 ', '󰲣 ', '󰲥 ', '󰲧 ', '󰲩 ', '󰲫 ' },
    -- Determines how icons fill the available space.
    -- | eol     | '#'s are concealed and icon is placed at right most column   |
    -- | right   | '#'s are concealed and icon is appended to right side        |
    -- | inline  | '#'s are concealed and icon is inlined on left side          |
    -- | overlay | icon is left padded with spaces and overlayed hiding all '#' |
    position = 'overlay',
    -- Added to the sign column if enabled.
    -- Output is evaluated by `cycle(value, context.level)`.
    signs = { '󰫎 ' },
    -- Width of the heading background.
    -- | block | width of the heading text |
    -- | full  | full width of the window  |
    -- Can also be a list of the above values evaluated by `clamp(value, context.level)`.
    width = 'full',
    -- Amount of margin to add to the left of headings.
    -- Margin available space is computed after accounting for padding.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    -- Can also be a list of numbers evaluated by `clamp(value, context.level)`.
    left_margin = 0,
    -- Amount of padding to add to the left of headings.
    -- Output is evaluated using the same logic as 'left_margin'.
    left_pad = 0,
    -- Amount of padding to add to the right of headings when width is 'block'.
    -- Output is evaluated using the same logic as 'left_margin'.
    right_pad = 0,
    -- Minimum width to use for headings when width is 'block'.
    -- Can also be a list of integers evaluated by `clamp(value, context.level)`.
    min_width = 0,
    -- Determines if a border is added above and below headings.
    -- Can also be a list of booleans evaluated by `clamp(value, context.level)`.
    border = false,
    -- Always use virtual lines for heading borders instead of attempting to use empty lines.
    border_virtual = false,
    -- Highlight the start of the border using the foreground highlight.
    border_prefix = false,
    -- Used above heading for border.
    above = '▄',
    -- Used below heading for border.
    below = '▀',
    -- Show underline under setext headings.
    show_underline = false,
    -- Highlight for the heading icon and extends through the entire line.
    -- Output is evaluated by `clamp(value, context.level)`.
    backgrounds = {
        'OrgmdH1Bg',
        'OrgmdH2Bg',
        'OrgmdH3Bg',
        'OrgmdH4Bg',
        'OrgmdH5Bg',
        'OrgmdH6Bg',
    },
    -- Highlight for the heading and sign icons.
    -- Output is evaluated using the same logic as 'backgrounds'.
    foregrounds = {
        'OrgmdH1',
        'OrgmdH2',
        'OrgmdH3',
        'OrgmdH4',
        'OrgmdH5',
        'OrgmdH6',
    },
    -- Define custom heading patterns which allow you to override various properties based on
    -- the contents of a heading.
    -- The key is for healthcheck and to allow users to change its values, value type below.
    -- | pattern    | matched against the heading text @see :h lua-patterns |
    -- | icon       | optional override for the icon                        |
    -- | background | optional override for the background                  |
    -- | foreground | optional override for the foreground                  |
    custom = {},
}

---@return orgmd.Schema
function M.heading.schema()
    ---@type orgmd.Schema
    local width = { enum = M.heading.width }
    ---@type orgmd.Schema
    local custom = {
        record = {
            pattern = { type = 'string' },
            icon = { optional = true, type = 'string' },
            background = { optional = true, type = 'string' },
            foreground = { optional = true, type = 'string' },
        },
    }
    return M.base.schema({
        atx = { type = 'boolean' },
        setext = { type = 'boolean' },
        sign = { type = 'boolean' },
        icons = {
            union = { { list = { type = 'string' } }, { type = 'function' } },
        },
        position = { enum = M.heading.position },
        signs = { list = { type = 'string' } },
        width = {
            union = { { list = width }, width },
        },
        left_margin = {
            union = { { list = { type = 'number' } }, { type = 'number' } },
        },
        left_pad = {
            union = { { list = { type = 'number' } }, { type = 'number' } },
        },
        right_pad = {
            union = { { list = { type = 'number' } }, { type = 'number' } },
        },
        min_width = {
            union = { { list = { type = 'number' } }, { type = 'number' } },
        },
        border = {
            union = { { list = { type = 'boolean' } }, { type = 'boolean' } },
        },
        border_virtual = { type = 'boolean' },
        border_prefix = { type = 'boolean' },
        above = { type = 'string' },
        below = { type = 'string' },
        show_underline = { type = 'boolean' },
        backgrounds = { list = { type = 'string' } },
        foregrounds = { list = { type = 'string' } },
        custom = { map = { { type = 'string' }, custom } },
    })
end

---@class orgmd.html.Settings
M.html = {}

---@class (exact) orgmd.html.Config: orgmd.base.Config
---@field comment orgmd.html.comment.Config
---@field tag table<string, orgmd.html.Tag>

---@class (exact) orgmd.html.comment.Config
---@field conceal boolean
---@field text? orgmd.html.comment.String
---@field highlight string

---@class (exact) orgmd.html.comment.Context
---@field text string

---@alias orgmd.html.comment.String
---| string
---| fun(ctx: orgmd.html.comment.Context): string?

---@class (exact) orgmd.html.Tag
---@field icon? string
---@field highlight? string
---@field scope_highlight? string

---@type orgmd.html.Config
M.html.default = {
    -- Turn on / off all HTML rendering.
    enabled = true,
    -- Additional modes to render HTML.
    render_modes = false,
    comment = {
        -- Useful context to have when evaluating values.
        -- | text | text value of the comment node |

        -- Turn on / off HTML comment concealing.
        conceal = true,
        -- Text to inline before the concealed comment.
        -- Output is evaluated depending on the type.
        -- | function | `value(context)` |
        -- | string   | `value`          |
        -- | nil      | nothing          |
        text = nil,
        -- Highlight for the inlined text.
        highlight = 'OrgmdHtmlComment',
    },
    -- HTML tags whose start and end will be hidden and icon shown.
    -- The key is matched against the tag name, value type below.
    -- | icon            | optional icon inlined at start of tag           |
    -- | highlight       | optional highlight for the icon                 |
    -- | scope_highlight | optional highlight for item associated with tag |
    tag = {},
}

---@return orgmd.Schema
function M.html.schema()
    ---@type orgmd.Schema
    local tag = {
        record = {
            icon = { optional = true, type = 'string' },
            highlight = { optional = true, type = 'string' },
            scope_highlight = { optional = true, type = 'string' },
        },
    }
    return M.base.schema({
        comment = {
            record = {
                conceal = { type = 'boolean' },
                text = {
                    optional = true,
                    union = { { type = 'string' }, { type = 'function' } },
                },
                highlight = { type = 'string' },
            },
        },
        tag = { map = { { type = 'string' }, tag } },
    })
end

---@class orgmd.indent.Settings
M.indent = {}

---@class (exact) orgmd.indent.Config: orgmd.base.Config
---@field per_level integer
---@field skip_level integer
---@field skip_heading boolean
---@field icon string
---@field priority integer
---@field highlight string

---@type orgmd.indent.Config
M.indent.default = {
    -- Mimic org-indent-mode behavior by indenting everything under a heading based on the
    -- level of the heading. Indenting starts from level 2 headings onward by default.

    -- Turn on / off org-indent-mode.
    enabled = false,
    -- Additional modes to render indents.
    render_modes = false,
    -- Amount of additional padding added for each heading level.
    per_level = 2,
    -- Heading levels <= this value will not be indented.
    -- Use 0 to begin indenting from the very first level.
    skip_level = 1,
    -- Do not indent heading titles, only the body.
    skip_heading = false,
    -- Prefix added when indenting, one per level.
    icon = '▎',
    -- Priority to assign to extmarks.
    priority = 0,
    -- Applied to icon.
    highlight = 'OrgmdIndent',
}

---@return orgmd.Schema
function M.indent.schema()
    return M.base.schema({
        per_level = { type = 'number' },
        skip_level = { type = 'number' },
        skip_heading = { type = 'boolean' },
        icon = { type = 'string' },
        priority = { type = 'number' },
        highlight = { type = 'string' },
    })
end

---@class orgmd.injections.Settings
M.injections = {}

---@alias orgmd.injection.Configs table<string, orgmd.injection.Config>

---@class (exact) orgmd.injection.Config
---@field enabled boolean
---@field query string

---@type orgmd.injection.Configs
M.injections.default = {
    -- Out of the box language injections for known filetypes that allow markdown to be interpreted
    -- in specified locations, see :h treesitter-language-injections.
    -- Set enabled to false in order to disable.

    gitcommit = {
        enabled = true,
        query = [[
            ((message) @injection.content
                (#set! injection.combined)
                (#set! injection.include-children)
                (#set! injection.language "markdown"))
        ]],
    },
}

---@return orgmd.Schema
function M.injections.schema()
    ---@type orgmd.Schema
    local injection = {
        record = {
            enabled = { type = 'boolean' },
            query = { type = 'string' },
        },
    }
    ---@type orgmd.Schema
    return { map = { { type = 'string' }, injection } }
end

---@class orgmd.inline.highlight.Settings
M.inline_highlight = {}

---@class (exact) orgmd.inline.highlight.Config: orgmd.base.Config
---@field highlight string
---@field custom table<string, orgmd.inline.highlight.custom.Config>

---@class (exact) orgmd.inline.highlight.custom.Config
---@field prefix string
---@field highlight string

---@type orgmd.inline.highlight.Config
M.inline_highlight.default = {
    -- Mimics Obsidian inline highlights when content is surrounded by double equals.
    -- The equals on both ends are concealed and the inner content is highlighted.

    -- Turn on / off inline highlight rendering.
    enabled = true,
    -- Additional modes to render inline highlights.
    render_modes = false,
    -- Applies to background of surrounded text.
    highlight = 'OrgmdInlineHighlight',
    -- Define custom highlights based on text prefix.
    -- The key is for healthcheck and to allow users to change its values, value type below.
    -- | prefix    | matched against text body, @see :h vim.startswith() |
    -- | highlight | highlight for text body                             |
    custom = {},
}

---@return orgmd.Schema
function M.inline_highlight.schema()
    ---@type orgmd.Schema
    local custom = {
        record = {
            prefix = { type = 'string' },
            highlight = { type = 'string' },
        },
    }
    return M.base.schema({
        highlight = { type = 'string' },
        custom = { map = { { type = 'string' }, custom } },
    })
end

---@class orgmd.link.Settings
M.link = {}

---@class (exact) orgmd.link.Config: orgmd.base.Config
---@field footnote orgmd.link.footnote.Config
---@field image string
---@field image_custom boolean
---@field email string
---@field hyperlink string
---@field highlight string
---@field highlight_title string
---@field wiki orgmd.link.wiki.Config
---@field custom table<string, orgmd.link.custom.Config>

---@class (exact) orgmd.link.footnote.Context
---@field text string

---@class (exact) orgmd.link.footnote.Config
---@field enabled boolean
---@field icon string
---@field body fun(ctx: orgmd.link.footnote.Context): string?
---@field superscript boolean
---@field prefix string
---@field suffix string

---@class (exact) orgmd.link.wiki.Context
---@field buf integer
---@field row integer
---@field start_col integer
---@field end_col integer
---@field destination string
---@field alias? string

---@class (exact) orgmd.link.wiki.Config
---@field enabled boolean
---@field icon string
---@field conceal_destination boolean
---@field body fun(ctx: orgmd.link.wiki.Context): orgmd.mark.Text|string?
---@field highlight string
---@field scope_highlight? string

---@class (exact) orgmd.link.custom.Config
---@field icon string
---@field pattern string
---@field kind? orgmd.link.custom.Kind
---@field priority? integer
---@field highlight? string

---@enum orgmd.link.custom.Kind
M.link.kind = {
    pattern = 'pattern',
    prefix = 'prefix',
    suffix = 'suffix',
    url = 'url',
}

---@type orgmd.link.Config
M.link.default = {
    -- Turn on / off inline link icon rendering.
    enabled = true,
    -- Additional modes to render links.
    render_modes = false,
    -- How to handle footnote links, start with a '^'.
    footnote = {
        -- Turn on / off footnote rendering.
        enabled = true,
        -- Inlined with content.
        icon = '󰯔 ',
        -- Custom processing for footnote body to show.
        -- Runs before prefix / suffix are added and superscript processing.
        body = function(ctx)
            return ctx.text
        end,
        -- Replace value with superscript equivalent.
        superscript = true,
        -- Added before link content.
        prefix = '',
        -- Added after link content.
        suffix = '',
    },
    -- Inlined with 'image' elements.
    image = '󰥶 ',
    -- Check custom for 'image' elements.
    image_custom = true,
    -- Inlined with 'email_autolink' elements.
    email = '󰀓 ',
    -- Fallback icon for 'inline_link' and 'uri_autolink' elements.
    hyperlink = '󰌹 ',
    -- Applies to the inlined icon as a fallback.
    highlight = 'OrgmdLink',
    -- Applies to the link title.
    highlight_title = 'OrgmdLinkTitle',
    -- Applies to WikiLink elements.
    wiki = {
        -- Turn on / off WikiLink rendering.
        enabled = true,
        -- Inlined with content.
        icon = '󱗖 ',
        -- Hide destination if there is an alias.
        conceal_destination = true,
        -- Custom processing for WikiLink body to show.
        body = function()
            return nil
        end,
        -- Applies to the inlined icon.
        highlight = 'OrgmdWikiLink',
        -- Highlight for item associated with the WikiLink.
        scope_highlight = nil,
    },
    -- Define custom destination patterns so icons can quickly inform you of what a link
    -- contains. Applies to 'image', 'inline_link', 'uri_autolink', and WikiLink nodes.
    -- When multiple patterns match a link the one with the longer pattern is used.
    -- The key is for healthcheck and to allow users to change its values, value type below.
    -- | icon      | gets inlined before the link text                               |
    -- | pattern   | matched against the destination text                            |
    -- | kind      | optional determines how pattern is checked                      |
    -- |           | pattern | @see :h lua-patterns, is the default if not set       |
    -- |           | prefix  | @see :h vim.startswith()                              |
    -- |           | suffix  | @see :h vim.endswith()                                |
    -- |           | url     | similar to pattern with additional prefix checks      |
    -- | priority  | optional used when multiple match, uses pattern length if empty |
    -- | highlight | optional highlight for 'icon', uses fallback highlight if empty |
    -- stylua: ignore
    custom = {
        web = { icon = '󰖟 ', pattern = '^http' },
        apple = { icon = ' ', pattern = 'apple%.com', kind = 'url' },
        discord = { icon = '󰙯 ', pattern = 'discord%.com', kind = 'url' },
        github = { icon = '󰊤 ', pattern = 'github%.com', kind = 'url' },
        gitlab = { icon = '󰮠 ', pattern = 'gitlab%.com', kind = 'url' },
        google = { icon = '󰊭 ', pattern = 'google%.com', kind = 'url' },
        hackernews = { icon = ' ', pattern = 'ycombinator%.com', kind = 'url' },
        linkedin = { icon = '󰌻 ', pattern = 'linkedin%.com', kind = 'url' },
        microsoft = { icon = ' ', pattern = 'microsoft%.com', kind = 'url' },
        neovim = { icon = ' ', pattern = 'neovim%.io', kind = 'url' },
        reddit = { icon = '󰑍 ', pattern = 'reddit%.com', kind = 'url' },
        slack = { icon = '󰒱 ', pattern = 'slack%.com', kind = 'url' },
        stackoverflow = { icon = '󰓌 ', pattern = 'stackoverflow%.com', kind = 'url' },
        steam = { icon = ' ', pattern = 'steampowered%.com', kind = 'url' },
        twitter = { icon = ' ', pattern = 'twitter%.com', kind = 'url' },
        wikipedia = { icon = '󰖬 ', pattern = 'wikipedia%.org', kind = 'url' },
        x = { icon = ' ', pattern = 'x%.com', kind = 'url' },
        youtube = { icon = '󰗃 ', pattern = 'youtube[^.]*%.com', kind = 'url' },
        youtube_short = { icon = '󰗃 ', pattern = 'youtu%.be', kind = 'url' },
    },
}

---@return orgmd.Schema
function M.link.schema()
    ---@type orgmd.Schema
    local pattern = {
        record = {
            icon = { type = 'string' },
            pattern = { type = 'string' },
            kind = { optional = true, enum = M.link.kind },
            priority = { optional = true, type = 'number' },
            highlight = { optional = true, type = 'string' },
        },
    }
    return M.base.schema({
        footnote = {
            record = {
                enabled = { type = 'boolean' },
                icon = { type = 'string' },
                body = { type = 'function' },
                superscript = { type = 'boolean' },
                prefix = { type = 'string' },
                suffix = { type = 'string' },
            },
        },
        image = { type = 'string' },
        image_custom = { type = 'boolean' },
        email = { type = 'string' },
        hyperlink = { type = 'string' },
        highlight = { type = 'string' },
        highlight_title = { type = 'string' },
        wiki = {
            record = {
                enabled = { type = 'boolean' },
                icon = { type = 'string' },
                conceal_destination = { type = 'boolean' },
                body = { type = 'function' },
                highlight = { type = 'string' },
                scope_highlight = { optional = true, type = 'string' },
            },
        },
        custom = { map = { { type = 'string' }, pattern } },
    })
end

---@class orgmd.on.Settings
M.on = {}

---@class (exact) orgmd.on.Config
---@field attach fun(ctx: orgmd.on.attach.Context)
---@field initial fun(ctx: orgmd.on.render.Context)
---@field render fun(ctx: orgmd.on.render.Context)
---@field clear fun(ctx: orgmd.on.render.Context)

---@class (exact) orgmd.on.attach.Context
---@field buf integer

---@class (exact) orgmd.on.render.Context
---@field buf integer
---@field win integer

---@type orgmd.on.Config
M.on.default = {
    -- Called when plugin initially attaches to a buffer.
    attach = function() end,
    -- Called before adding marks to the buffer for the first time.
    initial = function() end,
    -- Called after plugin renders a buffer.
    render = function() end,
    -- Called after plugin clears a buffer.
    clear = function() end,
}

---@return orgmd.Schema
function M.on.schema()
    ---@type orgmd.Schema
    return {
        record = {
            attach = { type = 'function' },
            initial = { type = 'function' },
            render = { type = 'function' },
            clear = { type = 'function' },
        },
    }
end

---@class orgmd.overrides.Settings
M.overrides = {}

---@class (exact) orgmd.overrides.Config
---@field buflisted table<boolean, orgmd.partial.UserConfig>
---@field buftype table<string, orgmd.partial.UserConfig>
---@field filetype table<string, orgmd.partial.UserConfig>
---@field preview orgmd.partial.UserConfig

---@type orgmd.overrides.Config
M.overrides.default = {
    -- More granular configuration mechanism, allows different aspects of buffers to have their own
    -- behavior. Values default to the top level configuration if no override is provided. Supports
    -- the following fields:
    --   enabled, render_modes, debounce, anti_conceal, bullet, callout, checkbox, code, dash,
    --   document, heading, html, indent, inline_highlight, link, padding, paragraph,
    --   pipe_table, quote, sign, win_options, yaml

    -- Override for different buflisted values, @see :h 'buflisted'.
    buflisted = {},
    -- Override for different buftype values, @see :h 'buftype'.
    buftype = {
        nofile = {
            render_modes = true,
            sign = { enabled = false },
        },
    },
    -- Override for different filetype values, @see :h 'filetype'.
    filetype = {},
    -- Override for preview buffer.
    preview = {
        render_modes = true,
    },
}

---@return orgmd.Schema
function M.overrides.schema()
    local Config = require('orgmd.lib.config')
    ---@type orgmd.Schema
    return {
        record = {
            buflisted = { map = { { type = 'boolean' }, Config.schema({}) } },
            buftype = { map = { { type = 'string' }, Config.schema({}) } },
            filetype = { map = { { type = 'string' }, Config.schema({}) } },
            preview = Config.schema({}),
        },
    }
end

---@class orgmd.padding.Settings
M.padding = {}

---@class (exact) orgmd.padding.Config
---@field highlight string

---@type orgmd.padding.Config
M.padding.default = {
    -- Highlight to use when adding whitespace, should blend in with background.
    highlight = 'OrgmdPadding',
}

---@return orgmd.Schema
function M.padding.schema()
    ---@type orgmd.Schema
    return { record = { highlight = { type = 'string' } } }
end

---@class orgmd.paragraph.Settings
M.paragraph = {}

---@class (exact) orgmd.paragraph.Config: orgmd.base.Config
---@field left_margin orgmd.paragraph.Number
---@field indent orgmd.paragraph.Number
---@field min_width integer

---@class (exact) orgmd.paragraph.Context
---@field text string

---@alias orgmd.paragraph.Number
---| number
---| fun(ctx: orgmd.paragraph.Context): number

---@type orgmd.paragraph.Config
M.paragraph.default = {
    -- Useful context to have when evaluating values.
    -- | text | text value of the node |

    -- Turn on / off paragraph rendering.
    enabled = true,
    -- Additional modes to render paragraphs.
    render_modes = false,
    -- Amount of margin to add to the left of paragraphs.
    -- If a float < 1 is provided it is treated as a percentage of available window space.
    -- Output is evaluated depending on the type.
    -- | function | `value(context)` |
    -- | number   | `value`          |
    left_margin = 0,
    -- Amount of padding to add to the first line of each paragraph.
    -- Output is evaluated using the same logic as 'left_margin'.
    indent = 0,
    -- Minimum width to use for paragraphs.
    min_width = 0,
}

---@return orgmd.Schema
function M.paragraph.schema()
    return M.base.schema({
        left_margin = { union = { { type = 'number' }, { type = 'function' } } },
        indent = { union = { { type = 'number' }, { type = 'function' } } },
        min_width = { type = 'number' },
    })
end

---@class orgmd.patterns.Settings
M.patterns = {}

---@alias orgmd.pattern.Configs table<string, orgmd.pattern.Config>

---@class (exact) orgmd.pattern.Config
---@field disable boolean
---@field directives orgmd.directive.Config[]

---@class (exact) orgmd.directive.Config
---@field id integer
---@field name string

---@type orgmd.pattern.Configs
M.patterns.default = {
    -- Highlight patterns to disable for filetypes, i.e. lines concealed around code blocks

    markdown = {
        disable = true,
        directives = {
            { id = 17, name = 'conceal_lines' },
            { id = 18, name = 'conceal_lines' },
        },
    },
}

---@return orgmd.Schema
function M.patterns.schema()
    ---@type orgmd.Schema
    local directive = {
        record = {
            id = { type = 'number' },
            name = { type = 'string' },
        },
    }
    ---@type orgmd.Schema
    local pattern = {
        record = {
            disable = { type = 'boolean' },
            directives = { list = directive },
        },
    }
    ---@type orgmd.Schema
    return { map = { { type = 'string' }, pattern } }
end

---@class orgmd.pipe.table.Settings
M.pipe_table = {}

---@class (exact) orgmd.table.Config: orgmd.base.Config
---@field preset orgmd.table.Preset
---@field cell orgmd.table.Cell
---@field wrap boolean
---@field grid boolean
---@field cell_offset fun(ctx: orgmd.table.cell.Context): integer
---@field padding integer
---@field min_width integer
---@field border string[]
---@field border_enabled boolean
---@field border_priority? integer
---@field border_virtual boolean
---@field alignment_indicator string
---@field head string
---@field row string
---@field style orgmd.table.Style

---@class (exact) orgmd.table.cell.Context
---@field node TSNode

---@enum orgmd.table.Preset
M.pipe_table.preset = {
    none = 'none',
    round = 'round',
    double = 'double',
    heavy = 'heavy',
}

---@enum orgmd.table.Cell
M.pipe_table.cell = {
    trimmed = 'trimmed',
    padded = 'padded',
    raw = 'raw',
    overlay = 'overlay',
}

---@enum orgmd.table.Style
M.pipe_table.style = {
    full = 'full',
    normal = 'normal',
    none = 'none',
}

---@type orgmd.table.Config
M.pipe_table.default = {
    -- Turn on / off pipe table rendering.
    enabled = true,
    -- Additional modes to render pipe tables.
    render_modes = false,
    -- Pre configured settings largely for setting table border easier.
    -- | heavy  | use thicker border characters     |
    -- | double | use double line border characters |
    -- | round  | use round border corners          |
    -- | none   | does nothing                      |
    preset = 'none',
    -- Determines how individual cells of a table are rendered.
    -- | overlay | writes completely over the table, removing conceal behavior and highlights |
    -- | raw     | replaces only the '|' characters in each row, leaving the cells unmodified |
    -- | padded  | raw + cells are padded to maximum visual width for each column             |
    -- | trimmed | padded except empty space is subtracted from visual width calculation      |
    cell = 'padded',
    -- Fit wide tables to the current window by wrapping individual cells.
    wrap = true,
    -- Draw a horizontal line between every body row.
    grid = false,
    -- Adjust the computed width of table cells using custom logic.
    cell_offset = function()
        return 0
    end,
    -- Amount of space to put between cell contents and border.
    padding = 1,
    -- Minimum column width to use for padded or trimmed cell.
    min_width = 0,
    -- Characters used to replace table border.
    -- Correspond to top(3), delimiter(3), bottom(3), vertical, & horizontal.
    -- stylua: ignore
    border = {
        '┌', '┬', '┐',
        '├', '┼', '┤',
        '└', '┴', '┘',
        '│', '─',
    },
    -- Turn on / off top & bottom lines.
    border_enabled = true,
    -- Priority to assign to table border.
    border_priority = nil,
    -- Always use virtual lines for table borders instead of attempting to use empty lines.
    -- Will be automatically enabled if indentation module is enabled.
    border_virtual = false,
    -- Gets placed in delimiter row for each column, position is based on alignment.
    alignment_indicator = '━',
    -- Highlight for table heading, delimiter, and the line above.
    head = 'OrgmdTableHead',
    -- Highlight for everything else, main table rows and the line below.
    row = 'OrgmdTableRow',
    -- Determines how the table as a whole is rendered.
    -- | none   | { enabled = false }        |
    -- | normal | { border_enabled = false } |
    -- | full   | uses all default values    |
    style = 'full',
}

---@return orgmd.Schema
function M.pipe_table.schema()
    return M.base.schema({
        preset = { enum = M.pipe_table.preset },
        cell = { enum = M.pipe_table.cell },
        wrap = { type = 'boolean' },
        grid = { type = 'boolean' },
        cell_offset = { type = 'function' },
        padding = { type = 'number' },
        min_width = { type = 'number' },
        border = { list = { type = 'string' } },
        border_enabled = { type = 'boolean' },
        border_priority = { optional = true, type = 'number' },
        border_virtual = { type = 'boolean' },
        alignment_indicator = { type = 'string' },
        head = { type = 'string' },
        row = { type = 'string' },
        style = { enum = M.pipe_table.style },
    })
end

---@class orgmd.quote.Settings
M.quote = {}

---@class (exact) orgmd.quote.Config: orgmd.base.Config
---@field icon string|string[]
---@field repeat_linebreak boolean
---@field highlight string|string[]

---@type orgmd.quote.Config
M.quote.default = {
    -- Turn on / off block quote & callout rendering.
    enabled = true,
    -- Additional modes to render quotes.
    render_modes = false,
    -- Replaces '>' of 'block_quote'.
    icon = '▋',
    -- Whether to repeat icon on wrapped lines. Requires neovim >= 0.10. This will obscure text
    -- if incorrectly configured with :h 'showbreak', :h 'breakindent' and :h 'breakindentopt'.
    -- A combination of these that is likely to work follows.
    -- | showbreak      | '  ' (2 spaces)   |
    -- | breakindent    | true              |
    -- | breakindentopt | '' (empty string) |
    -- These are not validated by this plugin. If you want to avoid adding these to your main
    -- configuration then set them in win_options for this plugin.
    repeat_linebreak = false,
    -- Highlight for the quote icon.
    -- If a list is provided output is evaluated by `cycle(value, level)`.
    highlight = {
        'OrgmdQuote1',
        'OrgmdQuote2',
        'OrgmdQuote3',
        'OrgmdQuote4',
        'OrgmdQuote5',
        'OrgmdQuote6',
    },
}

---@return orgmd.Schema
function M.quote.schema()
    return M.base.schema({
        icon = {
            union = { { list = { type = 'string' } }, { type = 'string' } },
        },
        repeat_linebreak = { type = 'boolean' },
        highlight = {
            union = { { list = { type = 'string' } }, { type = 'string' } },
        },
    })
end

---@class orgmd.render.Settings
M.render = {}

---@class (exact) orgmd.render.Config
---@field diff boolean

---@type orgmd.render.Config
M.render.default = {
    -- Whether to render when window is in diff-mode.
    diff = false,
}

---@return orgmd.Schema
function M.render.schema()
    ---@type orgmd.Schema
    return {
        record = {
            diff = { type = 'boolean' },
        },
    }
end

---@class orgmd.sign.Settings
M.sign = {}

---@class (exact) orgmd.sign.Config
---@field enabled boolean
---@field priority? integer
---@field highlight string

---@type orgmd.sign.Config
M.sign.default = {
    -- Turn on / off sign rendering.
    enabled = true,
    -- Priority to assign to sign.
    priority = nil,
    -- Applies to background of sign text.
    highlight = 'OrgmdSign',
}

---@return orgmd.Schema
function M.sign.schema()
    ---@type orgmd.Schema
    return {
        record = {
            enabled = { type = 'boolean' },
            priority = { optional = true, type = 'number' },
            highlight = { type = 'string' },
        },
    }
end

---@class orgmd.win.options.Settings
M.win_options = {}

---@alias orgmd.window.Configs table<string, orgmd.window.Config>

---@class (exact) orgmd.window.Config
---@field default orgmd.option.Value
---@field rendered orgmd.option.Value

---@alias orgmd.option.Value number|integer|string|boolean

---@type orgmd.window.Configs
M.win_options.default = {
    -- Window options to use that change between rendered and raw view.

    -- @see :h 'conceallevel'
    conceallevel = {
        -- Used when not being rendered, get user setting.
        default = vim.o.conceallevel,
        -- Used when being rendered, concealed text is completely hidden.
        rendered = 3,
    },
    -- @see :h 'concealcursor'
    concealcursor = {
        -- Used when not being rendered, get user setting.
        default = vim.o.concealcursor,
        -- Used when being rendered, show concealed text in all modes.
        rendered = '',
    },
}

---@return orgmd.Schema
function M.win_options.schema()
    ---@type orgmd.Schema
    local value = {
        union = {
            { type = 'number' },
            { type = 'string' },
            { type = 'boolean' },
        },
    }
    ---@type orgmd.Schema
    local option = { record = { default = value, rendered = value } }
    ---@type orgmd.Schema
    return { map = { { type = 'string' }, option } }
end

---@class orgmd.fold.Settings
M.fold = {}

---@class (exact) orgmd.fold.Config
---@field enabled boolean
---@field initial orgmd.fold.GlobalState
---@field ellipsis string
---@field highlight string
---@field keymaps orgmd.fold.keymaps.Config

---@class (exact) orgmd.fold.keymaps.Config
---@field cycle string|false
---@field cycle_global string|false

---@type orgmd.fold.Config
M.fold.default = {
    -- Turn on / off Emacs org-mode 3-way headline cycling.
    enabled = true,
    -- Initial headline visibility when opening a markdown buffer.
    -- | show_all | expand everything                    |
    -- | overview | show only top-level headlines        |
    -- | contents | show all headlines, hide body text   |
    initial = 'show_all',
    -- Indicator appended inline to folded headings.
    ellipsis = ' …',
    -- Highlight for fold ellipsis indicator.
    highlight = 'OrgmdFoldEllipsis',
    -- Buffer-local normal-mode keymaps (set to false to disable).
    keymaps = {
        -- Local 3-way cycle: FOLDED -> CHILDREN -> SUBTREE.
        cycle = '<Tab>',
        -- Global 3-way cycle: OVERVIEW -> CONTENTS -> SHOW ALL.
        cycle_global = '<S-Tab>',
    },
}

---@return orgmd.Schema
function M.fold.schema()
    ---@type orgmd.Schema
    local keymap = { union = { { type = 'string' }, { enum = { false } } } }
    ---@type orgmd.Schema
    return {
        record = {
            enabled = { type = 'boolean' },
            initial = { enum = { 'show_all', 'overview', 'contents' } },
            ellipsis = { type = 'string' },
            highlight = { type = 'string' },
            keymaps = {
                record = {
                    cycle = keymap,
                    cycle_global = keymap,
                },
            },
        },
    }
end

---@class orgmd.link_open.Settings
M.link_open = {}

---@class (exact) orgmd.link_open.Config
---@field enabled boolean
---@field keymaps orgmd.link_open.keymaps.Config

---@class (exact) orgmd.link_open.keymaps.Config
---@field open string|false
---@field mouse string|false

---@type orgmd.link_open.Config
M.link_open.default = {
    -- Turn on / off opening links on click / keypress.
    enabled = true,
    -- Buffer-local normal-mode keymaps (set either to false to disable).
    keymaps = {
        open = '<CR>',
        mouse = '<LeftMouse>',
    },
}

---@return orgmd.Schema
function M.link_open.schema()
    ---@type orgmd.Schema
    local keymap = { union = { { type = 'string' }, { enum = { false } } } }
    ---@type orgmd.Schema
    return {
        record = {
            enabled = { type = 'boolean' },
            keymaps = {
                record = {
                    open = keymap,
                    mouse = keymap,
                },
            },
        },
    }
end

---@class orgmd.notes.Settings
M.notes = {}

---@class (exact) orgmd.notes.Config
---@field enabled boolean
---@field directory string
---@field picker orgmd.notes.PickerBackend
---@field filename string
---@field extensions string[]
---@field template string[]
---@field keymaps orgmd.notes.keymaps.Config

---@class (exact) orgmd.notes.keymaps.Config
---@field find string|false
---@field new string|false
---@field tags string|false
---@field search string|false
---@field tag_add string|false
---@field tag_remove string|false

---@type orgmd.notes.Config
M.notes.default = {
    -- Turn on / off note taking, tagging, and searching.
    enabled = true,
    -- Root directory for notes (supports ~ expansion).
    directory = '~/notes',
    -- Picker backend to use for finding notes, tags, and grep.
    -- | auto      | detect snacks, telescope, fzf-lua, mini.pick, or vim.ui.select |
    -- | snacks    | snacks.picker                                                  |
    -- | telescope | telescope.nvim                                                 |
    -- | fzf-lua   | fzf-lua                                                        |
    -- | mini.pick | mini.pick                                                      |
    -- | select    | builtin vim.ui.select                                          |
    picker = 'auto',
    -- Filename template for new notes.
    -- Placeholders: ${timestamp}, ${date}, ${slug}
    filename = '${timestamp}-${slug}.md',
    -- File extensions indexed as notes.
    extensions = { '.md' },
    -- Template lines for newly created notes.
    -- Placeholders: ${title}, ${date}, ${datetime}, ${timestamp}, ${slug}, ${tags}
    template = {
        '---',
        'title: ${title}',
        'date: ${date}',
        'tags: [${tags}]',
        '---',
        '',
        '# ${title}',
        '',
    },
    -- Normal-mode keymaps (set any to false to disable).
    -- find, new, tags, search are global; tag_add and tag_remove are buffer-local.
    keymaps = {
        find = '<leader>nf',
        new = '<leader>nn',
        tags = '<leader>nt',
        search = '<leader>ns',
        tag_add = '<leader>na',
        tag_remove = '<leader>nr',
    },
}

---@return orgmd.Schema
function M.notes.schema()
    ---@type orgmd.Schema
    local keymap = { union = { { type = 'string' }, { enum = { false } } } }
    ---@type orgmd.Schema
    return {
        record = {
            enabled = { type = 'boolean' },
            directory = { type = 'string' },
            picker = {
                enum = {
                    'auto',
                    'snacks',
                    'telescope',
                    'fzf-lua',
                    'mini.pick',
                    'select',
                },
            },
            filename = { type = 'string' },
            extensions = { list = { type = 'string' } },
            template = { list = { type = 'string' } },
            keymaps = {
                record = {
                    find = keymap,
                    new = keymap,
                    tags = keymap,
                    search = keymap,
                    tag_add = keymap,
                    tag_remove = keymap,
                },
            },
        },
    }
end

---@class orgmd.yaml.Settings
M.yaml = {}

---@class (exact) orgmd.yaml.Config: orgmd.base.Config

---@type orgmd.yaml.Config
M.yaml.default = {
    -- Turn on / off all yaml rendering.
    enabled = true,
    -- Additional modes to render yaml.
    render_modes = false,
}

---@return orgmd.Schema
function M.yaml.schema()
    return M.base.schema({})
end

return M
