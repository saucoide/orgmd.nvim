---@module 'luassert'

local frontmatter = require('orgmd.notes.frontmatter')
local index = require('orgmd.notes.index')
local notes = require('orgmd.notes')

describe('notes', function()
    describe('frontmatter', function()
        it('parses inline and block tags', function()
            local inline = frontmatter.parse(
                '---\ntitle: "My Note"\ntags: [work, neovim]\n---\n'
            )
            assert.same('My Note', inline.title)
            assert.same({ 'work', 'neovim' }, inline.tags)

            local block = frontmatter.parse(
                '---\ntitle: Block\ntags:\n  - alpha\n  - beta\n---\n'
            )
            assert.same('Block', block.title)
            assert.same({ 'alpha', 'beta' }, block.tags)
        end)

        it('falls back to first h1 heading', function()
            local parsed = frontmatter.parse('# Fallback Title\n\nBody\n')
            assert.same('Fallback Title', parsed.title)
            assert.same({}, parsed.tags)
        end)

        it('adds and removes tags in buffer', function()
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
                '# Plain Note',
                '',
                'Body text',
            })

            assert.is_true(frontmatter.add_tag(buf, '#work'))
            assert.is_false(frontmatter.add_tag(buf, 'work'))
            assert.is_true(frontmatter.add_tag(buf, 'ideas'))

            local after_add = frontmatter.parse_lines(
                vim.api.nvim_buf_get_lines(buf, 0, -1, false)
            )
            assert.same('Plain Note', after_add.title)
            assert.same({ 'work', 'ideas' }, after_add.tags)

            assert.is_true(frontmatter.remove_tag(buf, 'work'))
            local after_remove = frontmatter.parse_lines(
                vim.api.nvim_buf_get_lines(buf, 0, -1, false)
            )
            assert.same({ 'ideas' }, after_remove.tags)
        end)

        it('slugifies titles', function()
            assert.same(
                'my-cool-note-part-2',
                frontmatter.slugify('My Cool Note: Part 2!')
            )
        end)
    end)

    describe('index', function()
        it('creates and indexes notes by tags', function()
            local tmp = vim.fn.tempname()
            vim.fn.mkdir(tmp, 'p')
            require('orgmd').setup({
                notes = {
                    directory = tmp,
                    filename = '${slug}.md',
                },
            })

            notes.new('First Note', { 'work', 'ideas' })
            notes.new('First Note', { 'work' })

            local list = index.list()
            assert.same(2, #list)

            local tags = index.tags()
            assert.same('work', tags[1].tag)
            assert.same(2, tags[1].count)
            assert.same('ideas', tags[2].tag)
            assert.same(1, tags[2].count)

            assert.same(2, #index.by_tag('work'))
            assert.same(1, #index.by_tag('ideas'))

            vim.fn.delete(tmp, 'rf')
        end)
    end)
end)
