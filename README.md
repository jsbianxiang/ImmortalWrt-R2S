# ImmortalWrt-R2S

为 **FriendlyElec NanoPi R2S**（rockchip/armv8）定制的 ImmortalWrt 云端固件构建工具。
基于 [wukongdaily/ImmortalWrt-ImageBuilder](https://github.com/wukongdaily/ImmortalWrt-ImageBuilder) 精简重构，利用 GitHub Actions + ImmortalWrt 官方 ImageBuilder 自动打包固件，无需本地编译环境。

## ✨ 特性

- **机型固定**：只构建 NanoPi R2S，无需选择机型（RK3328，双核 Cortex-A53，1GB 内存）
- **版本自动追新**：默认自动获取 ImmortalWrt 官方最新正式版（排除 rc 预发布），也可手动指定版本号
- **双版本支持**：24.10.x（opkg 稳定线）/ 25.12.x（apk 新线）
- **双格式产出**：每次构建同时生成 **squashfs**（支持恢复出厂/回滚）和 **ext4**（根目录可直写）两种镜像
- **预装 Nikki 透明代理**：[nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)（Mihomo GUI），构建时自动拉取最新 Release，内核为 mihomo-meta 稳定版
- **软件包全部来自官方源**：除 Nikki 外不含任何 ImmortalWrt 仓库外的第三方插件；不集成 Docker
- **零维护**：runner 跟随 GitHub 最新版、固件版本自动追新、Nikki 自动追新，长期无需手动更新仓库

## 🚀 快速开始

1. **Fork** 本仓库到你的 GitHub 账号
2. 打开仓库的 **Actions** 标签页，选择工作流：
   - `Build NanoPi R2S 24.10.x`（稳定线）
   - `Build NanoPi R2S 25.12.x`（新版线）
3. 点击 **Run workflow**，参数保持默认或按需修改
4. 约 5-10 分钟后，在 **Releases → Autobuild** 标签下载固件：
   - `immortalwrt-<版本>-rockchip-armv8-friendlyarm_nanopi-r2s-squashfs-sysupgrade.img.gz`
   - `immortalwrt-<版本>-rockchip-armv8-friendlyarm_nanopi-r2s-ext4-sysupgrade.img.gz`

## ⚙️ 构建参数

| 参数 | 说明 | 默认值 |
|---|---|---|
| 固件版本 | `latest` 自动追新，或填具体版本号（如 `25.12.3`） | `latest` |
| 固件大小 | 1G / 2G / 3G / 4G（软件包空间） | `1G` |
| 管理地址 | R2S 多网口，可自定义 LAN 口 IP | `192.168.100.1` |
| PPPoE | 填写宽带账号密码则 WAN 口改为拨号模式 | 不启用 |
| 允许未签名 APK | 仅 25.12 工作流，LuCI 软件包页面放行未签名 apk | 勾选 |

> 💡 固件默认包含的官方基础包之外，构建脚本额外追加了：curl、SFTP、防火墙/软件包管理/磁盘管理/文件管理器/网页终端的中文界面，以及 Nikki。如需调整，编辑 `rockchip/build24.sh` 或 `build25.sh` 中的"追加软件包"段（每行一个包，注释即开关）。

## 🔧 刷机（TF 卡）

1. 解压 `*.img.gz` 得到 `.img` 文件
2. 使用 [balenaEtcher](https://etcher.balena.io/) 或 Rufus 将镜像写入 TF 卡（建议 ≥2GB 的 Class 10 卡）
3. TF 卡插入 R2S 卡槽，通电启动

## 🏠 刷机后默认配置

| 项目 | 值 |
|---|---|
| 网口 | **eth0 = WAN**（DHCP 或 PPPoE），**eth1 = LAN** |
| LuCI 后台 | `http://192.168.100.1`（构建时可自定义） |
| 账号 / 密码 | `root` / 无密码（SSH 同） |
| 防火墙 | WAN 入站默认**拒绝**（安全默认值） |
| SSH / 网页终端 | 仅 LAN 口可访问 |
| Nikki | LuCI 菜单 → Nikki，填入你的 Mihomo 订阅配置即可使用 |

> ⚠️ 首次登录 LuCI 后建议先设置 root 密码（系统 → 管理权）。
> 💡 如需做旁路由：R2S 双网口也可做旁路（eth0 接主路由 LAN），在 LuCI 中将 LAN 口改为与主路由同网段的静态 IP 并关闭 DHCP 即可。

## 📦 仓库结构

```
├── .github/workflows/
│   ├── build-nanopi-r2s-24.10.x.yml   # R2S 稳定线构建（opkg）
│   ├── build-nanopi-r2s-25.12.x.yml   # R2S 新版线构建（apk）
│   └── clean-workflow-r2s.yml         # 手动清理历史构建记录
├── arch/arch.conf                     # opkg 架构优先级
├── files/etc/uci-defaults/99-custom.sh        # 首次开机配置（WAN/LAN/PPPoE/管理IP）
├── files-25/etc/uci-defaults/98-apk-untrusted.sh  # 25.x 未签名 apk 放行
└── rockchip/
    ├── build24.sh / build25.sh        # 构建脚本（追加包清单 + Nikki 拉取）
    └── imm24.config / imm25.config    # ImageBuilder 目标配置
```

## 🙏 致谢

- [wukongdaily/ImmortalWrt-ImageBuilder](https://github.com/wukongdaily/ImmortalWrt-ImageBuilder) —— 本项目基于其精简重构，感谢原作者的持续维护与分享
- [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) —— 固件基于官方 ImageBuilder 打包
- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) —— 预装的 Mihomo 图形客户端

## ⚠️ 免责声明

本项目为个人使用的定制 Fork，与 ImmortalWrt 官方、上游原作者均无关联。
使用本项目产生的任何问题，请勿向 ImmortalWrt 官方或上游项目反馈。
