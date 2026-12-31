local env = require('orgmd.lib.env')
local state = require('orgmd.state')
local ui = require('orgmd.core.ui')

---@alias orgmd.fold.LocalState 'folded'|'children'|'subtree'
---@alias orgmd.fold.GlobalState 'overview'|'contents'|'show_all'

---@class orgmd.fold.Heading
---@field row integer 1-indexed line number
---@field level integer 1..6
---@field parent? orgmd.fold.Heading
---@field children orgmd.fold.Heading[]
---@field body_end integer 1-indexed last line of heading's own body
---@field section_end integer 1-indexed last line of heading's subtree

---@class orgmd.fold.Outline
---@field headings orgmd.fold.Heading[]
---@field roots orgmd.fold.Heading[]
---@field by_row table<integer, orgmd.fold.Heading>
---@field line_count integer

---@class orgmd.Fold
local M = {}

M.ns = vim.api.nvim_create_namespace('orgmd.fold')

---@private
M.group = vim.api.nvim_create_augroup('OrgmdFold', {})

---@private
---@type table<integer, orgmd.fold.GlobalState>
M.global_state = {}

---@param buf integer
---@return orgmd.fold.Outline
function M.parse(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    return M.parse_lines(lines)
end

---@param lines string[]
---@return orgmd.fold.Outline
function M.parse_lines(lines)
    local headings = {} ---@type orgmd.fold.Heading[]
    local roots = {} ---@type orgmd.fold.Heading[]
    local by_row = {} ---@type table<integer, orgmd.fold.Heading>
    local stack = {} ---@type orgmd.fold.Heading[]

    local in_frontmatter = false
    local fence_char = nil ---@type string?
    local fence_len = 0

    for row, line in ipairs(lines) do
        if row == 1 and line:match('^%-%-%-%s*$') then
            in_frontmatter = true
        elseif in_frontmatter then
            if line:match('^%-%-%-%s*$') or line:match('^%.%.%.%s*$') then
                in_frontmatter = false
            end
        elseif fence_char then
            local closing = line:match('^%s?%s?%s?(' .. fence_char .. '+)%s*$')
            if closing and #closing >= fence_len then
                fence_char = nil
                fence_len = 0
            end
        else
            local ticks = line:match('^%s?%s?%s?(`+)')
            local tildes = line:match('^%s?%s?%s?(~+)')
            if ticks and #ticks >= 3 then
                fence_char = '`'
                fence_len = #ticks
            elseif tildes and #tildes >= 3 then
                fence_char = '~'
                fence_len = #tildes
            else
                local hashes = line:match('^%s?%s?%s?(#+)[ \t]')
                    or line:match('^%s?%s?%s?(#+)$')
                if hashes and #hashes <= 6 then
                    local level = #hashes
                    while #stack > 0 and stack[#stack].level >= level do
                        stack[#stack] = nil
                    end
                    local parent = stack[#stack]
                    ---@type orgmd.fold.Heading
                    local node = {
                        row = row,
                        level = level,
                        parent = parent,
                        children = {},
                        body_end = row,
                        section_end = #lines,
                    }
                    if parent then
                        parent.children[#parent.children + 1] = node
                    else
                        roots[#roots + 1] = node
                    end
                    stack[#stack + 1] = node
                    headings[#headings + 1] = node
                    by_row[row] = node
                end
            end
        end
    end

    for i, node in ipairs(headings) do
        local section_end = #lines
        for j = i + 1, #headings do
            if headings[j].level <= node.level then
                section_end = headings[j].row - 1
                break
            end
        end
        node.section_end = section_end
        if #node.children > 0 then
            node.body_end = node.children[1].row - 1
        else
            node.body_end = section_end
        end
    end

    ---@type orgmd.fold.Outline
    return {
        headings = headings,
        roots = roots,
        by_row = by_row,
        line_count = #lines,
    }
end

---@param buf integer
function M.attach(buf)
    local config = state.fold
    if not config.enabled then
        return
    end

    local win = env.buf.win(buf)
    if env.valid(buf, win) then
        M.setup_window(win)
    end

    M.set_keymaps(buf)

    vim.api.nvim_create_autocmd({ 'BufWinEnter', 'CursorMoved', 'TextChanged' }, {
        group = M.group,
        buffer = buf,
        callback = function()
            local cur_win = env.buf.win(buf)
            if env.valid(buf, cur_win) then
                M.sync_marks(buf, cur_win)
            end
        end,
    })

    vim.api.nvim_create_autocmd('BufWipeout', {
        group = M.group,
        buffer = buf,
        once = true,
        callback = function()
            M.global_state[buf] = nil
        end,
    })

    if env.valid(buf, win) then
        if config.initial == 'overview' then
            M.overview(buf, win)
        elseif config.initial == 'contents' then
            M.contents(buf, win)
        else
            M.sync_marks(buf, win)
        end
    end
end

---@private
---@param buf integer
function M.set_keymaps(buf)
    local keymaps = state.fold.keymaps
    if type(keymaps.cycle) == 'string' and #keymaps.cycle > 0 then
        local lhs = keymaps.cycle
        vim.keymap.set('n', lhs, function()
            if not M.cycle() then
                local keys = vim.api.nvim_replace_termcodes(lhs, true, false, true)
                vim.api.nvim_feedkeys(keys, 'nt', false)
            end
        end, {
            buffer = buf,
            silent = true,
            desc = 'Orgmd: cycle headline visibility',
        })
    end
    if type(keymaps.cycle_global) == 'string' and #keymaps.cycle_global > 0 then
        vim.keymap.set('n', keymaps.cycle_global, function()
            M.cycle_global()
        end, {
            buffer = buf,
            silent = true,
            desc = 'Orgmd: cycle global headline visibility',
        })
    end
end

---@private
---@param win integer
function M.setup_window(win)
    vim.api.nvim_win_call(win, function()
        vim.wo[win].foldmethod = 'manual'
        vim.wo[win].foldenable = true
        vim.wo[win].foldtext = ''
        vim.opt_local.fillchars:append({ fold = ' ' })
    end)
end

---Cycle visibility of the headline under cursor:
---FOLDED -> CHILDREN -> SUBTREE -> FOLDED
---Returns true if cursor was on a headline, false otherwise.
---@param buf? integer
---@param win? integer
---@return boolean
function M.cycle(buf, win)
    buf = buf or env.buf.current()
    win = win or env.win.current()
    if not env.valid(buf, win) then
        return false
    end

    local outline = M.parse(buf)
    local cursor_row = vim.api.nvim_win_get_cursor(win)[1]
    local heading = outline.by_row[cursor_row]
    if not heading then
        return false
    end

    if heading.section_end <= heading.row then
        return true
    end

    local current = M.local_state(win, heading)
    local next_state ---@type orgmd.fold.LocalState
    if current == 'folded' then
        if M.has_distinct_children(heading) then
            next_state = 'children'
        else
            next_state = 'subtree'
        end
    elseif current == 'children' then
        next_state = 'subtree'
    else
        next_state = 'folded'
    end

    local preserved = M.collect_folds(win, outline.line_count, heading)
    if next_state == 'folded' then
        preserved[#preserved + 1] = { heading.row, heading.section_end }
    elseif next_state == 'children' then
        if heading.body_end > heading.row then
            preserved[#preserved + 1] = { heading.row, heading.body_end }
        end
        for _, child in ipairs(heading.children) do
            if child.section_end > child.row then
                preserved[#preserved + 1] = { child.row, child.section_end }
            end
        end
    end

    M.global_state[buf] = nil
    M.apply_folds(buf, win, preserved, outline)
    return true
end

---Cycle visibility of all headlines in buffer:
---OVERVIEW -> CONTENTS -> SHOW ALL -> OVERVIEW
---@param buf? integer
---@param win? integer
function M.cycle_global(buf, win)
    buf = buf or env.buf.current()
    win = win or env.win.current()
    if not env.valid(buf, win) then
        return
    end

    local outline = M.parse(buf)
    if #outline.headings == 0 then
        return
    end

    local has_nested = #outline.headings > #outline.roots
    local current = M.detect_global_state(buf, win, outline)

    if current == 'overview' then
        if has_nested then
            M.contents(buf, win, outline)
        else
            M.show_all(buf, win, outline)
        end
    elseif current == 'contents' then
        M.show_all(buf, win, outline)
    else
        M.overview(buf, win, outline)
    end
end

---Show only top-level headlines (folded)
---@param buf? integer
---@param win? integer
---@param outline? orgmd.fold.Outline
function M.overview(buf, win, outline)
    buf = buf or env.buf.current()
    win = win or env.win.current()
    if not env.valid(buf, win) then
        return
    end
    outline = outline or M.parse(buf)
    local folds = {} ---@type integer[][]
    for _, root in ipairs(outline.roots) do
        if root.section_end > root.row then
            folds[#folds + 1] = { root.row, root.section_end }
        end
    end
    M.global_state[buf] = 'overview'
    M.apply_folds(buf, win, folds, outline)
end

---Show all headlines at every level, hiding all body text
---@param buf? integer
---@param win? integer
---@param outline? orgmd.fold.Outline
function M.contents(buf, win, outline)
    buf = buf or env.buf.current()
    win = win or env.win.current()
    if not env.valid(buf, win) then
        return
    end
    outline = outline or M.parse(buf)
    local folds = {} ---@type integer[][]
    for _, heading in ipairs(outline.headings) do
        if heading.body_end > heading.row then
            folds[#folds + 1] = { heading.row, heading.body_end }
        end
    end
    M.global_state[buf] = 'contents'
    M.apply_folds(buf, win, folds, outline)
end

---Expand everything in the buffer
---@param buf? integer
---@param win? integer
---@param outline? orgmd.fold.Outline
function M.show_all(buf, win, outline)
    buf = buf or env.buf.current()
    win = win or env.win.current()
    if not env.valid(buf, win) then
        return
    end
    outline = outline or M.parse(buf)
    M.global_state[buf] = 'show_all'
    M.apply_folds(buf, win, {}, outline)
end

---@private
---@param heading orgmd.fold.Heading
---@return boolean
function M.has_distinct_children(heading)
    if #heading.children == 0 then
        return false
    end
    if heading.body_end > heading.row then
        return true
    end
    for _, child in ipairs(heading.children) do
        if child.section_end > child.row then
            return true
        end
    end
    return false
end

---@private
---@param win integer
---@param heading orgmd.fold.Heading
---@return orgmd.fold.LocalState
function M.local_state(win, heading)
    return vim.api.nvim_win_call(win, function()
        local closed = vim.fn.foldclosed(heading.row)
        local closed_end = vim.fn.foldclosedend(heading.row)
        if closed == heading.row and closed_end >= heading.section_end then
            return 'folded'
        end

        if #heading.children > 0 then
            local has_body = heading.body_end > heading.row
            local body_ok = (
                has_body
                and closed == heading.row
                and closed_end == heading.body_end
            ) or (not has_body and closed == -1)
            if body_ok then
                local children_ok = true
                for _, child in ipairs(heading.children) do
                    local c_closed = vim.fn.foldclosed(child.row)
                    local c_end = vim.fn.foldclosedend(child.row)
                    if child.section_end > child.row then
                        if c_closed ~= child.row or c_end < child.section_end then
                            children_ok = false
                            break
                        end
                    elseif c_closed ~= -1 then
                        children_ok = false
                        break
                    end
                end
                if children_ok then
                    return 'children'
                end
            end
        end

        return 'subtree'
    end)
end

---@private
---@param buf integer
---@param win integer
---@param outline orgmd.fold.Outline
---@return orgmd.fold.GlobalState
function M.detect_global_state(buf, win, outline)
    if M.global_state[buf] then
        return M.global_state[buf]
    end
    return vim.api.nvim_win_call(win, function()
        local all_roots_folded = true
        local any_root_foldable = false
        for _, root in ipairs(outline.roots) do
            if root.section_end > root.row then
                any_root_foldable = true
                local c = vim.fn.foldclosed(root.row)
                local e = vim.fn.foldclosedend(root.row)
                if c ~= root.row or e < root.section_end then
                    all_roots_folded = false
                    break
                end
            end
        end
        if any_root_foldable and all_roots_folded then
            return 'overview'
        end

        local all_bodies_folded = true
        local any_body_foldable = false
        for _, heading in ipairs(outline.headings) do
            if heading.body_end > heading.row then
                any_body_foldable = true
                local c = vim.fn.foldclosed(heading.row)
                local e = vim.fn.foldclosedend(heading.row)
                if c ~= heading.row or e ~= heading.body_end then
                    all_bodies_folded = false
                    break
                end
            end
        end
        if any_body_foldable and all_bodies_folded then
            return 'contents'
        end

        return 'show_all'
    end)
end

---@private
---@param win integer
---@param line_count integer
---@param exclude orgmd.fold.Heading
---@return integer[][]
function M.collect_folds(win, line_count, exclude)
    return vim.api.nvim_win_call(win, function()
        local folds = {} ---@type integer[][]
        local row = 1
        while row <= line_count do
            local closed = vim.fn.foldclosed(row)
            if closed == row then
                local closed_end = vim.fn.foldclosedend(row)
                if closed_end < exclude.row or closed > exclude.section_end then
                    folds[#folds + 1] = { closed, closed_end }
                end
                row = closed_end + 1
            else
                row = row + 1
            end
        end
        return folds
    end)
end

---@private
---@param buf integer
---@param win integer
---@param folds integer[][]
---@param outline orgmd.fold.Outline
function M.apply_folds(buf, win, folds, outline)
    M.setup_window(win)
    vim.api.nvim_win_call(win, function()
        local view = vim.fn.winsaveview()
        vim.cmd('silent! normal! zE')
        for _, range in ipairs(folds) do
            if range[2] > range[1] then
                vim.cmd(('silent! %d,%dfold'):format(range[1], range[2]))
            end
        end
        vim.fn.winrestview(view)
    end)
    M.sync_marks(buf, win, outline)
    if state.get(buf).enabled then
        ui.update(buf, win, 'FoldCycle', true)
    end
end

---@param buf integer
---@param win integer
---@param outline? orgmd.fold.Outline
function M.sync_marks(buf, win, outline)
    vim.api.nvim_buf_clear_namespace(buf, M.ns, 0, -1)
    local config = state.fold
    if not config.enabled or config.ellipsis == '' then
        return
    end
    outline = outline or M.parse(buf)
    vim.api.nvim_win_call(win, function()
        for _, heading in ipairs(outline.headings) do
            if vim.fn.foldclosed(heading.row) == heading.row then
                local line = vim.api.nvim_buf_get_lines(
                    buf,
                    heading.row - 1,
                    heading.row,
                    false
                )[1] or ''
                vim.api.nvim_buf_set_extmark(buf, M.ns, heading.row - 1, #line, {
                    virt_text = { { config.ellipsis, config.highlight } },
                    virt_text_pos = 'inline',
                    hl_mode = 'combine',
                })
            end
        end
    end)
end

return M
