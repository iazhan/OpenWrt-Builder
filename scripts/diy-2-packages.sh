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
rm -rf package/lucky package/luci-app-lucky package/luci-app-openclash
rm -rf package/nikki package/luci-app-nikki package/mihomo-meta

# ---- sing-box 及相关包（固定 openwrt_helloworld 版本）----
rm -rf feeds/packages/net/{xray-core,v2ray-core,v2ray-geodata,sing-box}
clone_pinned_repo "$OPENWRT_HELLOWORLD_REPO" "$OPENWRT_HELLOWORLD_BRANCH" "$OPENWRT_HELLOWORLD_COMMIT" package/helloworld
# 移除 openwrt_helloworld 自带的同名 Nikki 包，避免与下方固定 commit 克隆的 Nikki 套件冲突
# （否则 luci-app-nikki 会误用 helloworld 里的旧版 UI，与新后端配置项不一致）
rm -rf package/helloworld/nikki package/helloworld/luci-app-nikki

# ---- 固定 golang 工具链版本 ----
rm -rf feeds/packages/lang/golang
clone_pinned_repo "$GOLANG_REPO" "$GOLANG_BRANCH" "$GOLANG_COMMIT" feeds/packages/lang/golang

# ---- 主题（固定 commit）----
git_sparse_clone_pinned "$MAOFAN_BRANCH" "$MAOFAN_REPO" "$MAOFAN_COMMIT" \
  packages/luci-theme-maofan packages/luci-app-maofan packages/maofan-data packages/maofan-stun
clone_pinned_repo "$AURORA_THEME_REPO" "$AURORA_THEME_BRANCH" "$AURORA_THEME_COMMIT" feeds/luci/themes/luci-theme-aurora
clone_pinned_repo "$AURORA_CONFIG_REPO" "$AURORA_CONFIG_BRANCH" "$AURORA_CONFIG_COMMIT" feeds/luci/applications/luci-app-aurora-config

# ---- 额外插件（固定 commit 稀疏克隆）----
git_sparse_clone_pinned "$EXTRA_PACKAGES_BRANCH" "$EXTRA_PACKAGES_REPO" "$EXTRA_PACKAGES_COMMIT" luci-app-wolplus

# ---- Lucky（固定 commit 稀疏克隆）----
git_sparse_clone_pinned "$LUCKY_BRANCH" "$LUCKY_REPO" "$LUCKY_COMMIT" lucky luci-app-lucky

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
