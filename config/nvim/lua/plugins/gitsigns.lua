-- gitsigns
-- Git hunk signs, previews and staging.

return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },

  opts = {
    signs_staged = {
      add = { text = "│" },
      change = { text = "│" },
    },

    attach_to_untracked = true,

    preview_config = {
      border = "rounded",
    },

    -- Optional inline Git blame

    -- current_line_blame = true,
    -- current_line_blame_opts = {
    --   virt_text_pos = "right_align",
    --   delay = 500,
    -- },
    -- current_line_blame_formatter = "<author> - <author_time:%Y-%m-%d> | <abbrev_sha>",
    -- current_line_blame_formatter_nc = "Uncommitted changes",

    on_attach = function(bufnr)
      local gs = require("gitsigns")

      local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
      end

      -- Keybinding --
      map("n", "]h", function() gs.nav_hunk("next") end, "Next Git hunk")
      map("n", "[h", function() gs.nav_hunk("prev") end, "Previous Git hunk")

      map("n", "<leader>hp", gs.preview_hunk, "Preview Git hunk")
      map("n", "<leader>hi", gs.preview_hunk_inline, "Preview Git hunk inline")

      map("n", "<leader>hs", gs.stage_hunk, "Stage or unstage Git hunk")
      map("x", "<leader>hs", function()
        gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
      end, "Stage or unstage selected Git changes")

      map("n", "<leader>hd", gs.diffthis, "Git diff against index")

      map({ "o", "x" }, "ih", gs.select_hunk, "Select Git hunk")

      -- Optional Git blame mappings.
      -- map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "Git blame current line")
      -- map("n", "<leader>hB", gs.toggle_current_line_blame, "Toggle Git line blame")
    end,
  },
}
