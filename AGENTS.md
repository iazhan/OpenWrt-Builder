# Repository Guidelines

## Project Structure & Module Organization
This repository is a build wrapper for `LiBwrt/LibWrt` (branch `25.12-nss`, formerly `LiBwrt/openwrt-6.x` / `main-nss`), not the OpenWrt source tree itself. The main areas are:

- `configs/`: paired build inputs such as `*.config` and `*.cfg`
- `scripts/`: pre-build helpers, including `customize.sh`, `prepare-openwrt.sh`, and `diy-*.sh`
- `.github/workflows/`: CI, manual build, schedule, and validation pipelines
- `docs/`: supporting reference material

Keep new device support in matching `configs/<name>.config` and `configs/<name>.cfg` files, and keep custom build steps in numbered `scripts/diy-<n>-<name>.sh` files.

## Mandatory Build Invariants
1. **Never use `make olddefconfig`.** OpenWrt has no such target; it falls into the catch-all rule and launches interactive `menuconfig` (fails headless with `Error opening terminal: unknown.`). Always use `make defconfig`.
2. **Never use `./scripts/feeds install -a`.** It links every package from all feeds and can pull unrelated packages / Kconfig recursive-dependency issues into `defconfig`. Use `prepare-openwrt.sh install-feeds` (`scripts/lib-feeds.sh`), which installs only packages selected in `.config`; feed dependencies are resolved recursively by `scripts/feeds install`.
3. **Keep `diy-2-packages.sh` re-indexing local feed replacements** with `./scripts/feeds update -i luci packages` instead of full `feeds update -a` / `install -a`.

## Branch Protection & PR Workflow
`main` is protected by a GitHub Ruleset that requires two status checks: `validate` and `编译 ZN_M2-NOWiFi`. The Bypass list is intentionally empty, so **direct pushes to `main` are rejected** (even for admins) with `GH013: 2 of 2 required status checks are expected` until the checks run.

- Make changes on a feature/fix branch, push that branch, and open a PR against `main`.
- Let `validate-configs.yml` and the PR compile in `build-openwrt.yml` pass before merging. PR builds compile the firmware but do not publish a Release.
- Merging the PR to `main` triggers the normal build/release workflow; if the push event is suppressed (e.g. a merge performed with `GITHUB_TOKEN`) or the PR head matches `auto/third-party-*`, explicitly trigger `build-openwrt.yml` (`workflow_dispatch` / `gh workflow run build-openwrt.yml --ref main`) instead of relying on the push event.
- Direct `main` pushes are only possible after an admin explicitly adds a bypass actor/role to the Ruleset. Do not weaken or bypass the Ruleset unless the user intentionally asks for it.

## Build, Test, and Development Commands
This repo is driven primarily through GitHub Actions. Local checks are lightweight:

- `bash -n scripts/*.sh` - syntax-check shell scripts
- `bash scripts/prepare-openwrt.sh <stage>` - run the same wrapper logic used by CI stages such as `pre-feeds`, `load-config`, or `run-diy-scripts`
- `git log --oneline -n 12` - review recent commit style before contributing

For full firmware builds, use the upstream OpenWrt workspace and the workflow logic in `.github/workflows/build-openwrt.yml` or `manual-build.yml`.

## Coding Style & Naming Conventions
Use POSIX-friendly shell where practical, `set -euo pipefail` for new scripts, and consistent two-space indentation inside YAML. Shell files should remain executable and readable on Ubuntu runners. Prefer descriptive lowercase names with hyphens or underscores. Follow the existing `diy-<number>-<description>.sh` pattern so `prepare-openwrt.sh` can discover scripts in order.

## Testing Guidelines
Validation is mostly configuration and shell safety checks. Before opening a PR, verify:

- shell syntax passes with `bash -n`
- every `configs/*.config` has a matching `configs/*.cfg` where required by the workflow
- new `diy-*.sh` files match the naming rule used by `validate-configs.yml`

There is no standalone unit test suite in this repository.

## Commit & Pull Request Guidelines
Recent history uses Conventional Commits style, e.g. `feat: ...` and `chore: ... [skip ci]`. Keep commit messages short, scoped, and factual. PRs should explain what changed, which device or workflow it affects, and whether config files, scripts, or Actions behavior changed. Include logs or screenshots only when they help explain a build result.

## Security & Configuration Tips
Do not commit secrets, private release tokens, or machine-specific paths. Treat `scripts/third-party-sources.sh` and `configs/*.cfg` as shared configuration sources and review them carefully when changing upstream revisions or release metadata.
