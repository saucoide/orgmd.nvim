local state = require('orgmd.state')

---@alias orgmd.notes.PickerBackend
---| 'auto'
---| 'snacks'
---| 'telescope'
---| 'fzf-lua'
---| 'mini.pick'
---| 'select'

---@class orgmd.notes.NotePickOpts
---@field prompt string
---@field on_select fun(note: orgmd.notes.Note)
---@field on_create? fun(title: string)

---@class orgmd.notes.TagPickOpts
---@field prompt string
---@field on_select fun(tag: string)
---@field on_create? fun(tag: string)

---@class orgmd.notes.Picker
local M = {}

---@param note orgmd.notes.Note
---@return string
function M.format_note(note)
    if #note.tags > 0 then
        return ('%s  [%s]'):format(note.title, table.concat(note.tags, ', '))
    end
    return note.title
end

---@param info orgmd.notes.TagInfo
---@return string
function M.format_tag(info)
    return ('%s (%d)'):format(info.tag, info.count)
end

---@return 'snacks'|'telescope'|'fzf-lua'|'mini.pick'|'select'
function M.resolve()
    local configured = state.notes.picker
    if configured ~= 'auto' then
        return configured
    end
    if pcall(require, 'snacks.picker') then
        return 'snacks'
    elseif pcall(require, 'telescope.pickers') then
        return 'telescope'
    elseif pcall(require, 'fzf-lua') then
        return 'fzf-lua'
    elseif pcall(require, 'mini.pick') then
        return 'mini.pick'
    else
        return 'select'
    end
end

---@param notes orgmd.notes.Note[]
---@param opts orgmd.notes.NotePickOpts
function M.pick_note(notes, opts)
    local backend = M.resolve()
    if backend == 'snacks' then
        M.snacks_note(notes, opts)
    elseif backend == 'telescope' then
        M.telescope_note(notes, opts)
    elseif backend == 'fzf-lua' then
        M.fzf_note(notes, opts)
    elseif backend == 'mini.pick' then
        M.mini_note(notes, opts)
    else
        M.select_note(notes, opts)
    end
end

---@param tags orgmd.notes.TagInfo[]
---@param opts orgmd.notes.TagPickOpts
function M.pick_tag(tags, opts)
    local backend = M.resolve()
    if backend == 'snacks' then
        M.snacks_tag(tags, opts)
    elseif backend == 'telescope' then
        M.telescope_tag(tags, opts)
    elseif backend == 'fzf-lua' then
        M.fzf_tag(tags, opts)
    elseif backend == 'mini.pick' then
        M.mini_tag(tags, opts)
    else
        M.select_tag(tags, opts)
    end
end

---@param dir string
function M.grep(dir)
    local backend = M.resolve()
    if backend == 'snacks' then
        local picker = require('snacks.picker')
        picker.grep({ dirs = { dir }, title = 'Search Notes' })
    elseif backend == 'telescope' then
        local builtin = require('telescope.builtin')
        builtin.live_grep({ cwd = dir, prompt_title = 'Search Notes' })
    elseif backend == 'fzf-lua' then
        local fzf = require('fzf-lua')
        fzf.live_grep({ cwd = dir, prompt = 'Search Notes> ' })
    elseif backend == 'mini.pick' then
        local mini = require('mini.pick')
        mini.builtin.grep_live({}, {
            source = { cwd = dir, name = 'Search Notes' },
        })
    else
        M.select_grep(dir)
    end
end

---@private
---@param notes orgmd.notes.Note[]
---@param opts orgmd.notes.NotePickOpts
function M.snacks_note(notes, opts)
    local snacks = require('snacks.picker')
    local items = {} ---@type table[]
    for _, note in ipairs(notes) do
        items[#items + 1] = {
            text = M.format_note(note),
            file = note.path,
            note = note,
        }
    end

    local actions = {} ---@type table<string, fun(picker: table)>
    local keys = {} ---@type table<string, any>
    if opts.on_create then
        actions.create_note = function(picker)
            local query = ''
            if picker.input and picker.input.get then
                query = picker.input:get() or ''
            end
            picker:close()
            opts.on_create(query)
        end
        keys['<C-n>'] = { 'create_note', mode = { 'n', 'i' } }
    end

    snacks.pick({
        title = opts.prompt,
        items = items,
        preview = 'file',
        format = function(item)
            local ret = { { item.note.title } }
            if #item.note.tags > 0 then
                ret[#ret + 1] = { '  ' }
                ret[#ret + 1] = {
                    '[' .. table.concat(item.note.tags, ', ') .. ']',
                    'Comment',
                }
            end
            return ret
        end,
        confirm = function(picker, item)
            if item and item.note then
                picker:close()
                opts.on_select(item.note)
            elseif opts.on_create then
                local query = ''
                if picker.input and picker.input.get then
                    query = picker.input:get() or ''
                end
                picker:close()
                opts.on_create(query)
            end
        end,
        actions = actions,
        win = { input = { keys = keys } },
    })
end

---@private
---@param tags orgmd.notes.TagInfo[]
---@param opts orgmd.notes.TagPickOpts
function M.snacks_tag(tags, opts)
    local snacks = require('snacks.picker')
    local items = {} ---@type table[]
    for _, info in ipairs(tags) do
        items[#items + 1] = {
            text = M.format_tag(info),
            tag = info.tag,
            count = info.count,
        }
    end

    local actions = {} ---@type table<string, fun(picker: table)>
    local keys = {} ---@type table<string, any>
    if opts.on_create then
        actions.create_tag = function(picker)
            local query = ''
            if picker.input and picker.input.get then
                query = picker.input:get() or ''
            end
            picker:close()
            opts.on_create(query)
        end
        keys['<C-n>'] = { 'create_tag', mode = { 'n', 'i' } }
    end

    snacks.pick({
        title = opts.prompt,
        items = items,
        preview = 'none',
        format = function(item)
            return {
                { item.tag },
                { (' (%d)'):format(item.count), 'Comment' },
            }
        end,
        confirm = function(picker, item)
            if item and item.tag then
                picker:close()
                opts.on_select(item.tag)
            elseif opts.on_create then
                local query = ''
                if picker.input and picker.input.get then
                    query = picker.input:get() or ''
                end
                picker:close()
                opts.on_create(query)
            end
        end,
        actions = actions,
        win = { input = { keys = keys } },
    })
end

---@private
---@param notes orgmd.notes.Note[]
---@param opts orgmd.notes.NotePickOpts
function M.telescope_note(notes, opts)
    local actions = require('telescope.actions')
    local action_state = require('telescope.actions.state')
    local conf = require('telescope.config').values
    local finders = require('telescope.finders')
    local pickers = require('telescope.pickers')

    pickers
        .new({}, {
            prompt_title = opts.prompt,
            finder = finders.new_table({
                results = notes,
                ---@param note orgmd.notes.Note
                entry_maker = function(note)
                    local display = M.format_note(note)
                    return {
                        value = note,
                        display = display,
                        ordinal = display,
                        path = note.path,
                    }
                end,
            }),
            sorter = conf.generic_sorter({}),
            previewer = conf.file_previewer({}),
            attach_mappings = function(prompt_bufnr, map)
                actions.select_default:replace(function()
                    local entry = action_state.get_selected_entry()
                    local query = action_state.get_current_line()
                    actions.close(prompt_bufnr)
                    if entry and entry.value then
                        opts.on_select(entry.value)
                    elseif opts.on_create then
                        opts.on_create(query)
                    end
                end)
                if opts.on_create then
                    local create = function()
                        local query = action_state.get_current_line()
                        actions.close(prompt_bufnr)
                        opts.on_create(query)
                    end
                    map('i', '<C-n>', create)
                    map('n', '<C-n>', create)
                end
                return true
            end,
        })
        :find()
end

---@private
---@param tags orgmd.notes.TagInfo[]
---@param opts orgmd.notes.TagPickOpts
function M.telescope_tag(tags, opts)
    local actions = require('telescope.actions')
    local action_state = require('telescope.actions.state')
    local conf = require('telescope.config').values
    local finders = require('telescope.finders')
    local pickers = require('telescope.pickers')

    pickers
        .new({}, {
            prompt_title = opts.prompt,
            finder = finders.new_table({
                results = tags,
                ---@param info orgmd.notes.TagInfo
                entry_maker = function(info)
                    local display = M.format_tag(info)
                    return {
                        value = info.tag,
                        display = display,
                        ordinal = info.tag,
                    }
                end,
            }),
            sorter = conf.generic_sorter({}),
            attach_mappings = function(prompt_bufnr, map)
                actions.select_default:replace(function()
                    local entry = action_state.get_selected_entry()
                    local query = action_state.get_current_line()
                    actions.close(prompt_bufnr)
                    if entry and entry.value then
                        opts.on_select(entry.value)
                    elseif opts.on_create then
                        opts.on_create(query)
                    end
                end)
                if opts.on_create then
                    local create = function()
                        local query = action_state.get_current_line()
                        actions.close(prompt_bufnr)
                        opts.on_create(query)
                    end
                    map('i', '<C-n>', create)
                    map('n', '<C-n>', create)
                end
                return true
            end,
        })
        :find()
end

---@private
---@param notes orgmd.notes.Note[]
---@param opts orgmd.notes.NotePickOpts
function M.fzf_note(notes, opts)
    local fzf = require('fzf-lua')
    local entries = {} ---@type string[]
    local by_path = {} ---@type table<string, orgmd.notes.Note>
    for _, note in ipairs(notes) do
        by_path[note.path] = note
        entries[#entries + 1] = ('%s\t%s'):format(note.path, M.format_note(note))
    end

    local actions = {
        ['default'] = function(selected)
            local query = selected and selected[1] or ''
            local choice = selected and selected[2] or nil
            if choice then
                local path = choice:match('^([^\t]+)')
                local note = path and by_path[path] or nil
                if note then
                    opts.on_select(note)
                    return
                end
            end
            if opts.on_create then
                opts.on_create(query)
            end
        end,
    }
    if opts.on_create then
        actions['ctrl-n'] = function(selected)
            local query = selected and selected[1] or ''
            opts.on_create(query)
        end
    end

    fzf.fzf_exec(entries, {
        prompt = opts.prompt .. '> ',
        previewer = 'builtin',
        fzf_opts = {
            ['--print-query'] = true,
            ['--delimiter'] = '\t',
            ['--with-nth'] = '2..',
        },
        actions = actions,
    })
end

---@private
---@param tags orgmd.notes.TagInfo[]
---@param opts orgmd.notes.TagPickOpts
function M.fzf_tag(tags, opts)
    local fzf = require('fzf-lua')
    local entries = {} ---@type string[]
    local by_label = {} ---@type table<string, string>
    for _, info in ipairs(tags) do
        local label = M.format_tag(info)
        by_label[label] = info.tag
        entries[#entries + 1] = label
    end

    local actions = {
        ['default'] = function(selected)
            local query = selected and selected[1] or ''
            local choice = selected and selected[2] or nil
            if choice and by_label[choice] then
                opts.on_select(by_label[choice])
            elseif opts.on_create then
                opts.on_create(query)
            end
        end,
    }
    if opts.on_create then
        actions['ctrl-n'] = function(selected)
            local query = selected and selected[1] or ''
            opts.on_create(query)
        end
    end

    fzf.fzf_exec(entries, {
        prompt = opts.prompt .. '> ',
        fzf_opts = { ['--print-query'] = true },
        actions = actions,
    })
end

---@private
---@param notes orgmd.notes.Note[]
---@param opts orgmd.notes.NotePickOpts
function M.mini_note(notes, opts)
    local mini = require('mini.pick')
    local items = {} ---@type table[]
    for _, note in ipairs(notes) do
        items[#items + 1] = {
            text = M.format_note(note),
            path = note.path,
            note = note,
        }
    end

    local mappings = {} ---@type table<string, table>
    if opts.on_create then
        mappings.create_note = {
            char = '<C-n>',
            func = function()
                local query = table.concat(mini.get_picker_query() or {})
                mini.stop()
                vim.schedule(function()
                    opts.on_create(query)
                end)
            end,
        }
    end

    mini.start({
        source = {
            name = opts.prompt,
            items = items,
            choose = function(item)
                if item and item.note then
                    vim.schedule(function()
                        opts.on_select(item.note)
                    end)
                end
            end,
        },
        mappings = mappings,
    })
end

---@private
---@param tags orgmd.notes.TagInfo[]
---@param opts orgmd.notes.TagPickOpts
function M.mini_tag(tags, opts)
    local mini = require('mini.pick')
    local items = {} ---@type table[]
    for _, info in ipairs(tags) do
        items[#items + 1] = {
            text = M.format_tag(info),
            tag = info.tag,
        }
    end

    local mappings = {} ---@type table<string, table>
    if opts.on_create then
        mappings.create_tag = {
            char = '<C-n>',
            func = function()
                local query = table.concat(mini.get_picker_query() or {})
                mini.stop()
                vim.schedule(function()
                    opts.on_create(query)
                end)
            end,
        }
    end

    mini.start({
        source = {
            name = opts.prompt,
            items = items,
            choose = function(item)
                if item and item.tag then
                    vim.schedule(function()
                        opts.on_select(item.tag)
                    end)
                end
            end,
        },
        mappings = mappings,
    })
end

---@private
---@param notes orgmd.notes.Note[]
---@param opts orgmd.notes.NotePickOpts
function M.select_note(notes, opts)
    local items = {} ---@type table[]
    if opts.on_create then
        items[#items + 1] = { create = true, label = '+ Create new note...' }
    end
    for _, note in ipairs(notes) do
        items[#items + 1] = { note = note, label = M.format_note(note) }
    end

    vim.ui.select(items, {
        prompt = opts.prompt,
        format_item = function(item)
            return item.label
        end,
    }, function(choice)
        if not choice then
            return
        end
        if choice.create and opts.on_create then
            opts.on_create('')
        elseif choice.note then
            opts.on_select(choice.note)
        end
    end)
end

---@private
---@param tags orgmd.notes.TagInfo[]
---@param opts orgmd.notes.TagPickOpts
function M.select_tag(tags, opts)
    local items = {} ---@type table[]
    if opts.on_create then
        items[#items + 1] = { create = true, label = '+ New tag...' }
    end
    for _, info in ipairs(tags) do
        items[#items + 1] = { tag = info.tag, label = M.format_tag(info) }
    end

    vim.ui.select(items, {
        prompt = opts.prompt,
        format_item = function(item)
            return item.label
        end,
    }, function(choice)
        if not choice then
            return
        end
        if choice.create and opts.on_create then
            opts.on_create('')
        elseif choice.tag then
            opts.on_select(choice.tag)
        end
    end)
end

---@private
---@param dir string
function M.select_grep(dir)
    vim.ui.input({ prompt = 'Search notes: ' }, function(query)
        if not query or #query == 0 then
            return
        end
        if vim.fn.executable('rg') == 1 then
            local result = vim.system(
                { 'rg', '--vimgrep', '--smart-case', '--', query, dir },
                { text = true }
            ):wait()
            local lines = vim.split(result.stdout or '', '\n', {
                trimempty = true,
            })
            if #lines == 0 then
                vim.notify('orgmd.nvim: no matches found', vim.log.levels.INFO)
                return
            end
            vim.fn.setqflist({}, ' ', {
                title = 'Notes: ' .. query,
                lines = lines,
            })
            vim.cmd.copen()
        else
            vim.cmd(
                ('silent! vimgrep /%s/j %s/**/*.md'):format(
                    vim.fn.escape(query, '/'),
                    vim.fn.fnameescape(dir)
                )
            )
            vim.cmd.copen()
        end
    end)
end

return M
