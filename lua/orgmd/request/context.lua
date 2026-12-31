local str = require('orgmd.lib.str')

---@class orgmd.request.Context
---@field buf integer
---@field win integer
---@field config orgmd.buf.Config
---@field view orgmd.request.View
---@field callout orgmd.request.Callout
---@field checkbox orgmd.request.Checkbox
---@field conceal orgmd.request.Conceal
---@field highlights orgmd.request.Highlights
---@field inline orgmd.request.Inline
---@field latex orgmd.request.Latex
---@field used orgmd.request.Used
local Context = {}
Context.__index = Context

---@param buf integer
---@param win integer
---@param config orgmd.buf.Config
---@param view orgmd.request.View
---@return orgmd.request.Context
function Context.new(buf, win, config, view)
    local self = setmetatable({}, Context)
    self.buf = buf
    self.win = win
    self.config = config
    self.view = view
    self.callout = require('orgmd.request.callout').new()
    self.checkbox = require('orgmd.request.checkbox').new()
    self.conceal = require('orgmd.request.conceal').new(self)
    self.highlights =
        require('orgmd.request.highlights').new(buf, view)
    self.inline = require('orgmd.request.inline').new()
    self.latex = require('orgmd.request.latex').new()
    self.used = require('orgmd.request.used').new()
    return self
end

---@param body? orgmd.node.Body
---@return integer
function Context:width(body)
    if not body then
        return 0
    end
    return str.width(body.text)
        + self.inline:width(body)
        - self.conceal:get(body)
end

---@class orgmd.request.context.Manager
local M = {}

---@private
---@type table<integer, orgmd.request.Context>
M.cache = {}

---@param buf integer
---@param win integer
---@return boolean
function M.contains(buf, win)
    local context = M.cache[buf]
    return context and context.view:contains(win) or false
end

---@param buf integer
---@param win integer
---@param config orgmd.buf.Config
---@return orgmd.request.Context?
function M.new(buf, win, config)
    local view = require('orgmd.request.view').new(buf)
    local context = Context.new(buf, win, config, view)
    M.cache[buf] = context
    return context
end

---@param buf integer
---@return orgmd.request.Context
function M.get(buf)
    return assert(M.cache[buf], 'missing request context')
end

return M
