# elish-kernel-build

[![Build Xiaomi Pad 5 Pro (elish) Kernel](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml/badge.svg)](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml)

GitHub Actions 编译 Xiaomi Pad 5 Pro（elish / enuma）内核，附带 boot.img 重打包工具。

## 特性

- 直接检出 `MiCode/Xiaomi_Kernel_OpenSource` 的 `elish-r-oss` 分支，无需上传源码
- 工具链对齐 2021 年原版：AOSP `clang-r377782c` + GCC 4.9 binutils，按小米 `AndroidKernel.mk` 使用 GNU ld
- 保留 `CONFIG_MODVERSIONS=y` 与上游完整配置，零绕过
- 一键重打包 boot.img，保留原厂 ramdisk / cmdline / dtb，并重算 AVB hash footer

## 构建

在 **Actions** → **Build Xiaomi Pad 5 Pro (elish) Kernel** → **Run workflow** 选择 defconfig：

| defconfig | 设备 |
|---|---|
| `vendor/elish_user_defconfig` | Xiaomi Pad 5 Pro WiFi (elish) |
| `vendor/enuma_user_defconfig` | Xiaomi Pad 5 Pro 5G (enuma) |

产物 `elish-kernel-<run_id>` 包含 `Image`、`vmlinux`、`System.map`、`defconfig` 与 `.dtb`。

## 重打包 boot.img

开源内核不含 elish 专属设备树，需以当前系统版本对应的原厂 boot.img 为底包替换 kernel：

```bash
cd tools
./repack-boot.sh <原厂boot.img> <新kernel Image> <输出boot.img>
```

脚本依次执行：`magiskboot unpack -h` → 读取原厂 AVB salt/fingerprint → 替换 kernel → `magiskboot repack` → `avbtool add_hash_footer` → `avbtool verify_image`。

默认 boot 分区大小 128 MB，可通过第 4 个参数覆盖。运行需要 `python3` 与 `realpath`。

## 补丁说明

`patches/real-fixes.patch` 仅修改 3 个构建工具文件：

- `scripts/gcc-wrapper.py`：Python2 → Python3
- `scripts/genksyms/parse.y`、`lex.l`：回移植 Linux 主线 `6494bd2d05` / `82db1c2910`，修复 `union/struct __attribute__((packed))` 导致的 genksyms 语法错误与 CRC 缺失

不改动任何驱动、调度或设备配置。

## 目录

```
.github/workflows/build-kernel.yml   编译工作流
patches/real-fixes.patch             构建工具修复
tools/magiskboot                     arm64 magiskboot (Magisk v28.1)
tools/avbtool.py                     AOSP avbtool 1.3.0
tools/repack-boot.sh                 boot.img 重打包脚本
```

## 免责声明

刷入自定义内核需要解锁 Bootloader，可能造成数据丢失或无法开机。操作前请自行备份并确认与原厂系统版本匹配。
