---@class orgmd.request.Latex
---@field private nodes orgmd.Node[]
local Latex = {}
Latex.__index = Latex

---@return orgmd.request.Latex
function Latex.new()
    local self = setmetatable({}, Latex)
    self.nodes = {}
    return self
end

---@param node orgmd.Node
function Latex:add(node)
    self.nodes[#self.nodes + 1] = node
end

---@return orgmd.Node[]
function Latex:get()
    return self.nodes
end

return Latex
