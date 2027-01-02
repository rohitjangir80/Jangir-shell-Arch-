-- Warm accents on Kitty's translucent background. Keep syntax stable across wallpaper changes.
return {
  { "LazyVim/LazyVim", opts = { colorscheme = "tokyonight-night" } },
  {
    "folke/tokyonight.nvim",
    opts = {
      transparent = true,
      styles = { sidebars = "transparent" },
      cache = false,
      on_colors = function(c)
        c.bg, c.fg = "#1B1A21", "#F6EFE5"
        c.bg_dark, c.bg_sidebar = "#16151C", "#16151C"
        c.bg_float, c.bg_highlight = "#322D39", "#322D39"
        c.fg_float, c.fg_sidebar, c.fg_dark = c.fg, "#EFCDD9", "#CCBFCB"
        c.comment, c.border, c.border_highlight = "#99A5B3", "#392638", "#CBB0FF"
        c.blue, c.cyan, c.green = "#7EDFF2", "#86DFDC", "#A8E6A1"
        c.magenta, c.purple, c.yellow = "#FF90B3", "#CBB0FF", "#FFDF84"
        c.orange, c.red, c.error = "#FFAC71", "#FF787F", "#FF787F"
      end,
    },
  },
}
