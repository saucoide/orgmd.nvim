local env = require('orgmd.lib.env')

---@class orgmd.resolved.Config
---@field private modes orgmd.Modes
---@field private callouts table<string, orgmd.callout.Config>
---@field private checkboxes table<string, orgmd.checkbox.custom.Config>
local Resolved = {}
Resolved.__index = Resolved

---@param config orgmd.partial.Config
---@return orgmd.resolved.Config
function Resolved.new(config)
    local self = setmetatable({}, Resolved)
    -- super set of render modes across top level and individual components
    self.modes = config.render_modes
    local components = config ---@type table<string, orgmd.base.Config>
    for _, component in pairs(components) do
        if type(component) == 'table' then
            self.modes = env.mode.join(self.modes, component.render_modes)
        end
    end
    self.callouts = Resolved.normalize(config.callout)
    self.checkboxes = Resolved.normalize(config.checkbox.custom)
    return self
end

---@private
---@generic T: orgmd.raw.Config
---@param configs table<string, T>
---@return table<string, T>
function Resolved.normalize(configs)
    local result = {} ---@type table<string, any>
    for _, config in pairs(configs) do
        result[config.raw:lower()] = config
    end
    return result
end

---@param mode string
---@return boolean
function Resolved:render(mode)
    return env.mode.is(mode, self.modes)
end

---@param node orgmd.Node
---@return orgmd.callout.Config?
function Resolved:callout(node)
    return self.callouts[node.text:lower()]
end

---@param node orgmd.Node
---@return orgmd.checkbox.custom.Config?
function Resolved:checkbox(node)
    return self.checkboxes[node.text:lower()]
end

return Resolved
