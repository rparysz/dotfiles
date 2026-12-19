-- Delta-like look for every Neovim diff: `nvim -d a b`, `git difftool`
-- (nvimdiff), gitsigns :Gitsigns diffthis.
--
-- Delta colours removed lines red and added lines green. Neovim has one set
-- of diff highlight groups for both sides, so each diff window gets its own
-- mapping instead: the LEFTMOST diff window is the old side (red), the
-- others are the new side (green). The changed part of a line is brighter,
-- like delta's "emph" style; filler lines are dim diagonal hatching.
--
-- No plugin: this file only sets options and autocmds, then returns {}.

-- Pair lines the way delta/git do: histogram + indent heuristic, and stronger
-- line matching inside changed blocks.
vim.opt.diffopt = {
  "internal",
  "filler",
  "closeoff",
  "algorithm:histogram",
  "indent-heuristic",
  "linematch:60",
}
vim.opt.fillchars:append({ diff = "╱" })

-- delta's default dark palette (minus / minus-emph / plus / plus-emph)
local function define_groups()
  local hl = vim.api.nvim_set_hl
  hl(0, "DeltaMinus", { bg = "#3f0001" })
  hl(0, "DeltaMinusEmph", { bg = "#901011" })
  hl(0, "DeltaPlus", { bg = "#002800" })
  hl(0, "DeltaPlusEmph", { bg = "#006000" })
  hl(0, "DeltaFiller", { fg = "#3a3a3a" })
  -- Defaults for diff windows the side detection below doesn't reach
  hl(0, "DiffAdd", { link = "DeltaPlus" })
  hl(0, "DiffChange", { link = "DeltaPlus" })
  hl(0, "DiffText", { link = "DeltaPlusEmph" })
  hl(0, "DiffDelete", { link = "DeltaFiller" })
end

local OLD = "DiffAdd:DeltaMinus,DiffChange:DeltaMinus,DiffText:DeltaMinusEmph,DiffDelete:DeltaFiller"
local NEW = "DiffAdd:DeltaPlus,DiffChange:DeltaPlus,DiffText:DeltaPlusEmph,DiffDelete:DeltaFiller"

-- Recolour the diff windows of the current tab: leftmost = old, rest = new.
local function colour_sides()
  local wins = {}
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.wo[w].diff then
      wins[#wins + 1] = w
    elseif vim.w[w].delta_side then -- left diff mode: drop our mapping
      vim.wo[w].winhighlight = ""
      vim.w[w].delta_side = nil
    end
  end
  table.sort(wins, function(a, b)
    return vim.api.nvim_win_get_position(a)[2] < vim.api.nvim_win_get_position(b)[2]
  end)
  for i, w in ipairs(wins) do
    local side = i == 1 and "old" or "new"
    if vim.w[w].delta_side ~= side then
      vim.wo[w].winhighlight = side == "old" and OLD or NEW
      vim.w[w].delta_side = side
    end
  end
end

local group = vim.api.nvim_create_augroup("delta_diff_look", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_groups })
vim.api.nvim_create_autocmd("OptionSet", {
  group = group,
  pattern = "diff",
  callback = function()
    vim.schedule(colour_sides)
  end,
})
vim.api.nvim_create_autocmd({ "VimEnter", "WinEnter", "BufWinEnter", "WinClosed" }, {
  group = group,
  callback = function()
    vim.schedule(colour_sides)
  end,
})
define_groups()

return {}
