-- Hyprland 0.57 Lua configuration.

-----------------------
---- WINDOW RULES ----
-----------------------

hl.window_rule({
  match = { class = "osu!" },
  float = true,
  size = { 1920, 1080 },
  center = true,
  suppress_event = "fullscreen",
})

hl.window_rule({
  match = { class = "steam_app_65800" },
  float = true,
  size = { 1920, 1080 },
  center = true,
  suppress_event = "fullscreen",
})

hl.window_rule({
  match = { title = "^(Voxtral Scratch)$" },
  workspace = "99 silent",
})

hl.window_rule({
  match = { title = "^(Voxtral Scratch)$" },
  float = true,
  size = { 1000, 760 },
  center = true,
})

-------------------
---- LOOK/FEEL ----
-------------------

-- For power usage:
hl.config({
  decoration = {
    active_opacity = 1.0,
    inactive_opacity = 0.88,
    rounding = 10,
    blur = {
      enabled = false,
      size = 2,
      passes = 1,
    },
    shadow = {
      enabled = false,
    },
  },
})

hl.config({
  general = {
    gaps_in = 5,
    gaps_out = 5,
    border_size = 0,
    -- col = {
    --   active_border = { colors = { color1, color5 }, angle = 100 },
    --   inactive_border = color0,
    -- },
    layout = "dwindle",
  },
})

hl.config({
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    enable_swallow = true,
    swallow_regex = "^(ghostty)$",
  },
})

hl.config({
  dwindle = {
    preserve_split = true,
  },
})

---------------------
---- ANIMATIONS ----
---------------------

hl.config({
  animations = {
    enabled = false,
  },
})

hl.curve("wind", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("winIn", { type = "bezier", points = { { 0.1, 1.1 }, { 0.1, 1.1 } } })
hl.curve("winOut", { type = "bezier", points = { { 0.3, -0.3 }, { 0, 1 } } })
hl.curve("liner", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 6, bezier = "wind", style = "slide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 6, bezier = "winIn", style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 5, bezier = "winOut", style = "slide" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5, bezier = "wind", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 1, bezier = "liner" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 30, bezier = "liner", style = "loop" })
hl.animation({ leaf = "fade", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "wind" })

-----------------
---- INPUT ----
-----------------

hl.config({
  input = {
    kb_layout = "fr",
    kb_variant = "",
    follow_mouse = 1,
    emulate_discrete_scroll = 0,
    sensitivity = 0,
    touchpad = {
      natural_scroll = false,
      disable_while_typing = false,
      scroll_factor = 0.6,
    },
  },
})

----------------------
---- KEYBINDINGS ----
----------------------

local mainMod = "ALT_R"

-- Application bindings
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("rofi -config ~/.config/rofi/bottom_large.rasi -show drun -sort || pkill rofi"))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("cliphist list | rofi -dmenu -display-columns 2 | cliphist decode | wl-copy || pkill rofi"))
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("ghostty --config-file=/home/justalternate/.config/ghostty/config"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("librewolf"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("thunar"))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("vesktop"))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("select_wallpaper"))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | satty -f - -o ~/screenshots/$(date +'%Y-%m-%d-%H%M%S.png')"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("bemoji -n"))

hl.bind(mainMod .. " + DELETE", hl.dsp.exit())

-- Window management bindings
hl.bind(mainMod .. " + Q", hl.dsp.window.close())

hl.bind(mainMod .. " + F", function()
  hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
  hl.dispatch(hl.dsp.window.resize({ x = 1280, y = 720, relative = false }))
  hl.dispatch(hl.dsp.window.center())
end)

hl.bind(mainMod .. " + O", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + S", hl.dsp.layout("togglesplit"))

hl.bind(mainMod .. " + SHIFT + h", hl.dsp.window.swap({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + h", hl.dsp.window.move({ x = -50, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + l", hl.dsp.window.swap({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + l", hl.dsp.window.move({ x = 50, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + k", hl.dsp.window.swap({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + k", hl.dsp.window.move({ x = 0, y = -50, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + j", hl.dsp.window.swap({ direction = "d" }))
hl.bind(mainMod .. " + SHIFT + j", hl.dsp.window.move({ x = 0, y = 50, relative = true }), { repeating = true })

-- Computer control bindings
hl.bind(mainMod .. " + F1", hl.dsp.exec_cmd("switch_audio_output"))
hl.bind(mainMod .. " + F2", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true })
hl.bind(mainMod .. " + F3", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
hl.bind(mainMod .. " + F4", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
hl.bind(mainMod .. " + F8", hl.dsp.exec_cmd("brightnessctl s 10%+"), { repeating = true })
hl.bind(mainMod .. " + F7", hl.dsp.exec_cmd("brightnessctl s 10%-"), { repeating = true })
hl.bind(mainMod .. " + F11", hl.dsp.exec_cmd("swaylock --config ~/.config/swaylock/config"))
hl.bind(mainMod .. " + F12", hl.dsp.exec_cmd("systemctl poweroff"))

-- Focus and workspace bindings
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "d" }))
hl.bind(mainMod .. " + ampersand", hl.dsp.focus({ workspace = 1 }))
hl.bind(mainMod .. " + Eacute", hl.dsp.focus({ workspace = 2 }))
hl.bind(mainMod .. " + quotedbl", hl.dsp.focus({ workspace = 3 }))
hl.bind(mainMod .. " + apostrophe", hl.dsp.focus({ workspace = 4 }))
hl.bind(mainMod .. " + parenleft", hl.dsp.focus({ workspace = 5 }))
hl.bind(mainMod .. " + minus", hl.dsp.focus({ workspace = 6 }))
hl.bind(mainMod .. " + Egrave", hl.dsp.focus({ workspace = 7 }))
hl.bind(mainMod .. " + underscore", hl.dsp.focus({ workspace = 8 }))
hl.bind(mainMod .. " + ccedilla", hl.dsp.focus({ workspace = 9 }))
hl.bind(mainMod .. " + Agrave", hl.dsp.focus({ workspace = 10 }))

-- Move active window to workspace
hl.bind(mainMod .. " + SHIFT + ampersand", hl.dsp.window.move({ workspace = 1 }))
hl.bind(mainMod .. " + SHIFT + Eacute", hl.dsp.window.move({ workspace = 2 }))
hl.bind(mainMod .. " + SHIFT + quotedbl", hl.dsp.window.move({ workspace = 3 }))
hl.bind(mainMod .. " + SHIFT + apostrophe", hl.dsp.window.move({ workspace = 4 }))
hl.bind(mainMod .. " + SHIFT + parenleft", hl.dsp.window.move({ workspace = 5 }))
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = 6 }))
hl.bind(mainMod .. " + SHIFT + Egrave", hl.dsp.window.move({ workspace = 7 }))
hl.bind(mainMod .. " + SHIFT + underscore", hl.dsp.window.move({ workspace = 8 }))
hl.bind(mainMod .. " + SHIFT + ccedilla", hl.dsp.window.move({ workspace = 9 }))
hl.bind(mainMod .. " + SHIFT + Agrave", hl.dsp.window.move({ workspace = 10 }))

-- Scratchpads
hl.bind(mainMod .. " + i", hl.dsp.exec_cmd("/home/justalternate/Projects/voxtral-scratch/bin/voxtral toggle"))
hl.bind(mainMod .. " + SHIFT + i", hl.dsp.exec_cmd("/home/justalternate/Projects/voxtral-scratch/bin/voxtral ptt"))
hl.bind(mainMod .. " + CTRL + i", hl.dsp.exec_cmd("/home/justalternate/Projects/voxtral-scratch/bin/voxtral vocal"))

-- Move/resize windows
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(mainMod .. " + Z", hl.dsp.submap("resize"))

hl.define_submap("resize", "reset", function()
  hl.bind("l", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), { repeating = true })
  hl.bind("h", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), { repeating = true })
  hl.bind("k", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), { repeating = true })
  hl.bind("j", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), { repeating = true })
  hl.bind(mainMod .. " + Z", hl.dsp.submap("reset"))
end)

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
  -- To make screensharing work
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
  hl.exec_cmd("pypr")
  hl.exec_cmd("startup")
end)
