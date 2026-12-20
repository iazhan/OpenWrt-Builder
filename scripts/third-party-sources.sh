#!/bin/bash

OPENWRT_HELLOWORLD_REPO="https://github.com/sbwml/openwrt_helloworld"
OPENWRT_HELLOWORLD_BRANCH="v5"
OPENWRT_HELLOWORLD_COMMIT="a1f228d0be5c6f7021d092e86f67626482120e1c"

GOLANG_REPO="https://github.com/sbwml/packages_lang_golang"
GOLANG_BRANCH="26.x"
GOLANG_COMMIT="dd4792423c1e93788fe25415ba04398f9c34e298"

MAOFAN_REPO="https://github.com/huladabang/luci-theme-maofan"
MAOFAN_BRANCH="main"
MAOFAN_COMMIT="89b5af1e742555a44489b7154c128337ea28db13"

AURORA_THEME_REPO="https://github.com/eamonxg/luci-theme-aurora"
AURORA_THEME_BRANCH="master"
AURORA_THEME_COMMIT="8b38d8dd6b4f321c8f146a6d936772d89fc56e77"

AURORA_CONFIG_REPO="https://github.com/eamonxg/luci-app-aurora-config"
AURORA_CONFIG_BRANCH="master"
AURORA_CONFIG_COMMIT="3b15aa3bcb39da16378afdb0f8ce2fa139a48e5b"

EXTRA_PACKAGES_REPO="https://github.com/VIKINGYFY/packages"
EXTRA_PACKAGES_BRANCH="main"
EXTRA_PACKAGES_COMMIT="c7fc2e68e5252768616a3a281ce673bd4b19b7d0"

LUCKY_REPO="https://github.com/gdy666/luci-app-lucky"
LUCKY_BRANCH="main"
LUCKY_COMMIT="c1730565c6df4ab30d345cf73584f03f5cc7bc8f"

WRTUPDATE_REPO="https://github.com/iazhan/luci-app-wrtupdate"
WRTUPDATE_BRANCH="main"
WRTUPDATE_COMMIT="c260d2e276e0a065b8b8864bc6b56c69964f8e01"

OPENCLASH_REPO="https://github.com/vernesong/OpenClash"
OPENCLASH_BRANCH="master"
OPENCLASH_COMMIT="a9e5d98cd664917724dbfb0a31440e512ab45a1b"

# OpenClash 的 Meta 内核（clash_meta）不在插件包里，单独放在 core 分支。
# 这里固定 core 分支 commit + tar.gz 的 sha256，构建时直接打进镜像。
OPENCLASH_CORE_RAW="https://raw.githubusercontent.com/vernesong/OpenClash"
OPENCLASH_CORE_COMMIT="b39bb7f427773b2058e2458b05d2903165150a09"
OPENCLASH_CORE_PATH="master/meta"
OPENCLASH_CORE_SHA256_ARM64="aae510c46001b8784b1480be94c3c740db9b387e5419604abaafa4189cd99c6d"

clone_pinned_repo() {
  local repo="$1"
  local branch="$2"
  local commit="$3"
  local dest="$4"

  rm -rf "$dest"
  git clone --depth=1 --branch "$branch" --single-branch "$repo" "$dest"

  local current
  current="$(git -C "$dest" rev-parse HEAD)"
  if [ "$current" != "$commit" ]; then
    git -C "$dest" fetch --depth=1 origin "$commit"
    git -C "$dest" checkout -q "$commit"
  fi
}

git_sparse_clone_pinned() {
  local branch="$1"
  local repo="$2"
  local commit="$3"
  shift 3

  local repo_name="${repo##*/}"
  repo_name="${repo_name%.git}"
  local tmpdir
  tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/${repo_name}.XXXXXX")"

  git clone --depth=1 --branch "$branch" --single-branch --filter=blob:none --sparse "$repo" "$tmpdir"

  local current
  current="$(git -C "$tmpdir" rev-parse HEAD)"
  if [ "$current" != "$commit" ]; then
    git -C "$tmpdir" fetch --depth=1 origin "$commit"
    git -C "$tmpdir" checkout -q "$commit"
  fi

  git -C "$tmpdir" sparse-checkout set "$@"
  mkdir -p package
  for path in "$@"; do
    rm -rf "package/${path##*/}"
    mv -f "$tmpdir/$path" package/
  done
  rm -rf "$tmpdir"
}

emit_third_party_markdown() {
  cat <<EOF
## 🧩 第三方组件

第三方依赖固定版本：

- \`openwrt_helloworld\`: [sbwml/openwrt_helloworld@${OPENWRT_HELLOWORLD_COMMIT}](https://github.com/sbwml/openwrt_helloworld/commit/${OPENWRT_HELLOWORLD_COMMIT})
- \`packages_lang_golang\`: [sbwml/packages_lang_golang@${GOLANG_COMMIT}](https://github.com/sbwml/packages_lang_golang/commit/${GOLANG_COMMIT})
- \`luci-theme-maofan\`: [huladabang/luci-theme-maofan@${MAOFAN_COMMIT}](https://github.com/huladabang/luci-theme-maofan/commit/${MAOFAN_COMMIT})
- \`luci-app-maofan\`: [huladabang/luci-theme-maofan@${MAOFAN_COMMIT}](https://github.com/huladabang/luci-theme-maofan/commit/${MAOFAN_COMMIT})
- \`maofan-data\`: [huladabang/luci-theme-maofan@${MAOFAN_COMMIT}](https://github.com/huladabang/luci-theme-maofan/commit/${MAOFAN_COMMIT})
- \`maofan-stun\`: [huladabang/luci-theme-maofan@${MAOFAN_COMMIT}](https://github.com/huladabang/luci-theme-maofan/commit/${MAOFAN_COMMIT})
- \`luci-theme-aurora\`: [eamonxg/luci-theme-aurora@${AURORA_THEME_COMMIT}](https://github.com/eamonxg/luci-theme-aurora/commit/${AURORA_THEME_COMMIT})
- \`luci-app-aurora-config\`: [eamonxg/luci-app-aurora-config@${AURORA_CONFIG_COMMIT}](https://github.com/eamonxg/luci-app-aurora-config/commit/${AURORA_CONFIG_COMMIT})
- \`luci-app-wolplus\`: [VIKINGYFY/packages@${EXTRA_PACKAGES_COMMIT}](https://github.com/VIKINGYFY/packages/commit/${EXTRA_PACKAGES_COMMIT})
- \`luci-app-lucky\`: [gdy666/luci-app-lucky@${LUCKY_COMMIT}](https://github.com/gdy666/luci-app-lucky/commit/${LUCKY_COMMIT})
- \`wrtupdate\` / \`luci-app-wrtupdate\`: [iazhan/luci-app-wrtupdate@${WRTUPDATE_COMMIT}](https://github.com/iazhan/luci-app-wrtupdate/commit/${WRTUPDATE_COMMIT})
- \`luci-app-openclash\`: [vernesong/OpenClash@${OPENCLASH_COMMIT}](https://github.com/vernesong/OpenClash/commit/${OPENCLASH_COMMIT})
- \`clash_meta\`（OpenClash Meta 内核）: [vernesong/OpenClash@${OPENCLASH_CORE_COMMIT}](https://github.com/vernesong/OpenClash/commit/${OPENCLASH_CORE_COMMIT})
EOF
}
