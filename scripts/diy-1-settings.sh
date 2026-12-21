#!/bin/bash
# ================================================
# diy-1-settings.sh - 系统设置
# 修改路由器的默认参数：IP、主机名、时区、主题等
# ================================================

set -euo pipefail

source "$GITHUB_WORKSPACE/scripts/lib-builder-config.sh"

# ---- 读取 cfg 配置：优先读取与 config 同名的 .cfg，没有则读取 default.cfg ----
CFG_FILE="$(builder_cfg_path "${MATRIX_CONFIG}")"
load_builder_cfg "$CFG_FILE"

DEFAULT_IP_ESCAPED="$(escape_sed_replacement "$DEFAULT_IP")"
DEFAULT_THEME_ESCAPED="$(escape_sed_replacement "$DEFAULT_THEME")"
DEFAULT_HOSTNAME_ESCAPED="$(escape_sed_replacement "$DEFAULT_HOSTNAME")"
RELEASES_URL_ESCAPED="$(escape_sed_replacement "$RELEASES_URL")"
BUILDER_NAME_ESCAPED="$(escape_sed_replacement "$BUILDER_NAME")"
WIFI_SSID_ESCAPED="$(escape_sed_replacement "$WIFI_SSID")"
WIFI_PASSWORD_ESCAPED="$(escape_sed_replacement "$WIFI_PASSWORD")"

# ---- 对 find 结果批量执行 sed ----
# 不用 $(find ...)：目录被上游改名/删除时 find 无输出，sed 会以 "no input files"
# 退出 4；而 find 自己找不到目录时也会返回非 0。两者都会让 set -e 直接中断构建。
# 这里统一改成「找不到目标就告警跳过」，真正的缺失交给后面的 defconfig 校验兜底。
patch_find() {
  local desc="$1" dir="$2" name="$3" expr="$4"
  local -a hits=()
  mapfile -t hits < <(find "$dir" -type f -name "$name" 2>/dev/null || true)
  if [ "${#hits[@]}" -eq 0 ]; then
    echo "⚠️ 未找到「${desc}」目标，跳过: ${dir} (-name ${name})"
    return 0
  fi
  local f
  for f in "${hits[@]}"; do
    sed -i "$expr" "$f"
  done
  echo "✔ ${desc}: 已处理 ${#hits[@]} 个文件"
}

# ---- 移除 luci-app-attendedsysupgrade ----
patch_find "移除 attendedsysupgrade" ./feeds/luci/collections "Makefile" "/attendedsysupgrade/d"

# ---- 修改默认 IP ----
sed -i "s/192\.168\.[0-9]*\.[0-9]*/${DEFAULT_IP_ESCAPED}/g" package/base-files/files/bin/config_generate
# LuCI 网络配置页面中的 IP 引用
patch_find "LuCI 页面 IP 引用" ./feeds/luci/modules/luci-mod-system "flash.js" \
  "s/192\.168\.[0-9]*\.[0-9]*/${DEFAULT_IP_ESCAPED}/g"

# ---- 修改默认主机名 ----
sed -i "s/hostname='.*'/hostname='${DEFAULT_HOSTNAME_ESCAPED}'/g" package/base-files/files/bin/config_generate

# ---- 修改默认主题 ----
patch_find "默认主题替换" ./feeds/luci/collections "Makefile" \
  "s/luci-theme-bootstrap/${DEFAULT_THEME_ESCAPED}/g"

# ---- 首次启动激活默认主题 ----
# 部分主题（如 maofan）只注册 luci.themes 而不主动切换，
# 这里统一在首次启动时把 luci.main.mediaurlbase 指向该主题目录。
THEME_DIR="/luci-static/${DEFAULT_THEME#luci-theme-}"
mkdir -p files/etc/uci-defaults
cat > files/etc/uci-defaults/60-set-default-theme << SCRIPT
#!/bin/sh
uci -q set luci.main.mediaurlbase='${THEME_DIR}'
uci -q commit luci
exit 0
SCRIPT
chmod +x files/etc/uci-defaults/60-set-default-theme

# ---- 修改默认时区为上海 ----
# sed -i "s/'UTC'/'CST-8'\n\t\tset system.@system[-1].zonename='Asia\/Shanghai'/g" \
#   package/base-files/files/bin/config_generate

# ---- LuCI 状态页固件版本署名 ----
BUILD_TIME=$(TZ=Asia/Shanghai date "+%Y-%m-%d %H:%M:%S")
BUILD_TIME_ESCAPED="$(escape_sed_replacement "$BUILD_TIME")"
STATUS_JS="feeds/luci/modules/luci-mod-status/htdocs/luci-static/resources/view/status/include/10_system.js"
if [ -f "$STATUS_JS" ]; then
  sed -i "s#_('Firmware Version'), (L\.isObject(boardinfo\.release) ? boardinfo\.release\.description + ' / ' : '') + (luciversion || ''),# \
            _('Firmware Version'),\n \
            E('span', {}, [\n \
                (L.isObject(boardinfo.release)\n \
                ? boardinfo.release.description + ' / '\n \
                : '') + (luciversion || '') + ' / ',\n \
            E('a', {\n \
                href: '${RELEASES_URL_ESCAPED}',\n \
                target: '_blank',\n \
                rel: 'noopener noreferrer'\n \
                }, [ 'Built by ${BUILDER_NAME_ESCAPED} ${BUILD_TIME_ESCAPED}' ])\n \
            ]),#" "$STATUS_JS"
fi

# ---- WiFi 默认名称和密码（NOWIFI 时跳过）----
if [ "$NOWIFI" != "true" ]; then
  WIFI_SH=$(find ./target/linux/qualcommax/base-files/etc/uci-defaults/ -type f -name "*set-wireless.sh" 2>/dev/null)
  WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
  if [ -f "$WIFI_SH" ]; then
    [ -n "$WIFI_SSID" ] && sed -i "s/BASE_SSID='.*'/BASE_SSID='${WIFI_SSID_ESCAPED}'/g" "$WIFI_SH"
    [ -n "$WIFI_PASSWORD" ] && sed -i "s/BASE_WORD='.*'/BASE_WORD='${WIFI_PASSWORD_ESCAPED}'/g" "$WIFI_SH"
  elif [ -f "$WIFI_UC" ]; then
    [ -n "$WIFI_SSID" ] && sed -i "s/ssid='.*'/ssid='${WIFI_SSID_ESCAPED}'/g" "$WIFI_UC"
    [ -n "$WIFI_PASSWORD" ] && sed -i "s/key='.*'/key='${WIFI_PASSWORD_ESCAPED}'/g" "$WIFI_UC"
    sed -i "s/country='.*'/country='CN'/g" "$WIFI_UC"
    sed -i "s/encryption='.*'/encryption='psk2+ccmp'/g" "$WIFI_UC"
  fi
fi

# ---- 强制写入基础配置 ----
# 设备 .config 里可能已经选了同一个包，重复行会让 .config 变脏，这里做去重追加
append_config_once() {
  local line="$1"
  grep -qxF "$line" .config 2>/dev/null || echo "$line" >> .config
}

append_config_once "CONFIG_PACKAGE_luci=y"
append_config_once "CONFIG_LUCI_LANG_zh_Hans=y"
append_config_once "CONFIG_PACKAGE_${DEFAULT_THEME}=y"
if [ -n "$THEME_CONFIG_PACKAGE" ]; then
  append_config_once "CONFIG_PACKAGE_${THEME_CONFIG_PACKAGE}=y"
fi
# aarch64 上 ruby 默认开启 YJIT，会拉入 rust/host 工具链，
# 而 feeds 的 rust 下载预编译 LLVM 已 404，直接导致构建失败
append_config_once "# CONFIG_RUBY_ENABLE_YJIT is not set"

# ---- 高通平台专属调整 ----
# 取消 nss 相关 feed，开启 sqm-nss
# {
#   echo "CONFIG_FEED_nss_packages=n"
#   echo "CONFIG_FEED_sqm_scripts_nss=n"
#   echo "CONFIG_PACKAGE_luci-app-sqm=y"
#   echo "CONFIG_PACKAGE_sqm-scripts-nss=y"
#   echo "CONFIG_PACKAGE_kmod-usb-serial-qualcomm=y"
# } >> .config

# 设置 NSS 固件版本（ipq50xx 用 12.2，其他用 12.5）
# echo "CONFIG_NSS_FIRMWARE_VERSION_11_4=n" >> .config
# if [[ "${MATRIX_CONFIG,,}" == *"ipq50"* ]]; then
#   echo "CONFIG_NSS_FIRMWARE_VERSION_12_2=y" >> .config
# else
#   echo "CONFIG_NSS_FIRMWARE_VERSION_12_5=y" >> .config
# fi

# ---- 替换 apk 软件源为南京大学镜像，并删除不存在的 nss_packages / video 源（首次启动时执行）----
mkdir -p files/etc/uci-defaults
cat > files/etc/uci-defaults/99-fix-apk-mirrors << 'SCRIPT'
#!/bin/sh
DISTFEEDS="/etc/apk/repositories.d/distfeeds.list"
if [ -f "$DISTFEEDS" ]; then
    sed -i \
      -e 's,https://downloads.immortalwrt.org,https://mirror.nju.edu.cn/immortalwrt,g' \
      -e 's,https://mirrors.vsean.net/openwrt,https://mirror.nju.edu.cn/immortalwrt,g' \
      -e 's,https://mirrors.cernet.edu.cn/immortalwrt,https://mirror.nju.edu.cn/immortalwrt,g' \
      "$DISTFEEDS"
    sed -i '/nss_packages/d' "$DISTFEEDS"
    # ImmortalWrt 25.12-SNAPSHOT 已不再发布 video feed（上游和镜像都 404），
    # 留着只会让 apk update 报 "unexpected end of file" 并返回非 0
    sed -i '/\/video\/packages.adb/d' "$DISTFEEDS"
fi
exit 0
SCRIPT
chmod +x files/etc/uci-defaults/99-fix-apk-mirrors

echo "✅ diy-1-settings.sh 执行完毕"
