#!/bin/bash
# ============================================================
# lib-feeds.sh - 选择性安装 feeds 包
#
# 根因：
#   `./scripts/feeds install -a` 会把所有 feed 的全部包都链进源码树，
#   把与当前设备无关的包一并纳入 defconfig 扫描，容易触发 Kconfig
#   递归依赖问题，并拖慢配置阶段。
#
# 做法：只读目标 .config 中明确选中的 CONFIG_PACKAGE_*=y/m 包名，
#   调用 `./scripts/feeds install <包名...>`；feeds 脚本会按各包
#   Makefile 的 DEPENDS 递归补齐依赖，未在 feeds 中的包只告警。
#
# 注意：
#   - 本地 `package/<name>` 已提供同名包（如固定 commit 的 OpenClash、
#     Lucky、MaoFan）时不再从 feed 安装同名包，避免重复包定义。
#   - .config 行尾可能带中文注释，解析时允许 `=` 后跟空白或 #。
# ============================================================

selected_config_packages() {
  local cfg="${1:-.config}"
  [ -f "$cfg" ] || return 0

  # 兼容 `CONFIG_PACKAGE_xxx=y   # 注释` 与 `CONFIG_PACKAGE_xxx=m`
  sed -n -E 's/^CONFIG_PACKAGE_([A-Za-z0-9_.+-]+)=[ym]([[:space:]]|#|$).*/\1/p' "$cfg" | sort -u
}

install_selected_feeds() {
  local openwrt_dir="${1:-.}"
  local cfg="${openwrt_dir}/.config"

  if [ ! -f "$cfg" ]; then
    echo "❌ 找不到 ${cfg}，请先执行 load-config"
    return 1
  fi

  if ! compgen -G "${openwrt_dir}/feeds/*.index" >/dev/null; then
    echo "❌ feeds 索引不存在，请先执行 ./scripts/feeds update -a"
    return 1
  fi

  local -a local_dirs=()
  local -A local_set=()
  # 只把包含 package Makefile 的目录视为本地包；不能按任意子目录名判断，
  # 否则 package/helloworld/luci-app-*/root/usr/share/luci 之类目录会让
  # feeds 中的同名包（如 luci）被误跳过。
  while IFS= read -r -d '' mf; do
    grep -qE 'rules\.mk|BuildPackage|KernelPackage' "$mf" 2>/dev/null || continue
    local d="${mf%/Makefile}"
    local_set["${d##*/}"]=1
    local_dirs+=("${d##*/}")
  done < <(find "${openwrt_dir}/package" -path "${openwrt_dir}/package/feeds" -prune -o -type f -name Makefile -print0 2>/dev/null)

  local -a pkgs=() skipped=()
  local pkg
  while IFS= read -r pkg; do
    [ -n "$pkg" ] || continue
    if [ -n "${local_set[$pkg]:-}" ]; then
      skipped+=("$pkg")
    else
      pkgs+=("$pkg")
    fi
  done < <(selected_config_packages "$cfg")

  if [ "${#skipped[@]}" -gt 0 ]; then
    echo "ℹ️ 本地 package/ 已提供同名包，跳过 feed 安装: ${skipped[*]}"
  fi

  if [ "${#pkgs[@]}" -eq 0 ]; then
    echo "❌ .config 中没有任何需要从 feed 安装的包"
    return 1
  fi

  echo "▶️ 选择性安装 feeds 包（共 ${#pkgs[@]} 个）"
  (
    cd "${openwrt_dir}"
    # 未在 feeds 中的包（源码树内建包、package/ 下本地包）只会有
    # WARNING: No feed for package ... found，不算错误。
    ./scripts/feeds install "${pkgs[@]}"
  )
}
