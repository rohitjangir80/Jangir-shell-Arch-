
-- Keep the translucent sidebars blurred without blurring their outer shadows.
hl.layer_rule({ match = { namespace = "quickshell:sidebar(Left|Right)" }, blur = true, ignore_alpha = 0.45 })

-- Blur the filled clipboard surface, leaving the transparent desktop untouched.
hl.layer_rule({ match = { namespace = "^quickshell:overview$" }, blur = true, xray = false, ignore_alpha = 0.40 })

-- Lune web apps
hl.window_rule({ match = { class = "^brave-music[.]youtube[.]com__-Default$" }, rounding = 24, border_size = 2, border_color = "rgba(ff9bc7ee) rgba(ff9bc755)" })
hl.window_rule({ match = { class = "^brave-www[.]youtube[.]com__-Default$" }, rounding = 24, border_size = 2, border_color = "rgba(b5afffee) rgba(83e5d6dd) 45deg" })
hl.window_rule({ match = { class = "^brave-gemini[.]google[.]com__-Default$" }, rounding = 24, border_size = 2, border_color = "rgba(bca4ffee) rgba(bca4ff55)" })
hl.window_rule({ match = { class = "^brave-chatgpt[.]com__-Default$" }, rounding = 24, border_size = 2, border_color = "rgba(71dfc5ee) rgba(71dfc555)" })

-- Keep Kitty tiled and ignore requests to start maximized or fullscreen.
hl.window_rule({ match = { class = "^kitty$" }, opacity = "1.0 override 1.0 override", tile = true, suppress_event = "maximize fullscreen" })

-- ROG Control Center
hl.window_rule({
    match = { class = "^org[.]opengamingcollective[.]rog-control-center$", title = "^ROG Control$" },
    float = true,
    center = true,
    size = {"(monitor_w*0.65)", "(monitor_h*0.75)"},
    rounding = 24,
    border_size = 2,
    border_color = "rgba(c2c1ffff) rgba(f5b2e0ff) 45deg rgba(c2c1ff66)",
    opacity = "0.98 0.94",
})
hl.window_rule({match = {class = "^download-panel$"}, float = true, center = true, size = {"620", "460"}, rounding = 22})

hl.window_rule({ match = { class = "^[Ss]potify$" }, workspace = "special:special silent" })


-- BitChord shares the music scratchpad.
hl.window_rule({
    match = { class = "(?i)^(@bitchord/desktop|bitchord|bitchord-desktop)$" },
    workspace = "special:special silent",
    rounding = 24, border_size = 2,
    border_color = "rgba(b9acffff) rgba(ffaccfff) 45deg rgba(b9acff55)",
})

-- Cinejoy
hl.window_rule({
    match = { class = "^brave-cinejoy[.]pk__-.*$" },
    float = true, center = true,
    size = {"(monitor_w*0.84)", "(monitor_h*0.84)"},
    rounding = 24, border_size = 2,
    border_color = "rgba(ffaf70ff) rgba(ff5387ff) rgba(ab71ffff) 45deg rgba(66456988)",
    opacity = "1.0 override 1.0 override",
})

-- KDE Connect
hl.window_rule({
    match = { class = "^org[.]kde[.]kdeconnect[.]app$" },
    float = true,
    center = true,
    size = {"(monitor_w*0.52)", "(monitor_h*0.62)"},
    rounding = 24,
    border_size = 2,
    border_color = "rgba(80cbc4ff) rgba(b5afffff) 45deg rgba(80cbc455)",
    opacity = "1.0 override 1.0 override",
})

-- Dusk browser accents. Keep standalone web app rules independent.
hl.window_rule({ match = { class = "^zen$" }, rounding = 20 })
hl.window_rule({ match = { class = "^brave-browser$" }, rounding = 20 })

-- Only the frosted control panel requests compositor blur.
hl.layer_rule({ match = { namespace = "^jangir-Shell-island-frost$" }, blur = true, ignore_alpha = 0.08 })

-- Show the wallpaper at full size on the first frame.
hl.layer_rule({ match = { namespace = "^quickshell:background$" }, no_anim = true })

-- Iris system monitor, isolated from normal Kitty windows.
hl.window_rule({
    match = { class = "^jangir-btop$" },
    float = true, center = true,
    size = { "(monitor_w*0.74)", "(monitor_h*0.76)" },
    rounding = 26, border_size = 2,
    border_color = "rgba(c4a7f7ff) rgba(80e0cdff) 45deg rgba(726b92aa)",
    animation = "popin 88%",
})
