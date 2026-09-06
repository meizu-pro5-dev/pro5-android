/*
 * Copyright (C) 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 *
 * The selected imported chooser has one legacy uint64_t log
 * specifier that is rejected by the arm64 -Werror build. Keep that source
 * unchanged and scope the warning compatibility to this translation unit.
 */
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wformat"
#include <log/log.h>
#include "gralloc_priv.h"
#ifdef M86_GRALLOC_R22P0
#include "hardware/meizu/m86/graphics/gralloc/r22-contract/format_chooser.cpp"
#else
#include "hardware/meizu/m86/graphics/gralloc/a10-contract/format_chooser.cpp"
#endif
#pragma clang diagnostic pop
