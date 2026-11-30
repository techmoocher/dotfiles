# Neovim Config — Summary

> Snapshot: 2026-11-30 (Phase 1.1: indentation guides) · Neovim **v0.12.6** · lazy.nvim · 6 plugins
> Live config: `~/.config/nvim` · Repo snapshot: `~/workspace/dotfiles/config/nvim`

## 1. Layout

```
nvim/
├── init.lua                    # entry point (load order below)
├── lazy-lock.json              # pinned plugin commits
├── CONFIG_SUMMARY.md           # this file
├── colors/
│   └── cherryblossom.lua       # custom colorscheme (owns all theme highlights)
└── lua/
    ├── config/
    │   ├── options.lua         # editor options, leader, providers
    │   ├── keymaps.lua         # 4 keymaps
    │   ├── autocmds.lua        # Python indent workaround
    │   └── lazy.lua            # lazy.nvim bootstrap + setup
    └── plugins/
        ├── treesitter.lua      # parser list + highlight autocmd
        ├── markdown.lua        # render-markdown.nvim
        └── ui/
            ├── indent.lua      # indentation guides (indent-blankline.nvim)
            └── lualine.lua     # statusline
```

**Load order** (`init.lua`): `config.options` → `config.keymaps` → `config.autocmds` →
`:colorscheme cherryblossom` → `config.lazy` (plugins).
The theme is applied before plugins so lualine's `theme = "auto"` reads its colors.

## 2. Plugins

| Plugin | Commit | Purpose |
|---|---|---|
| `folke/lazy.nvim` | `306a0552` | Plugin manager (rounded UI border, luarocks disabled) |
| `nvim-treesitter/nvim-treesitter` (`main`) | `d3b72927` | Parser/query installer; not lazy-loadable |
| `MeanderingProgrammer/render-markdown.nvim` | `a67f8261` (v8.14.13) | In-buffer markdown rendering |
| `nvim-lualine/lualine.nvim` | `221ce6b2` | Per-window statusline |
| `nvim-tree/nvim-web-devicons` | `0dc0cfb0` | Icons for lualine and render-markdown |
| `lukas-reineke/indent-blankline.nvim` | `fbc6d882` (v3.11.0, `master`) | Indentation guides + Treesitter scope; loads on `BufReadPost`/`BufNewFile` |

**Version policy:** plugin specs track the latest upstream revision of their default branch. No `version`, `tag` or `commit` constraints unless one is required for compatibility or stability; such an exception must be commented in the spec and listed here. Reproducibility comes from `lazy-lock.json`, which lazy.nvim updates. Update one plugin at a time (`:Lazy update <name>`) when working on it, and review the lockfile diff. (nvim-treesitter's `branch = "main"` selects its maintained rewrite branch; it isn't a version pin.)

## 2a. Indentation guides (`lua/plugins/ui/indent.lua`)

- **Guides:** `│` for spaces and for leading tabs. In Go, the leading `→` tab markers become guides; mid-line tabs still show `→` and trailing `·` is unchanged.
- **Scope:** highlights the current Treesitter scope (`show_start`/`show_end` off). For Python that's the enclosing function, not the `if`. Files without a parser get guides but no scope.
- **Excluded:**
  - ibl's defaults: help, checkhealth, man, gitcommit, plus the terminal/nofile/quickfix/prompt buftypes, which also covers the Lazy UI
  - `markdown` (render-markdown draws its own layout)
  - files over 512 KB: an `ACTIVE` hook that checks the file size once per buffer and caches it in `b:ibl_small_file`
- **Toggle:** `:IBLToggle` / `:IBLToggleScope` (native commands; no keymaps). Commands exist once a file has been opened.
- **Colours** come from the colorscheme (`IblIndent`, `IblScope`).

## 3. Options (`lua/config/options.lua`)

- **Appearance:** `termguicolors`, `number` + `relativenumber`, `cursorline`, `signcolumn = "yes:2"`, `scrolloff = 8`, `nowrap`, `list` with `trail=· nbsp=◇ tab=→  extends=▸ precedes=◂`
- **Indentation:** 4 spaces (`expandtab`, `shiftwidth/tabstop/softtabstop = 4`) and `autoindent`. Language indentation comes from Neovim's runtime indent scripts (`indentexpr`/`cindent`); `smartindent` isn't used. Neovim's runtime ftplugins may override per language: **Go uses tabs** (gofmt style). Put overrides in `after/ftplugin/<ft>.lua`.
- **Editing:** `clipboard = "unnamedplus"` (wl-copy on Wayland), `undofile`, `swapfile`, `autoread`, `ignorecase` + `smartcase`, `splitright`, `splitbelow`, `splitkeep = "screen"`, `smoothscroll`, `inccommand = "split"`, `confirm`, `history = 1000`
- **Saving:** `nobackup` (no permanent `file~`). `writebackup` stays on (default), so a failed write doesn't lose the file. `backupcopy = "yes"` saves in place, keeping the inode (file watchers, hard links, bind mounts)
- **Performance/timing:** `diffopt += linematch:60`, `timeoutlen = 500`, `updatetime = 200`
- **Leader:** `<Space>` (leader and localleader), set before lazy.nvim loads
- **Providers:** python3, node, perl, ruby disabled (no remote plugins; skips a ~190 ms probe on Python files)

## 4. Keymaps (`lua/config/keymaps.lua`)

| Mode | Key | Action |
|---|---|---|
| n | `<C-Down>` / `<C-Up>` | Next / previous paragraph (`}` / `{`) |
| i | `<C-Down>` / `<C-Up>` | Same, without leaving insert (`<C-o>}` / `<C-o>{`) |

## 5. Autocommands

| Group | Event | Purpose |
|---|---|---|
| `UserConfig` (`config/autocmds.lua`) | `FileType python` | Re-enables regex syntax (scheduled) because `python#GetIndent` reads syntax IDs and `vim.treesitter.start()` turns syntax off |
| `UserTreesitter` (`plugins/treesitter.lua`) | `FileType` | Starts Treesitter highlighting in normal buffers (`buftype == ""`) whose file is ≤ 512 KB; silently skips filetypes without a parser |

## 6. Colorscheme

`colors/cherryblossom.lua` is a native colorscheme (`:colorscheme cherryblossom`, sets `g:colors_name`, fires `ColorScheme`). Palette: background `#120A10`, accent `#FF8FC7`. It is the single owner of theme highlights: core UI, syntax, Treesitter fallbacks, diagnostics, diff, LSP references, indent guides (`IblIndent` = `border #3A2232`, `IblScope` = `mauve #B96F99`), and pre-styled Telescope/NvimTree/GitSigns groups. Lazy's window uses `NormalFloat`/`FloatBorder` from the theme. Don't redefine these groups elsewhere.

## 7. Treesitter

- **Installed by nvim-treesitter** (into `~/.local/share/nvim/site`): `bash c comment cpp go java python rust`. `comment` highlights TODO/FIXME/NOTE in comments.
- **Bundled with Neovim (not listed on purpose):** `lua markdown markdown_inline query vim vimdoc`.
- `c` is listed despite being bundled: nvim-treesitter's cpp queries inherit its own c queries.
- `require("nvim-treesitter").install(parsers)` runs at startup. It is asynchronous and installs only **missing** parsers (no network and ~2 ms when everything is present).
- **Indentation** is not Treesitter-based (upstream marks it experimental). Languages use Neovim's runtime indent scripts (`python#GetIndent`, `cindent`, `GetJavaIndent`, …).

## 8. External requirements

Neovim ≥ 0.12, `git`, `curl`, `tar`, `tree-sitter` CLI ≥ 0.26.1 (package manager, not npm), a C compiler (gcc), `wl-copy`/`wl-paste` for the clipboard. A Nerd Font is assumed (statusline, icons).

## 9. Maintenance

| Task | How |
|---|---|
| Add a parser | Add it to `parsers` in `lua/plugins/treesitter.lua` and restart (installs in the background; `:e` reloads an open buffer), or `:TSInstall <lang>` |
| Update parsers | `:TSUpdate`. Runs automatically after nvim-treesitter updates (`build`). Parser revisions are pinned by the nvim-treesitter commit |
| Update plugins | `:Lazy update <name>` for one plugin (or `:Lazy update` for all), then review the `lazy-lock.json` diff before committing |
| Restore locked revisions | `:Lazy restore`, then `:TSUpdate` |
| Remove unused plugins | `:Lazy clean` (updates `lazy-lock.json`) |
| Health | `:checkhealth` (expected: 0 errors; render-markdown warns about optional html/latex/yaml parsers) |
| Sync to dotfiles | Review `diff -r ~/.config/nvim ~/workspace/dotfiles/config/nvim`, copy changed files, remove deleted ones, check `git -C ~/workspace/dotfiles status` |

## 10. Known issues and limitations

- **C++:** the first C++ file in a session costs ~0.5 s to compile the highlight queries (inherent to the large cpp grammar; cached for the rest of the session).
- **Parsers are compiled locally;** the `.so` files are not versioned (only their source revisions are, via the nvim-treesitter commit).
- **Fresh-machine bootstrap** clones lazy.nvim's `stable` tag rather than the locked commit, and in a fresh environment `:Lazy restore` leaves lazy.nvim there and drops its lockfile entry. The difference is CI-only commits today; don't commit such a lockfile change blindly.
- **Indent styles worth revisiting:**
  - Python hanging indent of +8 (Vim default `g:python_indent`)
  - C/C++ `cinoptions` defaults
- **lualine branch colour** `#FAB387` isn't from the Cherry Blossom palette.
- **Indent guides:**
  - they update with ibl's 200 ms debounce after cursor movement or edits
  - opening the first file costs ~5–10 ms extra (plugin load + first refresh)
  - the 512 KB limit is duplicated in `plugins/treesitter.lua` and `plugins/ui/indent.lua`
- **No LSP, completion, finder, file explorer, git signs or terminal management yet** (later phases).
