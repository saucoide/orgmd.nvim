---@class orgmd.render.Context
---@field buf integer
---@field win? integer|integer[]
---@field event? string
---@field force? boolean
---@field config? orgmd.partial.UserConfig

---@class orgmd.Api
local M = {}

---@param ctx orgmd.render.Context
function M.render(ctx)
    local env = require('orgmd.lib.env')
    local list = require('orgmd.lib.list')
    local state = require('orgmd.state')
    local ui = require('orgmd.core.ui')

    local buf = ctx.buf
    local wins = list.ensure(ctx.win or env.buf.wins(buf))
    local event = ctx.event or 'Api'
    local force = ctx.force ~= false

    state.get(buf, ctx.config)
    state.attach()

    for _, win in ipairs(wins) do
        ui.update(buf, win, event, force)
    end
end

---@param buf? integer
---@return boolean
function M.get(buf)
    local state = require('orgmd.state')

    if buf then
        local config = state.get_config(buf)
        return config and config.enabled or false
    else
        return state.enabled
    end
end

---@param enable? boolean
function M.set(enable)
    require('orgmd.core.manager').set(enable)
end

---@param enable? boolean
function M.set_buf(enable)
    require('orgmd.core.manager').set_buf(nil, enable)
end

function M.enable()
    M.set(true)
end

function M.buf_enable()
    M.set_buf(true)
end

function M.disable()
    M.set(false)
end

function M.buf_disable()
    M.set_buf(false)
end

function M.toggle()
    M.set()
end

function M.buf_toggle()
    M.set_buf()
end

function M.preview()
    require('orgmd.core.preview').open()
end

function M.log()
    require('orgmd.core.log').open()
end

function M.expand()
    require('orgmd.state').modify_anti_conceal(1)
    M.enable()
end

function M.contract()
    require('orgmd.state').modify_anti_conceal(-1)
    M.enable()
end

function M.debug()
    require('orgmd.debug.marks').show()
end

function M.config()
    local difference = require('orgmd.state').difference()
    if not difference then
        -- selene: allow(deprecated)
        vim.print('default configuration')
    else
        -- selene: allow(deprecated)
        vim.print(difference)
    end
end

function M.fold_cycle()
    require('orgmd.core.fold').cycle()
end

function M.fold_global()
    require('orgmd.core.fold').cycle_global()
end

function M.fold_overview()
    require('orgmd.core.fold').overview()
end

function M.fold_contents()
    require('orgmd.core.fold').contents()
end

function M.fold_show_all()
    require('orgmd.core.fold').show_all()
end

function M.link_open()
    require('orgmd.core.link').open()
end

function M.note_find()
    require('orgmd.notes').find()
end

---@param title? string
---@param tags? string[]
function M.note_new(title, tags)
    require('orgmd.notes').new(title, tags)
end

---@param tag? string
function M.note_tags(tag)
    require('orgmd.notes').tags(tag)
end

---@param tag? string
function M.note_tag_add(tag)
    require('orgmd.notes').tag_add(tag)
end

---@param tag? string
function M.note_tag_remove(tag)
    require('orgmd.notes').tag_remove(tag)
end

function M.note_search()
    require('orgmd.notes').search()
end

return M
