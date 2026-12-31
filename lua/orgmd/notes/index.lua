local frontmatter = require('orgmd.notes.frontmatter')
local state = require('orgmd.state')

---@class orgmd.notes.Note
---@field path string
---@field rel_path string
---@field title string
---@field tags string[]
---@field mtime integer

---@class orgmd.notes.TagInfo
---@field tag string
---@field count integer

---@class orgmd.notes.Index
local M = {}

---@private
---@type table<string, orgmd.notes.Note>
M.entries = {}

---@private
---@type string?
M.root = nil

---@return string
function M.directory()
    return vim.fs.normalize(vim.fn.expand(state.notes.directory))
end

function M.invalidate()
    M.entries = {}
    M.root = nil
end

---@private
---@param path string
---@return boolean
function M.has_extension(path)
    local lower = path:lower()
    for _, ext in ipairs(state.notes.extensions) do
        if vim.endswith(lower, ext:lower()) then
            return true
        end
    end
    return false
end

---@private
---@param path string
---@param max_bytes integer
---@return string?
function M.read_head(path, max_bytes)
    local fd = vim.uv.fs_open(path, 'r', 438)
    if not fd then
        return nil
    end
    local data = vim.uv.fs_read(fd, max_bytes, 0)
    vim.uv.fs_close(fd)
    return data
end

---@private
---@param path string
---@param root string
---@param mtime integer
---@return orgmd.notes.Note?
function M.parse_file(path, root, mtime)
    local head = M.read_head(path, 4096)
    if not head then
        return nil
    end
    local fm = frontmatter.parse(head)
    local rel = path
    local prefix = root .. '/'
    if vim.startswith(path, prefix) then
        rel = path:sub(#prefix + 1)
    end
    local fallback = vim.fn.fnamemodify(path, ':t:r')
    ---@type orgmd.notes.Note
    return {
        path = path,
        rel_path = rel,
        title = fm.title or fallback,
        tags = fm.tags,
        mtime = mtime,
    }
end

---@private
---@param dir string
---@param root string
---@param seen table<string, boolean>
function M.scan_dir(dir, root, seen)
    local handle = vim.uv.fs_scandir(dir)
    if not handle then
        return
    end
    while true do
        local name, entry_type = vim.uv.fs_scandir_next(handle)
        if not name then
            break
        end
        if not vim.startswith(name, '.') then
            local full = dir .. '/' .. name
            if not entry_type then
                local st = vim.uv.fs_stat(full)
                entry_type = st and st.type or nil
            end
            if entry_type == 'directory' then
                M.scan_dir(full, root, seen)
            elseif entry_type == 'file' and M.has_extension(name) then
                seen[full] = true
                local st = vim.uv.fs_stat(full)
                local mtime = st and st.mtime and st.mtime.sec or 0
                local existing = M.entries[full]
                if not existing or existing.mtime ~= mtime then
                    local note = M.parse_file(full, root, mtime)
                    if note then
                        M.entries[full] = note
                    end
                end
            end
        end
    end
end

function M.refresh()
    local root = M.directory()
    if M.root ~= root then
        M.entries = {}
        M.root = root
    end
    local seen = {} ---@type table<string, boolean>
    M.scan_dir(root, root, seen)
    for path in pairs(M.entries) do
        if not seen[path] then
            M.entries[path] = nil
        end
    end
end

---@param path string
function M.update_file(path)
    local normalized = vim.fs.normalize(path)
    local root = M.directory()
    local prefix = root .. '/'
    if not vim.startswith(normalized, prefix) then
        return
    end
    if not M.has_extension(normalized) then
        return
    end
    local st = vim.uv.fs_stat(normalized)
    if not st or st.type ~= 'file' then
        M.entries[normalized] = nil
        return
    end
    local mtime = st.mtime and st.mtime.sec or 0
    local note = M.parse_file(normalized, root, mtime)
    if note then
        M.entries[normalized] = note
    end
end

---@return orgmd.notes.Note[]
function M.list()
    M.refresh()
    local notes = {} ---@type orgmd.notes.Note[]
    for _, note in pairs(M.entries) do
        notes[#notes + 1] = note
    end
    table.sort(notes, function(a, b)
        if a.mtime ~= b.mtime then
            return a.mtime > b.mtime
        end
        return a.title:lower() < b.title:lower()
    end)
    return notes
end

---@return orgmd.notes.TagInfo[]
function M.tags()
    M.refresh()
    local counts = {} ---@type table<string, integer>
    for _, note in pairs(M.entries) do
        for _, tag in ipairs(note.tags) do
            counts[tag] = (counts[tag] or 0) + 1
        end
    end
    local result = {} ---@type orgmd.notes.TagInfo[]
    for tag, count in pairs(counts) do
        result[#result + 1] = { tag = tag, count = count }
    end
    table.sort(result, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        return a.tag:lower() < b.tag:lower()
    end)
    return result
end

---@param tag string
---@return orgmd.notes.Note[]
function M.by_tag(tag)
    local notes = M.list()
    local result = {} ---@type orgmd.notes.Note[]
    for _, note in ipairs(notes) do
        if vim.tbl_contains(note.tags, tag) then
            result[#result + 1] = note
        end
    end
    return result
end

return M
