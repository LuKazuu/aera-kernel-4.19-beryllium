#!/bin/bash
# build_aera.sh - build Aera kernel for POCO F1 (beryllium), based on build_akedore.sh.
# uname: 4.19.325-Aera (no global version spoof; bpfloader/netbpfload/
# uprobestatsbpfl/netd see 5.15.178 via the per-process spoof in
# kernel/sys.c, for Android 17 QPR2 BPF loader version checks).
# CPU input boost is not used (the global uclamp floor replaces it);
# there is no cpu-boost driver in this kernel.
# SUSFS build (inline hooks), neutral builder identity.
# Needs an LLVM/clang toolchain in $CLANG_DIR/bin (or clang on PATH).
# Output: out/arch/arm64/boot/Image.gz-dtb (flash with AnyKernel3).
set -e
S=$(cd "$(dirname "$0")" && pwd); O=out
[ -n "$CLANG_DIR" ] && export PATH=$CLANG_DIR/bin:$PATH
# Fetch BakaSU at a pinned commit, replacing the KernelSU submodule checkout
# (the .gitmodules entry still points at the old ReSukiSU fork). The clone
# must keep its real .git directory: BakaSU's kernel/Kbuild errors out
# without ../.git and derives its version code from `git rev-list --count`,
# so clone in full (not shallow) -- its own `git fetch --unshallow` then
# becomes a no-op. Idempotent: skip when KernelSU is already a full
# (non-shallow) clone at the pin.
BAKASU_URL=https://github.com/Baka-SU/BakaSU.git
BAKASU_PIN=963810b7a14406599ced98b8d64107921b01a951
if [ -d "$S/KernelSU/.git" ] && [ ! -f "$S/KernelSU/.git/shallow" ] && \
   [ -f "$S/KernelSU/kernel/Makefile" ] && \
   [ "$(git -C "$S/KernelSU" rev-parse HEAD 2>/dev/null)" = "$BAKASU_PIN" ]; then
  echo "BakaSU already at $BAKASU_PIN, skipping fetch"
else
  echo "Fetching BakaSU $BAKASU_PIN from $BAKASU_URL"
  rm -rf "$S/.bakasu-fetch"
  git clone "$BAKASU_URL" "$S/.bakasu-fetch"
  git -C "$S/.bakasu-fetch" checkout --detach "$BAKASU_PIN"
  rm -rf "$S/KernelSU"
  mv "$S/.bakasu-fetch" "$S/KernelSU"
fi
M="make -C $S -j$(nproc) O=$O ARCH=arm64 SUBARCH=arm64 LLVM=1 LLVM_IAS=1 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm HOSTCC=gcc HOSTCXX=g++ OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- CLANG_TRIPLE=aarch64-linux-gnu-"
export KCFLAGS="-Wno-error"
export KBUILD_BUILD_USER=builder KBUILD_BUILD_HOST=localhost
$M beryllium_defconfig
"$S/scripts/config" --file "$S/$O/.config" --set-str LOCALVERSION "-Aera" -e KSU -d KSU_MANUAL_HOOK -e KSU_SUSFS \
  -e KSU_SUSFS_SUS_PATH -e KSU_SUSFS_SUS_MOUNT -e KSU_SUSFS_SUS_KSTAT \
  -e KSU_SUSFS_SPOOF_UNAME -e KSU_SUSFS_ENABLE_LOG -e KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS \
  -e KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG -e KSU_SUSFS_OPEN_REDIRECT -e KSU_SUSFS_SUS_MAP \
  -e KSU_SUSFS_PRIORITY_UID_FILTER \
  -d KSU_KPROBES_KSUD -d KSU_HACK_ARM64_BRANCH_LINK -d KSU_TAMPER_SYSCALL_TABLE \
  -d DEBUG_INFO -d FTRACE \
  -e ZRAM_DEDUP -e ZRAM_WRITEBACK --set-str ZRAM_DEFAULT_COMP_ALGORITHM lz4 \
  -d DEFAULT_MAPLE -e DEFAULT_NOOP -d HZ_250 -e HZ_300 \
  -e DEVFREQ_BOOST --set-val DEVFREQ_INPUT_BOOST_DURATION_MS 128 \
  -d CPU_BOOST \
  --set-val DEVFREQ_WAKE_BOOST_DURATION_MS 1000 \
  --set-val DEVFREQ_MSM_CPUBW_BOOST_FREQ 8132 \
  --set-val DEVFREQ_MSM_LLCCBW_BOOST_FREQ 3879 \
  -e UCLAMP_TASK -e UCLAMP_TASK_GROUP --set-val UCLAMP_BUCKETS_COUNT 20 \
  -e SCHED_BORE -d DEFAULT_FQ_CODEL -e DEFAULT_FQ \
  -d SCHED_TUNE -e SCHED_TUNE_DUMMY \
  -d CPU_FREQ_DEFAULT_GOV_PERFORMANCE -e CPU_FREQ_DEFAULT_GOV_SCHEDUTIL
$M olddefconfig
$M
ls -la "$S/$O/arch/arm64/boot/Image.gz-dtb"
