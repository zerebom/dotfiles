-- treesitter の Python インデントは書きかけの構文を誤解析し、`except:` などで ':' を打った瞬間に深く再インデントされるため、
-- 標準の indent/python.vim に任せる
vim.g.python_indent = {
  -- 既定は括弧内の継続行を shiftwidth の 2 倍下げるが、ruff format の結果と揃わない
  open_paren = "shiftwidth()",
  continue = "shiftwidth()",
  closed_paren_align_last_line = false,
}

return {
  "nvim-treesitter/nvim-treesitter",
  opts = {
    indent = { disable = { "python" } },
  },
}
