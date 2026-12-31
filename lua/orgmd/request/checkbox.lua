---@class orgmd.request.checkbox.Value
---@field node orgmd.Node
---@field config orgmd.checkbox.component.Config

---@class orgmd.request.Checkbox
---@field private values table<integer, orgmd.request.checkbox.Value>
local Checkbox = {}
Checkbox.__index = Checkbox

---@return orgmd.request.Checkbox
function Checkbox.new()
    local self = setmetatable({}, Checkbox)
    self.values = {}
    return self
end

---@param node orgmd.Node
---@param config orgmd.checkbox.custom.Config
function Checkbox:set(node, config)
    self.values[node.start_row] = {
        node = node,
        config = {
            icon = config.rendered,
            highlight = config.highlight,
            scope_highlight = config.scope_highlight,
        },
    }
end

---@param node orgmd.Node
---@return orgmd.request.checkbox.Value?
function Checkbox:get(node)
    return self.values[node.start_row]
end

return Checkbox
