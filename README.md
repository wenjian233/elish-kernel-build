# GitHub Actions 编译小米 Pad 5 Pro (elish) 内核

## 使用方法

1. 在 GitHub 新建一个仓库（比如 `elish-kernel-build`），把本目录的 `.github/` 和 `patches/` 推上去：

```bash
cd elish-gha
git init
git add .github patches
git commit -m "Add elish kernel build workflow"
git branch -M main
git remote add origin https://github.com/<你的用户名>/elish-kernel-build.git
git push -u origin main
```

2. 打开仓库 → **Actions** → **Build Xiaomi Pad 5 Pro (elish) Kernel** → **Run workflow**
   - `defconfig`：默认 `vendor/elish_user_defconfig`（Pad 5 Pro）；5G 版选 `vendor/enuma_user_defconfig`
   - `toolchain`：推荐 `aosp-clang`（与小米/高通官方 `build.config.common` 的 clang-r377782c 一致）；`gcc13` 也已适配

3. 编译结束后在 Actions 运行页底部 **Artifacts** 下载 `elish-kernel-*.tar.gz`，内含：
   - `Image.gz`（内核镜像）
   - `*.dtb`（设备树，如有）
   - `vmlinux`、`System.map`、`defconfig`

## 说明

- workflow 直接 checkout `MiCode/Xiaomi_Kernel_OpenSource` 的 `elish-r-oss` 分支，不需要上传 986 MB 源码。
- 工具链严格对齐 2021 年源码里的 `build.config.common` / `build.config.aarch64`：
  - `clang-r377782c`（AOSP `android11-release` 提交 `41b7d38791`，含同版 LLVM binutils）
  - `aarch64-linux-androidkernel-4.9` binutils（AOSP GCC 4.9）
  - `CC=clang LD=ld.lld NM=llvm-nm OBJCOPY=llvm-objcopy CLANG_TRIPLE=aarch64-linux-gnu-`
  - `chmod +x` 修复源码压缩包丢失的脚本可执行位
  - 还原 GitHub zip 下载丢失的软链（`include/uapi/linux/ion.h`、`msm_ion.h`、`linux-event-codes.h`、`scripts/dtc/include-prefixes/*`），并补齐偶发缺失的 `include/uapi/linux/netfilter/xt_mark.h`
  - `sed` 将 Makefile 的 `CC = $(PYTHON) $(srctree)/scripts/gcc-wrapper.py $(REAL_CC)` 改为直接 `clang`，避免 python2 wrapper 兼容问题
  - 安装 `cpio`、`xz-utils`（`kernel/kheaders_data.tar.xz` 生成需要）
- 宿主机用 `ubuntu-22.04`（`ubuntu-20.04` GitHub hosted runner 已退役），仅作为执行环境，目标工具链仍是 2021 年版本。
- `patches/gcc13-compat.patch` 是给本机 GCC 13 编译用的可选补丁，workflow 的当年 clang 环境**不需要**它。
- 产物为 `Image.gz` 等内核镜像，刷机还需按设备实际情况打包成 boot.img（magiskboot/AIK 等）并解锁 Bootloader；本 workflow 不负责刷入。
