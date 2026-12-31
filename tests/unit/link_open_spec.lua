---@module 'luassert'

local link = require('orgmd.core.link')

describe('link_open', function()
    it('extracts links from a line', function()
        local line = 'See [docs](https://example.com/a_(b)) and [local](./note.md) or [[My Note|alias]]'
        local matches = link.find_in_line(line)
        assert.same(3, #matches)

        local buf = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { line })

        -- cursor on "docs" label
        local at_docs = link.at_pos(buf, 1, 6)
        assert.is_not_nil(at_docs)
        assert.same('https://example.com/a_(b)', at_docs.destination)

        -- cursor on "local" label
        local at_local = link.at_pos(buf, 1, 44)
        assert.is_not_nil(at_local)
        assert.same('./note.md', at_local.destination)

        -- cursor on wikilink
        local at_wiki = link.at_pos(buf, 1, 68)
        assert.is_not_nil(at_wiki)
        assert.same('My Note', at_wiki.destination)
        assert.is_true(at_wiki.is_wiki)

        -- cursor on plain text
        assert.is_nil(link.at_pos(buf, 1, 1))
    end)

    it('classifies external URLs vs local files', function()
        assert.same('https://example.com', link.external_url('https://example.com'))
        assert.same('http://localhost:3000', link.external_url('http://localhost:3000'))
        assert.same('https://www.example.com', link.external_url('www.example.com'))
        assert.same('mailto:a@b.com', link.external_url('a@b.com'))
        assert.is_nil(link.external_url('./notes/todo.md'))
        assert.is_nil(link.external_url('/etc/hosts'))
        assert.is_nil(link.external_url('~/notes/index.md'))
    end)

    it('opens local files in current buffer and external URLs via vim.ui.open', function()
        require('orgmd').setup({})
        local tmp = vim.fn.tempname()
        vim.fn.mkdir(tmp, 'p')
        local file_a = tmp .. '/a.md'
        local file_b = tmp .. '/b.md'
        vim.fn.writefile({ '# File A', '', '[Go to B](./b.md#target)', '[Web](https://example.com)' }, file_a)
        vim.fn.writefile({ '# File B', '', '## Target', 'hello' }, file_b)

        local opened_url = nil
        local orig_open = vim.ui.open
        vim.ui.open = function(url)
            opened_url = url
            return nil, nil
        end

        vim.cmd.edit(vim.fn.fnameescape(file_a))
        -- open external link on row 4
        vim.api.nvim_win_set_cursor(0, { 4, 2 })
        assert.is_true(link.open())
        assert.same('https://example.com', opened_url)

        -- open local file link with anchor on row 3
        vim.api.nvim_win_set_cursor(0, { 3, 2 })
        assert.is_true(link.open())
        assert.same(vim.fs.normalize(file_b), vim.fs.normalize(vim.api.nvim_buf_get_name(0)))
        assert.same(3, vim.api.nvim_win_get_cursor(0)[1])

        vim.ui.open = orig_open
        vim.fn.delete(tmp, 'rf')
    end)
end)
