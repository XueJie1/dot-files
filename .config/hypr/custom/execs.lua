-- 每次 Hyprland 会话启动后运行一次。
hl.on("hyprland.start", function()
	-- 等 Hyprland 打开 GPU 后再调频。hypr-nvidia 在会话退出时恢复默认策略。
	if os.getenv("HYPR_GPU") == "nvidia" then
		hl.exec_cmd("/usr/bin/sudo -n /usr/local/bin/nvidia-display-perf on")
	end
	-- 输入法
	hl.exec_cmd("pgrep -x fcitx5 >/dev/null || fcitx5 -d")
	-- 按 custom/env.lua 同步 Hyprland 与 XWayland 光标。
	hl.exec_cmd('sh "$HOME/.config/hypr/custom/scripts/setup-xwayland.sh"')
	-- 截图/剪贴板之外的个人工具（magpie 已改由 systemd --user 管理）
	-- hl.exec_cmd("/home/cao/workspace/magpie/magpie-linux-amd64")
	hl.exec_cmd("/home/cao/workspace/pausepoint/build/linux-amd64/pausepoint")
end)
