local env = require('orgmd.lib.env')
local state = require('orgmd.state')

---@class orgmd.link.Match
---@field destination string
---@field start_col integer 1-indexed inclusive
---@field end_col integer 1-indexed inclusive
---@field is_wiki boolean

---@class orgmd.LinkOpen
local M = {}

---@param s string
---@return string
local function url_decode(s)
    return (s:gsub('%%(%x%x)', function(hex)
        return string.char(tonumber(hex, 16))
    end))
end

---@param text string
---@return string
local function heading_slug(text)
    local slug = text:lower()
    slug = slug:gsub('[^%w%s%-_]', '')
    slug = slug:gsub('%s+', '-')
    slug = slug:gsub('^%-+', ''):gsub('%-+$', '')
    return slug
end

---@param raw string
---@return string
local function clean_inline_dest(raw)
    local s = vim.trim(raw)
    if s:sub(1, 1) == '<' then
        local inner = s:match('^<([^>]+)>')
        if inner then
            return vim.trim(inner)
        end
    end
    -- strip optional link title after whitespace (e.g. `url "title"`)
    local dest = s:match('^([^%s]+)')
    return dest or s
end

---@param line string
---@return orgmd.link.Match[]
function M.find_in_line(line)
    local matches = {} ---@type orgmd.link.Match[]
    local len = #line

    -- 1. WikiLinks: [[target]] or [[target|alias]]
    local pos = 1
    while pos <= len do
        local s, e, inner = line:find('%[%[([^%[%]]+)%]%]', pos)
        if not s then
            break
        end
        local dest = vim.trim((inner:match('^([^|]+)') or inner))
        if #dest > 0 then
            matches[#matches + 1] = {
                destination = dest,
                start_col = s,
                end_col = e,
                is_wiki = true,
            }
        end
        pos = e + 1
    end

    -- 2. Inline Markdown links & images: [label](dest) / ![alt](dest)
    pos = 1
    while pos <= len do
        local bracket_start = line:find('%[', pos)
        if not bracket_start then
            break
        end
        -- Skip wikilinks [[...]]
        if line:sub(bracket_start, bracket_start + 1) == '[[' then
            pos = bracket_start + 2
        else
            -- Find matching closing ']'
            local depth = 1
            local i = bracket_start + 1
            while i <= len and depth > 0 do
                local ch = line:sub(i, i)
                if ch == '\\' then
                    i = i + 2
                elseif ch == '[' then
                    depth = depth + 1
                    i = i + 1
                elseif ch == ']' then
                    depth = depth - 1
                    if depth > 0 then
                        i = i + 1
                    end
                else
                    i = i + 1
                end
            end
            if depth == 0 and line:sub(i + 1, i + 1) == '(' then
                -- Find matching closing ')' supporting nested parens
                local p_depth = 1
                local j = i + 2
                while j <= len and p_depth > 0 do
                    local ch = line:sub(j, j)
                    if ch == '\\' then
                        j = j + 2
                    elseif ch == '(' then
                        p_depth = p_depth + 1
                        j = j + 1
                    elseif ch == ')' then
                        p_depth = p_depth - 1
                        if p_depth > 0 then
                            j = j + 1
                        end
                    else
                        j = j + 1
                    end
                end
                if p_depth == 0 then
                    local raw_dest = line:sub(i + 2, j - 1)
                    local dest = clean_inline_dest(raw_dest)
                    local start_col = bracket_start
                    if start_col > 1 and line:sub(start_col - 1, start_col - 1) == '!' then
                        start_col = start_col - 1
                    end
                    if #dest > 0 then
                        matches[#matches + 1] = {
                            destination = dest,
                            start_col = start_col,
                            end_col = j,
                            is_wiki = false,
                        }
                    end
                    pos = j + 1
                else
                    pos = bracket_start + 1
                end
            else
                pos = bracket_start + 1
            end
        end
    end

    -- 3. Autolinks: <https://...> / <mailto:...> / <user@host>
    pos = 1
    while pos <= len do
        local s, e, inner = line:find('<([^%s<>]+)>', pos)
        if not s then
            break
        end
        if
            inner:match('^[%a][%w%+%-%.]*:')
            or inner:match('^[^@%s]+@[^@%s]+%.[^@%s]+$')
        then
            matches[#matches + 1] = {
                destination = inner,
                start_col = s,
                end_col = e,
                is_wiki = false,
            }
        end
        pos = e + 1
    end

    -- 4. Bare URLs: https://... / http://...
    pos = 1
    while pos <= len do
        local s, e = line:find('https?://[^%s<>%[%]"\'`]+', pos)
        if not s then
            break
        end
        local url = line:sub(s, e)
        -- Trim trailing punctuation (preserving balanced parens)
        while #url > 0 do
            local last = url:sub(-1)
            if last == ')' then
                local _, opens = url:gsub('%(', '')
                local _, closes = url:gsub('%)', '')
                if closes > opens then
                    url = url:sub(1, -2)
                    e = e - 1
                else
                    break
                end
            elseif last:match('[%.,;:!%?]') then
                url = url:sub(1, -2)
                e = e - 1
            else
                break
            end
        end
        if #url > 0 then
            matches[#matches + 1] = {
                destination = url,
                start_col = s,
                end_col = e,
                is_wiki = false,
            }
        end
        pos = e + 1
    end

    return matches
end

---@private
---@param buf integer
---@param label string
---@return string?
function M.find_reference(buf, label)
    local target = label:lower()
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    for _, line in ipairs(lines) do
        local ref, rest = line:match('^%s*%[([^%]]+)%]:%s*(.+)$')
        if ref and ref:lower() == target then
            local dest = clean_inline_dest(rest)
            if #dest > 0 then
                return dest
            end
        end
    end
    return nil
end

---@param buf integer
---@param row integer 1-indexed
---@param col integer 1-indexed byte column
---@return orgmd.link.Match?
function M.at_pos(buf, row, col)
    local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1]
    if not line then
        return nil
    end

    for _, match in ipairs(M.find_in_line(line)) do
        if col >= match.start_col and col <= match.end_col then
            return match
        end
    end

    -- Fallback: reference-style link [text][ref] or [ref]
    local pos = 1
    while pos <= #line do
        local s, e, text, ref = line:find('%[([^%]]+)%]%[([^%]]*)%]', pos)
        if not s then
            break
        end
        if col >= s and col <= e then
            local key = #ref > 0 and ref or text
            local dest = M.find_reference(buf, key)
            if dest then
                return {
                    destination = dest,
                    start_col = s,
                    end_col = e,
                    is_wiki = false,
                }
            end
        end
        pos = e + 1
    end

    pos = 1
    while pos <= #line do
        local s, e, ref = line:find('%[([^%]]+)%]', pos)
        if not s then
            break
        end
        if col >= s and col <= e and line:sub(e + 1, e + 1) ~= '(' then
            local dest = M.find_reference(buf, ref)
            if dest then
                return {
                    destination = dest,
                    start_col = s,
                    end_col = e,
                    is_wiki = false,
                }
            end
        end
        pos = e + 1
    end

    return nil
end

---@param destination string
---@return string? external_url
function M.external_url(destination)
    local dest = vim.trim(destination)
    if dest:match('^https?://') or dest:match('^ftp://') or dest:match('^mailto:') then
        return dest
    elseif dest:match('^www%.') then
        return 'https://' .. dest
    elseif dest:match('^[^@%s/]+@[^@%s/]+%.[^@%s/]+$') then
        return 'mailto:' .. dest
    end
    return nil
end

---@private
---@param buf integer
---@param anchor string
---@return boolean
function M.jump_to_heading(buf, anchor)
    local target = heading_slug(url_decode(anchor))
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    for row, line in ipairs(lines) do
        local title = line:match('^%s?%s?%s?#+%s+(.+)$')
        if title and heading_slug(title) == target then
            vim.api.nvim_win_set_cursor(0, { row, 0 })
            return true
        end
    end
    return false
end

---@private
---@param buf integer
---@param raw_path string
---@param is_wiki boolean
---@return string
function M.resolve_file(buf, raw_path, is_wiki)
    local decoded = url_decode(raw_path)
    if decoded:sub(1, 1) == '~' or decoded:sub(1, 1) == '/' then
        return vim.fs.normalize(vim.fn.expand(decoded))
    end

    local buf_name = vim.api.nvim_buf_get_name(buf)
    local base_dir = #buf_name > 0 and vim.fs.dirname(buf_name)
        or vim.fn.getcwd()
    local candidate = vim.fs.normalize(base_dir .. '/' .. decoded)
    if vim.uv.fs_stat(candidate) then
        return candidate
    end

    local has_ext = decoded:match('%.[^/%.]+$') ~= nil
    if not has_ext then
        local with_md = candidate .. '.md'
        if vim.uv.fs_stat(with_md) then
            return with_md
        end
    end

    if state.notes.enabled then
        local notes_dir = require('orgmd.notes.index').directory()
        local in_notes = vim.fs.normalize(notes_dir .. '/' .. decoded)
        if vim.uv.fs_stat(in_notes) then
            return in_notes
        end
        if not has_ext then
            local in_notes_md = in_notes .. '.md'
            if vim.uv.fs_stat(in_notes_md) then
                return in_notes_md
            end
        end
        if is_wiki then
            local lower = decoded:lower()
            for _, note in ipairs(require('orgmd.notes.index').list()) do
                if note.title:lower() == lower then
                    return note.path
                end
            end
        end
    end

    return candidate
end

---@param buf integer
---@param destination string
---@param is_wiki? boolean
function M.open_destination(buf, destination, is_wiki)
    local dest = vim.trim(destination)
    if #dest == 0 then
        return
    end

    local url = M.external_url(dest)
    if url then
        vim.ui.open(url)
        return
    end

    -- In-buffer heading anchor (#section)
    local self_anchor = dest:match('^#(.+)$')
    if self_anchor then
        M.jump_to_heading(buf, self_anchor)
        return
    end

    -- Strip file:// scheme if present
    dest = dest:gsub('^file://', '')

    local file_part = dest
    local anchor = nil ---@type string?
    local lnum = nil ---@type integer?

    local before_hash, after_hash = dest:match('^(.-)#(.+)$')
    if before_hash then
        file_part = before_hash
        anchor = after_hash
    else
        local before_colon, line_str = dest:match('^(.-):(%d+)$')
        if before_colon and line_str then
            file_part = before_colon
            lnum = tonumber(line_str)
        end
    end

    local target = M.resolve_file(buf, file_part, is_wiki == true)
    vim.cmd.edit(vim.fn.fnameescape(target))

    if lnum then
        local max_row = vim.api.nvim_buf_line_count(0)
        vim.api.nvim_win_set_cursor(0, { math.min(lnum, max_row), 0 })
    elseif anchor then
        M.jump_to_heading(vim.api.nvim_get_current_buf(), anchor)
    end
end

---Open the link under cursor. Returns true if a link was found and opened.
---@param buf? integer
---@param win? integer
---@return boolean
function M.open(buf, win)
    buf = buf or env.buf.current()
    win = win or env.win.current()
    if not env.valid(buf, win) then
        return false
    end
    local cursor = vim.api.nvim_win_get_cursor(win)
    local row = cursor[1]
    local col = cursor[2] + 1
    local match = M.at_pos(buf, row, col)
    if not match then
        return false
    end
    M.open_destination(buf, match.destination, match.is_wiki)
    return true
end

---@param buf integer
function M.attach(buf)
    local config = state.link_open
    if not config.enabled then
        return
    end
    local keymaps = config.keymaps
    if type(keymaps.open) == 'string' and #keymaps.open > 0 then
        local lhs = keymaps.open
        vim.keymap.set('n', lhs, function()
            if not M.open() then
                local keys = vim.api.nvim_replace_termcodes(lhs, true, false, true)
                vim.api.nvim_feedkeys(keys, 'nt', false)
            end
        end, {
            buffer = buf,
            silent = true,
            desc = 'Orgmd: open link under cursor',
        })
    end
    if type(keymaps.mouse) == 'string' and #keymaps.mouse > 0 then
        local lhs = keymaps.mouse
        if lhs:lower() == '<leftmouse>' then
            vim.keymap.set('n', lhs, function()
                local keys = vim.api.nvim_replace_termcodes(
                    '<LeftMouse>',
                    true,
                    false,
                    true
                )
                vim.api.nvim_feedkeys(keys, 'nt', false)
                vim.schedule(function()
                    M.open()
                end)
            end, {
                buffer = buf,
                silent = true,
                desc = 'Orgmd: click link to open',
            })
        else
            vim.keymap.set('n', lhs, function()
                if not M.open() then
                    local keys = vim.api.nvim_replace_termcodes(lhs, true, false, true)
                    vim.api.nvim_feedkeys(keys, 'nt', false)
                end
            end, {
                buffer = buf,
                silent = true,
                desc = 'Orgmd: open link under mouse',
            })
        end
    end
end

return M
