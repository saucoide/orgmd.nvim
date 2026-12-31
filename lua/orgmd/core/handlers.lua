local iter = require('orgmd.lib.iter')
local log = require('orgmd.core.log')
local state = require('orgmd.state')

---@class (exact) orgmd.Handler
---@field parse fun(ctx: orgmd.handler.Context): orgmd.Mark[]

---@class (exact) orgmd.handler.Context
---@field buf integer
---@field root TSNode
---@field last boolean

---@class orgmd.Handlers
local M = {}

---@private
---@type table<string, orgmd.Handler>
M.builtin = {
    html = require('orgmd.handler.html'),
    markdown = require('orgmd.handler.markdown'),
    markdown_inline = require('orgmd.handler.markdown_inline'),
    yaml = require('orgmd.handler.yaml'),
}

---@param context orgmd.request.Context
---@param parser vim.treesitter.LanguageTree
---@return orgmd.Mark[]
function M.run(context, parser)
    local language_roots = {} ---@type table<string, TSNode[]>
    parser:for_each_tree(function(tree, language_tree)
        local root = tree:root()
        local language = language_tree:lang()
        if
            M.builtin[language]
            and (state.nested or M.level(language_tree) == 1)
            and context.view:overlaps(root)
        then
            local roots = language_roots[language]
            if not roots then
                roots = {}
                language_roots[language] = roots
            end
            roots[#roots + 1] = root
        end
    end)

    -- languages that run later will have more complete state
    local languages = vim.tbl_keys(language_roots) ---@type string[]
    local order = { markdown = 100 } ---@type table<string, integer>
    iter.list.sort(languages, function(language)
        return order[language] or 0
    end)

    local marks = {} ---@type orgmd.Mark[]
    for _, language in ipairs(languages) do
        local roots = language_roots[language]
        for i, root in ipairs(roots) do
            M.tree(marks, language, {
                buf = context.buf,
                root = root,
                last = i == #roots,
            })
        end
    end
    return marks
end

---@private
---@param tree? vim.treesitter.LanguageTree
---@return integer
function M.level(tree)
    local result = 0
    while tree do
        if tree:lang() == 'markdown' then
            result = result + 1
        end
        tree = tree:parent()
    end
    return result
end

---@private
---@param marks orgmd.Mark[]
---@param language string
---@param ctx orgmd.handler.Context
function M.tree(marks, language, ctx)
    log.buf('trace', 'Language', ctx.buf, language)
    local builtin = M.builtin[language]
    if builtin then
        log.buf('trace', 'Handler', ctx.buf, 'builtin')
        vim.list_extend(marks, builtin.parse(ctx))
    end
end

return M
