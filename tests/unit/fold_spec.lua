---@module 'luassert'

local fold = require('orgmd.core.fold')

describe('fold', function()
    local lines = {
        '---',
        'title: Doc',
        '---',
        '# H1',
        'body 1',
        '```markdown',
        '# Code heading',
        '```',
        '## H2a',
        'body 2a',
        '### H3a',
        'body 3a',
        '## H2b',
        'body 2b',
        '# H1 second',
        'body second',
    }

    it('parses outline ignoring frontmatter and code blocks', function()
        local outline = fold.parse_lines(lines)
        assert.same(5, #outline.headings)
        assert.same(2, #outline.roots)
        assert.same(4, outline.roots[1].row)
        assert.same(8, outline.roots[1].body_end)
        assert.same(14, outline.roots[1].section_end)
        assert.same(2, #outline.roots[1].children)
        assert.same(9, outline.roots[1].children[1].row)
        assert.same(10, outline.roots[1].children[1].body_end)
        assert.same(12, outline.roots[1].children[1].section_end)
        assert.same(15, outline.roots[2].row)
        assert.same(16, outline.roots[2].section_end)
    end)

    it('cycles local headline 3-way preserving sibling folds', function()
        require('orgmd').setup({})
        local buf = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_set_current_buf(buf)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        local win = vim.api.nvim_get_current_win()

        -- non-heading returns false
        vim.api.nvim_win_set_cursor(win, { 5, 0 })
        assert.is_false(fold.cycle(buf, win))

        -- fold sibling # H1 second first
        vim.api.nvim_win_set_cursor(win, { 15, 0 })
        assert.is_true(fold.cycle(buf, win))
        assert.same(15, vim.fn.foldclosed(15))
        assert.same(16, vim.fn.foldclosedend(15))

        -- SUBTREE -> FOLDED
        vim.api.nvim_win_set_cursor(win, { 4, 0 })
        assert.is_true(fold.cycle(buf, win))
        assert.same(4, vim.fn.foldclosed(4))
        assert.same(14, vim.fn.foldclosedend(4))
        assert.same(15, vim.fn.foldclosed(15))

        -- FOLDED -> CHILDREN
        assert.is_true(fold.cycle(buf, win))
        assert.same(4, vim.fn.foldclosed(4))
        assert.same(8, vim.fn.foldclosedend(4))
        assert.same(9, vim.fn.foldclosed(9))
        assert.same(12, vim.fn.foldclosedend(9))
        assert.same(13, vim.fn.foldclosed(13))
        assert.same(14, vim.fn.foldclosedend(14))
        assert.same(15, vim.fn.foldclosed(15))

        -- CHILDREN -> SUBTREE
        assert.is_true(fold.cycle(buf, win))
        assert.same(-1, vim.fn.foldclosed(4))
        assert.same(-1, vim.fn.foldclosed(9))
        assert.same(-1, vim.fn.foldclosed(11))
        assert.same(15, vim.fn.foldclosed(15))
    end)

    it('cycles global visibility overview -> contents -> show_all', function()
        require('orgmd').setup({})
        local buf = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_set_current_buf(buf)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        local win = vim.api.nvim_get_current_win()

        -- OVERVIEW
        fold.cycle_global(buf, win)
        assert.same(4, vim.fn.foldclosed(4))
        assert.same(14, vim.fn.foldclosedend(4))
        assert.same(15, vim.fn.foldclosed(15))
        assert.same(16, vim.fn.foldclosedend(15))

        -- CONTENTS
        fold.cycle_global(buf, win)
        assert.same(8, vim.fn.foldclosedend(4))
        assert.same(10, vim.fn.foldclosedend(9))
        assert.same(12, vim.fn.foldclosedend(11))
        assert.same(14, vim.fn.foldclosedend(13))
        assert.same(16, vim.fn.foldclosedend(15))

        -- SHOW ALL
        fold.cycle_global(buf, win)
        assert.same(-1, vim.fn.foldclosed(4))
        assert.same(-1, vim.fn.foldclosed(9))
        assert.same(-1, vim.fn.foldclosed(11))
        assert.same(-1, vim.fn.foldclosed(13))
        assert.same(-1, vim.fn.foldclosed(15))
    end)
end)
