local Base = require('orgmd.render.base')
local Bullet = require('orgmd.render.markdown.bullet')
local Checkbox = require('orgmd.render.markdown.checkbox')

---@class orgmd.render.List: orgmd.Render
local Render = setmetatable({}, Base)
Render.__index = Render

---@protected
---@return boolean
function Render:setup()
    return true
end

---@protected
function Render:run()
    if not Checkbox:execute(self.context, self.marks, self.node) then
        Bullet:execute(self.context, self.marks, self.node)
    end
end

return Render
