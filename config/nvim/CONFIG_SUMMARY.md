# Neovim Config — Current State Summary

> Snapshot taken 2026-11-30 · Neovim **v0.12.6** · ~600 lines of Lua · not under git

## 1. Layout

```
nvim/
├── init.lua                  # entry: options → keymaps → autocmds → lazy
├── lazy-lock.json            # 7 plugins pinned
├── ftplugin/                 # c, cpp, go, java, lua, python, rust, sh, conf
└── lua/
    ├── config/
    │   ├── options.lua       # editor options, leader, LSP enable
    │   ├── keymaps.lua       # 4 keymaps
    │   ├── autocmds.lua      # 2 autocmds
    │   └── lazy.lua          # lazy.nvim bootstrap + setup
    └── plugins/
        ├── colorscheme.lua   # loads custom theme (via plenary.nvim)
        ├── treesitter.lua
        ├── markdown.lua
        ├── themes/cherry-blossom.lua   # hand-written colorscheme
        └── ui/
            ├── lualine.lua             # ACTIVE statusline spec
            └── lualine/                # modular statusline (NOT loaded, see §7)
                ├── init.lua, config.lua, components.lua, colors.lua, utils.lua
```

Load order: `config.options` → `config.keymaps` → `config.autocmds` → `config.lazy`.
`init.lua` also has commented-out `require("config.lsp.mason")` / `require("config.lsp")` — those files don't exist.

## 2. Plugins (lazy.nvim)

| Plugin | Purpose | Notes |
|---|---|---|
| `folke/lazy.nvim` | Plugin manager | Rounded border UI; imports `plugins` and `plugins.ui` |
| `nvim-lua/plenary.nvim` | Lua utility lib | Used only as a host to run the custom theme (`lazy=false`, `priority=1000`) |
| `nvim-treesitter/nvim-treesitter` (`main` branch) | Syntax highlighting | Starts TS on every normal buffer < 512 KB. No parser list is configured |
| `MeanderingProgrammer/render-markdown.nvim` | Pretty markdown in-buffer | `line_breaks = true` |
| `nvim-mini/mini.nvim` | Dependency of render-markdown (icons) | Whole suite installed, nothing else used |
| `nvim-lualine/lualine.nvim` | Statusline | |
| `nvim-tree/nvim-web-devicons` | Icons for lualine | |

**Installed Treesitter parsers** (in `~/.local/share/nvim/site/parser`): `c`, `cpp`, `java`, `python`, `comment` + the ones bundled with Neovim (`lua`, `vim`, `vimdoc`, `query`, `markdown`, `markdown_inline`, `c`).

## 3. Options (`lua/config/options.lua`)

**Appearance**
- `termguicolors`, `number` + `relativenumber`, `cursorline`
- `signcolumn = "yes:2"` (always 2 columns), `scrolloff = 8`, `wrap = false`
- `list` on, with `trail=·`, `nbsp=◇`, `tab=→ `, `extends=▸`, `precedes=◂`

**Indentation** — 4 spaces everywhere (`expandtab`, `shiftwidth/tabstop/softtabstop = 4`), `smartindent`, `autoindent`

**Editing**
- `clipboard = "unnamedplus"` (system clipboard)
- `undofile` (persistent undo), `swapfile` on, no backup files, `autoread`
- `ignorecase` + `smartcase` search
- `splitright`, `splitbelow`, `splitkeep = "screen"`
- `smoothscroll`, `inccommand = "split"` (live `:s` preview), `confirm`
- `history = 100`

**Performance** — `timeoutlen = 500`, `updatetime = 200`, `lazyredraw`, `diffopt += linematch:60`

**Leader** — `<Space>` for both `mapleader` and `maplocalleader`

**LSP** — `vim.lsp.enable("jdtls")` (only LSP line in the config)

## 4. Keymaps (`lua/config/keymaps.lua`)

| Mode | Key | Action |
|---|---|---|
| n | `<C-Down>` | Next paragraph (`}`) |
| n | `<C-Up>` | Previous paragraph (`{`) |
| i | `<C-Down>` | Next paragraph without leaving insert |
| i | `<C-Up>` | Previous paragraph without leaving insert |

No leader mappings are defined yet.

## 5. Autocommands (`lua/config/autocmds.lua`)

1. **`ColorScheme`** → set `fillchars.eob = "~"` and colour `EndOfBuffer` `#af9eaa`.
2. **`FileType python`** → re-enable regex syntax and use `python#GetIndent` as `indentexpr` (workaround for Python indentation under Treesitter).

Plus, in `treesitter.lua`: a `UserTreesitter` group that runs `vim.treesitter.start()` on every `FileType` (skips special buffers and files > 512 KB).

## 6. UI

**Theme: "cherryblossom"** (`lua/plugins/themes/cherry-blossom.lua`) — hand-rolled dark pink/sakura palette (`bg #120A10`, accent `#FF8FC7`). Defines highlights for:
- Core UI, popup menu, floats, statusline, tabline
- Syntax groups + basic Treesitter `@` captures
- Diagnostics (with undercurl), diff, LSP references
- Pre-styled for plugins that are **not installed**: GitSigns, Telescope, NvimTree

**Statusline (lualine)** — `theme = "auto"`, powerline separators, per-window (not global):
- left: `mode` · `branch` (peach, bold) · `diff` · `diagnostics` · `filename`
- right: `encoding` · `fileformat` · `filetype` · `progress` · `location`

**Other** — `LazyBorder` highlight hard-coded to Catppuccin-like colours (`#313244` / `#1e1e2e`).

## 7. Issues / dead code found

| # | Where | What |
|---|---|---|
| 1 | `options.lua:80` | `vim.lsp.enable("jdtls")` does nothing: no `lsp/jdtls.lua` and no `nvim-lspconfig`, so `vim.lsp.config.jdtls` is empty. **There is effectively no LSP.** |
| 2 | `plugins/ui/lualine/` | Both `ui/lualine.lua` and `ui/lualine/init.lua` resolve to module `plugins.ui.lualine`; Neovim picks `lualine.lua`. The whole modular `lualine/` folder (components, colors, utils, config) is never loaded. |
| 3 | `options.lua:16-21` | Custom `LineNr`/`LineNrAbove`/`LineNrBelow`/`CursorLineNr` colours are wiped by the theme's `highlight clear` (confirmed: `LineNr` ends up `#8E7A88`). |
| 4 | `autocmds.lua:1` | The theme is applied by calling `setup()` directly, not via `:colorscheme`, so the `ColorScheme` autocmd never fires. |
| 5 | `colorscheme.lua` | Theme is hosted inside `plenary.nvim`'s `config` — works, but a hack; it should be a real `colors/cherryblossom.lua`. |
| 6 | `ftplugin/*.lua` | All 9 files set the same 4-space settings that are already global — redundant. |
| 7 | `treesitter.lua` | No parser install list (the `main` branch needs `require("nvim-treesitter").install{...}`); no go/rust/bash/lua-extra parsers despite ftplugins for them. |
| 8 | `options.lua` | `undofile` set twice; `history = 100` is far lower than the default 10000. |
| 9 | `lazy.lua:37-48` | Old commented-out setup block left in. |
| 10 | `markdown.lua` | Pulls all of `mini.nvim` just for icons (`mini.icons` or the existing `nvim-web-devicons` would do). |

## 8. What a "mini IDE" is still missing

| Area | Status |
|---|---|
| LSP (go-to-def, hover, rename, diagnostics) | ❌ none working |
| LSP/tool installer (e.g. Mason) | ❌ |
| Autocompletion + snippets | ❌ (only built-in `<C-n>`) |
| Fuzzy finder (files, grep, buffers) | ❌ |
| File explorer | ❌ (only netrw) |
| Git signs / blame / diff | ❌ (branch/diff in statusline only) |
| Formatting / linting | ❌ |
| Keymap discoverability (which-key) | ❌ |
| Debugging (DAP) | ❌ |
| Integrated terminal toggle | ❌ |
| Syntax highlighting (Treesitter) | ✅ partial (5 parsers) |
| Statusline | ✅ |
| Colorscheme | ✅ custom |
| Markdown rendering | ✅ |
| Sensible editor defaults | ✅ |

Languages implied by `ftplugin/` and parsers: **C, C++, Java, Python, Go, Rust, Lua, Shell**.
