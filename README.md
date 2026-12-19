# CR660X OpenWrt 云编译

小米 CR6608 / CR660X 固件的 GitHub Actions 云编译仓库。

- 源码：[Heleguo/lede](https://github.com/Heleguo/lede)
  （CR660X 专用适配，闭源 MT7915 WiFi 驱动 + MTK HNAT，5.10 内核）
- 插件：只加 OpenClash + 定时重启，主题 Argon
- CPU 超频 1000MHz（880→1000，5.10 内核 PLL 补丁，见 diy-part2.sh）
- 代理以 hy2 为主（OpenClash 用 Meta/Mihomo 内核）

用法：Actions 页选择 "Build CR660X Firmware" → Run workflow，
编译完成后在该次运行的 Artifacts 里下载固件。
默认登录 IP 192.168.1.1，密码 password。
刷入时不要保留旧配置（无线配置与旧版不兼容）。
