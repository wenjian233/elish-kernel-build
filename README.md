# elish-kernel-build

[![Build Kernel](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml/badge.svg)](https://github.com/wenjian233/elish-kernel-build/actions/workflows/build-kernel.yml)

Xiaomi Pad 5 Pro（elish / enuma）内核构建与 boot.img 重打包工具。基于 [MiCode/Xiaomi_Kernel_OpenSource](https://github.com/MiCode/Xiaomi_Kernel_OpenSource) 的 `elish-r-oss` 分支，使用 GitHub Actions 在云端编译，可选集成 KernelSU。

## 支持

| 设备 | 代号 | defconfig |
|---|---|---|
| Xiaomi Pad 5 Pro WiFi | elish | `vendor/elish_user_defconfig` |
| Xiaomi Pad 5 Pro 5G | enuma | `vendor/enuma_user_defconfig` |

- 内核 4.19.113，工具链对齐 2021 年原版：AOSP `clang-r377782c` + GCC 4.9 binutils，按 `AndroidKernel.mk` 使用 GNU ld
- 保留上游完整配置（`CONFIG_MODVERSIONS=y` 等）
- 可选集成 **KernelSU v0.9.5**，含 5.9 `path_umount` 回移植（模块卸载/隐藏）

## 构建

**Actions → Build Xiaomi Pad 5 Pro (elish) Kernel → Run workflow**

| 参数 | 说明 |
|---|---|
| `defconfig` | 目标设备配置 |
| `kernelsu` | 是否集成 KernelSU v0.9.5（默认开启） |

约 10 分钟后在 Artifacts 下载 `elish-kernel-<run_id>`，包含 `Image`、`vmlinux`、`System.map`、`defconfig` 与 `.dtb`。

## 重打包 boot.img

开源内核不含 elish 专属设备树，需以当前系统版本对应的原厂 boot.img 为底包替换 kernel：

```bash
cd tools
./repack-boot.sh <原厂boot.img> <新kernel Image> <输出boot.img>
```

脚本保留原厂 ramdisk / cmdline / dtb，重算 AVB hash footer 并校验。默认 boot 分区大小 128 MB，可用第 4 个参数覆盖；运行需要 `python3` 与 `realpath`。

集成 KernelSU 的内核需搭配 **KernelSU v0.9.5 Manager** 使用。

## 目录

```
.github/workflows/build-kernel.yml   # 编译工作流
tools/magiskboot                     # arm64 magiskboot (Magisk v28.1)
tools/avbtool.py                     # AOSP avbtool 1.3.0
tools/repack-boot.sh                 # boot.img 重打包脚本
```

## 免责声明

刷入自定义内核需解锁 Bootloader，可能造成数据丢失或无法开机。操作前请自行备份并确认与原厂系统版本匹配。
