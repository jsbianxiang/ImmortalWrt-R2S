#!/bin/bash
# NanoPi R2S 专用构建脚本（ImmortalWrt 25.12.x / ImageBuilder / apk）
# 本 fork 已精简：不集成 ImmortalWrt 仓库外的第三方插件（无 store/run/主题/openclash/ssr 链路）
LOGFILE="/tmp/uci-defaults-log.txt"
echo "Starting 99-custom.sh at $(date)" >> $LOGFILE
# yml 传入的路由器型号 PROFILE
echo "Building for profile: $PROFILE"
# yml 传入的固件大小 ROOTFS_PARTSIZE
echo "Building for ROOTFS_PARTSIZE: $ROOTFS_PARTSIZE"

echo "Create pppoe-settings"
mkdir -p  /home/build/immortalwrt/files/etc/config

# 创建pppoe配置文件 yml传入环境变量ENABLE_PPPOE等 写入配置文件 供99-custom.sh读取
cat << EOF > /home/build/immortalwrt/files/etc/config/pppoe-settings
enable_pppoe=${ENABLE_PPPOE}
pppoe_account=${PPPOE_ACCOUNT}
pppoe_password=${PPPOE_PASSWORD}
EOF

echo "cat pppoe-settings"
cat /home/build/immortalwrt/files/etc/config/pppoe-settings

# 输出调试信息
echo "$(date '+%Y-%m-%d %H:%M:%S') - 开始构建固件..."
echo "查看repositories.conf信息——————"
cat repositories.conf

# ---------- 定义追加软件包（全部来自 ImmortalWrt 官方仓库） ----------
# 注意：make image 会自动包含 R2S 的设备默认包（即固件选择器页显示的那份：
#   luci / dnsmasq-full / firewall4 / ppp-mod-pppoe / automount+mkf2fs / block-mount /
#   luci-app-cpufreq / default-settings-chn / kmod-usb-net-rtl8152 等），
# 此处只写"在默认之上追加"的包，不要重复写默认包。

# ---- 基础工具 ----
PACKAGES="$PACKAGES curl"                   # 命令行下载工具
PACKAGES="$PACKAGES openssh-sftp-server"    # SFTP（WinSCP 直接连路由器传文件）

# ---- LuCI 应用与中文（i18n 包会自动带上对应 app 主程序） ----
PACKAGES="$PACKAGES luci-i18n-firewall-zh-cn"          # 防火墙页中文
PACKAGES="$PACKAGES luci-i18n-package-manager-zh-cn"   # 软件包管理页中文
PACKAGES="$PACKAGES luci-i18n-diskman-zh-cn"           # 磁盘管理（挂载/格式化）
PACKAGES="$PACKAGES luci-i18n-filemanager-zh-cn"       # 文件管理器
PACKAGES="$PACKAGES luci-i18n-ttyd-zh-cn"              # 网页终端（不需要可删此行）

# ---- 可选功能：按需取消注释 ----
#PACKAGES="$PACKAGES luci-proto-wireguard"              # WireGuard VPN
#PACKAGES="$PACKAGES luci-i18n-zerotier-zh-cn"          # ZeroTier 内网穿透
#PACKAGES="$PACKAGES luci-i18n-upnp-zh-cn"              # UPnP（游戏主机/P2P）
#PACKAGES="$PACKAGES luci-i18n-ddns-zh-cn"              # DDNS 动态域名
#PACKAGES="$PACKAGES luci-i18n-samba4-zh-cn"            # 网络共享（SMB）

# ---- Nikki 透明代理（第三方源：nikkinikki-org/OpenWrt-nikki）----
# 从官方 Release 拉取最新版（releases/latest 固定 URL，自动追新），解压进本地 packages 目录
# 不需要 Nikki 时删除本段即可
NIKKI_TARBALL="https://github.com/nikkinikki-org/OpenWrt-nikki/releases/latest/download/nikki_aarch64_generic-openwrt-25.12.tar.gz"
mkdir -p packages
wget -qO /tmp/nikki.tar.gz "$NIKKI_TARBALL"
tar xzf /tmp/nikki.tar.gz --wildcards -C packages/ \
    './nikki-*.apk' './mihomo-meta-*.apk' './luci-app-nikki-*.apk' './luci-i18n-nikki-zh-cn-*.apk'
echo "✅ Nikki 本地包:"
ls -lh packages/
# nikki 运行依赖（官方源内：yq/ip-full 基础包 + 5 个内核模块）
PACKAGES="$PACKAGES nikki luci-app-nikki luci-i18n-nikki-zh-cn mihomo-meta"
PACKAGES="$PACKAGES yq ip-full kmod-tun kmod-inet-diag kmod-nft-socket kmod-nft-tproxy kmod-dummy"

# 构建镜像
echo "$(date '+%Y-%m-%d %H:%M:%S') - Building image with the following packages:"
echo "$PACKAGES"

make image PROFILE=$PROFILE PACKAGES="$PACKAGES" FILES="/home/build/immortalwrt/files" ROOTFS_PARTSIZE=$ROOTFS_PARTSIZE

if [ $? -ne 0 ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') - Error: Build failed!"
    exit 1
fi

echo "$(date '+%Y-%m-%d %H:%M:%S') - Build completed successfully."
