# Copyright (C) 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0

M86_GRALLOC_LOCAL_PATH := $(call my-dir)
M86_GRALLOC_CONTRACT_PATH ?= hardware/meizu/m86/graphics/gralloc/a10-contract

include $(CLEAR_VARS)

# Build the allocator/mapper/chooser selected with the matching GLES libraries
# and kernel. m86 continues to own the framebuffer implementation.
LOCAL_PATH := .
LOCAL_MODULE := gralloc.m86
LOCAL_MODULE_RELATIVE_PATH := hw
LOCAL_MULTILIB := both
LOCAL_SHARED_LIBRARIES := \
    libcutils \
    libion \
    libion_exynos \
    liblog \
    libsync \
    libutils \
    libhardware
LOCAL_HEADER_LIBRARIES := libhardware_headers
LOCAL_C_INCLUDES := \
    $(M86_GRALLOC_CONTRACT_PATH) \
    hardware/samsung_slsi-linaro/exynos/gralloc \
    hardware/samsung_slsi-linaro/exynos/include \
    hardware/samsung_slsi-linaro/exynos5/include \
    system/memory/libion/include
LOCAL_SRC_FILES := \
    hardware/meizu/m86/graphics/gralloc/format_chooser_compat.cpp \
    $(M86_GRALLOC_CONTRACT_PATH)/gralloc.cpp \
    hardware/meizu/m86/graphics/gralloc/mapper_compat.cpp \
    hardware/meizu/m86/graphics/gralloc/framebuffer.cpp
LOCAL_CFLAGS := \
    -DLOG_TAG=\"gralloc.m86\" \
    -DMALI_AFBC_GRALLOC=1 \
    -DUSES_EXYNOS_COMMON_GRALLOC \
    -Wno-missing-field-initializers

ifeq ($(BOARD_USES_EXYNOS5_GRALLOC_RANGE_FLUSH),true)
LOCAL_CFLAGS += -DGRALLOC_RANGE_FLUSH
endif

ifeq ($(BOARD_USES_EXYNOS5_CRC_BUFFER_ALLOC),true)
LOCAL_CFLAGS += -DUSES_EXYNOS_CRC_BUFFER_ALLOC
endif

ifeq ($(M86_GPU_DDK),r22p0)
ifeq ($(BOARD_USES_ALIGN_RESTRICTION),true)
LOCAL_CFLAGS += -DGRALLOC_MSCL_ALIGN_RESTRICTION -DGRALLOC_10B_ALIGN_RESTRICTION
endif
# Carry the pinned SLSI format/legacy-camera definitions into our own module.
include hardware/samsung_slsi-linaro/exynos/BoardConfigCFlags.mk
# Allocator and mapper load this hardware module through the vendor boundary.
# libion_exynos is vendor-owned; a platform gralloc cannot link it with VNDK.
LOCAL_PROPRIETARY_MODULE := true
endif

include $(BUILD_SHARED_LIBRARY)

LOCAL_PATH := $(M86_GRALLOC_LOCAL_PATH)
