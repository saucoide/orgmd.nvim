---@class orgmd.notes.Frontmatter
---@field title? string
---@field tags string[]
---@field has_frontmatter boolean
---@field fm_end? integer 1-indexed closing line of frontmatter

---@class orgmd.notes.FrontmatterUtil
local M = {}

---@param value string
---@return string
local function trim(value)
    return (value:gsub('^%s+', ''):gsub('%s+$', ''))
end

---@param value string
---@return string
local function unquote(value)
    local s = trim(value)
    if (#s >= 2 and s:sub(1, 1) == '"' and s:sub(-1) == '"')
        or (#s >= 2 and s:sub(1, 1) == "'" and s:sub(-1) == "'")
    then
        return s:sub(2, -2)
    end
    return s
end

---@param raw string
---@return string?
function M.normalize_tag(raw)
    local tag = unquote(raw)
    tag = tag:gsub('^#+', '')
    tag = trim(tag)
    return #tag > 0 and tag or nil
end

---@param raw string
---@return string[]
function M.parse_tags_value(raw)
    local s = trim(raw)
    if s:sub(1, 1) == '[' and s:sub(-1) == ']' then
        s = s:sub(2, -2)
    end
    local tags = {} ---@type string[]
    local seen = {} ---@type table<string, boolean>
    for part in s:gmatch('[^,]+') do
        local tag = M.normalize_tag(part)
        if tag and not seen[tag] then
            seen[tag] = true
            tags[#tags + 1] = tag
        end
    end
    return tags
end

---@param lines string[]
---@return orgmd.notes.Frontmatter
function M.parse_lines(lines)
    local title = nil ---@type string?
    local tags = {} ---@type string[]
    local seen = {} ---@type table<string, boolean>
    local has_fm = false
    local fm_end = nil ---@type integer?

    if #lines >= 1 and lines[1]:match('^%-%-%-%s*$') then
        for i = 2, #lines do
            if lines[i]:match('^%-%-%-%s*$') or lines[i]:match('^%.%.%.%s*$') then
                has_fm = true
                fm_end = i
                break
            end
        end
    end

    if has_fm and fm_end then
        local in_tags_list = false
        for i = 2, fm_end - 1 do
            local line = lines[i]
            if in_tags_list then
                local item = line:match('^%s+%-%s+(.+)$')
                if item then
                    local tag = M.normalize_tag(item)
                    if tag and not seen[tag] then
                        seen[tag] = true
                        tags[#tags + 1] = tag
                    end
                elseif line:match('^%S') then
                    in_tags_list = false
                end
            end

            if not in_tags_list then
                local key, val = line:match('^([%w_%-]+)%s*:%s*(.*)$')
                if key then
                    key = key:lower()
                    if key == 'title' then
                        local parsed = unquote(val)
                        if #parsed > 0 then
                            title = parsed
                        end
                    elseif key == 'tags' then
                        if trim(val) == '' then
                            in_tags_list = true
                        else
                            for _, tag in ipairs(M.parse_tags_value(val)) do
                                if not seen[tag] then
                                    seen[tag] = true
                                    tags[#tags + 1] = tag
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if not title then
        local start_row = (has_fm and fm_end) and (fm_end + 1) or 1
        for i = start_row, #lines do
            local heading = lines[i]:match('^#%s+(.+)$')
            if heading then
                title = trim(heading)
                break
            end
        end
    end

    ---@type orgmd.notes.Frontmatter
    return {
        title = title,
        tags = tags,
        has_frontmatter = has_fm,
        fm_end = fm_end,
    }
end

---@param text string
---@return orgmd.notes.Frontmatter
function M.parse(text)
    local lines = vim.split(text, '\r?\n', { plain = false })
    return M.parse_lines(lines)
end

---@param tags string[]
---@return string
function M.format_tags(tags)
    local parts = {} ---@type string[]
    for _, tag in ipairs(tags) do
        if tag:find('[,%s%[%]"\']') then
            parts[#parts + 1] = ('"%s"'):format(tag:gsub('"', '\\"'))
        else
            parts[#parts + 1] = tag
        end
    end
    return table.concat(parts, ', ')
end

---@param buf integer
---@param tags string[]
function M.write_tags(buf, tags)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local parsed = M.parse_lines(lines)
    local formatted = ('tags: [%s]'):format(M.format_tags(tags))

    if not parsed.has_frontmatter or not parsed.fm_end then
        local fallback_title = parsed.title
            or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ':t:r')
        local header = {
            '---',
            ('title: %s'):format(fallback_title),
            formatted,
            '---',
            '',
        }
        vim.api.nvim_buf_set_lines(buf, 0, 0, false, header)
        return
    end

    local tag_start = nil ---@type integer?
    local tag_end = nil ---@type integer?
    for i = 2, parsed.fm_end - 1 do
        local key, val = lines[i]:match('^([%w_%-]+)%s*:%s*(.*)$')
        if key and key:lower() == 'tags' then
            tag_start = i
            tag_end = i
            if trim(val) == '' then
                for j = i + 1, parsed.fm_end - 1 do
                    if lines[j]:match('^%s+%-%s+') or lines[j]:match('^%s*$') then
                        tag_end = j
                    else
                        break
                    end
                end
            end
            break
        end
    end

    if tag_start and tag_end then
        vim.api.nvim_buf_set_lines(buf, tag_start - 1, tag_end, false, {
            formatted,
        })
    else
        vim.api.nvim_buf_set_lines(
            buf,
            parsed.fm_end - 1,
            parsed.fm_end - 1,
            false,
            { formatted }
        )
    end
end

---@param buf integer
---@param raw_tag string
---@return boolean added
function M.add_tag(buf, raw_tag)
    local tag = M.normalize_tag(raw_tag)
    if not tag then
        return false
    end
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local parsed = M.parse_lines(lines)
    if vim.tbl_contains(parsed.tags, tag) then
        return false
    end
    local next_tags = vim.deepcopy(parsed.tags)
    next_tags[#next_tags + 1] = tag
    M.write_tags(buf, next_tags)
    return true
end

---@param buf integer
---@param raw_tag string
---@return boolean removed
function M.remove_tag(buf, raw_tag)
    local tag = M.normalize_tag(raw_tag)
    if not tag then
        return false
    end
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local parsed = M.parse_lines(lines)
    local next_tags = {} ---@type string[]
    local removed = false
    for _, existing in ipairs(parsed.tags) do
        if existing == tag then
            removed = true
        else
            next_tags[#next_tags + 1] = existing
        end
    end
    if not removed then
        return false
    end
    M.write_tags(buf, next_tags)
    return true
end

---@param title string
---@return string
function M.slugify(title)
    local slug = title:lower()
    slug = slug:gsub('[^%w%s%-_]', '')
    slug = slug:gsub('[%s_]+', '-')
    slug = slug:gsub('%-+', '-')
    slug = slug:gsub('^%-+', ''):gsub('%-+$', '')
    return #slug > 0 and slug or 'note'
end

---@param template string[]
---@param vars table<string, string>
---@return string[]
function M.render_template(template, vars)
    local result = {} ---@type string[]
    for _, line in ipairs(template) do
        local rendered = line:gsub('%${([%w_]+)}', function(key)
            return vars[key] or ''
        end)
        result[#result + 1] = rendered
    end
    return result
end

return M
