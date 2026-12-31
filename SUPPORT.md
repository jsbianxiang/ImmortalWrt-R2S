# 本项目支持的机型列表

> **🔧 本 Fork 已精简，仅适配 FriendlyElec NanoPi R2S**

> ### NanoPi R2S 工作流（rockchip/armv8）

| 🖥️ 项目 | 说明 |
| ---------------- | ---------------- |
| 设备 | FriendlyElec NanoPi R2S（RK3328, 双核 A53, 1GB RAM） |
| 网口 | eth0 = WAN（DHCP / PPPoE 可选），eth1 = LAN |
| 后台地址 | `192.168.100.1`（可在构建时自定义） |
| 用户名 / 密码 | `root` / 无 |
| 可选版本 | 24.10.x（opkg）、25.12.x（apk） |
| 存储介质 | TF 卡启动（`*.img.gz` 解压后写入） |
| 固件大小 | 默认 1GB，可选 1G–4G |

**使用方式**：Fork 本项目 → Actions → 选择 `Build NanoPi R2S 24.10.x` 或 `Build NanoPi R2S 25.12.x` → Run workflow。机型已固定为 `friendlyarm_nanopi-r2s`，无需选择。

**注意**：固件默认 WAN 口防火墙入站为开启状态，调试完成后建议在 LuCI（网络 → 防火墙）将 WAN 入站改为"拒绝"。
