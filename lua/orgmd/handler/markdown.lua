local Context = require('orgmd.request.context')
local Marks = require('orgmd.lib.marks')
local ts = require('orgmd.core.ts')

---@class orgmd.handler.Markdown: orgmd.Handler
local M = {}

---@param ctx orgmd.handler.Context
---@return orgmd.Mark[]
function M.parse(ctx)
    -- stylua: ignore
    local query = ts.parse('markdown', [[
        (fenced_code_block) @code

        [
            (thematic_break)
            (minus_metadata)
            (plus_metadata)
        ] @dash

        (document) @document

        (link_reference_definition (link_label) @footnote)

        [
            (atx_heading)
            (setext_heading)
        ] @heading

        (list_item) @list

        (section (paragraph) @paragraph)

        (block_quote) @quote

        (section) @section

        (pipe_table) @table
    ]])
    ---@type table<string, orgmd.Render>
    local renders = {
        code = require('orgmd.render.markdown.code'),
        dash = require('orgmd.render.markdown.dash'),
        document = require('orgmd.render.markdown.document'),
        footnote = require('orgmd.render.common.footnote'),
        heading = require('orgmd.render.markdown.heading'),
        list = require('orgmd.render.markdown.list'),
        paragraph = require('orgmd.render.markdown.paragraph'),
        quote = require('orgmd.render.markdown.quote'),
        section = require('orgmd.render.markdown.section'),
        table = require('orgmd.render.markdown.table'),
    }
    local context = Context.get(ctx.buf)
    local marks = Marks.new(context, false)
    context.view:nodes(ctx.root, query, function(capture, node)
        local render = renders[capture]
        assert(render, ('unhandled markdown capture: %s'):format(capture))
        render:execute(context, marks, node)
    end)
    return marks:get()
end

return M
