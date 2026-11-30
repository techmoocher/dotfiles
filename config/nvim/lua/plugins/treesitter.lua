-- Treesitter (nvim-treesitter `main` branch: parser/query installer only;
-- highlighting itself is Neovim's built-in vim.treesitter).
--
-- Parsers installed by nvim-treesitter into stdpath("data")/site. Not listed
-- on purpose: lua, markdown, markdown_inline, query, vim, vimdoc. Neovim ships
-- those parsers together with matching queries.
-- `c` is listed even though Neovim bundles it: nvim-treesitter's cpp queries
-- inherit its c queries, which must match its own c parser revision.
-- `comment` highlights TODO/FIXME/NOTE inside comments (injected).
local parsers = { "bash", "c", "comment", "cpp", "go", "java", "python", "rust" }

-- Files larger than this keep regex syntax only (Treesitter is not started).
local max_filesize = 512 * 1024 -- bytes

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,        -- upstream: lazy-loading is not supported
    build = ":TSUpdate", -- keep parsers at the revisions pinned by the plugin commit

    config = function()
      -- Asynchronous; installs only parsers that are missing (no-op otherwise).
      require("nvim-treesitter").install(parsers)

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
        desc = "Start Treesitter highlighting in normal, not-too-large buffers",
        callback = function(args)
          local buf = args.buf

          -- Skip terminal, help, quickfix, prompt and other special buffers.
          if vim.bo[buf].buftype ~= "" then
            return
          end

          local filename = vim.api.nvim_buf_get_name(buf)
          if filename ~= "" then
            local stats = vim.uv.fs_stat(filename)
            if stats and stats.size > max_filesize then
              return
            end
          end

          -- Fails (silently) when no parser exists for this filetype.
          pcall(vim.treesitter.start, buf)
        end,
      })
    end,
  },
}
