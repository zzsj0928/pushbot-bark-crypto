<div align="center">

# 🔐 pushbot-bark-crypto

**Bark encrypted push component for luci-app-pushbot** — standalone repo · all-arch builds · slow cadence

[![GitHub release](https://img.shields.io/github/v/release/zzsj0928/pushbot-bark-crypto?style=flat-square&color=blue)](https://github.com/zzsj0928/pushbot-bark-crypto/releases)
[![GitHub issues](https://img.shields.io/github/issues/zzsj0928/pushbot-bark-crypto?style=flat-square&color=orange)](https://github.com/zzsj0928/pushbot-bark-crypto/issues)
[![GitHub stars](https://img.shields.io/github/stars/zzsj0928/pushbot-bark-crypto?style=flat-square&color=yellow)](https://github.com/zzsj0928/pushbot-bark-crypto/stargazers)
[![GitHub license](https://img.shields.io/github/license/zzsj0928/pushbot-bark-crypto?style=flat-square)](LICENSE)

[简体中文](README.md) | **English**

</div>

---

## 📖 About

This repository is the **Bark encrypted push component** (`pushbot-bark-crypto`) for [luci-app-pushbot](https://github.com/zzsj0928/luci-app-pushbot):

- A small standalone OpenWrt package (84 lines of C, AES-GCM via libcrypto as required by Bark)
- The main package stays **`all` (arch-independent)**; this component is compiled per architecture — that is why it lives in its own repo
- The component rarely changes (long-lived C code), fully decoupled from the main package's release cadence
- The two repositories reference each other: the main package decides *when* this is needed, this repository builds and ships it

## 📥 Installation

### Option A: automatic install from the main package (recommended)

When enabling "encrypted push" in the PushBot LuCI page, the main package detects a missing component and offers to install it:
it adds this repository's feed and lets `apk` / `opkg` resolve architecture and version.
If the fetch fails (e.g. GitHub unreachable), a hint is shown to fall back to Option C.

### Option B: menuconfig checkbox (at build time)

Add this repo as a feed (`src-git pushbot-crypto https://github.com/zzsj0928/pushbot-bark-crypto` in `feeds.conf`),
then the `luci-app-pushbot` menu shows an `Include pushbot-bark-crypto` sub-option that pulls the component into the build.

### Option C: manual download

Grab the file matching your architecture and package format from [Releases](https://github.com/zzsj0928/pushbot-bark-crypto/releases):

```sh
# APK devices (OpenWrt snapshots / 25.12)
apk add ./pushbot-bark-crypto-<version>_<arch>.apk
# opkg devices (≤24.10)
opkg install ./pushbot-bark-crypto_<version>_<arch>.ipk
```

## 🔑 Signing & trust

- **APK package and index**: signed with the Zed private key (CI Secret); trusted via `/etc/apk/keys/zed-openwrt-apk.pem` on devices — installs need no `--allow-untrusted`
- **opkg index**: `Packages` signed with usign (CI Secret); the public key ships with the main package into `/etc/opkg/keys/`, see [feed-signing.pub](feed-signing.pub)
- **feed branch**: maintained automatically by CI; it is the data source of the main package's automatic install (stable URL, content updates with each release)

## 🏗 Building

CI uses an **official OpenWrt SDK matrix** ([build.yml](.github/workflows/build.yml)); each leg takes minutes, SDKs are cached:

| Output | SDK source | Architectures |
|--------|-----------|---------------|
| apk | snapshots | x86_64, aarch64_cortex-a53 |
| ipk | 24.10.2 | x86_64, aarch64_cortex-a53, mips_24kc, mipsel_24kc, aarch64_cortex-a72, arm_cortex-a7 |

Generate feed indexes locally (development / self-hosted mirrors):

```sh
ARCH=<arch> SIGN_KEY=<apk-key> USIGN_KEY=<usign-key> \
  tools/make-feed.sh <pkg-dir> <out-dir> [host-apk-path]
```

## 📝 Versioning & release policy

- The version bumps **only when the C code changes** (`PKG_RELEASE`+1), independent of the main package
- Pushing a `Makefile` change to `main` triggers: multi-arch build → Release (tag `pushbot-bark-crypto-v*`) → feed branch update
- Same retention policy as the main repo: 80 tags / 30 releases / 15 workflow runs

## 🔗 Related repositories

- [luci-app-pushbot](https://github.com/zzsj0928/luci-app-pushbot) — the main push plugin (consumer of this component)
