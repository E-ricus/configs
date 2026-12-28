return {
  {
    "nvim-treesitter/nvim-treesitter",
    event = "VeryLazy",
    build = ":TSUpdate",
    init = function()
      -- Start treesitter highlighting for any filetype whose parser is
      -- installed.
      --
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          local lang = vim.treesitter.language.get_lang(args.match)
          if not lang then
            return
          end
          -- Only start if a parser is actually installed/loadable;
          -- otherwise let vim-syntax fallback take over.
          local ok = pcall(vim.treesitter.language.add, lang)
          if ok then
            pcall(vim.treesitter.start, args.buf, lang)
          end
        end,
        desc = "Start treesitter for any installed parser",
      })
    end,
    config = function()
      require("nvim-treesitter.install").install({
        "c",
        -- C3 installed it in the plugin
        "go",
        "lua",
        "python",
        "rust",
        "typescript",
        "comment",
        "zig",
        "nix",
        "nu",
        "odin",
      })
    end,
    dependencies = { "nvim-treesitter/nvim-treesitter-context" },
  },
}
