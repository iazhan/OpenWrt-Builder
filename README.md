<div align="center">

# OpenWrt Builder

基于 [LiBwrt/LibWrt](https://github.com/LiBwrt/LibWrt) 的 OpenWrt 自动化编译模板仓库

[![Build OpenWrt](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/build-openwrt.yml/badge.svg)](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/build-openwrt.yml)
[![Manual Build](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/manual-build.yml/badge.svg)](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/manual-build.yml)
[![Check Update](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/check-update.yml/badge.svg)](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/check-update.yml)
[![Validate](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/validate-configs.yml/badge.svg)](https://github.com/iazhan/OpenWrt-Builder/actions/workflows/validate-configs.yml)
[![Latest Release](https://img.shields.io/github/v/release/iazhan/OpenWrt-Builder?display_name=tag)](https://github.com/iazhan/OpenWrt-Builder/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

</div>

> [!IMPORTANT]
> 这个仓库当前只维护并发布 **兆能 M2 无 Wi-Fi 版（ZN M2 / NOWiFi）** 固件。  
> 仓库虽然是模板形式，支持 fork 后继续扩展，但本仓库默认 **只编译兆能 M2（NOWiFi）**。

## 设备与上游

本仓库不是 OpenWrt 源码仓库，而是 [LiBwrt/LibWrt](https://github.com/LiBwrt/LibWrt) 的自动化编译外壳：拉取上游源码、加载配置、执行 `scripts/customize.sh` 与 `scripts/diy-*.sh`，并自动上传 Artifact、发布 Release。

| 项目 | 内容 |
| --- | --- |
| 当前维护设备 | 兆能 M2 无 Wi-Fi 版（ZN M2 / NOWiFi） |
| 平台 | Qualcomm IPQ60xx（`qualcommax/ipq60xx`） |
| 上游源码 | [`LiBwrt/LibWrt`](https://github.com/LiBwrt/LibWrt) |
| 上游分支 | `25.12-nss`（内核 6.12，ImmortalWrt 25.12 基线） |
| 默认配置 | `configs/ZN_M2-NOWiFi.config` + `configs/ZN_M2-NOWiFi.cfg` |
| 变体 | `NOWIFI=true`（无 Wi-Fi 版） |
| 产物 | `*_sysupgrade_*`（正式升级固件）、`*_factory_*`（目标平台提供时） |

> [!NOTE]
> 上游 `LiBwrt/openwrt-6.x` 已更名为 [`LiBwrt/LibWrt`](https://github.com/LiBwrt/LibWrt)，分支从 `main-nss` 改为 `25.12-nss`（内核 6.12，基线由 OpenWrt 6.x 切到 ImmortalWrt 25.12）。
> 旧地址仍会 301 重定向，但 `main-nss` 分支已不存在，必须改用新地址 + 新分支，否则克隆会直接失败。

补充说明：`configs/ZN_M2-NOWiFi.cfg` 中 `NOWIFI=true` 表示当前发布的是无 Wi-Fi 变体；`configs/default.config` / `default.cfg` 只是模板与回退配置；如果你 fork 后新增自己的 `configs/<device>.config`，才会扩展到你自己的设备。

## 定位与内置清单

定位：**兆能 M2（IPQ6018 / 1GB）无 Wi-Fi 版主路由固件**，基于 LibWrt 25.12-nss（ImmortalWrt 25.12 + Linux 6.12）与 NSS 硬件加速；当前仓库只维护并发布这一个设备变体。

| 分类 | 已内置组件 | 说明 |
| --- | --- | --- |
| 底层优化 | Linux 6.12、`-O3 -pipe -march=armv8-a+crypto+crc -mcpu=cortex-a53+crypto+crc -mtune=cortex-a53`、`CONFIG_CCACHE=y` | 针对 IPQ6018 Cortex-A53 与加密扩展优化，构建启用 ccache |
| 平台与加速 | NSS 固件 `12.5`、`kmod-qca-nss-drv-{igs,map-t,pppoe,pptp,qdisc}`、`kmod-qca-mcs`、`kmod-qca-nss-macsec`、`kmod-nft-offload` | IPQ60xx NSS 硬件转发与 NAT / PPPoE / PPTP 卸载、FullCone / Flow Offload |
| 内存与性能 | `zram-swap`、`kmod-lib-lz4`、`SKB Recycler`、`CoreMark`（多线程 / O3） | 1GB 内存优化、zram、收包内存回收与性能测试 |
| 纯无 Wi-Fi（NOWIFI） | `NOWIFI=true`、`lib-nowifi.sh`、`diy-4-nowifi.sh`、`post-defconfig` | defconfig 前后两阶段按目录剔除无线驱动 / 固件 / 配置服务，保留 `iwinfo` / `rpcd-mod-iwinfo` 供 LuCI 依赖 |
| 界面与主题 | `luci`、`luci-compat`、`luci-theme-maofan`（固定 commit）、`luci-app-maofan` / `maofan-data` / `maofan-stun`、`luci-theme-bootstrap`、`default-settings` / `default-settings-chn`、中文语言包 | 默认 MaoFan 主题，首次启动自动激活；中文界面与 LuCI 状态页构建署名 |
| 透明代理 | `luci-app-nikki`（固定 commit）+ `nikki` + `mihomo-meta` 内核（源码编译，随镜像打包） | Nikki 开箱可用（mihomo Meta 内核随固件提供，无需路由器联网下载）；`sing-box` / HomeProxy / OpenClash 未启用 |
| DNS 与组网 | `wireguard-tools` / `luci-proto-wireguard`（DNS 由 Nikki 接管） | WireGuard VPN |
| 守护与工具 | `luci-app-ttyd` + `ttyd`、`luci-app-upnp` + `miniupnpd-nftables`、`luci-app-wol` + `etherwake`、`luci-app-lucky` + `lucky`、`htop`、`ca-certificates`、`resolveip` | Web 终端、UPnP、网络唤醒、Lucky 服务与基础诊断 |
| 第三方组件 | MaoFan、Lucky、Nikki（含 `luci-app-nikki` / `nikki` / `mihomo-meta`）、Golang、Aurora 主题 / 配置、`luci-app-wolplus` | 仓库地址、分支与固定 commit 统一维护在 `scripts/third-party-sources.sh`；固定 commit 保证可复现，支持自动升级 PR |
| 在线固件升级 | `luci-app-wrtupdate` + `wrtupdate`（固定 commit） | 通用插件，默认 `scheme=auto` 适配本仓库 Release；菜单 **系统 → 固件在线升级**，默认仅检查/下载/校验，不自动刷写 |
| 模板扩展 | `configs/<设备>.config` + `<设备>.cfg`、`scripts/diy-<数字>-*.sh`、`feeds.conf.default` 覆盖入口 | 可按设备 / 包清单自由扩展，无需改动 workflow |

## 两个关键构建约束

1. **只用 `make defconfig`**：OpenWrt 构建系统没有 `olddefconfig` 目标。`make olddefconfig` 会命中万能规则并进入交互式 `menuconfig`，在无 TTY 的 CI 环境中直接以 `Error opening terminal: unknown.` 失败。本仓库所有 workflow 均使用 `make defconfig`。
2. **不要执行 `./scripts/feeds install -a`**：全量安装会把所有 feed 的全部包都链入源码树，包括与当前设备无关的包，容易触发 Kconfig 递归依赖问题，并拖慢配置阶段。本仓库的处理方式：
   - `./scripts/feeds update -a` 只拉取 feed 源码并生成索引；
   - `scripts/lib-feeds.sh` 从当前 `.config` 提取选中的 `CONFIG_PACKAGE_*=y/m`（兼容行尾注释、`=m` 与本地 `package/` 同名包覆盖），仅对这些包执行 `./scripts/feeds install <pkg...>`，依赖由 feeds 脚本按 `DEPENDS` 递归补齐；
   - `validate-configs.yml` 设有回归检查，阻止 `feeds install -a` / `make olddefconfig` 再次进入脚本或工作流。

## 其他已固化的修复

- aarch64 上 `# CONFIG_RUBY_ENABLE_YJIT is not set`，避免拉入 `rust/host` 因预编译 LLVM 404 导致失败（配置与 `diy-1-settings.sh` 双重保证）
- `diy-2-packages.sh` 用 `feeds update -i luci packages` 重建被替换 / 新增 feed 目录的索引，不再整包 `feeds update -a` / `install -a`
- NOWIFI：按目录整体关闭无线栈子包（避免只关 `kmod-ath11k` 后 `qmi_helpers.ko` 缺失），同时保留 `iwinfo` / `rpcd-mod-iwinfo`
- `mbedtls` 在 GCC14 + musl fortify 下的 `memset` 内联失败（`diy-3-fix_mbedtls.sh`，文件不存在时告警跳过）
- 透明代理使用 Nikki：`diy-2-packages.sh` 按固定 commit 稀疏克隆 `nikki` / `luci-app-nikki` / `mihomo-meta`，mihomo Meta 内核随镜像编译打包（不再打包 OpenClash 内核）
- defconfig 后会校验配置文件中选中的包是否全部保留（两个构建 workflow 均内置检查）

## 上游支持设备清单

下面这份列表是按 **2026-03-08** 查询当时上游 `LiBwrt/openwrt-6.x` 的 `main-nss` 分支整理的，主要对应 `qualcommax/ipq60xx` 与 `qualcommax/ipq807x` 设备。  
上游已切到 `LiBwrt/LibWrt` 的 `25.12-nss`（ImmortalWrt 25.12 基线），设备清单可能有增减，以源码 `target/linux/qualcommax/image/` 为准。  
这表示 **上游源码支持这些型号**，不表示本仓库都会编译它们；**本仓库当前仍然只编译兆能 M2（NOWiFi）**。  

<details>
<summary><b>IPQ60xx 设备（中文名称）</b></summary>

- ALFA Network AP120C-AX
- AnySafe E1
- Cambium Networks XE3-4
- 中移物联 AX18
- GL.iNet GL-AX1800、GL-AXT1800
- 京东云 亚瑟、雅典娜、太乙
- KT AR06-012H
- LG GAPD-7500
- LINK NN6000 v1、NN6000 v2
- 领势 MR7350、MR7500
- 网件 Orbi RBR350、Orbi RBS350、WAX214、WAX610、WAX610Y
- 360 V6
- 红米 AX5、AX5 京东云版
- 普联 EAP610 室外版、EAP623 室外高密版 v1、EAP625 室外高密版 v1 / v1.6、EAP620 HD v3
- 小米 AX1800
- 云科 FAP650
- 兆能 M2

</details>

<details>
<summary><b>IPQ807x 设备（中文名称）</b></summary>

- 阿里云 AP8220
- Arcadyan AW1000
- 华硕 RT-AX89X
- 巴法络 WXR-5950AX12
- 中国移动 RM2-6
- Compex WPQ873
- Dynalink DL-WRX36
- Edgecore EAP102
- 讯舟 CAX1800
- Inseego FG2000
- 领势 HomeWRK、MX4200 v1、MX4200 v2、MX4300、MX5300、MX8500
- 网件 RAX120 v2、Orbi RBR750、Orbi RBS750、SXR80、SXS80、WAX218、WAX620、WAX630
- prpl Foundation Haze
- 威联通 301w
- 红米 AX6（含 stock 变体）
- Spectrum SAX1V1K
- TCL LINKHUB HH500V
- 普联 Deco X80-5G、EAP620 HD v1、EAP660 HD v1
- 威瑞森 CR1000A
- 小米 AX3600、小米 AX9000（均含 stock 变体）
- 云科 AX880
- ZBTLink ZBT-Z800AX
- 中兴 MF269（含 stock 变体）
- 合勤 NBG7815、NWA110AX、NWA210AX

</details>

## 仓库特性

- `push` 后自动构建
- 支持 GitHub Actions 手动选择配置编译
- 支持定时检查上游更新并触发构建
- 上游更新状态保存在 Actions Cache 中，不产生额外的提交记录
- 构建成功后自动上传 Artifact 与 Release
- 构建失败后自动上传失败日志
- 提供 `validate-configs.yml` 校验配置文件与脚本命名 / 语法 / 禁用命令
- 第三方组件固定 commit 支持定时检查上游并创建自动升级 PR（需配置 PAT、auto-merge 与分支保护）
- 通过 `scripts/prepare-openwrt.sh` 动态发现并执行 `scripts/diy-*.sh`
- 通过 `scripts/lib-feeds.sh` 按 `.config` 选择性安装 feeds 包，不使用 `feeds install -a`
- 内置通用在线升级插件 `luci-app-wrtupdate` / `wrtupdate`，编译前统一生成版本号注入 `/etc/wrtupdate-version`

## 工作流说明

| 工作流 | 文件 | 作用 |
| --- | --- | --- |
| 自动编译 | `.github/workflows/build-openwrt.yml` | 代码变更后自动构建，支持矩阵遍历 `configs/*.config`；PR 只编译不出 Release |
| 手动编译 | `.github/workflows/manual-build.yml` | 在 Actions 页面手动指定配置名称进行构建 |
| 上游更新检查 | `.github/workflows/check-update.yml` | 检查 `LiBwrt/LibWrt` 是否有新提交 |
| 定时触发 | `.github/workflows/schedule-build.yml` | 配合仓库变量按计划触发构建 |
| 配置校验 | `.github/workflows/validate-configs.yml` | 校验 `.config`、`.cfg`、脚本命名 / 语法与禁用命令 |
| 第三方组件升级 | `.github/workflows/update-third-party.yml` | 定时检查 `scripts/third-party-sources.sh` 对应上游分支，有更新时创建 PR 并启用 auto-merge |
| 合并后触发编译 | `.github/workflows/trigger-build-after-merge.yml` | `auto/third-party-*` PR 合并后显式触发 `build-openwrt.yml` |

### 第三方组件自动升级配置

`update-third-party.yml` 启动 auto-merge 前需要仓库完成以下设置：

1. 在 **Settings → Secrets and variables → Actions** 新增 Secret：`THIRD_PARTY_UPDATE_TOKEN`。使用 Fine-grained PAT，至少授予本仓库 **Contents** 与 **Pull requests** 的读写权限。
2. 在 **Settings → General** 勾选 **Allow auto-merge**。
3. 为 `main` 配置分支保护规则，要求 `validate-configs` 与 PR 编译检查通过后再合并；未配置 required checks 时 auto-merge 会不等校验直接合并。
4. auto-merge 合并后由 `trigger-build-after-merge.yml` 通过 `workflow_dispatch` 显式触发 `build-openwrt.yml`，不依赖 `GITHUB_TOKEN` 产生的 push 事件。

### 分支保护与 PR 流程

`main` 分支受 Ruleset 保护，必须通过以下两个 required checks 才能合并：

- `validate`（`Validate Configs & Scripts`）
- `编译 ZN_M2-NOWiFi`（`Build OpenWrt` 中的实际编译任务）

注意：

- **不能直接 push 到 `main`**：Bypass list 为空时，直接推送会被 GitHub 拒绝（`GH013: required status checks are expected`），管理员也一样；这是预期行为。
- 正确流程：从 `main` 新建分支 → 提交并 push 分支 → 开 PR → 等待 `validate` 与 PR 编译通过 → 合并。PR 上的 `build-openwrt.yml` 只编译校验，不会发布 Release；合并到 `main` 后才走正常构建/发布流程。
- 合并后如果 push 事件没有触发编译（例如使用 `GITHUB_TOKEN` 合并），或走的是 `auto/third-party-*` 自动升级 PR，则通过 `trigger-build-after-merge.yml` 或手动执行 `gh workflow run build-openwrt.yml --ref main` 显式触发。
- 只有管理员在 Ruleset 的 **Bypass list** 中显式加入账号或角色后，才允许绕过检查直接推送 `main`；修改或弱化 Ruleset 需要先确认。

## 编译流程（GitHub Actions）

1. 合并 PR 到 `main`（或在管理员配置了 Ruleset bypass 后直接推送 `main`），或在 Actions 页面手动触发 `Build OpenWrt` / `手动触发编译`（也可由上游更新检查或定时任务触发）。
2. 工作流依次执行：
   0. 生成统一构建版本号（`BUILD_VERSION` / `BUILD_TS` / `RELEASE_TAG`）
   1. 克隆 `LiBwrt/LibWrt`
   2. `prepare-openwrt.sh pre-feeds`（`customize.sh`）
   3. `./scripts/feeds update -a`
   4. `prepare-openwrt.sh load-config`（复制 `configs/<设备>.config` 为 `.config`）
   5. `prepare-openwrt.sh run-diy-scripts`（按编号执行 `diy-*.sh`，其中 `diy-6-wrtupdate.sh` 注入 wrtupdate 版本与默认配置）
   6. `prepare-openwrt.sh install-feeds`（选择性安装 feed 包）
   7. `make defconfig` + 目标 / 设备 / 配置包校验 + `post-defconfig`
   8. `make download` → `make -j$(nproc)`（失败回退 `make -j1 V=s`）
   9. 整理固件、上传 Artifacts、发布 Release（含 `sha256sums_pretty.txt` 与可选 `wrtupdate.json`；PR 只编译不出 Release）

## 目录结构

```text
.
├─ .github/workflows/
│  ├─ build-openwrt.yml
│  ├─ manual-build.yml
│  ├─ check-update.yml
│  ├─ schedule-build.yml
│  ├─ trigger-build-after-merge.yml
│  ├─ update-third-party.yml
│  └─ validate-configs.yml
├─ configs/
│  ├─ default.config
│  ├─ default.cfg
│  ├─ ZN_M2-NOWiFi.config
│  └─ ZN_M2-NOWiFi.cfg
├─ scripts/
│  ├─ customize.sh
│  ├─ diy-1-settings.sh
│  ├─ diy-2-packages.sh
│  ├─ diy-3-fix_mbedtls.sh
│  ├─ diy-4-nowifi.sh
│  ├─ diy-6-wrtupdate.sh
│  ├─ lib-builder-config.sh
│  ├─ lib-feeds.sh
│  ├─ lib-nowifi.sh
│  ├─ prepare-openwrt.sh
│  └─ third-party-sources.sh
├─ docs/
├─ LICENSE
└─ README.md
```

## 在线固件升级（wrtupdate）

本仓库通过固定 commit 的通用插件 [`iazhan/luci-app-wrtupdate`](https://github.com/iazhan/luci-app-wrtupdate) 提供 **系统 → 固件在线升级** 页面（需要先把插件仓库推送到 GitHub，CI 按 `scripts/third-party-sources.sh` 中固定的 commit 稀疏克隆 `wrtupdate` 与 `luci-app-wrtupdate` 到 `package/`）。

- `scripts/diy-6-wrtupdate.sh` 只写入 OpenWrt 树的 `files/` 覆盖层：
  - `/etc/wrtupdate-version`：编译前统一生成的 `BUILD_VERSION`（北京时间 `YYYYMMDDHHMMSS`）
  - `/etc/config/wrtupdate`：默认 `scheme=auto`、`repo=iazhan/OpenWrt-Builder`、`device=zn_m2`、`config_name=ZN_M2-NOWiFi`、`mirror_mode=auto`、`auto_check=1`、`auto_download=0`、`auto_apply=0`
- 编译期预配置：可编辑 `configs/ZN_M2-NOWiFi.wrtupdate.conf`（或通过环境变量 `WRTUPDATE_*` 覆盖，优先级：环境变量 > 配置文件 > 脚本默认值）预置仓库地址、设备标识、配置名称、镜像模式、自动检查等；`diy-6-wrtupdate.sh` 会校验后写入 `/etc/config/wrtupdate`，用户仍可在页面“升级设置”修改
- 统一版本来源：同一次 `BUILD_VERSION` 用于 `/etc/wrtupdate-version`、Release tag（`ZN_M2-NOWiFi-YYYY.MM.DD-HH-MM`）与资产时间戳（`YYYYMMDD_HHMMSS`），避免固件内版本与 Release/资产名不一致。
- Release 保留 `sha256sums_pretty.txt`，并额外生成可选 `wrtupdate.json`（指向正式 `sysupgrade` 资产；清单缺失时插件自动回退 filename 方案）。插件默认按资产扩展名匹配实际固件（`.bin` 以及 `.itb` / `.img` / `.img.gz` / `.tar.gz` 等常见格式），不写死单一扩展名。
- 默认 `auto_apply=0`：自动检查只更新页面状态；即使显式开启 `auto_apply` 也必须通过设备匹配、SHA-256 校验与 `sysupgrade -T`，且不会自动降级。插件不修改 `/lib/upgrade/keep.d/*`，也不假设固定分区布局。
- 页面提供 10 列响应式布局、下载/升级进度与倒计时、操作期间按钮锁定与失败恢复、记住上次固件名与多关键词模糊搜索、系统备份下载（`sysupgrade --create-backup`）、中英文切换以及逐项配置说明。

详细配置、manifest 格式与故障排查见插件仓库 `README.md`。

## `diy-*.sh` 的设计目的

这个仓库保留 `diy-*.sh` 的初衷，就是为了让 fork 用户能更方便地定制自己的 OpenWrt 固件，而不需要同步修改工作流文件。

当前实现方式是：

- `scripts/prepare-openwrt.sh` 会自动发现 `scripts/diy-*.sh`
- 按文件名排序执行这些脚本
- workflow 不会把某一个固定脚本名写死

所以 fork 用户可以自由：

- 删除不需要的 `diy-*.sh`
- 修改现有 `diy-*.sh` 的内容
- 新增自己的 `diy-*.sh`
- 调整编号来改变执行顺序

推荐命名格式：

```text
diy-<数字>-<描述>.sh
```

例如：

- `scripts/diy-1-settings.sh`
- `scripts/diy-2-packages.sh`
- `scripts/diy-3-fix_mbedtls.sh`
- `scripts/diy-9-my-custom.sh`

## 第三方依赖如何获取

当前仓库里的第三方包，主要通过下面两部分获取：

- `scripts/diy-2-packages.sh`：负责在编译前拉取或整理第三方包
- `scripts/third-party-sources.sh`：统一维护第三方仓库地址、分支和固定 revision

这样做的好处是：

- 当前示例仓库的依赖来源更清晰
- 构建结果更容易复现
- fork 用户要替换依赖时，改动入口更集中

如果你 fork 后不想沿用这些第三方包，直接修改或删除对应 `diy-*.sh` 即可。

## 如何 fork 后定制自己的设备

如果你想把这个仓库当成模板，通常只需要做下面几步：

### 1. 生成你自己的 `.config`

```bash
git clone --depth 1 --single-branch --branch 25.12-nss https://github.com/LiBwrt/LibWrt openwrt
cd openwrt
./scripts/feeds update -a
# 仅在生成 .config 时按需安装包；不要在本仓库构建流程中使用 feeds install -a
./scripts/feeds install luci luci-theme-maofan
make menuconfig
```

生成完成后，把 `.config` 保存到本仓库：

```bash
cp .config /path/to/your-repo/configs/your-device.config
```

### 2. 新增对应的 `.cfg`

例如：

```text
configs/your-device.cfg
```

这个文件可用于设置默认 IP、主机名、主题、Wi-Fi、Release 描述等参数。

### 3. 按需修改 `diy-*.sh`

你可以：

- 保留当前脚本
- 删除不需要的脚本
- 重写脚本内容
- 新增自己的 `diy-*.sh`

### 4. 推送并触发构建

```bash
git add .
git commit -m "customize build"
git push
```

## 当前仓库的默认说明

| 项目 | 当前值 |
| --- | --- |
| 上游源码 | `LiBwrt/LibWrt` |
| 上游分支 | `25.12-nss` |
| 当前仓库实际编译设备 | `兆能 M2 无 Wi-Fi 版（ZN M2 / NOWiFi）` |
| 设备配置 | `configs/ZN_M2-NOWiFi.config` |
| 参数配置 | `configs/ZN_M2-NOWiFi.cfg` |

## FAQ

### 这个仓库是不是多设备固件仓库？

不是。它是一个 **多设备可扩展模板仓库**，但当前这个仓库本身只维护并发布：

- **兆能 M2 无 Wi-Fi 版（ZN M2 / NOWiFi）**

### `default.config` 是不是一个设备型号？

不是。`default.config` / `default.cfg` 只是模板和回退配置。

### fork 后能不能自由增删 `diy-*.sh`？

可以，这正是当前脚本设计的目的之一。只要文件名符合 `diy-<数字>-<描述>.sh`，就会被自动发现并按顺序执行。

## License

MIT
