# elish-kernel-build

[![Build](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml/badge.svg)](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml)

Xiaomi Pad 5 Pro（elish / enuma）自定义内核构建与 boot.img 重打包流水线。基于 [MiCode/Xiaomi_Kernel_OpenSource](https://github.com/MiCode/Xiaomi_Kernel_OpenSource) `elish-r-oss`，以 GitHub Actions 复现 2021 年原版构建环境。

## 规格

| 项目 | 值 |
|---|---|
| 设备 | Pad 5 Pro WiFi (`elish`) / 5G (`enuma`) |
| 平台 | Snapdragon 870  |
| 内核 | Linux 4.19.113 (`-perf`) |
| 系统 | Android 11 (R) · MIUI 12.5 (21.8.20) |
| 工具链 | AOSP `clang-r377782c` + GCC 4.9 binutils，GNU ld |
| 配置 | `CONFIG_MODVERSIONS=y`，未压缩 ARM64 `Image` |
| Root | 可选 KernelSU v0.9.5（含 `path_umount` 与安全模式） |
| 安全 | CVE-2021-33909、CVE-2021-4083、CVE-2022-0492 |

## 构建

**Actions → Build Xiaomi Pad 5 Pro (elish) Kernel → Run workflow**

| 参数 | 说明 |
|---|---|
| `defconfig` | `vendor/elish_user_defconfig` / `vendor/enuma_user_defconfig` |
| `kernelsu` | 集成 KernelSU v0.9.5，默认开启 |
| `debug_info` | 保留 `CONFIG_DEBUG_INFO`（较大的 `vmlinux`），默认关闭 |
| `boot_url` | 可选，原厂 boot.img 链接，自动重打包 |
| `boot_upload` | 可选，Actions Artifact 名（如 `stock-boot`），优先于 `boot_url` |

产物 `elish-kernel-<run_id>` 包含 `Image`、`vmlinux`、`System.map`、`defconfig`、`.dtb`、`build-info.txt` 与 `sha256sum.txt`。构建后自动校验镜像魔数、关键配置与符号、CRC 生成。

## 刷入

```bash
# 1. 解锁 Bootloader 并备份，仅适用于 Android 11 / MIUI 12.5 (21.8.20)
# 2. 以当前系统版本的原厂 boot.img 为底包重打包
cd tools
./repack-boot.sh <原厂boot.img> <Image> <boot-custom.img>

# 3. 刷入当前活动槽
fastboot flash boot_a boot-custom.img
```

启用 KernelSU 时安装 **KernelSU v0.9.5 Manager**。脚本保留原厂 ramdisk / cmdline / dtb，重算并校验 AVB hash footer；默认分区 128 MB，第 4 个参数可覆盖，运行需 `python3` 与 `realpath`。

## 目录

```
.github/workflows/build-kernel.yml   编译工作流（内嵌构建工具与 CVE 修复）
tools/magiskboot                     arm64 magiskboot (Magisk v28.1)
tools/avbtool.py                     AOSP avbtool 1.3.0
tools/repack-boot.sh                 boot.img 重打包与 AVB 重签
```

## 限制

- 开源内核不含 elish/enuma 专属设备树，产物 `.dtb` 为高通通用板；必须以原厂 boot.img 为底包保留其 ramdisk / dtb
- 仅适配 Android 11 / MIUI 12.5 (21.8.20)，不兼容更高版本
- 刷入自定义内核需解锁 Bootloader，可能造成数据丢失或无法开机；操作前请自行备份
