-- Colorizer (css_var rereads the whole file on every key, so only where it is useful)
local css_var = { parsers = { css_var = { enable = true } } }
return {
  "catgoose/nvim-colorizer.lua",
  opts = {
    options = { parsers = { css = true, css_var = { enable = false } } },
    filetypes = { "*", css = css_var, scss = css_var, html = css_var },
  },
}
