-- Git hunks in the gutter, previews and (un)staging via gitsigns.nvim.
-- Not a full Git client. Colors: GitSigns* groups in colors/cherryblossom.lua.
-- Destructive resets are intentionally unmapped; use the commands:
--   :Gitsigns reset_hunk   :Gitsigns reset_buffer   (discard uncommitted changes)

return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },

  opts = {
    -- Unstaged signs keep the upstream defaults: ┃ add/change, ▁ delete,
    -- ▔ topdelete, ~ changedelete, ┆ untracked. Staged add/change use a
    -- thinner bar (and gitsigns dims staged colors); other staged signs
    -- keep their defaults.
    signs_staged = {
      add = { text = "│" },
      change = { text = "│" },
    },

    attach_to_untracked = true,

    preview_config = {
      border = "rounded",
    },

    -- Optional inline Git blame. To enable, uncomment this block, the two
    -- blame mappings in on_attach, and GitSignsCurrentLineBlame in
    -- colors/cherryblossom.lua. (virt_text and use_focus are already on by default.)
    -- current_line_blame = true,
    -- current_line_blame_opts = {
    --   virt_text_pos = "right_align",
    --   delay = 500,
    -- },
    -- current_line_blame_formatter = "<author>, <author_time:%Y-%m-%d>, <abbrev_sha>",
    -- current_line_blame_formatter_nc = "Uncommitted changes",

    on_attach = function(bufnr)
      local gs = require("gitsigns")

      local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
      end

      -- Hunk navigation (unstaged hunks; accepts a count). ]c / [c stay native.
      map("n", "]h", function() gs.nav_hunk("next") end, "Next Git hunk")
      map("n", "[h", function() gs.nav_hunk("prev") end, "Previous Git hunk")

      -- Previews
      map("n", "<leader>hp", gs.preview_hunk, "Preview Git hunk")
      map("n", "<leader>hi", gs.preview_hunk_inline, "Preview Git hunk inline")

      -- Staging. stage_hunk toggles: on an already-staged hunk it unstages.
      -- The visual range may be reversed; gitsigns sorts it.
      map("n", "<leader>hs", gs.stage_hunk, "Stage or unstage Git hunk")
      map("x", "<leader>hs", function()
        gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
      end, "Stage or unstage selected Git changes")

      -- Diff against the index in a split (close with :q)
      map("n", "<leader>hd", gs.diffthis, "Git diff against index")

      -- Text object: ih = Git hunk
      map({ "o", "x" }, "ih", gs.select_hunk, "Select Git hunk")

      -- Optional Git blame mappings.
      -- map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "Git blame current line")
      -- map("n", "<leader>hB", gs.toggle_current_line_blame, "Toggle Git line blame")
    end,
  },
}
