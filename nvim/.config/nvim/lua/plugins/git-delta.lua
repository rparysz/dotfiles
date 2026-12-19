-- Render git diffs in Snacks picker previews with delta, like `git diff` in
-- the shell: <leader>gd (diff hunks), <leader>gs (status), <leader>gl/gL/gf
-- (log / file history), <leader>gS (stash).
-- Lazygit (<leader>gg) gets delta from ~/.config/lazygit/config.yml instead.
-- Falls back to Snacks' built-in "fancy" diff when delta isn't installed.
if vim.fn.executable("delta") == 0 then
  return {}
end

return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      previewers = {
        diff = { style = "terminal", cmd = { "delta", "--paging=never" } },
        git = { args = { "-c", "core.pager=delta --paging=never" } },
      },
    },
  },
}
