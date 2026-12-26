#!/bin/bash
# ================================================
# diy-2-packages.sh - 添加额外软件包
# 这是一个示例 diy 阶段：fork 用户可以自由删改它，
# 也可以新增别的 diy-*.sh 文件来替代或补充它。
# 使用固定 commit 版本，保证第三方依赖可复现。
# ================================================

set -euo pipefail

source "$GITHUB_WORKSPACE/scripts/third-party-sources.sh"

# ---- 移除 feeds 中的旧版包，替换为固定版本 ----
rm -rf feeds/luci/applications/luci-app-argon-config
rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/luci/themes/luci-theme-aurora
rm -rf package/luci-app-openclash package/luci-app-wolplus
rm -rf package/nikki package/luci-app-nikki package/mihomo-meta

# ---- 固定 golang 工具链版本 ----
rm -rf feeds/packages/lang/golang
clone_pinned_repo "$GOLANG_REPO" "$GOLANG_BRANCH" "$GOLANG_COMMIT" feeds/packages/lang/golang

# ---- 主题（固定 commit）----
git_sparse_clone_pinned "$MAOFAN_BRANCH" "$MAOFAN_REPO" "$MAOFAN_COMMIT" \
  packages/luci-theme-maofan packages/luci-app-maofan packages/maofan-data packages/maofan-stun
clone_pinned_repo "$AURORA_THEME_REPO" "$AURORA_THEME_BRANCH" "$AURORA_THEME_COMMIT" feeds/luci/themes/luci-theme-aurora
clone_pinned_repo "$AURORA_CONFIG_REPO" "$AURORA_CONFIG_BRANCH" "$AURORA_CONFIG_COMMIT" feeds/luci/applications/luci-app-aurora-config

# ---- 局域网设备唤醒（LAN-Wake，固定 commit）----
mkdir -p package
clone_pinned_repo "$LAN_WAKE_REPO" "$LAN_WAKE_BRANCH" "$LAN_WAKE_COMMIT" package/luci-app-lan-wake
# 上游 po 目录仍为 zh-cn，新版 LuCI 只识别 po/zh_Hans（包名仍映射为 luci-i18n-lan-wake-zh-cn）
if [ -d package/luci-app-lan-wake/po/zh-cn ] && [ ! -d package/luci-app-lan-wake/po/zh_Hans ]; then
  mv package/luci-app-lan-wake/po/zh-cn package/luci-app-lan-wake/po/zh_Hans
fi
# 上游仓库把脚本存为 0644，只靠 postinst 在 opkg 安装时 chmod；
# 固件镜像构建时 postinst 不会执行，rpcd 会跳过不可执行插件，需在构建期补权限。
chmod 755 \
  package/luci-app-lan-wake/root/usr/libexec/rpcd/lan-wake \
  package/luci-app-lan-wake/root/usr/libexec/lan-wake-update-mac-vendors.sh \
  package/luci-app-lan-wake/root/etc/uci-defaults/90_luci-app-lan-wake

# ---- wrtupdate 在线升级插件（固定 commit 稀疏克隆）----
git_sparse_clone_pinned "$WRTUPDATE_BRANCH" "$WRTUPDATE_REPO" "$WRTUPDATE_COMMIT" \
  wrtupdate luci-app-wrtupdate

# ---- Nikki（mihomo 透明代理，固定 commit 稀疏克隆）----
# luci-app-nikki/po 会自动生成 luci-i18n-nikki-zh-cn；mihomo-meta 从源码编译内核。
git_sparse_clone_pinned "$NIKKI_BRANCH" "$NIKKI_REPO" "$NIKKI_COMMIT" \
  nikki luci-app-nikki mihomo-meta
# 默认 GeoIP/GeoSite 下载走 jsDelivr 镜像，避免首次启动直连 GitHub 超时（国内网络）
if ! grep -q "geosite_url" package/nikki/files/nikki.conf; then
  GEOX_BASE="https://testingcf.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release"
  sed -i "s|^\(.*option 'dns_listen' '[^']*'\)\$|\1\n  option 'geosite_url' '${GEOX_BASE}/geosite.dat'\n  option 'geoip_mmdb_url' '${GEOX_BASE}/country.mmdb'\n  option 'geoip_dat_url' '${GEOX_BASE}/geoip.metadb'\n  option 'geoip_asn_url' '${GEOX_BASE}/GeoLite2-ASN.mmdb'|" package/nikki/files/nikki.conf
fi

# ---- 重新生成被替换/新增目录的 feeds 索引 ----
# 不执行 feeds install -a：包安装由 prepare-openwrt.sh install-feeds
# 按 .config 选择性完成；这里只需让 luci/packages 索引识别替换后的目录。
# 注意：feeds update -i 在 .config 存在时会调用 refresh_config 执行
# make defconfig，而此刻 feed 包尚未安装，会提前改写/丢失 .config 中的
# 包选择。临时移走 .config 让 refresh_config 跳过，结束后原样恢复。
preserve_config=""
restore_config() {
  if [ -n "${preserve_config}" ] && [ -f "${preserve_config}" ]; then
    mv -f "${preserve_config}" .config
  fi
}
if [ -f .config ]; then
  preserve_config=".config.wrtupdate-preserve"
  mv -f .config "${preserve_config}"
  trap restore_config EXIT
fi
./scripts/feeds update -i luci packages
if [ -n "${preserve_config}" ] && [ -f "${preserve_config}" ]; then
  mv -f "${preserve_config}" .config
  trap - EXIT
fi

echo "✅ diy-2-packages.sh 执行完毕"
