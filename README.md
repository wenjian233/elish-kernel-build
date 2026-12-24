# Xiaomi Pad 5 Pro (elish / enuma) 内核构建与 boot.img 重打包

本仓库包含两部分：
1. **GitHub Actions 工作流**：从 [MiCode/Xiaomi_Kernel_OpenSource](https://github.com/MiCode/Xiaomi_Kernel_OpenSource) 的 `elish-r-oss` 分支编译内核
2. **boot.img 重打包工具**：把编译出的 `Image` 替换进原厂 boot.img，并重算 AVB 哈希

---

## 一、云端编译内核

### 触发方式
打开仓库 → **Actions** → **Build Xiaomi Pad 5 Pro (elish) Kernel** → **Run workflow**：
- `vendor/elish_user_defconfig`：WiFi 版（elish，代号 `elish`）
- `vendor/enuma_user_defconfig`：5G 版（enuma，代号 `enuma`）

编译约 9–10 分钟，完成后在 Artifacts 下载 `elish-kernel-<run_id>`，内含：
- `Image`（未压缩 ARM64 内核，约 41 MB）
- `vmlinux`、`System.map`、`defconfig`、若干 `.dtb`（高通通用板，不含 elish 专属 dtb）

### 工具链（对齐 2021 年原版）
| 项目 | 版本 |
|---|---|
| 编译器 | AOSP `clang-r377782c`（clang 10.0.5，android11-release `41b7d38791`） |
| 汇编器/链接器 | AOSP GCC 4.9 `aarch64-linux-androidkernel-*` binutils（GNU ld） |
| 参数 | `ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- HOSTCFLAGS=-fcommon` |
| 依据 | 小米 `AndroidKernel.mk`（`REAL_CC=clang`，GNU ld）+ `build.config.common` |

### 源码修复（零绕过）
`patches/real-fixes.patch` 只改 3 个构建工具文件，不改任何驱动、调度或设备代码：

1. `scripts/gcc-wrapper.py`：Python2 → Python3（Ubuntu 22.04 移除了 python2，行为等价）
2. `scripts/genksyms/parse.y` + `lex.l`：回移植 Linux 主线提交
   - `6494bd2d05` — genksyms: fix syntax error for attribute after 'union'
   - `82db1c2910` — genksyms: fix syntax error for attribute after 'struct'

这修复了上游 `union __packed gsi_channel_scratch` 在 `CONFIG_MODVERSIONS=y` 下导致
`EXPORT symbol "gsi_write_channel_scratch" version generation failed` 的问题。
**没有**关闭 `MODVERSIONS`、**没有**改 `__packed`、**没有** `sed` 改 Makefile。

最终构建验证：modpost 零 CRC 警告，`__kcrctab` 完整，`CONFIG_MODVERSIONS=y`。

---

## 二、重打包 boot.img

> 由于开源内核不含 elish 专属设备树，必须用**当前系统版本对应的原厂 boot.img** 作为底包，
> 保留其 ramdisk、dtb、cmdline，只替换 kernel。

### 准备
- 原厂 boot.img（例如你设备上提取的，AVB 指纹应为 `Xiaomi/elish/elish:11/...`）
- 云端编译产出的 `Image`
- Ubuntu / proot 环境，带 `python3`、`realpath`
- `tools/` 下已附带 `magiskboot`（arm64）、`avbtool.py`、`repack-boot.sh`

### 一键重打包
```bash
cd tools
./repack-boot.sh <原厂boot.img> <新kernel Image> <输出boot.img> [分区大小字节]
```
默认分区大小 `134217728`（128 MB，elish boot 分区大小）。

脚本流程：
1. `magiskboot unpack -h` 解包原厂 boot.img
2. `avbtool info_image` 读取原厂 AVB salt、fingerprint、os_version、security_patch
3. 替换 `kernel` 为新的 `Image`（保留 ramdisk / header / cmdline）
4. `magiskboot repack` 重打包
5. `avbtool add_hash_footer` 重新计算 AVB hash 描述符
6. `avbtool verify_image` 校验通过

### 刷入（需自行确认并承担风险）
```bash
fastboot flash boot_a <输出boot.img>
fastboot flash boot_b <输出boot.img>   # 按当前槽位选择
fastboot reboot
```
前提：Bootloader 已解锁。刷机前请备份，确认原厂 boot.img 与当前系统版本匹配。

---

## 仓库结构
```
.github/workflows/build-kernel.yml   # 云端编译工作流
patches/real-fixes.patch             # 主线同源的构建工具修复
tools/magiskboot                     # arm64 magiskboot (Magisk v28.1)
tools/avbtool.py                     # AOSP avbtool 1.3.0
tools/repack-boot.sh                 # 一键重打包脚本
```
