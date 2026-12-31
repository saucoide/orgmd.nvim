local Indent = require('orgmd.lib.indent')
local colors = require('orgmd.core.colors')

---@class orgmd.Render
---@field protected context orgmd.request.Context
---@field protected marks orgmd.Marks
---@field protected node orgmd.Node
local Base = {}
Base.__index = Base

---@param context orgmd.request.Context
---@param marks orgmd.Marks
---@param node orgmd.Node
---@return boolean
function Base:execute(context, marks, node)
    local instance = setmetatable({}, self)
    instance.context = context
    instance.marks = marks
    instance.node = node
    if instance:setup() then
        instance:run()
        return true
    else
        return false
    end
end

---@protected
---@return boolean
function Base:setup()
    error('unimplemented', 2)
end

---@protected
function Base:run()
    error('unimplemented', 2)
end

---@protected
---@return orgmd.Line
function Base:line()
    return self.context.config:line()
end

---@protected
---@return orgmd.Indent
function Base:indent()
    return Indent.new(self.context, self.node)
end

---@protected
---@param config orgmd.base.Config
---@param enabled boolean
---@param text? string
---@param highlight? string
function Base:sign(config, enabled, text, highlight)
    local sign = self.context.config.sign
    if not enabled or not text or not sign.enabled then
        return
    end
    local sign_highlight = sign.highlight
    if highlight then
        sign_highlight = colors.combine(highlight, sign_highlight)
    end
    self.marks:start(config, 'sign', self.node, {
        priority = sign.priority,
        sign_text = text,
        sign_hl_group = sign_highlight,
    })
end

return Base
