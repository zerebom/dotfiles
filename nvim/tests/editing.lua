-- Run in a terminal: nvim -i NONE -n -c 'luafile nvim/tests/editing.lua'
vim.defer_fn(function()
  local clipboard = vim.fn.getreginfo("+")
  local ok, err = xpcall(function()
    local function press(keys)
      vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false)
    end
    local function buffer(lines, ft)
      vim.cmd.enew({ bang = true })
      vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
      vim.bo.filetype = ft or ""
      return vim.api.nvim_get_current_buf()
    end

    -- Default counted movement still works through Hardtime's wrappers.
    buffer({ string.rep("word ", 100), "two", "three", "four", "five", "six", "seven" })
    vim.wo.wrap = true
    press("j")
    assert(vim.fn.line(".") == 1, "j did not follow a wrapped display line")
    press("gg05j")
    assert(vim.fn.line(".") == 6, "5j did not follow real lines")

    for _ = 1, 2 do
      buffer({ "- item" }, "markdown")
      local tab = vim.fn.maparg("<Tab>", "i", false, true)
      assert(tab.buffer == 1 and tab.rhs:find("Autolist"), "Markdown Tab is not buffer-local")
      press("osecond<Esc>")
      assert(vim.api.nvim_buf_get_lines(0, 1, 2, false)[1] == "- second", "List did not continue")
      buffer({ "one", "two" }, "lua")
      for _, mode in ipairs({ "n", "i" }) do
        for _, key in ipairs({ "<CR>", "<Tab>", "<S-Tab>", "o", "O", "dd", ">>", "<<" }) do
          local rhs = vim.fn.maparg(key, mode, false, true).rhs or ""
          assert(not rhs:find("Autolist"), "Autolist leaked into Lua: " .. key)
        end
      end
      press("dd")
      assert(vim.api.nvim_get_current_line() == "two", "Lua deletion changed")
    end

    assert(vim.fn.maparg("<leader>fQ", "n", false, true).desc == "ghq repositories")
    assert(vim.fn.maparg("<leader>gr", "n", false, true).desc:find("Octo"))
    assert(vim.fn.maparg("<leader>p", "n") == "", "Yanky shadows overlook prefix")
    assert(vim.fn.maparg("<leader>pd", "n", false, true).desc == "Peek definition")
    assert(vim.fn.maparg("<leader>sy", "n", false, true).desc == "Yank history")

    buffer({ "hello" })
    press('gsaiw"')
    assert(vim.api.nvim_get_current_line() == '"hello"', "Surround addition failed")
    press('gsd"')
    assert(vim.api.nvim_get_current_line() == "hello", "Surround deletion failed")
    buffer({ "true" })
    press("<C-a>")
    assert(vim.api.nvim_get_current_line() == "false", "Dial boolean toggle failed")
    buffer({ "alpha", "beta", "" })
    press("ggyyp")
    assert(vim.api.nvim_buf_get_lines(0, 1, 2, false)[1] == "alpha", "Yanky paste failed")
    require("lazy").load({ plugins = { "inc-rename.nvim" } })
    assert(vim.fn.exists(":IncRename") == 2, "Rename command is missing")

    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/settings", "p")
    vim.fn.writefile({ "first" }, dir .. "/settings/page.tsx")
    vim.fn.writefile({ "second" }, dir .. "/other.txt")
    vim.cmd.tcd(dir)
    vim.cmd.edit({ dir .. "/settings/page.tsx", bang = true })
    local render = require("incline.config").render
    local display = render({ buf = vim.api.nvim_get_current_buf(), focused = true })
    assert(display[2][1] == "settings/page.tsx", "Parent directory is missing")
    press("<Space>H")
    vim.cmd.edit(dir .. "/other.txt")
    press("<Space>H")
    press("<Space>1")
    assert(vim.fn.expand("%:t") == "page.tsx", "Harpoon first jump failed")
    press("<Space>2")
    assert(vim.fn.expand("%:t") == "other.txt", "Harpoon second jump failed")
    require("harpoon"):list():clear()
    print("PASS: editing configuration and recommended plugins")
  end, debug.traceback)
  vim.fn.setreg("+", clipboard)
  vim.fn.writefile(vim.split(ok and "PASS" or err, "\n"), "/tmp/nvim-editing-result.txt")
  if not ok then
    vim.api.nvim_err_writeln(err)
    vim.cmd("cquit 1")
  end
  vim.cmd("qa!")
end, 1500)
