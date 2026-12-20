hl.on("hyprland.start", function()
    hl.exec_cmd("hypridle")
    hl.exec_cmd("$HOME/.config/hypr/scripts/hyprsunset.sh start")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    --hl.exec_cmd("waypaper --fill fill --wallpaper "$(find $HOME/.config/hypr/wallpapers -type f | shuf -n 1)")
    hl.exec_cmd("/usr/bin/waypaper --fill fill --wallpaper $HOME/.config/hypr/wallpapers/dusk.png")
    hl.exec_cmd("waybar & dunst")
    hl.exec_cmd("/usr/bin/fcitx5 -d")
end)

-- hl.on("hyprland.shutdown", function()
--
-- end)
