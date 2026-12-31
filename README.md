# orgmd.nvim

Markdown rendering, Emacs Org-mode 3-way headline cycling, and simple
Roam-style note taking for Neovim. This is a personal fork adding some stuff i
wanted, nothing fancy.

> Forked from [MeanderingProgrammer/render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim).
> All Markdown rendering capabilities and configuration options are inherited
> from upstream, see the [upstream Wiki](https://github.com/MeanderingProgrammer/render-markdown.nvim/wiki)
> for detailed rendering customization.

## Features

- **In-buffer Markdown rendering**: Headings, code blocks, tables, checkboxes,
  callouts, quotes, links, and org-style indentation (from `render-markdown.nvim`).
- **Emacs Org-mode 3-way headline cycling**:
  - Local (`<Tab>` on a heading): `FOLDED` → `CHILDREN` → `SUBTREE`.
  - Global (`<S-Tab>`): `OVERVIEW` → `CONTENTS` → `SHOW ALL`.
- **Link opening**: Click (`<LeftMouse>`) or press `<CR>` on any link — opens
  local files in the same buffer (like `oil.nvim`) and URLs externally via `vim.ui.open`.
- **Lightweight notes, tagging & search**:
  - Plain Markdown files with YAML frontmatter (`title`, `tags`).
  - Fast pure-Lua frontmatter index (no SQLite, no external CLI, no agenda/backlink bloat).
  - Works with `snacks.picker`, `telescope.nvim`, `fzf-lua`, `mini.pick`, or built-in `vim.ui.select`.

## Requirements

- Neovim `>= 0.11.0`
- [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) parsers:
  `markdown` and `markdown_inline` (optional: `html`, `yaml`)
- Optional icon provider: [mini.icons](https://github.com/nvim-mini/mini.icons)
  or [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons)
- Optional picker: `snacks.picker`, `telescope.nvim`, `fzf-lua`, or `mini.pick`
  (falls back to `vim.ui.select`)
- Optional inline images: [`snacks.nvim`](https://github.com/folke/snacks.nvim/blob/main/docs/image.md)
  (`image = { enabled = true }`)

## Install

### lazy.nvim

```lua
{
    'saucoide/orgmd.nvim',
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.nvim' },
    ---@module 'orgmd'
    ---@type orgmd.UserConfig
    opts = {},
}
```

## Headline Cycling

Emacs Org-mode visibility cycling for Markdown headings:

- **`<Tab>`** on a heading cycles `FOLDED` → `CHILDREN` (direct child headings
  visible, bodies hidden) → `SUBTREE` (fully expanded). Leaf headings toggle
  `FOLDED` ↔ `SUBTREE`. On non-heading lines, `<Tab>` passes through normally.
- **`<S-Tab>`** cycles the whole buffer: `OVERVIEW` (top-level headings only) →
  `CONTENTS` (all headings, no body text) → `SHOW ALL`.

```lua
require('orgmd').setup({
    fold = {
        enabled = true,
        initial = 'show_all', -- 'show_all' | 'overview' | 'contents'
        ellipsis = ' …',
        highlight = 'OrgmdFoldEllipsis',
        keymaps = {
            cycle = '<Tab>',
            cycle_global = '<S-Tab>',
        },
    },
})
```

## Link Opening

Click (`<LeftMouse>`) or press `<CR>` in Normal mode on any Markdown link
(`[label](dest)`, `<autolink>`, `[[wikilink]]`, reference link, or bare URL):

- **Local files** (relative paths, `~/...`, `/...`, optional `#heading` or `:line`)
  open directly in the current buffer via `:edit` (like `oil.nvim`).
- **External URLs** (`https://`, `http://`, `www.`, `mailto:`) open in your
  browser via `vim.ui.open` (same as `oil.nvim`'s `actions.open_external`).

```lua
require('orgmd').setup({
    link_open = {
        enabled = true,
        keymaps = {
            open = '<CR>',
            mouse = '<LeftMouse>', -- or '<2-LeftMouse>' / false
        },
    },
})
```

## Notes

Plain Markdown notes stored in `notes.directory` with YAML frontmatter tags:

- **Find or create** (`<leader>nf`): Search notes by title and tags with live
  preview. Press `<C-n>` (or `<CR>` with no matches) to create a new note from
  your query.
- **New note** (`<leader>nn`): Prompt for title and optional comma-separated
  tags, render template, and open.
- **Browse by tag** (`<leader>nt`): Pick a tag (with note counts) to filter
  matching notes.
- **Full-text search** (`<leader>ns`): Live grep across `notes.directory` using
  your picker.
- **Tag current note** (`<leader>na` / `<leader>nr`, buffer-local in Markdown):
  Add (pick existing or create new) or remove tags in YAML frontmatter.

```lua
require('orgmd').setup({
    notes = {
        enabled = true,
        directory = '~/notes',
        picker = 'auto', -- 'auto' | 'snacks' | 'telescope' | 'fzf-lua' | 'mini.pick' | 'select'
        filename = '${timestamp}-${slug}.md',
        extensions = { '.md' },
        template = {
            '---',
            'title: ${title}',
            'date: ${date}',
            'tags: [${tags}]',
            '---',
            '',
            '# ${title}',
            '',
        },
        keymaps = {
            find = '<leader>nf',       -- global
            new = '<leader>nn',        -- global
            tags = '<leader>nt',       -- global
            search = '<leader>ns',     -- global
            tag_add = '<leader>na',    -- buffer-local
            tag_remove = '<leader>nr', -- buffer-local
        },
    },
})
```

Set any keymap to `false` to disable it.

## Commands

| Command                       | Lua API                                | Description                                   |
| ----------------------------- | -------------------------------------- | --------------------------------------------- |
| `:Orgmd [enable]`             | `require('orgmd').enable()`            | Enable rendering globally                     |
| `:Orgmd disable`              | `require('orgmd').disable()`           | Disable rendering globally                    |
| `:Orgmd toggle`               | `require('orgmd').toggle()`            | Toggle rendering globally                     |
| `:Orgmd buf_enable`           | `require('orgmd').buf_enable()`        | Enable rendering for current buffer           |
| `:Orgmd buf_disable`          | `require('orgmd').buf_disable()`       | Disable rendering for current buffer          |
| `:Orgmd buf_toggle`           | `require('orgmd').buf_toggle()`        | Toggle rendering for current buffer           |
| `:Orgmd preview`              | `require('orgmd').preview()`           | Open rendered preview split                   |
| `:Orgmd expand` / `contract`  | `require('orgmd').expand()`            | Adjust anti-conceal margin                    |
| `:Orgmd config` / `log`       | `require('orgmd').config()`            | Inspect non-default config or open log        |
| `:Orgmd fold_cycle`           | `require('orgmd').fold_cycle()`        | Local 3-way headline cycle                    |
| `:Orgmd fold_global`          | `require('orgmd').fold_global()`       | Global 3-way buffer cycle                     |
| `:Orgmd fold_overview`        | `require('orgmd').fold_overview()`     | Fold buffer to top-level headings             |
| `:Orgmd fold_contents`        | `require('orgmd').fold_contents()`     | Show all headings, hide bodies                |
| `:Orgmd fold_show_all`        | `require('orgmd').fold_show_all()`     | Expand all headings and bodies                |
| `:Orgmd link_open`            | `require('orgmd').link_open()`         | Open link under cursor (file or browser)      |
| `:Orgmd note_find`            | `require('orgmd').note_find()`         | Find note or create new (`<C-n>`)             |
| `:Orgmd note_new [title]`     | `require('orgmd').note_new(title?)`    | Create a new note                             |
| `:Orgmd note_tags [tag]`      | `require('orgmd').note_tags(tag?)`     | Browse notes by tag                           |
| `:Orgmd note_search`          | `require('orgmd').note_search()`       | Full-text search across notes                 |
| `:Orgmd note_tag_add [tag]`   | `require('orgmd').note_tag_add(tag?)`  | Add a tag to the current note                 |
| `:Orgmd note_tag_remove [t]`  | `require('orgmd').note_tag_remove(t?)` | Remove a tag from the current note            |

## Rendering & Highlight Groups

All Markdown rendering options (`heading`, `code`, `bullet`, `checkbox`,
`quote`, `pipe_table`, `callout`, `link`, `indent`, etc.) work the same as
upstream `render-markdown.nvim`, with highlight groups prefixed with `Orgmd*`
(e.g. `OrgmdH1`, `OrgmdCode`, `OrgmdBullet`, `OrgmdFoldEllipsis`).

- Run `:checkhealth orgmd` to verify parsers, icons, and configuration.
- Run `:Orgmd config` to view active overrides.
- See `lua/orgmd/init.lua`, `lua/orgmd/settings.lua`, and `lua/orgmd/core/colors.lua`
  for all defaults, or `doc/troubleshooting.md`.

## Acknowledgments

- [MeanderingProgrammer/render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim):
  The original plugin this project is forked from.
