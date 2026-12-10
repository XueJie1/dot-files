# dot-files

本仓库是本人 Arch Linux 桌面的 dotfiles 备份，main 分支与当前在用的配置保持同步。

## 当前桌面

- **合成器**: Hyprland（基于 [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) 深度定制）
- **配置入口**: `~/.config/hypr/hyprland.lua`（Lua 配置：加载 `hyprland/` 默认设置 + `custom/` 个人覆盖）
- **主题**: matugen 动态取色
- **状态栏**: Waybar（`waybar/`，含 dwl / retro 主题）
- **锁屏**: swaylock

## 目录

| 路径 | 对应 |
|------|------|
| `.config/hypr/` | Hyprland 主配置（Lua 入口、hypridle、hyprlock、matugen、xresources） |
| `.config/waybar/` | Waybar 配置与主题 |
| `.config/swaylock/` | swaylock 配置 |

## 历史分支

- `local-customizations`：早期基于 [2SSK/dot-files](https://github.com/2SSK/dot-files)（sway/i3 + Quickshell 桌面壳）的本地修改存档，已弃用，仅作历史记录保留。