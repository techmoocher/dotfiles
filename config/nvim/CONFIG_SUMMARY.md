# Neovim Config — Summary

> Snapshot: 2026-12-02 (Phase 2.1: file explorer) · Neovim **v0.12.6** · lazy.nvim · 9 plugins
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
        ├── nvim-treesitter.lua # parser list + highlight autocmd
        ├── render-markdown.lua # in-buffer markdown rendering
        ├── gitsigns.lua        # Git hunk signs, previews, staging
        ├── nvim-autopairs.lua  # bracket/quote pairing
        └── ui/
            ├── indent-blankline.lua  # indentation guides
            ├── lualine.lua     # statusline
            └── nvim-tree.lua   # file explorer sidebar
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
| `lewis6991/gitsigns.nvim` | `8ea60d7e` (`main`, 2026-11-27; after v2.1.0) | Git hunk signs, previews, (un)staging, `ih` text object; loads on `BufReadPre`/`BufNewFile` |
| `windwp/nvim-autopairs` | `3172f40c` (`master`, 2026-10-10; after 0.10.0) | Bracket/quote pairing; loads on `InsertEnter` |
| `nvim-tree/nvim-tree.lua` | `5e2baa1e` (`master`, 2026-12-01; after v1.20.0) | File explorer sidebar; loads on `<leader>e`/`<leader>E` or its commands |

Plugin files are named after the plugin's repository (`lua/plugins/<repo-name>.lua`); UI-only plugins live in `lua/plugins/ui/`.

**Version policy:** plugin specs track the latest upstream revision of their default branch. No `version`, `tag` or `commit` constraints unless one is required for compatibility or stability; such an exception must be commented in the spec and listed here. Reproducibility comes from `lazy-lock.json`, which lazy.nvim updates. Update one plugin at a time (`:Lazy update <name>`) when working on it, and review the lockfile diff. (nvim-treesitter's `branch = "main"` selects its maintained rewrite branch; it isn't a version pin.)

## 2a. Indentation guides (`lua/plugins/ui/indent-blankline.lua`)

- **Guides:** `│` for spaces and for leading tabs. In Go, the leading `→` tab markers become guides; mid-line tabs still show `→` and trailing `·` is unchanged.
- **Scope:** highlights the current Treesitter scope (`show_start`/`show_end` off). For Python that's the enclosing function, not the `if`. Files without a parser get guides but no scope.
- **Excluded:**
  - ibl's defaults: help, checkhealth, man, gitcommit, plus the terminal/nofile/quickfix/prompt buftypes, which also covers the Lazy UI
  - `markdown` (render-markdown draws its own layout)
  - files over 512 KB: an `ACTIVE` hook that checks the file size once per buffer and caches it in `b:ibl_small_file`
- **Toggle:** `:IBLToggle` / `:IBLToggleScope` (native commands; no keymaps). Commands exist once a file has been opened.
- **Colours** come from the colorscheme (`IblIndent`, `IblScope`).

## 2b. Git (`lua/plugins/gitsigns.lua`, gitsigns.nvim)

Lightweight hunk-level Git in the gutter; not a full Git client. Diffs are against the **index**.

**Gutter**

| Change | Unstaged | Staged |
|---|---|---|
| Added | `┃` green | `│` dimmed green |
| Modified | `┃` blue | `│` dimmed blue |
| Deleted | `▁` red | `▁` dimmed red |
| Top deletion | `▔` red | `▔` dimmed red |
| Modified + deleted | `~` blue | `~` dimmed blue |
| Untracked | `┆` green | — |

- **Colours:** come from `GitSignsAdd`/`Change`/`Delete` in the colorscheme. gitsigns derives the other groups itself: staged at 50% brightness, untracked → Add, top-delete → Delete, change-delete → Change, previews → `DiffAdd`/`DiffDelete`.
- **`~` is rare:** `diffopt` contains `linematch`, so gitsigns usually splits "change + delete" into separate change and delete hunks.
- **Untracked files** get `┆` signs (`attach_to_untracked`). Ignored files attach but show nothing. Files outside a repository aren't attached.
- **Off by default:** whole-line highlights, line-number highlights, word diff and line blame. Watching `.git` is on, so outside `git add`/`commit` updates the signs.

**Keymaps** (buffer-local, only in attached buffers)

| Key | Mode | Action |
|---|---|---|
| `]h` / `[h` | n | Next / previous unstaged hunk (accepts a count; wraps with `'wrapscan'`; `[h` lands on the hunk's last line). Native `]c`/`[c` unchanged |
| `<leader>hp` | n | Floating hunk preview (rounded border) |
| `<leader>hi` | n | Inline hunk preview |
| `<leader>hs` | n | Stage the hunk; on a staged hunk, unstage it |
| `<leader>hs` | x | Stage/unstage only the selected lines (selection direction doesn't matter) |
| `<leader>hd` | n | Diff against the index in a split (the index side is editable; close with `:q`) |
| `ih` | o, x | Git hunk text object (`dih`, `yih`, `vih`) |

**Commands**
- No keymaps (destructive, discard uncommitted changes): `:Gitsigns reset_hunk`, `:Gitsigns reset_buffer`.
- Others: `:Gitsigns blame_line`, `:Gitsigns blame`, `:Gitsigns toggle_current_line_blame`, `:Gitsigns setqflist`, `:Gitsigns diffthis <rev>`, `:Gitsigns stage_buffer`. See `:h gitsigns`.

**Optional line blame (disabled).** To enable, uncomment three things:
1. the `current_line_blame*` block in `lua/plugins/gitsigns.lua`;
2. the `<leader>hb` (full blame popup) and `<leader>hB` (toggle) mappings in `on_attach`;
3. `GitSignsCurrentLineBlame` in `colors/cherryblossom.lua`.

Then restart. Format: `<author>, <YYYY-MM-DD>, <sha>`, right-aligned, after 500 ms, hidden while Neovim is unfocused; uncommitted lines show `Uncommitted changes`. Notes:
- your own commits show as **`You`** (upstream behaviour);
- `<abbrev_sha>` is 8 characters;
- on lines that fill the window nothing is shown;
- in narrow splits the text is clipped at the window edge.

**Performance** (measured 2026-11-30)
- **Load and attach:** loading costs ~7 ms on the first file read. Attaching happens asynchronously ~30–100 ms after startup.
- **Updates:** signs update ~100 ms after an edit (the `update_debounce`), and `nav_hunk` takes <1 ms. A 640 KB tracked file needs ~140 ms per edit update, so the 512 KB policy isn't applied: gitsigns keeps its own 40,000-line limit.
- **Untracked files:** 5000 of them in a repo don't slow attaching.
- **Outside a repo:** 4 short `git` calls when opening the file, none afterwards.

## 2c. Bracket and quote pairing (`lua/plugins/nvim-autopairs.lua`)

Loads on the first `InsertEnter`. The plugin is set up before the first typed character, so that character already pairs. Upstream defaults are kept; only two options are set:
- `enabled`: pair only when `buftype == ""` (normal file buffers);
- `disable_in_visualblock = true`.

**Behaviour**
- **Pairs:** `()` `[]` `{}` `""` `''` ` `` `. No `<>`.
- **Closers:** typing an existing closer moves over it.
- **Backspace:**
  - in an empty pair it deletes both characters;
  - inside a non-empty pair it deletes one character;
  - elsewhere it behaves normally.
- **Enter:** between `{}`/`()`/`[]` it expands to three lines, indented by the language's own indent rules (Go gets a real tab).
- **When it doesn't pair:**
  - an opener typed before a word character (`(foo`);
  - when the line already has an unmatched closer (`call(|)` doesn't add another `)`);
  - after a backslash;
  - apostrophes after a letter (`don't`, `it's`, Rust lifetimes `'a`).
- **Language rules (built in):**
  - Python `"""` → `""""""` (Enter between them expands);
  - Markdown ```` ``` ```` → ```` `````` ```` (code fence; Enter expands);
  - Lua `[[` → `[[]]`;
  - C++ `<>` in templates and `#include <...>` aren't paired.
- **Off:** while recording or running macros, in Replace mode and in visual-block insert. `<C-v>` inserts a literal. Pasted text isn't touched.
- **Undo:** an auto-pair adds an undo break (upstream `break_undo`), so `u` after `i(abc<Esc>` first restores `()`, and a second `u` clears it. Dot-repeat reproduces the pair.
- **Treesitter:** not used (`check_ts = false`), so pairing also works in files with no parser and in files over 512 KB.

**Excluded buffers**
- **Not paired:** prompt, nofile, terminal, help and quickfix buffers, the Lazy UI (nomodifiable or `buftype ~= ""`), the command line (no cmdline mappings), and upstream's filetype list (`TelescopePrompt`, `spectre_panel`, `snacks_picker_input`).
- **Global `<CR>`:** the `<CR>` insert mapping is global, but in excluded buffers autopairs has no rules, so `<CR>` stays a plain Enter (verified: prompt buffers still submit) and `<BS>` stays plain.

**Toggle** (no keymaps): `:lua require("nvim-autopairs").toggle()`, `.disable()`, `.enable()`. These work at any time: before the first insert, lazy.nvim loads the plugin on `require`. State is global (all buffers).

**Future completion phase:** the global `<CR>` mapping (`completion_confirm`) is designed to work with a completion menu: with the popup menu visible it inserts a plain `<CR>`. When adding a completion plugin, decide whether its confirm key stays `<CR>` and wire its "insert `(` after function confirm" via `nvim-autopairs.completion.<plugin>` instead of adding another pairing plugin.

## 2d. File explorer (`lua/plugins/ui/nvim-tree.lua`)

A persistent left sidebar, 30 columns wide (upstream default; resizable with the usual `<C-w>` commands). The width resets to 30 when reopened, but expanded folders are kept. Closed at startup; no dashboard.

**Keymaps**

| Key | Action |
|---|---|
| `<leader>e` | Toggle the explorer (`:NvimTreeToggle`) |
| `<leader>E` | Reveal the current file (`:NvimTreeFindFile`) |

Commands that also load it: `:NvimTreeToggle`, `:NvimTreeFindFile`, `:NvimTreeFocus`.

**Inside the tree** (upstream defaults; `g?` shows all)

| Key | Action |
|---|---|
| `<CR>` / `o` | Open the file, or expand/collapse a folder |
| `<C-v>` / `<C-x>` / `<C-t>` | Open in a vertical split / horizontal split / new tab |
| `a` | Create (end with `/` for a folder) |
| `r` | Rename |
| `d` | Delete (asks `y/N`) |
| `D` | Move to trash (asks; needs a trash command) |
| `x` / `c` / `p` | Cut / copy / paste |
| `y` / `Y` / `gy` | Copy name / relative path / absolute path |
| `R` | Refresh |
| `H` | Toggle dotfiles |
| `I` | Toggle git-ignored files |
| `U` | Toggle custom filter (shows `.git`) |
| `f` / `F` | Live filter / clear it |
| `-` / `<C-]>` | Root up a level / set root to folder |
| `q` | Close the tree |

**Visibility.** Dotfiles such as `.gitignore` and `.env` are shown. Git-ignored files and the `.git` folder are hidden (`filters.custom = { "^\\.git$" }`). `H`/`I`/`U` toggle these for the session.

**Root and working directory.** The tree root is Neovim's working directory at the time the tree opens, not the Git root. Started from `proj/src`, the root is `src`.
- **Files outside the root** (e.g. `:e ../other/x.py`) don't change the root (`update_focused_file.update_root` off), and `<leader>E` doesn't follow them.
- **Inside the root,** the tree follows the active file (`update_focused_file`).
- **Changing the root** explicitly: `-`, `<C-]>`, or `:NvimTreeOpen <dir>`. `:cd` doesn't move an open tree (`sync_root_with_cwd` off).

**netrw is kept.** `hijack_netrw = false` and `hijack_directories` are disabled because the tree is lazy-loaded. `nvim .` and directory buffers still open netrw, and `<leader>e` then opens the tree beside it.

**Opening files.**
- **Target window:** files open in an editor window, never in the tree.
- **Window picker:** with several editor windows, upstream's picker labels them A/B/… in the statuslines. Help, quickfix, terminal and `nofile` windows are excluded.
- **Existing windows:** a buffer that's already visible is focused, not reopened.
- **Unsaved buffers:** these are kept (the buffer is hidden, not discarded).
- **Last window:** if the tree becomes the last window it stays open full-width, and `:q` then quits.

**Git.** File and folder icons show status: `✗` modified, `★` untracked, `✓` staged, `◌` ignored. They update through filesystem watchers when Git changes outside Neovim. This is separate from the gitsigns signs in editor buffers.

**Integration.**
- **Not active in the tree buffer:** indent guides, autopairs (the live-filter prompt is `nofile`) and Treesitter highlighting.
- **Statusline:** lualine shows only the directory in the tree window (`extensions = { "nvim-tree" }`).

**Performance** (2026-12-02):
- **Startup:** unchanged (not loaded at startup; A/B medians 22.9 → 23.5 ms empty, 84.0 → 83.7 ms Python file).
- **First open:** ~40–60 ms, including a 9–18 ms plugin load.
- **Reopen:** ~20–35 ms.

## 3. Options (`lua/config/options.lua`)

- **Appearance:** `termguicolors`, `number` + `relativenumber`, `cursorline`, `signcolumn = "yes:2"`, `showtabline = 0` (no tab bar; tabpages still work via `:tabnew`, `gt`, `gT`), `scrolloff = 8`, `nowrap`, `list` with `trail=· nbsp=◇ tab=→  extends=▸ precedes=◂`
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

Git hunk keymaps (`]h`, `[h`, `<leader>h*`, `ih`) are buffer-local and defined by gitsigns; see §2b. `<leader>h` is reserved for Git hunk operations.
nvim-autopairs adds insert-mode mappings for the pair characters and `<BS>` (buffer-local) and `<CR>` (global); see §2c. `<C-h>`/`<C-w>` are not remapped.
`<leader>e` / `<leader>E` toggle the explorer / reveal the current file (nvim-tree); see §2d.

## 5. Autocommands

| Group | Event | Purpose |
|---|---|---|
| `UserConfig` (`config/autocmds.lua`) | `FileType python` | Re-enables regex syntax (scheduled) because `python#GetIndent` reads syntax IDs and `vim.treesitter.start()` turns syntax off |
| `UserTreesitter` (`plugins/nvim-treesitter.lua`) | `FileType` | Starts Treesitter highlighting in normal buffers (`buftype == ""`) whose file is ≤ 512 KB; silently skips filetypes without a parser |

## 6. Colorscheme

`colors/cherryblossom.lua` is a native colorscheme (`:colorscheme cherryblossom`, sets `g:colors_name`, fires `ColorScheme`). Palette: background `#120A10`, accent `#FF8FC7`. It is the single owner of theme highlights: core UI, syntax, Treesitter fallbacks, diagnostics, diff, LSP references, indent guides (`IblIndent` = `border #3A2232`, `IblScope` = `mauve #B96F99`), gitsigns (`GitSignsAdd`/`Change`/`Delete`; `GitSigns*Inline` for word-level changes in hunk previews, replacing upstream's reverse-video fallback; an optional, commented-out `GitSignsCurrentLineBlame`), nvim-tree (a `bg2` sidebar with hidden `~`, `visual` cursor row, blue folders/icons, `border` indent markers, Git icons linked to the gitsigns colours, pink window-picker labels), and pre-styled Telescope groups. Lazy's window uses `NormalFloat`/`FloatBorder` from the theme. Don't redefine these groups elsewhere.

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
| Add a parser | Add it to `parsers` in `lua/plugins/nvim-treesitter.lua` and restart (installs in the background; `:e` reloads an open buffer), or `:TSInstall <lang>` |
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
  - the 512 KB limit is duplicated in `plugins/nvim-treesitter.lua` and `plugins/ui/indent-blankline.lua`
- **Git (gitsigns):**
  - lualine's `diff` counter runs its own `git diff` and refreshes on save or buffer enter, while gitsigns signs update as you type. Both compare against the index, so the counts agree after a save.
  - `]h`/`[h` skip staged hunks (the upstream default target is unstaged).
  - ignored files are attached but get no signs.
- **`diffopt`** contains both `linematch:40` (Neovim default) and `linematch:60` (appended in `options.lua`). This is harmless but redundant.
- **Autopairs:**
  - buffers that become `prompt`/`nofile` only *after* being entered, and never get a filetype (e.g. `:enew | setlocal buftype=nofile`), keep pairing. `enabled` is checked on `BufEnter`/`FileType`. Enter still behaves correctly there. A 5-line `OptionSet buftype` autocmd calling `require("nvim-autopairs").force_attach()` would close this gap if it ever matters.
  - in Python, Enter inside `{}`/`[]`/`()` places the closer per `python#GetIndent` (+8, aligned with the items); that's the Python indent style noted above, not autopairs.
- **nvim-tree:**
  - the width resets to 30 when the tree is reopened;
  - the root label is the full path (long paths are cut off in the 30-column window);
  - `:NvimTreeToggle` and the other commands only exist after the first key press or command that loads the plugin;
  - there's no automatic exit when the tree is the last window;
  - nvim-tree has no `:checkhealth` module.
- **No LSP, completion, finder or terminal management yet** (later phases).
