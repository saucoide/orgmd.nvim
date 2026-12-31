---@class orgmd.request.callout.Value
---@field node orgmd.Node
---@field config orgmd.callout.Config

---@class orgmd.request.Callout
---@field private values table<integer, orgmd.request.callout.Value>
local Callout = {}
Callout.__index = Callout

---@return orgmd.request.Callout
function Callout.new()
    local self = setmetatable({}, Callout)
    self.values = {}
    return self
end

---@param node orgmd.Node
---@param config orgmd.callout.Config
function Callout:set(node, config)
    self.values[node.start_row] = { node = node, config = config }
end

---@param node orgmd.Node
---@return orgmd.request.callout.Value?
function Callout:get(node)
    return self.values[node.start_row]
end

return Callout
