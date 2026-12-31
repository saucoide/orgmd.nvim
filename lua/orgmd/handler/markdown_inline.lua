local Context = require('orgmd.request.context')
local Marks = require('orgmd.lib.marks')
local ts = require('orgmd.core.ts')

---@class orgmd.handler.MarkdownInline: orgmd.Handler
local M = {}

---@param ctx orgmd.handler.Context
---@return orgmd.Mark[]
function M.parse(ctx)
    -- stylua: ignore
    local query = ts.parse('markdown_inline', [[
        (code_span) @code

        ((inline) @highlight
            (#lua-match? @highlight "==[^=]+=="))

        [
            (email_autolink)
            (full_reference_link)
            (image)
            (inline_link)
            (uri_autolink)
        ] @link

        (shortcut_link) @shortcut
    ]])
    ---@type table<string, orgmd.Render>
    local renders = {
        code = require('orgmd.render.inline.code'),
        highlight = require('orgmd.render.inline.highlight'),
        link = require('orgmd.render.inline.link'),
        shortcut = require('orgmd.render.inline.shortcut'),
    }
    local context = Context.get(ctx.buf)
    local marks = Marks.new(context, true)
    context.view:nodes(ctx.root, query, function(capture, node)
        local render = renders[capture]
        assert(render, ('unhandled inline capture: %s'):format(capture))
        render:execute(context, marks, node)
    end)
    return marks:get()
end

return M
