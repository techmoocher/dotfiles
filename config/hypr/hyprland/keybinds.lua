local programs = require("hyprland.programs")

local terminal      = programs.terminal
local menu          = programs.menu
local browser       = programs.browser
local fileManager   = programs.fileManager
local taskManager   = programs.taskManager
local volumeControl = programs.volumeControl

-- General --
hl.bind("SUPER + Q", hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + R", hl.dsp.exec_cmd(menu))
hl.bind("SUPER + W", hl.dsp.exec_cmd(browser))
hl.bind("SUPER + E", hl.dsp.exec_cmd(fileManager))
hl.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd(volumeControl))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd(taskManager))

hl.bind("SUPER + X", hl.dsp.window.close())
hl.bind("SUPER + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("wlogout"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | wl-copy]]))
hl.bind("SUPER + S", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | swappy -f -]]))
hl.bind("CTRL + SHIFT + F", hl.dsp.exec_cmd("fcitx5-remote -t"))

-- Windows & Workspaces --
-- Switching focus
for i = 1, 4 do
    local arrowKeys = { "Up", "Down", "Left", "Right" }
    local focusDir  = { "up", "down", "left", "right" }
    hl.bind("SUPER + " .. arrowKeys[i],
            hl.dsp.focus({ direction = focusDir[i] }))
end

-- Switching positions
for i = 1, 4 do
    local arrowKeys = { "Up", "Down", "Left", "Right" }
    local focusDir  = { "up", "down", "left", "right" }
    hl.bind("SUPER + SHIFT + " .. arrowKeys[i],
            hl.dsp.window.move({ direction = focusDir[i] }))
end

for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key,
            hl.dsp.window.move({ workspace = i }))
end

-- Scrolling between workspaces
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace="e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace="e-1" }))

-- Drag and Resize
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse=true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse=true })

-- Media and Display --
hl.bind(
    "XF86AudioRaiseVolume",
    hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
    {locked=true, repeating=true}
)
hl.bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
    {locked=true, repeating=true}
)
hl.bind(
    "XF86AudioMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
    {locked=true, repeating=true}
)
hl.bind(
    "XF86AudioMicMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
    {locked=true, repeating=true}
)
hl.bind(
    "XF86MonBrightnessUp",
    hl.dsp.exec_cmd("brightnessctl -n set +5%"),
    {locked=true, repeating=true}
)
hl.bind(
    "XF86MonBrightnessDown",
    hl.dsp.exec_cmd("brightnessctl -n set 5%-"),
    {locked=true, repeating=true}
)

-- Playerctl --
hl.bind(
    "XF86AudioPlay",
    hl.dsp.exec_cmd("playerctl play-pause"),
    { locked=true }
)
hl.bind(
    "XF86AudioPause",
    hl.dsp.exec_cmd("playerctl play-pause"),
    { locked=true }
)
hl.bind(
    "XF86AudioNext",
    hl.dsp.exec_cmd("playerctl next"),
    { locked=true }
)
hl.bind(
    "XF86AudioPrev",
    hl.dsp.exec_cmd("playerctl previous"),
    { locked=true }
)

-- Miscellaneous --
-- hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("magic"))
-- hl.bind("SUPER + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
