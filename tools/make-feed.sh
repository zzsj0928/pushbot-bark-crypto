#!/bin/sh
# 生成 pushbot-bark-crypto 的软件源(feed)目录结构：
#   <out>/apk/<arch>/APKINDEX.tar.gz   apk3 会自动在仓库URL后拼 <arch>/，
#                                      故按架构分目录，一个 feed 覆盖全部平台
#   <out>/ipk/Packages(.gz)            opkg 平铺索引，按 Architecture 字段筛选，
#                                      多架构追加合并进同一份 Packages
#
# 用法: ARCH=<目标架构> make-feed.sh <包目录> <输出目录> [host-apk路径]
#   ARCH 取 OpenWrt 架构名（x86_64 / aarch64_cortex-a53 / mipsel_24kc ...），
#   由构建 CI 从其目标上下文传入（构建腿天然知道架构，无需解析包文件）。
#   host-apk 默认 staging_dir/host/bin/apk（OpenWrt 构建树自带，含 mkndx）。
#
# 索引签名（usign / adbsign）由发布 CI 拿到私钥后追加执行。

set -e

PKGDIR=${1:?用法: ARCH=<arch> make-feed.sh <包目录> <输出目录> [host-apk路径]}
OUT=${2:?用法: ARCH=<arch> make-feed.sh <包目录> <输出目录> [host-apk路径]}
HOSTAPK=${3:-staging_dir/host/bin/apk}
ARCH=${ARCH:?请设置 ARCH=<OpenWrt目标架构>}

[ -d "$PKGDIR" ] || { echo "包目录不存在: $PKGDIR" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# ---------- opkg 索引（平铺，多架构追加合并）----------
mkdir -p "$OUT/ipk"
PKGS="$OUT/ipk/Packages"
[ -f "$PKGS" ] || : > "$PKGS"
found_ipk=0
for f in "$PKGDIR"/*.ipk; do
	[ -f "$f" ] || continue
	found_ipk=1
	NAME=$(basename "$f")
	# 同名包跳过（重复执行幂等）
	grep -q "^Filename: $NAME\$" "$PKGS" && { echo "跳过已存在: $NAME"; continue; }
	rm -f "$TMP/control.tar.gz" "$TMP/control"
	tar -xzf "$f" -C "$TMP" ./control.tar.gz
	if [ -f "$TMP/control.tar.gz" ]; then
		tar -xzf "$TMP/control.tar.gz" -C "$TMP" ./control 2>/dev/null || \
			tar -xzf "$TMP/control.tar.gz" -C "$TMP" control
	else
		echo "无法从 $NAME 取出 control" >&2
		exit 1
	fi
	CTRL="$TMP/control"
	[ -f "$CTRL" ] || CTRL="$TMP/./control"
	# 包文件本体放入 feed（opkg 按 Filename 相对 feed URL 下载）
	cp -f "$f" "$OUT/ipk/$NAME"
	{
		cat "$CTRL"
		[ -n "$(tail -c1 "$CTRL")" ] && echo ""
		echo "Filename: $NAME"
		echo "Size: $(stat -c%s "$f")"
		echo "SHA256sum: $(sha256sum "$f" | cut -d' ' -f1)"
		echo ""
	} >> "$PKGS"
done
if [ "$found_ipk" = 1 ]; then
	gzip -n -9 -c "$PKGS" > "$PKGS.gz"
	echo "ipk 索引: $PKGS.gz ($(grep -c '^Package:' "$PKGS") 个条目)"
	# USIGN_KEY 指向 usign 私钥（CI 从 secrets 注入），生成 Packages.sig。
	# 注意：opkg 对【明文 Packages】验签（实测官方 feed 同此约定），不是对 .gz。
	# 包内容由索引内 SHA256sum 保证。
	if [ -n "$USIGN_KEY" ]; then
		USIGN_BIN=${USIGN_BIN:-usign}
		"$USIGN_BIN" -S -m "$PKGS" -s "$USIGN_KEY" -x "$PKGS.sig"
		echo "ipk 索引签名(明文): $PKGS.sig"
	else
		echo "警告: 未设置 USIGN_KEY，生成的索引未签名，check_signature 设备会拒绝" >&2
	fi
else
	echo "包目录内没有 .ipk，跳过 opkg 索引"
fi

# ---------- apk 索引（按架构分目录）----------
found_apk=0
for f in "$PKGDIR"/*.apk; do
	[ -f "$f" ] && found_apk=1
done
if [ "$found_apk" = 1 ]; then
	[ -x "$HOSTAPK" ] || { echo "host apk 不可执行: $HOSTAPK" >&2; exit 1; }
	mkdir -p "$OUT/apk/$ARCH"
	rm -f "$OUT/apk/$ARCH/APKINDEX.tar.gz"
	# 包文件本体放入 feed（apk 按 <repo>/<arch>/<Filename> 下载）
	for f in "$PKGDIR"/*.apk; do
		[ -f "$f" ] && cp -f "$f" "$OUT/apk/$ARCH/"
	done
	# SIGN_KEY 指向索引签名私钥（CI 从 secrets 注入）；未设置时仅生成未签名索引，
	# 未签名索引只适合本地验证，设备侧会因 UNTRUSTED 拒绝使用。
	# 包本身始终由构建系统签名（CONFIG_SIGN_EACH_PACKAGE），索引签名与其配套。
	if [ -n "$SIGN_KEY" ]; then
		"$HOSTAPK" mkndx --allow-untrusted --sign-key "$SIGN_KEY" \
			-o "$OUT/apk/$ARCH/APKINDEX.tar.gz" "$PKGDIR"/*.apk
	else
		"$HOSTAPK" mkndx --allow-untrusted \
			-o "$OUT/apk/$ARCH/APKINDEX.tar.gz" "$PKGDIR"/*.apk
	fi
	echo "apk 索引: $OUT/apk/$ARCH/APKINDEX.tar.gz${SIGN_KEY:+ (已签名)}"
else
	echo "包目录内没有 .apk，跳过 apk 索引"
fi

echo "完成: $OUT"
