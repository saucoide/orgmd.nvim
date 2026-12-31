local frontmatter = require('orgmd.notes.frontmatter')
local index = require('orgmd.notes.index')
local picker = require('orgmd.notes.picker')
local state = require('orgmd.state')

---@class orgmd.Notes
local M = {}

---@private
M.group = vim.api.nvim_create_augroup('OrgmdNotes', {})

---@private
---@type string[]
M.bound_global = {}

---called from state on setup
function M.setup()
    index.invalidate()
    vim.api.nvim_clear_autocmds({ group = M.group })
    M.clear_global_keymaps()

    if not state.notes.enabled then
        return
    end

    vim.api.nvim_create_autocmd('BufWritePost', {
        group = M.group,
        callback = function(args)
            local name = vim.api.nvim_buf_get_name(args.buf)
            if #name > 0 then
                index.update_file(name)
            end
        end,
    })

    M.set_global_keymaps()
end

---@param buf integer
function M.attach(buf)
    if not state.notes.enabled then
        return
    end
    local keymaps = state.notes.keymaps
    ---@type { key: string|false, fn: fun(), desc: string }[]
    local specs = {
        {
            key = keymaps.tag_add,
            fn = M.tag_add,
            desc = 'Orgmd: add tag to note',
        },
        {
            key = keymaps.tag_remove,
            fn = M.tag_remove,
            desc = 'Orgmd: remove tag from note',
        },
    }
    for _, spec in ipairs(specs) do
        if type(spec.key) == 'string' and #spec.key > 0 then
            vim.keymap.set('n', spec.key, spec.fn, {
                buffer = buf,
                silent = true,
                desc = spec.desc,
            })
        end
    end
end

---@private
function M.clear_global_keymaps()
    for _, lhs in ipairs(M.bound_global) do
        pcall(vim.keymap.del, 'n', lhs)
    end
    M.bound_global = {}
end

---@private
function M.set_global_keymaps()
    local keymaps = state.notes.keymaps
    ---@type { key: string|false, fn: fun(), desc: string }[]
    local specs = {
        { key = keymaps.find, fn = M.find, desc = 'Orgmd: find or create note' },
        { key = keymaps.new, fn = M.new, desc = 'Orgmd: new note' },
        { key = keymaps.tags, fn = M.tags, desc = 'Orgmd: find notes by tag' },
        { key = keymaps.search, fn = M.search, desc = 'Orgmd: search notes' },
    }
    for _, spec in ipairs(specs) do
        if type(spec.key) == 'string' and #spec.key > 0 then
            vim.keymap.set('n', spec.key, spec.fn, {
                silent = true,
                desc = spec.desc,
            })
            M.bound_global[#M.bound_global + 1] = spec.key
        end
    end
end

---Find an existing note by title/tags, or create a new one from the query
function M.find()
    local notes = index.list()
    picker.pick_note(notes, {
        prompt = 'Find Note (<C-n> to create)',
        on_select = function(note)
            M.open(note.path)
        end,
        on_create = function(query)
            local title = vim.trim(query or '')
            M.new(#title > 0 and title or nil)
        end,
    })
end

---Create and open a new note
---@param title? string
---@param tags? string[]
function M.new(title, tags)
    ---@param resolved_title string
    local function create_with_title(resolved_title)
        resolved_title = vim.trim(resolved_title)
        if #resolved_title == 0 then
            return
        end
        if tags ~= nil then
            M.create_file(resolved_title, tags)
        else
            vim.ui.input(
                { prompt = 'Tags (comma-separated, optional): ' },
                function(input)
                    if input == nil then
                        return
                    end
                    local parsed = frontmatter.parse_tags_value(input)
                    M.create_file(resolved_title, parsed)
                end
            )
        end
    end

    if title and #vim.trim(title) > 0 then
        create_with_title(title)
    else
        vim.ui.input({ prompt = 'Note title: ' }, function(input)
            if input then
                create_with_title(input)
            end
        end)
    end
end

---Browse tags and open notes matching the selected tag
---@param tag? string
function M.tags(tag)
    ---@param selected string
    local function show_notes(selected)
        local notes = index.by_tag(selected)
        if #notes == 0 then
            vim.notify(
                ('orgmd.nvim: no notes with tag "%s"'):format(selected),
                vim.log.levels.INFO
            )
            return
        end
        picker.pick_note(notes, {
            prompt = ('Notes [%s]'):format(selected),
            on_select = function(note)
                M.open(note.path)
            end,
            on_create = function(query)
                local title = vim.trim(query or '')
                M.new(#title > 0 and title or nil, { selected })
            end,
        })
    end

    if tag and #vim.trim(tag) > 0 then
        show_notes(frontmatter.normalize_tag(tag) or tag)
        return
    end

    local all_tags = index.tags()
    if #all_tags == 0 then
        vim.notify('orgmd.nvim: no tags found in notes', vim.log.levels.INFO)
        return
    end
    picker.pick_tag(all_tags, {
        prompt = 'Note Tags',
        on_select = show_notes,
    })
end

---Add a tag to the current buffer's YAML frontmatter
---@param tag? string
function M.tag_add(tag)
    local buf = vim.api.nvim_get_current_buf()

    ---@param raw string
    local function apply(raw)
        local normalized = frontmatter.normalize_tag(raw)
        if not normalized then
            return
        end
        if frontmatter.add_tag(buf, normalized) then
            vim.notify(
                ('orgmd.nvim: added tag "%s"'):format(normalized),
                vim.log.levels.INFO
            )
        end
    end

    if tag and #vim.trim(tag) > 0 then
        apply(tag)
        return
    end

    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local current = frontmatter.parse_lines(lines).tags
    local candidates = {} ---@type orgmd.notes.TagInfo[]
    for _, info in ipairs(index.tags()) do
        if not vim.tbl_contains(current, info.tag) then
            candidates[#candidates + 1] = info
        end
    end

    if #candidates == 0 then
        vim.ui.input({ prompt = 'New tag: ' }, function(input)
            if input then
                apply(input)
            end
        end)
        return
    end

    picker.pick_tag(candidates, {
        prompt = 'Add Tag (<C-n> for new)',
        on_select = apply,
        on_create = function(query)
            local trimmed = vim.trim(query or '')
            if #trimmed > 0 then
                apply(trimmed)
            else
                vim.ui.input({ prompt = 'New tag: ' }, function(input)
                    if input then
                        apply(input)
                    end
                end)
            end
        end,
    })
end

---Remove a tag from the current buffer's YAML frontmatter
---@param tag? string
function M.tag_remove(tag)
    local buf = vim.api.nvim_get_current_buf()
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local current = frontmatter.parse_lines(lines).tags
    if #current == 0 then
        vim.notify('orgmd.nvim: current note has no tags', vim.log.levels.INFO)
        return
    end

    ---@param raw string
    local function apply(raw)
        local normalized = frontmatter.normalize_tag(raw)
        if not normalized then
            return
        end
        if frontmatter.remove_tag(buf, normalized) then
            vim.notify(
                ('orgmd.nvim: removed tag "%s"'):format(normalized),
                vim.log.levels.INFO
            )
        end
    end

    if tag and #vim.trim(tag) > 0 then
        apply(tag)
        return
    end

    local items = {} ---@type orgmd.notes.TagInfo[]
    for _, name in ipairs(current) do
        items[#items + 1] = { tag = name, count = 1 }
    end
    picker.pick_tag(items, {
        prompt = 'Remove Tag',
        on_select = apply,
    })
end

---Full-text search across the notes directory
function M.search()
    local dir = index.directory()
    if vim.fn.isdirectory(dir) == 0 then
        vim.notify(
            ('orgmd.nvim: notes directory does not exist: %s'):format(dir),
            vim.log.levels.WARN
        )
        return
    end
    picker.grep(dir)
end

---@private
---@param title string
---@param tags string[]
---@return string
function M.create_file(title, tags)
    local dir = index.directory()
    vim.fn.mkdir(dir, 'p')

    local now = os.time()
    local vars = {
        title = title,
        slug = frontmatter.slugify(title),
        date = os.date('%Y-%m-%d', now) --[[@as string]],
        datetime = os.date('%Y-%m-%d %H:%M:%S', now) --[[@as string]],
        timestamp = os.date('%Y%m%d%H%M%S', now) --[[@as string]],
        tags = frontmatter.format_tags(tags),
    }

    local filename = state.notes.filename:gsub('%${([%w_]+)}', function(key)
        return vars[key] or ''
    end)
    local path = M.unique_path(dir .. '/' .. filename)
    local parent = vim.fs.dirname(path)
    if parent and #parent > 0 then
        vim.fn.mkdir(parent, 'p')
    end

    local content = frontmatter.render_template(state.notes.template, vars)
    vim.fn.writefile(content, path)
    index.update_file(path)
    M.open(path, true)
    return path
end

---@private
---@param path string
---@return string
function M.unique_path(path)
    if not vim.uv.fs_stat(path) then
        return path
    end
    local base, ext = path:match('^(.*)(%.[^/%.]+)$')
    base = base or path
    ext = ext or ''
    local n = 1
    while true do
        local candidate = ('%s-%d%s'):format(base, n, ext)
        if not vim.uv.fs_stat(candidate) then
            return candidate
        end
        n = n + 1
    end
end

---@private
---@param path string
---@param goto_end? boolean
function M.open(path, goto_end)
    vim.cmd.edit(vim.fn.fnameescape(path))
    if goto_end then
        local count = vim.api.nvim_buf_line_count(0)
        vim.api.nvim_win_set_cursor(0, { count, 0 })
    end
end

return M
