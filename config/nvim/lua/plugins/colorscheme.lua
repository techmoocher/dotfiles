return {
  {
    "nvim-lua/plenary.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      require("plugins.themes.cherry-blossom").setup()
    end,
  },
}
