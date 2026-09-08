# Copyright (C) 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0

LOCAL_PATH := $(call my-dir)
include $(CLEAR_VARS)
LOCAL_MODULE := libm86camera_metadata
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := 32
# Only in-process value containers. No Camera/ICamera client, service lookup,
# BufferQueue or framework camera Binder interface is built into this library.
LOCAL_SRC_FILES := \
    ../../../../../frameworks/av/camera/CameraMetadata.cpp \
    ../../../../../frameworks/av/camera/CameraParameters.cpp \
    ../../../../../frameworks/av/camera/VendorTagDescriptor.cpp
LOCAL_C_INCLUDES := \
    frameworks/av/camera/include \
    system/media/private/camera/include
LOCAL_SHARED_LIBRARIES := libbinder libcutils libutils liblog libcamera_metadata
LOCAL_EXPORT_C_INCLUDE_DIRS := frameworks/av/camera/include
LOCAL_CFLAGS := -Wall -Wextra -Werror
include $(BUILD_SHARED_LIBRARY)
