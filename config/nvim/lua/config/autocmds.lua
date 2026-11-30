vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    vim.opt.fillchars = { eob = '~' }
    vim.cmd("highlight EndOfBuffer guifg=#af9eaa")
  end,
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = "python",
    callback = function(ev)
        vim.schedule(function()
            if not vim.api.nvim_buf_is_valid(ev.buf) then
                return
            end

            vim.bo[ev.buf].syntax = "ON"
            vim.bo[ev.buf].indentexpr = "python#GetIndent(v:lnum)"
        end)
    end,
    desc = "Fix Python indentation with Tree-sitter",
})
