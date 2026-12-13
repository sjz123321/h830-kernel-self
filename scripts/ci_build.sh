#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
git config --global --add safe.directory "*"

apt-get update
apt-get install -y --no-install-recommends \
  build-essential bc bison flex libssl-dev cpio file python3 \
  mkbootimg clang-android-12.0-r416183b \
  binutils-aarch64-linux-gnu binutils-arm-linux-gnueabi \
  android-platform-prebuilts-python-linux-x86-2.7.5 \
  linux-initramfs-halium-generic:arm64

export PATH="/usr/lib/llvm-android-12.0-r416183b/bin:/opt/android/prebuilts/python/2.7.5/bin:${PATH}"
clang --version
ld.lld --version
aarch64-linux-gnu-as --version | head -n 1
arm-linux-gnueabi-as --version | head -n 1

mkdir -p /buildd/out-pure /buildd/out-min

# Build 1: pure unmodified lineageos_h830_defconfig (zero patches, zero fragments)
echo "=== BUILD 1: pure-lld ==="
make -C /buildd/sources O=/buildd/out-pure -j"$(nproc)" \
  ARCH=arm64 LLVM=1 CC=clang \
  CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  KBUILD_DEFCONFIG=lineageos_h830_defconfig defconfig
if ! make -C /buildd/sources O=/buildd/out-pure -j"$(nproc)" \
  ARCH=arm64 LLVM=1 CC=clang \
  CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  Image.gz-dtb 2>&1 | tee /buildd/build-pure.log; then
  echo "=== PURE BUILD ERRORS ==="
  grep -n -C 3 "error:" /buildd/build-pure.log | tail -n 80 || true
  exit 1
fi
cp -v /buildd/out-pure/arch/arm64/boot/Image.gz-dtb /buildd/Image.gz-dtb-pure-lld
cp -v /buildd/out-pure/.config /buildd/config-pure-lld

# Build 2: minimal Droidian config + usb gadget rndis dedup patch
echo "=== BUILD 2: droidian-min-lld ==="
git -C /buildd/sources apply /buildd/builder/patches/0003-usb-gadget-dedup-rndis-obj.patch
make -C /buildd/sources O=/buildd/out-min -j"$(nproc)" \
  ARCH=arm64 LLVM=1 CC=clang \
  CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  KBUILD_DEFCONFIG=lineageos_h830_defconfig defconfig
ARCH=arm64 /buildd/sources/scripts/kconfig/merge_config.sh -m -O /buildd/out-min \
  /buildd/out-min/.config /buildd/builder/droidian/minimal.config
make -C /buildd/sources O=/buildd/out-min -j"$(nproc)" \
  ARCH=arm64 LLVM=1 CC=clang \
  CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  KCONFIG_ALLCONFIG=/buildd/out-min/.config alldefconfig
if ! make -C /buildd/sources O=/buildd/out-min -j"$(nproc)" \
  ARCH=arm64 LLVM=1 CC=clang \
  CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  Image.gz-dtb 2>&1 | tee /buildd/build-min.log; then
  echo "=== MINIMAL DROIDIAN BUILD ERRORS ==="
  grep -n -C 3 "error:" /buildd/build-min.log | tail -n 80 || true
  exit 1
fi
cp -v /buildd/out-min/arch/arm64/boot/Image.gz-dtb /buildd/Image.gz-dtb-droidian-min-lld
cp -v /buildd/out-min/.config /buildd/config-droidian-min-lld

# Pack slim Halium/Droidian initramfs + boot-droidian-min.img
rm -rf /tmp/initrd
mkdir -p /tmp/initrd
cd /tmp/initrd
gzip -dc /usr/lib/aarch64-linux-gnu/halium-generic-initramfs/initrd.img-halium-generic | cpio -idmu
mkdir -p scripts/init-bottom
cp -v /buildd/builder/debian/initramfs-overlay/scripts/init-bottom/99-lge-h830-vendor scripts/init-bottom/99-lge-h830-vendor
chmod 755 scripts/init-bottom/99-lge-h830-vendor
rm -rf minienv usr/lib/udev/hwdb.d usr/share/fonts usr/bin/unl0kr \
  usr/bin/plymouth usr/sbin/plymouthd usr/share/plymouth usr/lib/aarch64-linux-gnu/plymouth
find . | cpio -o -R 0:0 -H newc | gzip -9 > /buildd/initramfs-slim.gz

mkbootimg \
  --kernel /buildd/Image.gz-dtb-droidian-min-lld \
  --ramdisk /buildd/initramfs-slim.gz \
  --base 0x80000000 \
  --kernel_offset 0x00008000 \
  --ramdisk_offset 0x01000000 \
  --second_offset 0x00000000 \
  --tags_offset 0x00000100 \
  --pagesize 4096 \
  --header_version 0 \
  --os_version 12.0.0 \
  --os_patch_level 2023-08 \
  --cmdline "androidboot.hardware=qcom user_debug=31 msm_rtb.filter=0x237 ehci-hcd.park=3 lpm_levels.sleep_disabled=1 cma=32M@0-0xffffffff androidboot.boot_devices=soc/624000.ufshc selinux=0 systemd.unified_cgroup_hierarchy=0" \
  -o /buildd/boot-droidian-min.img

python3 - <<'PYEOF'
import gzip, os, struct, subprocess

for fn in ("/buildd/Image.gz-dtb-pure-lld", "/buildd/Image.gz-dtb-droidian-min-lld", "/buildd/boot-droidian-min.img"):
    assert os.path.exists(fn) and os.path.getsize(fn) > 1000000, f"Missing/small: {fn}"

data = open("/buildd/boot-droidian-min.img", "rb").read()
assert len(data) < 22 * 1024 * 1024, f"boot-droidian-min.img too large: {len(data)}"
assert data[:8] == b"ANDROID!", f"Bad magic: {data[:8]!r}"
ksize, kaddr, rsize, raddr, ssize, saddr, tags, pagesize, hdr_ver, os_ver = struct.unpack("<10I", data[8:48])
print(f"boot-droidian-min.img size={len(data)} ksize={ksize} kaddr=0x{kaddr:08x} rsize={rsize} raddr=0x{raddr:08x} tags=0x{tags:08x} os_ver=0x{os_ver:08x}")
assert pagesize == 4096 and kaddr == 0x80008000 and raddr == 0x81000000 and tags == 0x80000100

align = lambda n: ((n + pagesize - 1) // pagesize) * pagesize
ramdisk_off = pagesize + align(ksize)
ramdisk_cpio = gzip.decompress(data[ramdisk_off:ramdisk_off + rsize])
listing = subprocess.check_output(["cpio", "-t"], input=ramdisk_cpio).decode()
for req in ("init", "scripts/halium", "scripts/init-bottom/99-lge-h830-vendor"):
    assert req in listing, f"{req} missing from initramfs!"

kcfg = open("/buildd/config-droidian-min-lld", "r", encoding="utf-8", errors="replace").read()
assert "CONFIG_COMPAT_VDSO=y" in kcfg
assert "CONFIG_FRAMEBUFFER_CONSOLE=y" not in kcfg
assert "CONFIG_VT=y" not in kcfg
assert "CONFIG_DEFAULT_SECURITY_SELINUX=y" in kcfg
print("All checks PASSED.")
PYEOF
