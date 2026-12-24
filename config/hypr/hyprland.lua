hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.config({
    general = { gaps_in = 3, gaps_out = 6, border_size = 1 },
    decoration = { rounding = 8, blur = { enabled = false }, shadow = { enabled = false } },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, background_color = "rgb(0e0e0e)" },
    input = { kb_layout = "us", touchpad = { natural_scroll = true } },
})
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("wl-paste --watch cliphist store")
end)

local function run(k, c, f) hl.bind(k, hl.dsp.exec_cmd(c), f) end
run("SUPER + T", "kitty")
run("SUPER + E", "thunar")
run("SUPER + N", "kitty nmtui")
run("SUPER + L", "qs -p ~/.config/quickshell/mybar ipc call lock lock")
run("SUPER + V", "cliphist list | fuzzel --dmenu | cliphist decode | wl-copy")
run("Print", "grim - | wl-copy")
run("SUPER + SHIFT + S", 'grim -g "$(slurp)" - | wl-copy')
run("SUPER + SHIFT + Escape", "systemctl poweroff")

hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind("SUPER + " .. d, hl.dsp.focus({ direction = d }))
    hl.bind("SUPER + SHIFT + " .. d, hl.dsp.window.move({ direction = d }))
end
for i = 1, 10 do
    hl.bind("SUPER + " .. (i % 10), hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. (i % 10), hl.dsp.window.move({ workspace = i }))
end
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

local held = { locked = true, repeating = true }
run("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", held)
run("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", held)
run("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
run("XF86MonBrightnessUp", "brightnessctl set 5%+", held)
run("XF86MonBrightnessDown", "brightnessctl set 5%-", held)
run("XF86AudioPlay", "playerctl play-pause", { locked = true })
hl.config({ general = { border_size = 2, col = { active_border = { colors = { "rgb(c7c3e1)", "rgb(7aa2f7)" }, angle = 45 } } } })

-- wallpaper-addon
hl.on("hyprland.start", function() hl.exec_cmd("awww-daemon") end)
hl.bind("SUPER + Y", hl.dsp.exec_cmd("qs -n -p ~/.config/quickshell/modules/wallpapers"))
hl.bind("SUPER + ALT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind("SUPER + ALT + Space", hl.dsp.window.float())
hl.bind("SUPER + P", hl.dsp.window.pin())
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.center())
hl.bind("ALT + Tab", hl.dsp.window.cycle_next())

-- stats-addon
hl.window_rule({ name = "stats", match = { class = "stats-panel" }, float = true, size = { 620, 760 }, center = true, animation = "none" })
hl.bind("SUPER + I", hl.dsp.exec_cmd("~/.local/bin/stats-toggle"))
hl.config({ decoration = { blur = { enabled = true, size = 8, passes = 2 } } })

-- theme-addon
hl.config({ decoration = { blur = { enabled = true, size = 8, passes = 2 } } })
pcall(dofile, os.getenv("HOME") .. "/.cache/wal/hypr.lua")

-- launcher-addon
hl.layer_rule({ name = "rofi-glass", match = { namespace = "rofi" }, blur = true, ignore_alpha = 0.3 })
hl.bind("SUPER + W", hl.dsp.exec_cmd("firefox"))
hl.bind("SUPER + Space", hl.dsp.exec_cmd("~/.local/bin/radial"))

hl.on("hyprland.start", function() hl.exec_cmd("qs -d -p ~/.config/quickshell/mybar") end)


-- layout-addon (values from 43PR/dotfiles)
hl.config({
    general = {
        layout = "dwindle",
        gaps_in = 4,
        gaps_out = { top = 11, right = 8, bottom = 11, left = 8 },
        border_size = 1,
        resize_on_border = true,
    },
    decoration = { rounding = 8 },
    dwindle = { preserve_split = true },
    animations = { enabled = true },
})
hl.curve("easeOut", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.0} } })
hl.animation({ leaf = "windows", enabled = true, speed = 5, bezier = "easeOut" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 5, bezier = "easeOut" })
hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "default", style = "slidefadevert" })

hl.bind("SUPER + J", hl.dsp.layout("togglesplit"))
for key, d in pairs({ left = {-40, 0}, right = {40, 0}, up = {0, -40}, down = {0, 40} }) do
    hl.bind("SUPER + CTRL + " .. key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
end

-- boot-lock
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'for i in $(seq 50); do qs -p ~/.config/quickshell/mybar ipc call lock lock && exit; sleep 0.1; done; hyprlock'")
end)
