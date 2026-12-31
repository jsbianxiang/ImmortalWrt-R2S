#!/bin/sh
# NanoPi R2S 专用首次启动配置脚本（固件内路径 /etc/uci-defaults/99-custom.sh）
# 固件首次开机时系统自动执行一次，用于初始化网络（WAN/LAN/PPPoE/管理IP）
# 基于上游 ImmortalWrt-ImageBuilder 改写，仅适配 NanoPi R2S（rockchip/armv8）

LOGFILE="/etc/config/uci-defaults-log.txt"
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >>"$LOGFILE"; }
log "Starting 99-custom.sh"

# ---------- 1. 读取构建时写入的 PPPoE 设置 ----------
# pppoe-settings 由构建脚本（build24.sh / build25.sh）动态生成
enable_pppoe=""
pppoe_account=""
pppoe_password=""
SETTINGS_FILE="/etc/config/pppoe-settings"
if [ -f "$SETTINGS_FILE" ]; then
    . "$SETTINGS_FILE"
else
    log "PPPoE settings file not found."
fi

# ---------- 2. 识别网口并确定 WAN/LAN ----------
# NanoPi R2S：eth0 = WAN（原生千兆），eth1 = LAN（USB3 RTL8153）
# 与 ImmortalWrt 官方默认一致：第一个网口为 WAN，其余为 LAN，无需特殊映射
ifnames=""
for iface in /sys/class/net/*; do
    n=$(basename "$iface")
    if [ -e "$iface/device" ] && echo "$n" | grep -Eq '^eth|^en'; then
        ifnames="$ifnames $n"
    fi
done
ifnames=$(echo $ifnames | awk '{$1=$1};1')
count=$(echo $ifnames | wc -w)
wan_ifname=$(echo $ifnames | awk '{print $1}')
lan_ifnames=$(echo $ifnames | cut -d ' ' -f2-)
log "Board: $(cat /tmp/sysinfo/board_name 2>/dev/null || echo unknown)"
log "Detected interfaces: $ifnames (count=$count)"
log "Mapping: WAN=$wan_ifname LAN=$lan_ifnames"

# ---------- 3. 配置网络 ----------
if [ "$count" -lt 2 ]; then
    # 兜底：R2S 的 eth1 为 USB3 网卡，若极端情况下尚未枚举完成，
    # 退化为单网口 DHCP 模式（如同 NAS，需到上级路由查看 IP）
    log "WARN: expected 2 ports on R2S, got $count. Falling back to DHCP on LAN."
    uci set network.lan.proto='dhcp'
    uci -q delete network.lan.ipaddr
    uci -q delete network.lan.netmask
    uci -q delete network.lan.gateway
    uci -q delete network.lan.dns
    uci commit network
else
    # WAN 口：DHCP（PPPoE 时改写为拨号）
    uci set network.wan=interface
    uci set network.wan.device="$wan_ifname"
    uci set network.wan.proto='dhcp'
    uci set network.wan6=interface
    uci set network.wan6.device="$wan_ifname"
    uci set network.wan6.proto='dhcpv6'

    # LAN 口：把 eth1 加入 br-lan
    section=$(uci show network | awk -F '[.=]' '/\.@?device\[\d+\]\.name=.br-lan.$/ {print $2; exit}')
    if [ -z "$section" ]; then
        log "ERROR: cannot find br-lan device section."
    else
        uci -q delete "network.$section.ports"
        for port in $lan_ifnames; do
            uci add_list "network.$section.ports"="$port"
        done
        log "br-lan ports: $lan_ifnames"
    fi

    # LAN 口静态 IP（构建时可在 Actions UI 自定义管理地址）
    uci set network.lan.proto='static'
    uci set network.lan.netmask='255.255.255.0'
    IP_VALUE_FILE="/etc/config/custom_router_ip.txt"
    if [ -f "$IP_VALUE_FILE" ]; then
        CUSTOM_IP=$(cat "$IP_VALUE_FILE")
        uci set network.lan.ipaddr="$CUSTOM_IP"
        log "Custom router IP: $CUSTOM_IP"
    else
        uci set network.lan.ipaddr='192.168.100.1'
        log "Default router IP: 192.168.100.1"
    fi

    # PPPoE 拨号（构建时勾选才生效）
    if [ "$enable_pppoe" = "yes" ]; then
        log "PPPoE enabled, configuring..."
        uci set network.wan.proto='pppoe'
        uci set network.wan.username="$pppoe_account"
        uci set network.wan.password="$pppoe_password"
        uci set network.wan.peerdns='1'
        uci set network.wan.auto='1'
        uci set network.wan6.proto='none'
    else
        log "PPPoE not enabled."
    fi

    uci commit network
fi

# ---------- 4. 软件源换为浙江大学镜像（国内直连更稳） ----------
# 官方默认源 mirrors.vsean.net 部分 feeds 下载易中断（apk update 报 unexpected end of file），
# 首次开机把软件源统一替换为浙大镜像（目录结构与官方完全一致，仅换主机名）：
#   25.12 (apk)  : /etc/apk/repositories.d/*.list
#   24.10 (opkg) : /etc/opkg/distfeeds.conf 与 customfeeds.conf
MIRROR_SED='s#https://mirrors.vsean.net/openwrt#https://mirrors.zju.edu.cn/immortalwrt#g;s#https://downloads.immortalwrt.org#https://mirrors.zju.edu.cn/immortalwrt#g'
if [ -d /etc/apk/repositories.d ]; then
    for f in /etc/apk/repositories.d/*.list; do
        [ -f "$f" ] && sed -i "$MIRROR_SED" "$f"
    done
    log "Software sources: APK -> mirrors.zju.edu.cn"
elif [ -f /etc/opkg/distfeeds.conf ]; then
    for f in /etc/opkg/distfeeds.conf /etc/opkg/customfeeds.conf; do
        [ -f "$f" ] && sed -i "$MIRROR_SED" "$f"
    done
    log "Software sources: OPKG -> mirrors.zju.edu.cn"
fi

# ---------- 5. 标记固件来源 ----------
sed -i "s/DISTRIB_DESCRIPTION='[^']*'/DISTRIB_DESCRIPTION='ImmortalWrt for NanoPi R2S'/" /etc/openwrt_release

exit 0
