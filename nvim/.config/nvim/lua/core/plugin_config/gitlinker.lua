local function copy_link(url)
  if vim.env.TMUX then
    -- Let tmux send the link to the clipboard of its attached terminal.
    local result = vim.system({ "tmux", "set-buffer", "-w", url }):wait()
    if result.code ~= 0 then
      vim.notify("Failed to copy the Git link with tmux. " .. vim.trim(result.stderr), vim.log.levels.ERROR)
    end
  elseif vim.env.SSH_TTY or vim.env.SSH_CONNECTION then
    require("vim.ui.clipboard.osc52").copy("+")({ url })
  else
    vim.fn.setreg("+", url, "v")
  end
end

require("gitlinker").setup {
  mappings = "<leader>gy",
  opts = {
    -- remote = 'github', -- force the use of a specific remote
    -- adds current line nr in the url for normal mode
    add_current_line_on_normal_mode = true,
    action_callback = copy_link,
    -- print the url after performing the action
    print_url = false,
  },
}

