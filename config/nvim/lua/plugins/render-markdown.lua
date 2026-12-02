-- render-markdown
-- In-buffer Markdown rendering.

return {
    'MeanderingProgrammer/render-markdown.nvim',
    -- Icons come from nvim-web-devicons (already used by lualine).
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' },
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    -- Defaults. (A former `line_breaks = true` was not a valid option in
    -- render-markdown v8 and was ignored; `opts` keeps setup() being called.)
    opts = {},
}
