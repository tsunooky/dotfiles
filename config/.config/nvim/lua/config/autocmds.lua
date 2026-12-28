-- Smart Color Column (Dynamic)
local function update_smart_column(ev)
  local ignored = { "help", "text", "markdown", "snacks_dashboard", "lazy", "mason" }
  if vim.tbl_contains(ignored, vim.bo.filetype) or vim.bo.buftype == "terminal" then
    vim.opt_local.colorcolumn = ""
    return
  end

  -- While typing, only the current line can become too long
  local limit = 80
  local typing = ev.event == "TextChangedI"
  local lines = typing and { vim.api.nvim_get_current_line() } or vim.api.nvim_buf_get_lines(0, 0, -1, false)
  for _, line in ipairs(lines) do
    if (#line >= limit or line:find("\t")) and vim.fn.strdisplaywidth(line) >= limit then
      vim.opt_local.colorcolumn = tostring(limit)
      return
    end
  end
  if not typing then vim.opt_local.colorcolumn = "" end
end

vim.api.nvim_create_autocmd({ "FileType", "BufEnter", "TextChanged", "TextChangedI", "InsertLeave" }, {
  callback = update_smart_column,
})
