#!/bin/bash
# ================================================
# diy-5-nikki-autostart.sh - WAN 上线后保底启动 Nikki
#   1. 安装 iface hotplug 脚本：WAN ifup 时如果 Nikki 未运行则启动
#   2. 首次启动把 geodata 缓存加入 /etc/sysupgrade.conf，升级时保留
# ================================================

set -euo pipefail

mkdir -p files/etc/hotplug.d/iface files/etc/uci-defaults

cat > files/etc/hotplug.d/iface/99-nikki-wan << 'SCRIPT'
#!/bin/sh
# WAN 拨号完成后，若 Nikki 没有运行则补启动。
# 解决升级后 WAN 尚未拨通时开机 S99nikki 校验失败、之后不再自动重试的问题。

[ "$ACTION" = "ifup" ] || exit 0
[ "$INTERFACE" = "wan" ] || exit 0
[ "$(uci -q get nikki.config.enabled 2>/dev/null)" = "1" ] || exit 0
/etc/init.d/nikki running >/dev/null 2>&1 && exit 0

# 串行化启动，避免与开机 S99nikki 或并发事件重复启动
exec 9>/var/lock/nikki-wan-autostart.lock
flock -n 9 || exit 0

/etc/init.d/nikki running >/dev/null 2>&1 && exit 0
logger -t nikki-wan-autostart "WAN ifup detected, starting Nikki"
/etc/init.d/nikki start
SCRIPT
chmod +x files/etc/hotplug.d/iface/99-nikki-wan

cat > files/etc/uci-defaults/61-nikki-keep-geodata << 'SCRIPT'
#!/bin/sh
# 保留 Nikki 的 geodata 缓存，避免升级后被清空导致启动时重新下载
for f in \
	/etc/nikki/run/GeoSite.dat \
	/etc/nikki/run/geoip.metadb \
	/etc/nikki/run/ASN.mmdb; do
	grep -qxF "$f" /etc/sysupgrade.conf 2>/dev/null || echo "$f" >> /etc/sysupgrade.conf
done
exit 0
SCRIPT
chmod +x files/etc/uci-defaults/61-nikki-keep-geodata

echo "✅ diy-5-nikki-autostart.sh 执行完毕"
