#!/bin/bash
# build_aera.sh - build Aera kernel for POCO F1 (beryllium), based on build_akedore.sh.
# uname: 4.19.325-Aera (no global version spoof; bpfloader/netbpfload/netd
# still see 5.10.245 via the per-process spoof in kernel/sys.c).
# SUSFS build (inline hooks), neutral builder identity.
# Needs an LLVM/clang toolchain in $CLANG_DIR/bin (or clang on PATH).
# Output: out/arch/arm64/boot/Image.gz-dtb (flash with AnyKernel3).
set -e
S=$(cd "$(dirname "$0")" && pwd); O=out
[ -n "$CLANG_DIR" ] && export PATH=$CLANG_DIR/bin:$PATH
[ ! -f "$S/KernelSU/kernel/Makefile" ] && git -C "$S" submodule update --init
M="make -C $S -j$(nproc) O=$O ARCH=arm64 SUBARCH=arm64 LLVM=1 LLVM_IAS=1 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm HOSTCC=gcc HOSTCXX=g++ OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- CLANG_TRIPLE=aarch64-linux-gnu-"
export KCFLAGS="-Wno-error"
export KBUILD_BUILD_USER=builder KBUILD_BUILD_HOST=localhost
$M beryllium_defconfig
"$S/scripts/config" --file "$S/$O/.config" --set-str LOCALVERSION "-Aera" -d FSOCIETY_GPU_AUTOBOOST -e KSU -d KSU_MANUAL_HOOK -e KSU_SUSFS \
  -d KSU_KPROBES_KSUD -d KSU_HACK_ARM64_BRANCH_LINK -d KSU_TAMPER_SYSCALL_TABLE
$M olddefconfig
$M
ls -la "$S/$O/arch/arm64/boot/Image.gz-dtb"
