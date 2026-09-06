/*
 * Copyright (C) 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 *
 * Keep the selected imported mapper byte-clean. Legacy log
 * statements use format specifiers that are valid for the original 32-bit
 * build but trigger -Wformat under the arm64 compiler. Scope the compatibility
 * exception to that imported translation unit instead of weakening warnings
 * for gralloc.m86.
 */
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wformat"
#include <log/log.h>
#include "gralloc_priv.h"
#ifdef M86_GRALLOC_R22P0
#include "hardware/meizu/m86/graphics/gralloc/r22-contract/mapper.cpp"
#else
#include "hardware/meizu/m86/graphics/gralloc/a10-contract/mapper.cpp"
#endif
#pragma clang diagnostic pop
