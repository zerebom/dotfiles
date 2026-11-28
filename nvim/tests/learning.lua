-- Run in a terminal (LazyVim loads user keymaps after UIEnter):
-- nvim -i NONE -n -c 'luafile nvim/tests/learning.lua'
-- Set LEARNING_TEST_LOG=<path> to also write the failure to a file.
vim.defer_fn(function()
  local ok, err = xpcall(function()
    vim.cmd.enew()
    vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.fn["repeat"]({ "one two three" }, 20))
    local config = require("hardtime.config").config
    assert(require("hardtime").is_plugin_enabled, "Hardtime did not start")
    assert(vim.o.mouse == "a", "Mouse support changed")
    assert(config.hint and config.notification, "Coaching is off by default")
    local toggle = vim.fn.maparg("<leader>uH", "n", false, true).callback
    local notices = {}
    local callback = config.callback
    config.callback = function(message)
      notices[#notices + 1] = message
    end

    -- hjkl are everyday keys: repeated presses must move without a "too soon" notice.
    assert(vim.fn.maparg("j", "n", false, true).desc ~= "which_key_ignore", "Hardtime still maps j")
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_feedkeys("jjjjjjjj", "xt", false)
    assert(vim.api.nvim_win_get_cursor(0)[1] == 9, "Repeated movement was blocked")
    assert(not vim.wait(500, function()
      return #notices > 0
    end), "hjkl repeat produced a notice: " .. (notices[1] or ""))

    -- Pattern hints for other habits stay on.
    vim.api.nvim_feedkeys("$a" .. vim.keycode("<Esc>"), "xt", false)
    assert(
      vim.wait(500, function()
        return #notices > 0
      end),
      "No coaching hint for $a"
    )
    config.callback = callback

    vim.cmd.vsplit()
    local right = vim.api.nvim_get_current_win()
    vim.cmd.wincmd("h")
    vim.api.nvim_feedkeys(vim.keycode("<Right>"), "xt", false)
    assert(vim.api.nvim_get_current_win() == right, "Arrow window movement changed")
    vim.cmd.close()

    toggle()
    assert(not config.hint and not config.notification, "Coaching did not pause")
    toggle()
    assert(config.hint and config.notification, "Coaching did not resume")

    assert(not package.loaded.precognition, "Precognition loaded before it was requested")
    vim.cmd("Precognition peek")
    local ns = vim.api.nvim_get_namespaces().precognition
    assert(#vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) > 0, "Peek did not render hints")
    vim.api.nvim_exec_autocmds("CursorMoved", {})
    assert(#vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) == 0, "Peek did not clear hints")
    print("PASS: learning hints, movement, pause/resume, and peek rendering")
  end, debug.traceback)
  if not ok then
    vim.api.nvim_err_writeln(err)
    if vim.env.LEARNING_TEST_LOG then
      vim.fn.writefile(vim.split(err, "\n"), vim.env.LEARNING_TEST_LOG)
    end
    vim.cmd("cquit 1")
  end
  vim.cmd("qa!")
end, 1200)
