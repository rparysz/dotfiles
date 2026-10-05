-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Auto-reload buffers when the underlying file changes on disk (e.g. edited by
-- another tool). LazyVim already sets `autoread` and checks on FocusGained; this
-- adds a check while idle in the buffer so it reloads without leaving the window.
-- Safe: `autoread` only reloads buffers with NO unsaved changes — if you've
-- edited the buffer, you get the usual "file changed" prompt instead.
local reload = vim.api.nvim_create_augroup("auto_reload_changed_files", { clear = true })

vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI" }, {
  group = reload,
  pattern = "*",
  callback = function()
    if vim.fn.mode() ~= "c" and vim.fn.expand("%") ~= "" then
      vim.cmd("checktime")
    end
  end,
})

vim.api.nvim_create_autocmd("FileChangedShellPost", {
  group = reload,
  callback = function()
    vim.notify("File changed on disk — buffer reloaded", vim.log.levels.INFO)
  end,
})

-- Insert a file header (and #ifndef guard for headers) when creating a new C/C++
-- file. Fires only on BufNewFile — opening a file that does not yet exist — so it
-- never touches existing files.
local file_header = vim.api.nvim_create_augroup("c_cpp_file_header", { clear = true })

-- Build an include guard from the path under an `include/` dir when present, so
-- include/mem/allocator.h -> MEM_ALLOCATOR_H; otherwise fall back to the bare
-- filename, e.g. allocator.h -> ALLOCATOR_H.
local function header_guard()
  local full = vim.fn.expand("%:p")
  local under_include = full:match("/include/(.+)$")
  local base = under_include or vim.fn.expand("%:t")
  return (base:gsub("[%./%-]", "_")):upper()
end

local function insert_file_header()
  local fname = vim.fn.expand("%:t")
  local stem = vim.fn.expand("%:t:r") -- filename without extension
  local ext = vim.fn.expand("%:e")
  local date = os.date("%a %d %b %Y")
  local is_header = ext == "h" or ext == "hpp" or ext == "hh" or ext == "hxx"

  local brief = is_header and ("Interface for " .. stem) or ("Implementation of " .. stem)

  local lines = {
    "/**",
    " *",
    " * File: " .. fname,
    " *",
    " * Author: Rafal Parysz",
    " * Date: " .. date,
    " *",
    " * @brief " .. brief,
    " */",
    "",
  }

  if is_header then
    local guard = header_guard()
    vim.list_extend(lines, {
      "#ifndef " .. guard,
      "#define " .. guard,
      "",
      "",
      "#endif /* " .. guard .. " */",
    })
  end

  vim.api.nvim_buf_set_lines(0, 0, 0, false, lines)

  -- Drop the cursor where work begins: the blank body line inside the guard for
  -- a header, or the blank line after the comment block for a source file.
  local cursor_row = is_header and (#lines - 1) or #lines
  vim.api.nvim_win_set_cursor(0, { cursor_row, 0 })
  vim.cmd("startinsert!")
end

-- True when the buffer holds no content at all (single empty line).
local function buffer_is_empty()
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  return #lines == 0 or (#lines == 1 and lines[1] == "")
end

local hdr_patterns = { "*.c", "*.cpp", "*.cc", "*.cxx", "*.h", "*.hpp", "*.hh", "*.hxx" }

-- New file typed directly (`nvim foo.c`, `:e foo.c`).
vim.api.nvim_create_autocmd("BufNewFile", {
  group = file_header,
  pattern = hdr_patterns,
  callback = insert_file_header,
})

-- File created empty on disk first, then opened — e.g. Snacks explorer `a`.
-- Stamp only if the file is genuinely empty, so re-opening a written file is untouched.
vim.api.nvim_create_autocmd("BufReadPost", {
  group = file_header,
  pattern = hdr_patterns,
  callback = function()
    if buffer_is_empty() then
      insert_file_header()
    end
  end,
})
