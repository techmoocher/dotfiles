return {
    menu          = "rofi -show drun",
    terminal      = "kitty",
    fileManager   = "kitty --class=yazi --title=yazi -e yazi",
    browser       = "firefox",
    taskManager   = "kitty --class=bottom --title=bottom -e btm",
    volumeControl = "${TERMINAL:-kitty} --class waybar-audio -e wiremix"
}
