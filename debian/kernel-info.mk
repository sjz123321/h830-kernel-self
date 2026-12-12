########################################################################
# Kernel settings for LG G5 (H830) - Droidian API 32 (Halium 12)
########################################################################

VARIANT = android

# Kernel base version (LineageOS 19.1 kernel/lge/msm8996)
KERNEL_BASE_VERSION = 4.4.302

# Cmdline based on live H830 boot.img + LineageOS 19.1 msm8996-common + Droidian flags
KERNEL_BOOTIMAGE_CMDLINE = androidboot.hardware=qcom user_debug=31 msm_rtb.filter=0x237 ehci-hcd.park=3 lpm_levels.sleep_disabled=1 cma=32M@0-0xffffffff androidboot.boot_devices=soc/624000.ufshc console=tty0 systemd.unified_cgroup_hierarchy=0 droidian.lvm.prefer

DEVICE_VENDOR = lge
DEVICE_MODEL = h830
DEVICE_FULL_NAME = LG G5 (H830)

DEVICE_HAS_INIT_BOOT = 0

KERNEL_CONFIG_USE_FRAGMENTS = 1
KERNEL_CONFIG_USE_DIFFCONFIG = 0

KERNEL_DEFCONFIG = lineageos_h830_defconfig

# Image.gz-dtb already appends g5/h1_us/*.dtb via arch/arm64/boot/dts/lge/Makefile
KERNEL_IMAGE_WITH_DTB = 0
KERNEL_IMAGE_WITH_DTB_OVERLAY = 0
KERNEL_IMAGE_WITH_DTB_OVERLAY_IN_KERNEL = 0

# Verified from live H830 sde1 boot header
KERNEL_BOOTIMAGE_PAGE_SIZE = 4096
KERNEL_BOOTIMAGE_BASE_OFFSET = 0x80000000
KERNEL_BOOTIMAGE_KERNEL_OFFSET = 0x00008000
KERNEL_BOOTIMAGE_INITRAMFS_OFFSET = 0x01000000
KERNEL_BOOTIMAGE_SECONDIMAGE_OFFSET = 0x00f00000
KERNEL_BOOTIMAGE_TAGS_OFFSET = 0x00000100
KERNEL_BOOTIMAGE_VERSION = 0
KERNEL_INITRAMFS_COMPRESSION = gz

DEVICE_VBMETA_REQUIRED = 0
DEVICE_VBMETA_IS_SAMSUNG = 0

FLASH_ENABLED = 1
FLASH_IS_AONLY = 1
FLASH_IS_LEGACY_DEVICE = 1
FLASH_IS_EXYNOS = 0
FLASH_USE_TELNET = 0
FLASH_INFO_MANUFACTURER = LGE
FLASH_INFO_MODEL = LG-H830
FLASH_INFO_CPU = Qualcomm Technologies, Inc MSM8996
FLASH_INFO_DEVICE_IDS = msm8996

BUILD_CROSS = 1
BUILD_TRIPLET = aarch64-linux-android-
BUILD_CLANG_TRIPLET = aarch64-linux-gnu-
BUILD_CC = clang
BUILD_LLVM = 0
BUILD_SKIP_MODULES = 1
CLANG_VERSION = 12.0-r416183b
CLANG_CUSTOM = 0
BUILD_PATH = /usr/lib/llvm-android-$(CLANG_VERSION)/bin

DEB_TOOLCHAIN = linux-initramfs-halium-generic:arm64, binutils-aarch64-linux-gnu, gcc-4.9-aarch64-linux-android, g++-4.9-aarch64-linux-android, libgcc-4.9-dev-aarch64-linux-android-cross

DEB_BUILD_ON = amd64
DEB_BUILD_FOR = arm64

KERNEL_ARCH = arm64
KERNEL_BUILD_TARGET = Image.gz-dtb
