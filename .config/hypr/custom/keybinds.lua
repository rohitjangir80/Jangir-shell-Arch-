hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

hl.bind("SUPER + ALT + T", hl.dsp.exec_cmd("qs -c jangir-Shell ipc call island screentime || qs -c screentime ipc call panel toggle"), {description = "Open screen time"})
hl.bind("SUPER + ALT + E", hl.dsp.exec_cmd("qs -c jangir-Shell ipc call equalizer toggle"), {description = "Toggle equalizer"})

hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -c jangir-Shell ipc call session toggle"), { description = "Shell: Toggle full session menu" })

if is_file_exists("/usr/bin/rog-control-center") then
    hl.bind("XF86Launch3", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/toggle-rog"), { description = "Armoury Crate - Toggle ROG Control Center" })
end
hl.bind("SUPER + SHIFT + D", hl.dsp.exec_cmd("$HOME/.local/bin/download-panel"), {description = "Toggle download panel"})
hl.bind("SUPER + ALT + B", hl.dsp.exec_cmd("$HOME/.local/bin/battery-panel"), {description = "Toggle battery usage"})

hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("$HOME/.local/bin/cinejoy-panel"), {description = "App: Cinejoy"})
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd("gtk-launch bitchord"), {description = "App: BitChord"})

-- Resolve the built-in touchpad on demand, including after hotplug.
local touchpadEnabled = true
hl.bind("XF86TouchpadToggle", function()
    local devices = io.popen([[hyprctl devices -j | jq -r 'first(.mice[] | select(.name | test("touchpad"; "i")) | .name) // empty']])
    if not devices then return end
    local name = devices:read("*l")
    devices:close()
    if not name or name == "" then return end
    touchpadEnabled = not touchpadEnabled
    hl.device({ name = name, enabled = touchpadEnabled })
    hl.exec_cmd("notify-send -t 1400 'Touchpad " .. (touchpadEnabled and "enabled" or "disabled") .. "'")
end, { description = "Toggle built-in touchpad" })

hl.bind("SUPER + O", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/toggle-btop"), { description = "System: Toggle Iris btop panel" })
