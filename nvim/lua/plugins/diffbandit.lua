return {
  {
    "CoreyKaylor/diffbandit.nvim",
    event = "VeryLazy",
    cmd = { "DiffBandit", "DiffBanditLaunch" },
    opts = {
      -- Open DiffBandit views from Fugitive's :Git mergetool/difftool and
      -- status-buffer dd, instead of Fugitive's built-in views.
      fugitive = {
        auto_open = true,
      },
    },
    keys = {
      { "<leader>gD", "<cmd>DiffBandit git<CR>", desc = "DiffBandit: working tree review" },
      { "<leader>gC", "<cmd>DiffBandit current<CR>", desc = "DiffBandit: current file diff" },
      { "<leader>gc", "<cmd>DiffBandit commit<CR>", desc = "DiffBandit: commit panel" },
      { "<leader>gm", "<cmd>DiffBandit merge<CR>", desc = "DiffBandit: resolve conflict" },
      { "<leader>go", "<cmd>DiffBandit orig<CR>", desc = "DiffBandit: buffer vs disk" },
      { "<leader>gp", "<cmd>DiffBandit pr<CR>", desc = "DiffBandit: GitHub PR browser" },
      { "<leader>gr", "<cmd>DiffBandit rebase<CR>", desc = "DiffBandit: interactive rebase" },
      { "<leader>gt", "<cmd>DiffBandit reflog<CR>", desc = "DiffBandit: reflog / jj op log" },
      { "<leader>gM", "<cmd>DiffBandit menu<CR>", desc = "DiffBandit: workflow menu" },
    },
  },
}
