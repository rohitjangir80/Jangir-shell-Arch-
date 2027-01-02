
hl.on("hyprland.start", function()
    hl.exec_cmd("sleep 1 && qs -n -c screentime")
    hl.exec_cmd("sleep 2 && qs -n -d -c battery-work")
    if is_file_exists("/usr/bin/rog-control-center") then
        hl.exec_cmd("sleep 3 && rog-control-center --autostart --background")
    end
end)
