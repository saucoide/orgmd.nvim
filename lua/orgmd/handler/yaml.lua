local Context = require('orgmd.request.context')
local Marks = require('orgmd.lib.marks')
local ts = require('orgmd.core.ts')

---@class orgmd.handler.Yaml: orgmd.Handler
local M = {}

---@param ctx orgmd.handler.Context
---@return orgmd.Mark[]
function M.parse(ctx)
    -- stylua: ignore
    local query = ts.parse('yaml', [[
        (block_sequence_item) @bullet

        ((double_quote_scalar) @link
            (#lua-match? @link "^\"%[%[.+%]%]\"$"))
    ]])
    ---@type table<string, orgmd.Render>
    local renders = {
        bullet = require('orgmd.render.yaml.bullet'),
        link = require('orgmd.render.common.wiki'),
    }
    local context = Context.get(ctx.buf)
    if not context.config.yaml.enabled then
        return {}
    end
    local marks = Marks.new(context, true)
    context.view:nodes(ctx.root, query, function(capture, node)
        local render = renders[capture]
        assert(render, ('unhandled yaml capture: %s'):format(capture))
        render:execute(context, marks, node)
    end)
    return marks:get()
end

return M
