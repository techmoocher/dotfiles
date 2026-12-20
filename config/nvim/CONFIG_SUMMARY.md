# Neovim Config — Summary

> Snapshot: 2026-12-19 (Phase 2.4: command palette and file comparison; matchparen fix) · Neovim **v0.13.0** (Arch `neovim 0.13.0-1`) · lazy.nvim · 10 plugins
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
    │   ├── keymaps.lua         # paragraph moves, file-tab keys
    │   ├── autocmds.lua        # Python indent workaround, buffers setup
    │   ├── buffers.lua         # 5 visible tab slots, navigation, safe close
    │   ├── matchparen.lua      # bracket matching inside strings/comments under Treesitter
    │   ├── tabline.lua         # native file-tab bar rendering
    │   └── lazy.lua            # lazy.nvim bootstrap + setup
    └── plugins/
        ├── nvim-treesitter.lua # parser list + highlight autocmd
        ├── render-markdown.lua # in-buffer markdown rendering
        ├── gitsigns.lua        # Git hunk signs, previews, staging
        ├── nvim-autopairs.lua  # bracket/quote pairing
        └── ui/
            ├── indent-blankline.lua  # indentation guides
            ├── lualine.lua     # statusline
            ├── nvim-tree.lua   # file explorer sidebar
            └── fzf-lua.lua     # fuzzy finder, command palette, file comparison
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
| `ibhagwan/fzf-lua` | `a3b5e6be` (`main`, 2026-11-24; no recent release tag) | Fuzzy finder; loads on `<leader>f*` or `:FzfLua` |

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

## 2e. File tabs (`lua/config/tabline.lua`, `lua/config/buffers.lua`)

A native `'tabline'` (`showtabline = 2`) showing up to **5 visible file tabs** in numbered slots, plus `+N` for open files without a tab. No plugin: lualine's `buffers` component can't keep the active tab while NvimTree has focus, shows terminals, and has no slots, per-name truncation or disambiguation.

**Nothing is ever closed, saved or discarded automatically**; only the number of *visible tabs* is limited.

- **Open files:** listed buffers with `buftype == ""`. An empty, unnamed, unmodified buffer is a placeholder and doesn't count; an unnamed *modified* buffer does (`[No Name] ●`) and takes a slot as soon as it has changes, even when all five are in use (`TextChanged`/`TextChangedI`). NvimTree, terminals, quickfix, help, fzf, prompt and other special buffers never get a tab.
- **Slots:**
  - Entering a file that has no tab puts it in the **least recently used slot**, replacing that tab in place, so every other tab keeps its number. The replaced file stays open (and modified, if it was); it's just hidden and counted in `+N`.
  - Closing a file whose tab is visible gives that slot to the most recently used hidden file. Only when no hidden file is left do later tabs shift left.
  - Files opened without being entered (e.g. `nvim a b c d e f g`) fill the slots in order.
- **Recency** comes from `BufEnter` on file buffers (and the first edit of an unnamed buffer). The module's own reveal/restore switches during the close prompt don't count.
- **Cost:** each tabline render enumerates buffers once and sorts only when a slot needs refilling.
- **Label format:** ` N name ● `, the slot number then the basename.
  - **Duplicate basenames** among visible tabs get parent folders until they're unique (`a/init.lua`, `b/init.lua`).
  - **Long names** are cut to 18 display columns with a literal `...`, keeping the extension (`configuration...py`). Widths are measured in display columns, so non-ASCII names truncate correctly.
  - **Narrow terminals:** labels shrink (to 4 columns minimum) so all tabs and `+N` stay visible.
  - **Modified files** show `●`.
- **Active tab:** solid pink (`TabLineSel`: `bg` on `pink`, bold) in every mode. While focus is in NvimTree, fzf, quickfix, help or a terminal, the current file is the one in this tabpage's editor window: the previous window if it's an editor window, otherwise the first one. So it follows files opened from the tree even when focus stays there (e.g. `<Tab>` preview), and `<leader>bd` closes that file. Inactive: `TabLine` (`muted` on `bg2`). `+N` and empty space: `TabLineFill`.
- **Mouse:** left-click a tab to show it in the editor window. From the tree, the previous editor window is used.

| Key | Action |
|---|---|
| `<leader>1`–`<leader>5` | Go to visible tab slot 1–5 |
| `[b` / `]b` | Previous / next **open file**, including hidden ones, in creation order; wraps. A hidden file you land on takes the LRU slot. Replaces Neovim's default `:bprevious`/`:bnext` maps |
| `<leader><Tab>` | Floating file switcher (§2g) |
| `<leader>bd` | Close the current file (the editor window's, even from the tree) safely: asks Save / Discard / Cancel if modified. Never closes a window: windows showing it switch to the most recent other file, or an empty buffer. An unnamed buffer asks for a filename, and a failed save closes nothing |

`H`, `L`, `gt`, `gT` and the `<C-w>` window commands are unchanged; tabpages still work and just have no bar.

## 2f. Opening files

There is no open-time policy any more: NvimTree and fzf-lua use their upstream open actions, as do `:edit`, `gf`, quickfix jumps and other plugins. Every route behaves the same: the file gets the LRU tab slot, and nothing is closed.

## 2g. Fuzzy finder, file switcher, command palette and file comparison (`lua/plugins/ui/fzf-lua.lua`)

A centred rounded float (90%×80%) with a syntax-highlighted preview. The layout flips to a vertical preview in narrow terminals. Colours come from the theme via `fzf_colors = true`, plus three groups.

| Key | Picker |
|---|---|
| `<C-p>` (normal mode) | Project files (`fd`); same as `<leader>ff`. Insert-mode `<C-p>` completion is unchanged |
| `<leader><Tab>` | **File switcher** (see below) |
| `<leader>ff` | Files (`fd`) |
| `<leader>fg` | Live grep (`rg`) |
| `<leader>fb` | Buffers (the full buffers picker, with preview) |
| `<leader>fr` | Recent files (includes files opened earlier in this session) |
| `<leader>fw` | Grep the word under the cursor |
| `<leader>fl` | Lines in the current buffer |
| `<leader>fs` | Resume the last picker |
| `<leader>fc` | **Command palette** (see below) |
| `<leader>fd` | **Compare the current file with another** (see below) |

**File switcher** (`<leader><Tab>`): fzf-lua's buffers picker in a smaller float (about 65% × 45%, rounded) with no preview.
- **Listed:** every open file, including ones with no visible tab, most recently used first. When opened from a file, that file is pinned on top as a header line (`%a`); from the tree, a terminal or an empty buffer nothing is pinned and every entry is selectable. `h` marks hidden and `+` modified. Icons and paths relative to the working directory are shown.
- **Not listed:** terminals, NvimTree, help, quickfix and empty placeholders (a per-buffer `config.buffers.is_open` check).
- **Keys:** type to fuzzy-filter, `ctrl-j` / `ctrl-k` move, `enter` switches, `ctrl-v` opens in a vertical split, `esc` dismisses. fzf-lua's `ctrl-x` deletes the selected buffer (its own save dialog; it also closes windows showing it, unlike `<leader>bd`).

**Command palette** (`<leader>fc`): fzf-lua's `commands` picker in the standard float, with the preview pane hidden (`winopts.preview.hidden`; fzf-lua's command-definition preview is still available with its preview toggle key).
- **Listed:** Ex commands from Neovim's built-in index (with their help descriptions), plus user and plugin commands (`:NvimTreeToggle`, `:Gitsigns`, `:FzfLua`, `:Lazy`, …) and buffer-local ones. Recently used commands from `:history` come first.
- **`enter`** puts `:Command` on the command line instead of running it (upstream `ex_run`). Type arguments, a range or `!`, then press Enter; commands without arguments take a second Enter. Completion, history and errors are native, because the command line runs it.

**File comparison** (`<leader>fd`): the files picker (same scope, keys and preview), titled *Compare with*, single selection only. `enter` opens the chosen file in a vertical split to the right of the current file and runs native `:diffthis` in both windows. End it with `:diffoff!`; both windows stay open.
- **Current file:** the file in the editor window, as for `<leader>bd` (works from the tree). An empty placeholder or non-file buffer gives *No file to compare*.
- **Unsaved changes:** nothing is saved or reloaded. If the chosen file is already open, its buffer is reused, so in-memory changes are compared (on either side).
- **Refused, layout unchanged:** the same file (also through a symlink), a selection that isn't a readable file (e.g. Enter with no match), and starting a comparison while any window in this tabpage is already in diff mode (*Already comparing; end it with :diffoff! first*), so a third file can't be added by accident. `esc` cancels without changes.
- **Names** with spaces or special characters (`my file (1).txt`, `we'ird #%&.txt`) are escaped with `fnameescape`.
- The compared file takes a tab slot like any opened file (§2e). Other windows in the tabpage are left alone and stay out of the diff.
- Colours are the theme's existing `DiffAdd` / `DiffChange` / `DiffDelete` / `DiffText`; `diffopt` includes `linematch:60` (§3).

- **Inside a picker** (upstream defaults):
  - `enter` opens;
  - `ctrl-s` / `ctrl-v` / `ctrl-t` open in a split / vertical split / tab;
  - `tab` multi-selects, and Enter with several selected sends them to quickfix (`alt-q` does too);
  - `alt-h` toggles hidden files, `alt-i` toggles git-ignored files;
  - `esc` cancels.
- **Scope:** Neovim's working directory. Git-ignore rules are respected. Hidden files (`.env`, `.gitignore`) are included, while `.git` and ignored files (`build/`, `*.log`) are excluded. Works outside Git repositories.
- **Grep results** open at the match's line and column.
- **Performance** (2026-12-02):
  - the first picker opens in ~50 ms, including a 19–31 ms plugin load; later ones take ~20–50 ms;
  - on a 2,694-file tree, `fd` lists everything in 9–16 ms and `rg` finds 12,920 matches in 14–70 ms.

## 3. Options (`lua/config/options.lua`)

- **Appearance:** `termguicolors`, `number` + `relativenumber`, `cursorline`, `signcolumn = "yes:2"`, `showtabline = 2` + `tabline` = the file-tab bar (§2e; tabpages still work via `:tabnew`, `gt`, `gT`), `scrolloff = 8`, `nowrap`, `list` with `trail=· nbsp=◇ tab=→  extends=▸ precedes=◂`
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
File tabs: `<leader>1`–`<leader>5`, `[b` / `]b`, `<leader>bd`; see §2e. Switcher `<leader><Tab>`, project files `<C-p>`; finder `<leader>ff`, `fg`, `fb`, `fr`, `fw`, `fl`, `fs`; command palette `<leader>fc`; compare files `<leader>fd`; see §2g.

## 5. Autocommands

| Group | Event | Purpose |
|---|---|---|
| `UserConfig` (`config/autocmds.lua`) | `FileType python` | Re-enables regex syntax (scheduled) because `python#GetIndent` reads syntax IDs and `vim.treesitter.start()` turns syntax off |
| `UserTreesitter` (`plugins/nvim-treesitter.lua`) | `FileType` | Starts Treesitter highlighting in normal buffers (`buftype == ""`) whose file is ≤ 512 KB; silently skips filetypes without a parser |

## 6. Colorscheme

`colors/cherryblossom.lua` is a native colorscheme (`:colorscheme cherryblossom`, sets `g:colors_name`, fires `ColorScheme`). Palette: background `#120A10`, accent `#FF8FC7`. It is the single owner of theme highlights: core UI, syntax, Treesitter fallbacks, diagnostics, diff, LSP references, indent guides (`IblIndent` = `border #3A2232`, `IblScope` = `mauve #B96F99`), gitsigns (`GitSignsAdd`/`Change`/`Delete`; `GitSigns*Inline` for word-level changes in hunk previews, replacing upstream's reverse-video fallback; an optional, commented-out `GitSignsCurrentLineBlame`), nvim-tree (a `bg2` sidebar with hidden `~`, `visual` cursor row, blue folders/icons, `border` indent markers, Git icons linked to the gitsigns colours, pink window-picker labels), the file tabs (`TabLineSel` pink/bold, `TabLine`, `TabLineFill`), fzf-lua (`FzfLuaNormal`/`FzfLuaBorder` → `NormalFloat`/`FloatBorder`, `FzfLuaCursorLine` = `visual`), and pre-styled Telescope groups. Lazy's window uses `NormalFloat`/`FloatBorder` from the theme. Don't redefine these groups elsewhere.

## 7. Treesitter

- **Installed by nvim-treesitter** (into `~/.local/share/nvim/site`): `bash c comment cpp go java python rust`. `comment` highlights TODO/FIXME/NOTE in comments.
- **Bundled with Neovim (not listed on purpose):** `lua markdown markdown_inline query vim vimdoc`.
- `c` is listed despite being bundled: nvim-treesitter's cpp queries inherit its own c queries.
- `require("nvim-treesitter").install(parsers)` runs at startup. It is asynchronous and installs only **missing** parsers (no network and ~2 ms when everything is present).
- **Indentation** is not Treesitter-based (upstream marks it experimental). Languages use Neovim's runtime indent scripts (`python#GetIndent`, `cindent`, `GetJavaIndent`, …).
- **Bracket matching** (`lua/config/matchparen.lua`, loaded from `init.lua`): fixes an upstream bug in the built-in matchparen (`nvim.matchparen`, the Lua rewrite that shipped in Neovim 0.13.0). Upstream fix pending: neovim/neovim#42478.
  - **The bug:** matchparen skips brackets inside strings and comments. With regex syntax it stops skipping when the bracket under the cursor is itself in a string or comment, but its Treesitter branch never does. So under Treesitter, brackets in strings and comments matched the wrong bracket outside or nothing (e.g. in `rows = [("Status", f"{percent}% ({profile_name(active)})")]` both `)` around the closing quote matched the tuple's `(`).
  - **Also:** matchparen only uses its regex branch when `'syntax'` is literally `on`, while Neovim's docs (and the Python workaround in §5) set `ON`. So Python buffers took the Treesitter branch despite having regex syntax.
  - **The fix:** wraps `highlight_matching_pair`. Only when the cursor is on a `'matchpairs'` character (or, in Insert mode, just after one; multibyte pairs such as `«:»` included) does it query Treesitter captures at that bracket with `vim.treesitter.get_captures()` (0.13's replacement for the deprecated `get_captures_at_pos()`). If the bracket has a string/comment-like capture (`string`, `character`, `singlequote`, `escape`, `symbol`, `comment`), it runs the original with `g:syntax_on` briefly unset, which disables skipping. That's exactly what the regex branch does. Otherwise the original runs unchanged.
  - Verified on v0.13.0's runtime: identical to regex-syntax matching, bracket for bracket, in Python (including f-strings), C, C++, Rust, Go, Java and Bash, and for multibyte pairs; correct in Insert mode. Capture queries run only on bracket positions (12 of 59 cursor positions on the reproduction line). Indentation, autopairs and the `MatchParen` colour are unaffected.
  - Relies on `nvim.matchparen` internals (the module table and `g:syntax_on` check). Remove the file once upstream fixes the Treesitter branch; if a Neovim update renames that module, or drops `highlight_matching_pair`, the fix silently switches off (guarded load). On Neovim < 0.13 there is no `nvim.matchparen`, so it does nothing.

## 8. External requirements

Neovim ≥ 0.12 (0.13.0 installed; the matchparen fix in §7 needs 0.13), `git`, `curl`, `tar`, `tree-sitter` CLI ≥ 0.26.1 (package manager, not npm), a C compiler (gcc), `wl-copy`/`wl-paste` for the clipboard. For fzf-lua: `fzf` > 0.36 (0.75.0 installed), `fd` (10.5.2) and `ripgrep` (16.0.0); no `bat` needed (built-in previewer). A Nerd Font is assumed (statusline, icons).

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
- **File tabs:**
  - open buffers are never closed automatically, so long sessions can accumulate hidden files (see `+N`; close them with `<leader>bd` or `ctrl-x` in the switcher);
  - when no hidden file is left to refill a closed tab's slot, later tabs shift left;
  - labels below 4 columns aren't possible, so in very narrow terminals the bar can overflow on the right;
  - `[b`/`]b` replace Neovim's default buffer maps;
  - `ctrl-x` in the switcher deletes through fzf-lua, not `<leader>bd`: a modified buffer gets fzf-lua's own save dialog, and a window showing the buffer is closed (`nvim_buf_delete`). Use `<leader>bd` to keep windows.
  - picking a file in the switcher while focus is in a terminal or help window shows it in that window (fzf-lua's default); the terminal buffer stays open, hidden. From NvimTree it opens in the editor window.
- **fzf-lua:**
  - previewing an unreadable file shows an upstream `EACCES` error (Press ENTER);
  - ripgrep error lines (e.g. permission denied) can appear as grep results;
  - no `:checkhealth` module.
- **Command palette:** `enter` only fills in the command line, so commands without arguments need a second Enter; built-in commands are listed by their full names (`edit`, not `e`).
- **File comparison:**
  - only files the files picker lists can be chosen (working directory, git-ignored files hidden unless `alt-i`); an unnamed buffer can be the current side but not the chosen one;
  - the picker's other keys (`ctrl-v`, `ctrl-s`, `ctrl-t`, `alt-q`) keep their upstream meaning and open the file without comparing;
  - the "already comparing" check is per tabpage, and `'diff'` is window-local: opening another buffer in a diff window (`:e`, the switcher) adds it to the comparison, as in plain Neovim;
  - `:diffoff!` ends diff mode but leaves both windows; close one with `<C-w>c` or `:only`.
- **Bracket matching:** like regex-syntax matchparen, an unbalanced bracket inside a string (`"a)"`) searches past the string's edge; `config/matchparen.lua` depends on Neovim internals (see §7).
- **No LSP, completion or terminal management yet** (later phases).
