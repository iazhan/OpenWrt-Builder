#!/bin/bash
# ================================================
# diy-5-openclash.sh - OpenClash 升级保留清单 + 内核打包
#
# 1) 写入 /lib/upgrade/keep.d/openclash，让 sysupgrade 备份
#    /etc/openclash 下需要跨升级保留的自定义目录。
#    不依赖 OpenClash 首次启动时才生成的 keep.d，也不把 core/ 放进备份。
# 2) 把 Meta 内核直接打进镜像（/etc/openclash/core/clash_meta），
#    刷机后开箱可用，不再依赖路由器直连 GitHub 下载。
# ================================================

set -euo pipefail

source "$GITHUB_WORKSPACE/scripts/third-party-sources.sh"

# ---- 1. 跨升级保留清单 ----
# sysupgrade 会读取 /etc/sysupgrade.conf 与 /lib/upgrade/keep.d/* 作为备份路径，
# 目录条目会被 find 递归展开。core/ 故意不列：内核已在镜像里，没必要每次升级都打包。
mkdir -p files/lib/upgrade/keep.d
cat > files/lib/upgrade/keep.d/openclash <<'EOF'
/etc/openclash/custom/
/etc/openclash/config/
/etc/openclash/overwrite/
/etc/openclash/rule_provider/
EOF
echo "✔ 已写入 files/lib/upgrade/keep.d/openclash"

# ---- 2. 打包 OpenClash Meta 内核 ----
# ZN-M2（qualcommax/ipq60xx）是 aarch64，对应 OpenClash 的 linux-arm64。
# 其他架构的 fork 改这里，或构建时传 OPENCLASH_CORE_ARCH 环境变量。
CORE_ARCH="${OPENCLASH_CORE_ARCH:-arm64}"
case "$CORE_ARCH" in
  arm64) CORE_SHA256="$OPENCLASH_CORE_SHA256_ARM64" ;;
  *)     CORE_SHA256="" ;;
esac

CORE_URL="${OPENCLASH_CORE_RAW}/${OPENCLASH_CORE_COMMIT}/${OPENCLASH_CORE_PATH}/clash-linux-${CORE_ARCH}.tar.gz"
CORE_TMP="$(mktemp -d "${TMPDIR:-/tmp}/openclash-core.XXXXXX")"
trap 'rm -rf "$CORE_TMP"' EXIT

echo "▶️ 下载 OpenClash 内核: ${CORE_URL}"
curl -fsSL --retry 3 --retry-delay 3 "$CORE_URL" -o "${CORE_TMP}/core.tar.gz"

if [ -n "$CORE_SHA256" ]; then
  actual="$(sha256sum < "${CORE_TMP}/core.tar.gz" | awk '{print $1}')"
  if [ "$actual" != "$CORE_SHA256" ]; then
    echo "❌ 内核校验失败: 期望 ${CORE_SHA256}，实际 ${actual}"
    exit 1
  fi
  echo "✔ 内核 sha256 校验通过"
else
  echo "⚠️ 架构 ${CORE_ARCH} 未固定 sha256，仅按固定 commit 拉取"
fi

# 用子 shell cd 代替 tar -C：Windows 下的 MSYS 路径带盘符冒号，tar -C 会把它当成远程主机
( cd "$CORE_TMP" && tar -xzf core.tar.gz )
if [ ! -s "${CORE_TMP}/clash" ]; then
  echo "❌ 内核压缩包里没有 clash 可执行文件"
  exit 1
fi

mkdir -p files/etc/openclash/core
install -m 4755 "${CORE_TMP}/clash" files/etc/openclash/core/clash_meta
echo "✔ 已写入 files/etc/openclash/core/clash_meta（$(stat -c%s files/etc/openclash/core/clash_meta) 字节）"

echo "✅ diy-5-openclash.sh 执行完毕"
