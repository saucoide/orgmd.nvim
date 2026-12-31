---@meta

---@class (exact) orgmd.UserConfig: orgmd.partial.UserConfig, orgmd.state.UserConfig
---@field overrides? orgmd.overrides.UserConfig

---@class (exact) orgmd.partial.UserConfig: orgmd.base.UserConfig
---@field debounce? integer
---@field anti_conceal? orgmd.anti.conceal.UserConfig
---@field bullet? orgmd.bullet.UserConfig
---@field callout? orgmd.callout.UserConfigs
---@field checkbox? orgmd.checkbox.UserConfig
---@field code? orgmd.code.UserConfig
---@field dash? orgmd.dash.UserConfig
---@field document? orgmd.document.UserConfig
---@field heading? orgmd.heading.UserConfig
---@field html? orgmd.html.UserConfig
---@field indent? orgmd.indent.UserConfig
---@field inline_highlight? orgmd.inline.highlight.UserConfig
---@field link? orgmd.link.UserConfig
---@field padding? orgmd.padding.UserConfig
---@field paragraph? orgmd.paragraph.UserConfig
---@field pipe_table? orgmd.table.UserConfig
---@field quote? orgmd.quote.UserConfig
---@field render? orgmd.render.UserConfig
---@field sign? orgmd.sign.UserConfig
---@field win_options? orgmd.window.UserConfigs
---@field yaml? orgmd.yaml.UserConfig

---@class (exact) orgmd.state.UserConfig
---@field log_level? orgmd.log.Level
---@field log_runtime? boolean
---@field file_types? string[]
---@field max_file_size? number
---@field ignore? fun(buf: integer): boolean
---@field nested? boolean
---@field change_events? string[]
---@field restart_highlighter? boolean
---@field injections? orgmd.injection.UserConfigs
---@field patterns? orgmd.pattern.UserConfigs
---@field on? orgmd.on.UserConfig
---@field fold? orgmd.fold.UserConfig
---@field link_open? orgmd.link_open.UserConfig
---@field notes? orgmd.notes.UserConfig

---@class (exact) orgmd.anti.conceal.UserConfig
---@field enabled? boolean
---@field disabled_modes? orgmd.Modes
---@field above? integer
---@field below? integer
---@field ignore? orgmd.conceal.Ignore

---@class (exact) orgmd.base.UserConfig
---@field enabled? boolean
---@field render_modes? orgmd.Modes

---@class (exact) orgmd.bullet.UserConfig: orgmd.base.UserConfig
---@field icons? orgmd.bullet.String
---@field ordered_icons? orgmd.bullet.String
---@field left_pad? orgmd.bullet.Integer
---@field right_pad? orgmd.bullet.Integer
---@field highlight? orgmd.bullet.String
---@field scope_highlight? orgmd.bullet.String
---@field scope_priority? integer

---@class (exact) orgmd.raw.UserConfig
---@field raw? string

---@alias orgmd.callout.UserConfigs table<string, orgmd.callout.UserConfig>

---@class (exact) orgmd.callout.UserConfig: orgmd.raw.UserConfig
---@field rendered? string
---@field highlight? string
---@field quote_icon? string
---@field category? string

---@class (exact) orgmd.checkbox.UserConfig: orgmd.base.UserConfig
---@field bullet? boolean
---@field left_pad? number
---@field right_pad? integer
---@field unchecked? orgmd.checkbox.component.UserConfig
---@field checked? orgmd.checkbox.component.UserConfig
---@field custom? table<string, orgmd.checkbox.custom.UserConfig>
---@field scope_priority? integer

---@class (exact) orgmd.checkbox.component.UserConfig
---@field icon? string
---@field highlight? string
---@field scope_highlight? string

---@class (exact) orgmd.checkbox.custom.UserConfig: orgmd.raw.UserConfig
---@field rendered? string
---@field highlight? string
---@field scope_highlight? string

---@class (exact) orgmd.code.UserConfig: orgmd.base.UserConfig
---@field sign? boolean
---@field conceal_delimiters? boolean
---@field language? boolean
---@field position? orgmd.code.Position
---@field language_icon? boolean
---@field language_name? boolean
---@field language_info? boolean
---@field language_pad? number
---@field disable? string[]
---@field disable_background? boolean|string[]
---@field background_inset? integer
---@field width? orgmd.code.Width
---@field left_margin? number
---@field left_pad? number
---@field right_pad? number
---@field min_width? integer
---@field border? orgmd.code.Border
---@field language_border? string
---@field language_left? string
---@field language_right? string
---@field above? string
---@field below? string
---@field inline? boolean
---@field inline_left? string
---@field inline_right? string
---@field inline_pad? integer
---@field priority? integer
---@field highlight? string
---@field highlight_info? string
---@field highlight_language? string
---@field highlight_border? false|string
---@field highlight_fallback? string
---@field highlight_inline? string
---@field highlight_inline_left? string
---@field highlight_inline_right? string
---@field style? orgmd.code.Style

---@class (exact) orgmd.dash.UserConfig: orgmd.base.UserConfig
---@field icon? string
---@field width? orgmd.dash.Width
---@field left_margin? number
---@field priority? integer
---@field highlight? string

---@class (exact) orgmd.document.UserConfig: orgmd.base.UserConfig
---@field conceal? orgmd.document.conceal.UserConfig

---@class (exact) orgmd.document.conceal.UserConfig
---@field char_patterns? string[]
---@field line_patterns? string[]

---@class (exact) orgmd.heading.UserConfig: orgmd.base.UserConfig
---@field atx? boolean
---@field setext? boolean
---@field sign? boolean
---@field icons? orgmd.heading.String
---@field position? orgmd.heading.Position
---@field signs? string[]
---@field width? orgmd.heading.Width|(orgmd.heading.Width)[]
---@field left_margin? number|number[]
---@field left_pad? number|number[]
---@field right_pad? number|number[]
---@field min_width? integer|integer[]
---@field border? boolean|boolean[]
---@field border_virtual? boolean
---@field border_prefix? boolean
---@field above? string
---@field below? string
---@field show_underline? boolean
---@field backgrounds? string[]
---@field foregrounds? string[]
---@field custom? table<string, orgmd.heading.Custom>

---@class (exact) orgmd.html.UserConfig: orgmd.base.UserConfig
---@field comment? orgmd.html.comment.UserConfig
---@field tag? table<string, orgmd.html.Tag>

---@class (exact) orgmd.html.comment.UserConfig
---@field conceal? boolean
---@field text? orgmd.html.comment.String
---@field highlight? string

---@class (exact) orgmd.indent.UserConfig: orgmd.base.UserConfig
---@field per_level? integer
---@field skip_level? integer
---@field skip_heading? boolean
---@field icon? string
---@field priority? integer
---@field highlight? string

---@alias orgmd.injection.UserConfigs table<string, orgmd.injection.UserConfig>

---@class (exact) orgmd.injection.UserConfig
---@field enabled? boolean
---@field query? string

---@class (exact) orgmd.inline.highlight.UserConfig: orgmd.base.UserConfig
---@field highlight? string
---@field custom? table<string, orgmd.inline.highlight.custom.UserConfig>

---@class (exact) orgmd.inline.highlight.custom.UserConfig
---@field prefix? string
---@field highlight? string

---@class (exact) orgmd.link.UserConfig: orgmd.base.UserConfig
---@field footnote? orgmd.link.footnote.UserConfig
---@field image? string
---@field image_custom? boolean
---@field email? string
---@field hyperlink? string
---@field highlight? string
---@field highlight_title? string
---@field wiki? orgmd.link.wiki.UserConfig
---@field custom? table<string, orgmd.link.custom.UserConfig>

---@class (exact) orgmd.link.footnote.UserConfig
---@field enabled? boolean
---@field icon? string
---@field body? fun(ctx: orgmd.link.footnote.Context): string?
---@field superscript? boolean
---@field prefix? string
---@field suffix? string

---@class (exact) orgmd.link.wiki.UserConfig
---@field enabled? boolean
---@field icon? string
---@field conceal_destination? boolean
---@field body? fun(ctx: orgmd.link.wiki.Context): orgmd.mark.Text|string?
---@field highlight? string
---@field scope_highlight? string

---@class (exact) orgmd.link.custom.UserConfig
---@field icon? string
---@field pattern? string
---@field kind? orgmd.link.custom.Kind
---@field priority? integer
---@field highlight? string

---@class (exact) orgmd.on.UserConfig
---@field attach? fun(ctx: orgmd.on.attach.Context)
---@field initial? fun(ctx: orgmd.on.render.Context)
---@field render? fun(ctx: orgmd.on.render.Context)
---@field clear? fun(ctx: orgmd.on.render.Context)

---@class (exact) orgmd.overrides.UserConfig
---@field buflisted? table<boolean, orgmd.partial.UserConfig>
---@field buftype? table<string, orgmd.partial.UserConfig>
---@field filetype? table<string, orgmd.partial.UserConfig>
---@field preview? orgmd.partial.UserConfig

---@class (exact) orgmd.padding.UserConfig
---@field highlight? string

---@class (exact) orgmd.paragraph.UserConfig: orgmd.base.UserConfig
---@field left_margin? orgmd.paragraph.Number
---@field indent? orgmd.paragraph.Number
---@field min_width? integer

---@alias orgmd.pattern.UserConfigs table<string, orgmd.pattern.UserConfig>

---@class (exact) orgmd.pattern.UserConfig
---@field disable? boolean
---@field directives? orgmd.directive.UserConfig[]

---@class (exact) orgmd.directive.UserConfig
---@field id? integer
---@field name? string

---@class (exact) orgmd.table.UserConfig: orgmd.base.UserConfig
---@field preset? orgmd.table.Preset
---@field cell? orgmd.table.Cell
---@field wrap? boolean
---@field grid? boolean
---@field cell_offset? fun(ctx: orgmd.table.cell.Context): integer
---@field padding? integer
---@field min_width? integer
---@field border? string[]
---@field border_enabled? boolean
---@field border_priority? integer
---@field border_virtual? boolean
---@field alignment_indicator? string
---@field head? string
---@field row? string
---@field style? orgmd.table.Style

---@class (exact) orgmd.quote.UserConfig: orgmd.base.UserConfig
---@field icon? string|string[]
---@field repeat_linebreak? boolean
---@field highlight? string|string[]

---@class (exact) orgmd.render.UserConfig
---@field diff? boolean

---@class (exact) orgmd.sign.UserConfig
---@field enabled? boolean
---@field priority? integer
---@field highlight? string

---@alias orgmd.window.UserConfigs table<string, orgmd.window.UserConfig>

---@class (exact) orgmd.window.UserConfig
---@field default? orgmd.option.Value
---@field rendered? orgmd.option.Value

---@class (exact) orgmd.fold.UserConfig
---@field enabled? boolean
---@field initial? orgmd.fold.GlobalState
---@field ellipsis? string
---@field highlight? string
---@field keymaps? orgmd.fold.keymaps.UserConfig

---@class (exact) orgmd.fold.keymaps.UserConfig
---@field cycle? string|false
---@field cycle_global? string|false

---@class (exact) orgmd.link_open.UserConfig
---@field enabled? boolean
---@field keymaps? orgmd.link_open.keymaps.UserConfig

---@class (exact) orgmd.link_open.keymaps.UserConfig
---@field open? string|false
---@field mouse? string|false

---@class (exact) orgmd.notes.UserConfig
---@field enabled? boolean
---@field directory? string
---@field picker? orgmd.notes.PickerBackend
---@field filename? string
---@field extensions? string[]
---@field template? string[]
---@field keymaps? orgmd.notes.keymaps.UserConfig

---@class (exact) orgmd.notes.keymaps.UserConfig
---@field find? string|false
---@field new? string|false
---@field tags? string|false
---@field search? string|false
---@field tag_add? string|false
---@field tag_remove? string|false

---@class (exact) orgmd.yaml.UserConfig: orgmd.base.UserConfig
