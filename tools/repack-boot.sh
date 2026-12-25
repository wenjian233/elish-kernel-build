#!/usr/bin/env bash
# 重打包小米平板 5 Pro (elish) boot.img：替换 kernel，保留原厂 ramdisk / cmdline，
# 并用 avbtool 重新计算 AVB hash footer（原厂 vbmeta 算法为 NONE，只校验哈希）。
#
# 用法:
#   ./repack-boot.sh <原厂boot.img> <新kernel Image> <输出boot.img> [分区大小字节]
#
# 依赖: magiskboot (arm64), avbtool.py, python3, cp
# 默认分区大小 134217728 (128MB，elish boot 分区实际大小)

set -euo pipefail

STOCK_BOOT="$(realpath "${1:?用法: $0 <原厂boot.img> <新kernel Image> <输出boot.img> [分区大小]}")"
NEW_KERNEL="$(realpath "${2:?缺少新 kernel Image}")"
OUT_BOOT="${3:?缺少输出路径}"
PART_SIZE="${4:-134217728}"

MAGISKBOOT="$(realpath "${MAGISKBOOT:-$(dirname "$0")/magiskboot}")"
AVBTOOL="$(realpath "${AVBTOOL:-$(dirname "$0")/avbtool.py}")"

echo "提示：若内核集成了 KernelSU，请搭配 KernelSU v0.9.5 Manager 使用。"

for f in "$STOCK_BOOT" "$NEW_KERNEL" "$MAGISKBOOT" "$AVBTOOL"; do
    [ -f "$f" ] || { echo "找不到文件: $f" >&2; exit 1; }
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "==> 解包原厂 boot.img"
(cd "$WORK" && "$MAGISKBOOT" unpack -h "$STOCK_BOOT")

echo "==> 提取原厂 AVB 信息"
ORIG_SIZE="$(python3 "$AVBTOOL" info_image --image "$STOCK_BOOT" \
    | awk '/^Image size:/{print $3; exit}')"
SALT="$(python3 "$AVBTOOL" info_image --image "$STOCK_BOOT" \
    | awk '/Salt:/{print $2; exit}')"
FINGERPRINT="$(python3 "$AVBTOOL" info_image --image "$STOCK_BOOT" \
    | sed -n "s/.*com\.android\.build\.boot\.fingerprint -> '\(.*\)'/\1/p" | head -1)"
OS_VERSION="$(python3 "$AVBTOOL" info_image --image "$STOCK_BOOT" \
    | sed -n "s/.*com\.android\.build\.boot\.os_version -> '\(.*\)'/\1/p" | head -1)"
SEC_PATCH="$(python3 "$AVBTOOL" info_image --image "$STOCK_BOOT" \
    | sed -n "s/.*com\.android\.build\.boot\.security_patch -> '\(.*\)'/\1/p" | head -1)"

echo "    原厂 fingerprint: $FINGERPRINT"
echo "    原厂 salt:        $SALT"

echo "==> 替换 kernel"
cp -f "$NEW_KERNEL" "$WORK/kernel"

echo "==> 重打包（保留 ramdisk / header）"
(cd "$WORK" && "$MAGISKBOOT" repack "$STOCK_BOOT" "$WORK/repacked.img")

echo "==> 重新计算 AVB hash footer"
cp -f "$WORK/repacked.img" "$OUT_BOOT"
AVB_ARGS=(add_hash_footer --image "$OUT_BOOT" --partition_size "$PART_SIZE" --partition_name boot)
[ -n "$SALT" ] && AVB_ARGS+=(--salt "$SALT")
[ -n "$FINGERPRINT" ] && AVB_ARGS+=(--prop "com.android.build.boot.fingerprint:$FINGERPRINT")
[ -n "$OS_VERSION" ] && AVB_ARGS+=(--prop "com.android.build.boot.os_version:$OS_VERSION")
[ -n "$SEC_PATCH" ] && AVB_ARGS+=(--prop "com.android.build.boot.security_patch:$SEC_PATCH")
python3 "$AVBTOOL" "${AVB_ARGS[@]}"

echo "==> 校验 AVB hash"
VERIFY_DIR="$(mktemp -d)"
cp -f "$OUT_BOOT" "$VERIFY_DIR/boot.img"
python3 "$AVBTOOL" verify_image --image "$VERIFY_DIR/boot.img"
rm -rf "$VERIFY_DIR"

echo "==> 完成: $OUT_BOOT"
