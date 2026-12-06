-- The 26 agreed actions. Workspaces 1–10 remain generic and never auto-launch apps.
local ipc = "qs -c neo-tokyo ipc call neo "
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd(ipc .. "launcher"), { release = true }) -- 01 main launcher
hl.bind("SUPER + Space", hl.dsp.exec_cmd(ipc .. "radial")) -- 02 radial launcher
hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty")) -- 03 terminal
hl.bind("SUPER + E", hl.dsp.exec_cmd("dolphin")) -- 04 files
hl.bind("SUPER + B", hl.dsp.exec_cmd("firefox")) -- 05 browser
hl.bind("SUPER + T", hl.dsp.exec_cmd("telegram-desktop")) -- 06 Telegram
hl.bind("SUPER + R", hl.dsp.exec_cmd("remmina")) -- 07 RDP fallback, no NodeDesk changes
hl.bind("SUPER + V", hl.dsp.exec_cmd(ipc .. "vpn")) -- 08 VPN manager
hl.bind("SUPER + C", hl.dsp.exec_cmd(ipc .. "controls")) -- 09 control center
hl.bind("SUPER + N", hl.dsp.exec_cmd(ipc .. "notifications")) -- 10 notifications
hl.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session")) -- 11 lock
hl.bind("SUPER + Q", hl.dsp.window.close()) -- 12 close
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })) -- 13 fullscreen
hl.bind("SUPER + SHIFT + F", hl.dsp.window.float({ action = "toggle" })) -- 14 floating/tiled
for i = 1, 10 do
    local key = tostring(i % 10)
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = tostring(i) })) -- 15 switch workspace
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = tostring(i), follow = false })) -- 16 move window
end
for i = 1, 4 do
    local arrow = { "Left", "Right", "Up", "Down" }
    local direction = { "l", "r", "u", "d" }
    hl.bind("SUPER + " .. arrow[i], hl.dsp.focus({ direction = direction[i] })) -- 17 focus
    hl.bind("SUPER + SHIFT + " .. arrow[i], hl.dsp.window.move({ direction = direction[i] })) -- 18 move
end
hl.bind("SUPER + Tab", hl.dsp.focus({ workspace = "r+1" })) -- 19 next workspace
hl.bind("Print", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy")) -- 20 region screenshot
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("grim - | wl-copy")) -- 21 screen screenshot
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd("$HOME/.config/neo-tokyo/bin/neoctl record-toggle")) -- 22 region recording
hl.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu | cliphist decode | wl-copy")) -- 23 clipboard
hl.bind("SUPER + SHIFT + P", hl.dsp.exec_cmd("$HOME/.config/neo-tokyo/bin/neoctl toggle-performance")) -- 24 performance
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(ipc .. "theme")) -- 25 Theme Studio
hl.bind("CTRL + ALT + Delete", hl.dsp.exec_cmd(ipc .. "power")) -- 26 power menu

-- Additional hardware controls and Windows-like window actions.
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("SUPER + M", hl.dsp.exec_cmd("$HOME/.config/neo-tokyo/bin/neoctl minimize-focused"))
hl.bind("SUPER + G", hl.dsp.exec_cmd(ipc .. "widgets"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"))
