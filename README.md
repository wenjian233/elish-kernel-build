# elish-kernel-build

[![Build Kernel](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml/badge.svg)](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml)

为 Xiaomi Pad 5 Pro（elish / enuma）编译 `elish-r-oss` 内核，并提供 boot.img 重打包工具。

## 使用

### 1. 编译内核

在 **Actions → Build Xiaomi Pad 5 Pro (elish) Kernel → Run workflow** 选择 defconfig：

| defconfig | 设备 |
|---|---|
| `vendor/elish_user_defconfig` | WiFi 版 (elish) |
| `vendor/enuma_user_defconfig` | 5G 版 (enuma) |

约 10 分钟后在 Artifacts 下载 `elish-kernel-<run_id>`，包含 `Image`、`vmlinux`、`System.map`、`defconfig` 与 `.dtb`。

工具链与 2021 年原版一致：AOSP `clang-r377782c` + GCC 4.9 binutils，按小米 `AndroidKernel.mk` 使用 GNU ld，保留上游完整配置。

### 2. 重打包 boot.img

开源内核不含 elish 专属设备树，需以当前系统版本对应的原厂 boot.img 为底包替换 kernel：

```bash
cd tools
./repack-boot.sh <原厂boot.img> <新kernel Image> <输出boot.img>
```

脚本保留原厂 ramdisk / cmdline / dtb，重算 AVB hash footer 并校验。默认 boot 分区大小 128 MB，可用第 4 个参数覆盖；运行需要 `python3` 与 `realpath`。

## 目录

```
.github/workflows/build-kernel.yml   # 编译工作流
tools/magiskboot                     # arm64 magiskboot (Magisk v28.1)
tools/avbtool.py                     # AOSP avbtool 1.3.0
tools/repack-boot.sh                 # boot.img 重打包脚本
```

## 免责声明

刷入自定义内核需解锁 Bootloader，可能造成数据丢失或无法开机。操作前请自行备份并确认与原厂系统版本匹配。
