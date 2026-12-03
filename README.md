<div align="center">

# 🔐 pushbot-bark-crypto

**luci-app-pushbot 的 Bark 加密推送组件** — 独立仓库 · 全架构产物 · 慢速迭代

[![GitHub release](https://img.shields.io/github/v/release/zzsj0928/pushbot-bark-crypto?style=flat-square&color=blue)](https://github.com/zzsj0928/pushbot-bark-crypto/releases)
[![GitHub issues](https://img.shields.io/github/issues/zzsj0928/pushbot-bark-crypto?style=flat-square&color=orange)](https://github.com/zzsj0928/pushbot-bark-crypto/issues)
[![GitHub stars](https://img.shields.io/github/stars/zzsj0928/pushbot-bark-crypto?style=flat-square&color=yellow)](https://github.com/zzsj0928/pushbot-bark-crypto/stargazers)
[![GitHub license](https://img.shields.io/github/license/zzsj0928/pushbot-bark-crypto?style=flat-square)](LICENSE)

**简体中文** | [English](README.en.md)

</div>

---

## 📖 简介

本仓库是 [luci-app-pushbot](https://github.com/zzsj0928/luci-app-pushbot) 的 **Bark 加密推送组件**（`pushbot-bark-crypto`）：

- 一个独立的小型 OpenWrt 软件包（84 行 C，调用 libcrypto 实现 Bark 要求的 AES-GCM 加密）
- 主包保持 **`all` 全架构通用**，本组件按架构单独编译——这是它独立成仓的原因
- 组件迭代极少（C 代码稳定后长期不动），与主包的版本节奏完全解耦
- 主仓库与本仓库互相介绍：主包负责"什么时候需要我"，本仓库负责"把我编出来、发出去"

## 📥 安装

### 方式一：主包自动安装（推荐）

在 LuCI 的 PushBot 设置中启用「加密推送」时，若检测到组件缺失会提示自动安装：
主包会添加本仓库的 feed 源并交由 `apk` / `opkg` 完成（架构、版本均由包管理器解析）。
获取失败时会给出提示，可回落到方式三手动安装。

### 方式二：menuconfig 勾选（编译时）

将本仓库添加为 feed 后（`feeds.conf` 加一行 `src-git pushbot-crypto https://github.com/zzsj0928/pushbot-bark-crypto`），
主包 `luci-app-pushbot` 菜单下会出现 `Include pushbot-bark-crypto` 子选项，勾选后随主包一起编入。

### 方式三：手动下载

从 [Releases](https://github.com/zzsj0928/pushbot-bark-crypto/releases) 下载与设备架构、包格式匹配的文件安装：

```sh
# APK 设备（OpenWrt snapshots / 25.12）
apk add ./pushbot-bark-crypto-<版本>_<架构>.apk
# opkg 设备（≤24.10）
opkg install ./pushbot-bark-crypto_<版本>_<架构>.ipk
```

## 🔑 签名与信任

- **APK 包与索引**：使用 Zed 固定私钥（CI Secret）签名，设备端 `/etc/apk/keys/zed-openwrt-apk.pem` 已信任，安装无需 `--allow-untrusted`
- **opkg 索引**：`Packages` 由 usign 私钥（CI Secret）签名，公钥随主包分发到设备 `/etc/opkg/keys/`，公钥指纹见 [feed-signing.pub](feed-signing.pub)
- **feed 分支**：`feed` 分支由 CI 自动维护，是主包自动安装的数据源（固定链接、内容随发版更新）

## 🏗 构建

CI 使用**官方 SDK 矩阵**（[build.yml](.github/workflows/build.yml)），每条腿数分钟内完成，SDK 走缓存：

| 产物格式 | SDK 来源 | 架构 |
|---------|---------|------|
| apk | snapshots | x86_64、aarch64_cortex-a53 |
| ipk | 24.10.2 | x86_64、aarch64_cortex-a53、mips_24kc、mipsel_24kc、aarch64_cortex-a72、arm_cortex-a7 |

本地生成 feed 索引（开发/自建源用）：

```sh
ARCH=<架构> SIGN_KEY=<apk私钥> USIGN_KEY=<usign私钥> \
  tools/make-feed.sh <包目录> <输出目录> [host-apk路径]
```

## 📝 版本与发布约定

- 版本只在 **C 代码变更**时升（`PKG_RELEASE`+1），与主包版本无关
- 推送 `Makefile` 变更到 `main` 触发：多架构构建 → Release（tag `pushbot-bark-crypto-v*`）→ feed 分支更新
- 保留策略与主仓库一致：tag 80 / release 30 / workflow run 15

## 🔗 相关仓库

- [luci-app-pushbot](https://github.com/zzsj0928/luci-app-pushbot) — 主推送插件（本组件的使用者）
