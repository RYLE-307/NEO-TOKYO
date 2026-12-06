# Keybindings

The original 26-action table was recovered from the project conversation. The later decision to use ten generic workspaces overrides its older app-to-workspace assignments. The map is coded in [`config/hypr/keybinds.lua`](../config/hypr/keybinds.lua); actual key-by-key behavior on Hyprland is pending.

| # | Shortcut | Action |
|---|---|---|
| 01 | Super | Gallery launcher |
| 02 | Super+Space | Orbit quick launcher |
| 03 | Super+Enter | Kitty |
| 04 | Super+E | Dolphin |
| 05 | Super+B | Firefox |
| 06 | Super+T | Telegram |
| 07 | Super+R | Remmina as RDP fallback; NodeDesk stays untouched |
| 08 | Super+V | Connection Hub / VPN |
| 09 | Super+C | Control Center |
| 10 | Super+N | Notifications |
| 11 | Super+L | Lock |
| 12 | Super+Q | Close window |
| 13 | Super+F | Fullscreen |
| 14 | Super+Shift+F | Floating/tiled toggle |
| 15 | Super+1–0 | Switch workspace 1–10 |
| 16 | Super+Shift+1–0 | Move window to workspace 1–10 |
| 17 | Super+arrow | Focus in direction |
| 18 | Super+Shift+arrow | Move window in direction |
| 19 | Super+Tab | Next workspace |
| 20 | Print | Region screenshot |
| 21 | Shift+Print | Full screenshot |
| 22 | Super+Shift+R | Start/stop region recording |
| 23 | Super+Shift+V | Clipboard history |
| 24 | Super+Shift+P | Toggle Performance/Balanced |
| 25 | Super+Shift+T | Theme Studio |
| 26 | Ctrl+Alt+Delete | Power menu |

Extra Windows-like controls: Alt+F4 closes; Super+M minimizes; Super+G opens widgets; hardware volume and brightness keys use PipeWire and brightnessctl. Remote-session key passthrough remains to be implemented and tested.
