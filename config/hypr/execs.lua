-- NEO//TOKYO: only desktop services, never user applications.
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c neo-tokyo")
    hl.exec_cmd("$HOME/.config/neo-tokyo/bin/neoctl apply-profile")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
