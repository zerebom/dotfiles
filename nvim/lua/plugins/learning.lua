return {
  {
    "m4xshen/hardtime.nvim",
    lazy = false,
    dependencies = { "MunifTanjim/nui.nvim" },
    opts = {
      restriction_mode = "hint",
      -- hjkl の連打は日常操作なので「too soon」通知の対象から外す。
      -- $a→A や j^→+ のようなパターンヒントは残す。
      restricted_keys = {
        ["h"] = false,
        ["j"] = false,
        ["k"] = false,
        ["l"] = false,
      },
      max_count = 6,
      max_time = 700,
      disable_mouse = false,
      -- Karabiner経由の矢印はウィンドウ移動にも使う。
      disabled_keys = {
        ["<Up>"] = false,
        ["<Down>"] = false,
        ["<Left>"] = false,
        ["<Right>"] = false,
      },
      disabled_filetypes = { ["snacks_picker.*"] = true },
    },
    keys = {
      {
        "<leader>uH",
        function()
          -- Hardtime.disable()は既存の移動マップも削除するため、通知だけ切り替える。
          local config = require("hardtime.config").config
          config.hint = not config.hint
          config.notification = config.hint
          vim.notify("Motion coaching: " .. (config.hint and "on" or "off"))
        end,
        desc = "Toggle motion coaching (Hardtime)",
      },
    },
  },
  {
    "tris203/precognition.nvim",
    lazy = true,
    cmd = "Precognition",
    opts = { startVisible = false },
    keys = {
      { "<leader>uP", "<cmd>Precognition peek<cr>", desc = "Peek motion hints (Precognition)" },
    },
  },
}
