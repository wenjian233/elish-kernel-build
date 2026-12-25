# elish-kernel-build

[![Build Kernel](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml/badge.svg)](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml)
[![Kernel](https://img.shields.io/badge/kernel-4.19.113-blue)](#支持)
[![Android](https://img.shields.io/badge/Android-11%20%28R%29-3DDC84)](#支持)
[![MIUI](https://img.shields.io/badge/MIUI-12.5-orange)](#支持)
[![KernelSU](https://img.shields.io/badge/KernelSU-v0.9.5-brightgreen)](#支持)

> Custom kernel build & boot image repacking pipeline for **Xiaomi Pad 5 Pro**.

Xiaomi Pad 5 Pro（elish / enuma）内核构建与 boot.img 重打包工具。基于 [MiCode/Xiaomi_Kernel_OpenSource](https://github.com/MiCode/Xiaomi_Kernel_OpenSource) 的 `elish-r-oss` 分支，使用 GitHub Actions 在云端复现 2021 年原版构建环境，可选集成 KernelSU，保留上游完整配置。

---

## 支持

| 设备 | 代号 | defconfig |
|---|---|---|
| Xiaomi Pad 5 Pro WiFi | elish | `vendor/elish_user_defconfig` |
| Xiaomi Pad 5 Pro 5G | enuma | `vendor/enuma_user_defconfig` |

| 项目 | 规格 |
|---|---|
| 平台 | Qualcomm Snapdragon 870 / Kona (`CONFIG_ARCH_KONA=y`) |
| 内核 | Linux **4.19.113** (`-perf`) |
| 系统 | **Android 11 (R)** · **MIUI 12.5** (`RKQ1.200826.002`, 21.8.20) |
| 编译器 | AOSP `clang-r377782c` (clang 10.0.5) + GCC 4.9 binutils |
| 链接器 | AOSP GNU ld（对齐 `AndroidKernel.mk`） |
| 镜像 | 未压缩 ARM64 `Image`，`CONFIG_MODVERSIONS=y`，CRC 完整 |
| Root | 可选 **KernelSU v0.9.5** + 5.9 `path_umount` 回移植 |

---

## 构建

**Actions → Build Xiaomi Pad 5 Pro (elish) Kernel → Run workflow**

| 参数 | 说明 |
|---|---|
| `defconfig` | 目标设备配置 |
| `kernelsu` | 是否集成 KernelSU v0.9.5（默认开启），含安全模式与 `path_umount` |
| `boot_url` | 可选，原厂 boot.img 下载链接，云端自动重打包 |
| `boot_upload` | 可选，先前上传到 Actions 的 Artifact 名（如 `stock-boot`），优先于 `boot_url` |

约 10 分钟后在 Artifacts 下载 `elish-kernel-<run_id>`，包含 `Image`、`vmlinux`、`System.map`、`defconfig`、`.dtb`、`build-info.txt`（构建溯源）与 `sha256sum.txt`（校验和）。构建完成后自动校验镜像魔数、关键配置与符号、CRC 生成。

安全补丁：CVE-2021-33909 (Sequoia)、CVE-2021-4083 (fget UAF)、CVE-2022-0492 (cgroup v1 release_agent)。

---

## 重打包 boot.img

开源内核不含 elish 专属设备树，需以当前系统版本对应的原厂 boot.img 为底包替换 kernel：

```bash
cd tools
./repack-boot.sh <原厂boot.img> <新kernel Image> <输出boot.img>
```

脚本保留原厂 ramdisk / cmdline / dtb，重算 AVB hash footer 并校验。默认 boot 分区大小 128 MB，可用第 4 个参数覆盖；运行需要 `python3` 与 `realpath`。

集成 KernelSU 的内核需搭配 **KernelSU v0.9.5 Manager** 使用。

---

## Quick Start

1. 解锁 Bootloader（官方 `miflash_unlock`），并备份当前系统
2. 触发 Actions 构建，下载 `elish-kernel-<run_id>`
3. 用 `tools/repack-boot.sh` 以当前系统版本的原厂 boot.img 为底包重打包：
   ```bash
   cd tools
   ./repack-boot.sh <原厂boot.img> <Image> <boot-custom.img>
   ```
   或在 Run workflow 时填写 `boot_url`，云端自动重打包产出 `boot-custom.img`
4. 刷入：`fastboot flash boot_a boot-custom.img`（按当前活动槽选择 `boot_a` / `boot_b`）
5. 若构建时启用 KernelSU，安装 KernelSU v0.9.5 Manager

## 目录

```
/workflows/build-kernel.yml   # 编译工作流（内嵌构建工具适配补丁）
/tools/magiskboot             # arm64 magiskboot (Magisk v28.1)
/tools/avbtool.py             # AOSP avbtool 1.3.0
/tools/repack-boot.sh         # boot.img 重打包与 AVB 重签
```

---

## 已知限制

- 产物 `.dtb` 为高通通用板设备树，不含 elish/enuma 专属设备树；刷机必须以**当前系统版本对应的原厂 boot.img** 为底包，保留其 ramdisk / dtb
- KernelSU v0.9.5 内核需搭配 **KernelSU v0.9.5 Manager** 使用
- 本内核对应 Android 11 (R) / MIUI 12.5 (21.8.20)，与更高版本系统不兼容

## 免责声明

刷入自定义内核需解锁 Bootloader，可能造成数据丢失或无法开机。操作前请自行备份并确认与原厂系统版本匹配。
