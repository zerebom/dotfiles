return {
  "saghen/blink.cmp",
  opts = {
    keymap = {
      -- <Tab> を直接定義すると LazyVim が Copilot の提案確定・NES を <Tab> に足さなくなるため、preset だけ変える
      preset = "super-tab",
    },
  },
}
