--[[

###### + - + - + - + - + - + - + - + - + - + - + - + - + - + - + - + - + - + ######
#          _              _                                _                      #
#         | |            | |                              | |                     #
#       __| |___ ___  ___| |__  __ _ ___   ___   ___   ___| |__   ___  _ __       #
#      |__   __ / _ \/ __|  _ \|  _ / _ \ / _ \ / _ \ / __|  _ \ / _ \/  __\      #
#         | |_ |  __/ (__| | | | | | | | | (_) | (_) | (__| | | |  __/| |         #
#         \_ _ /\___/\___|_| |_|_| |_| |_|\___/ \___/ \___|_| |_|\___/|_|         #
#                                                                                 #
###### + - + - + - + - + - + - + - + - + - + - + - + - + - + - + - + - + - + ######

--]]

-- Refer to the wiki for more information.
-- https://wiki.hypr.land/configuring/

--[[
################
### MONITORS ###
################
]]
require("hyprland.monitors")

--[[
#################
### AUTOSTART ###
#################
]]
require("hyprland.autostart")

--[[
#############################
### ENVIRONMENT VARIABLES ###
#############################
]]
require("hyprland.env-var")

--[[
#####################
### LOOK AND FEEL ###
#####################
]]
require("hyprland.look-and-feel")


hl.config({
    -- https://wiki.hypr.land/configuring/layouts/dwindle-layout/
    dwindle = {
        -- pseudotile = true,
        preserve_split = true,
    },

    -- https://wiki.hypr.land/configuring/layouts/master-layout/
    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false,
    },

    xwayland = {
        force_zero_scaling = true,
    },
})

--[[
###################
### PERMISSIONS ###
###################
]]
-- Permission changes require a Hyprland restart.
-- hl.config({ ecosystem = { enforce_permissions = true } })
-- hl.permission({ binary = "/usr/(bin|local/bin)/grim", type = "screencopy", mode = "allow" })
-- hl.permission({ binary = "/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", type = "screencopy", mode = "allow" })
-- hl.permission({ binary = "/usr/(bin|local/bin)/hyprpm", type = "plugin", mode = "allow" })

--[[
#############
### INPUT ###
#############
]]
require("hyprland.input")

--[[
###################
### KEYBINDINGS ###
###################
]]
require("hyprland.keybinds")

--[[
##############################
### WINDOWS AND WORKSPACES ###
##############################
]]
require("hyprland.windows-and-workspaces")
