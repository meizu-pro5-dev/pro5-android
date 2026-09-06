# m86 gralloc adapter

The `M86_GPU_DDK` product selector chooses the matching kernel, GLES pair and
private-handle contract for gralloc, HWC, native Camera3 and OMX. Android 13
defaults to `r22p0`; `M86_GPU_DDK=r15p0` selects the prior complete stack.

`r22-contract/` imports the pinned S6 Android 13 allocator/mapper/chooser.
Its header asserts 168 bytes and 39 fd/int slots on both architectures,
with internal_format at 0x38 and base at 0x90. See its README for provenance.
Native Camera3 uses the corresponding constructor and retains actual stride.

The `r15p0` selection compiles the `lineage-19.1-old-r15` Nougat gralloc contract
(samungexynos7420 `android_hardware_samsung_slsi-linaro_exynos` commit
`6e74c51a7f147794044c42db29f93d3700395ede`, Apache-2.0) instead of the newer
lineage-19.1 linaro layout. The old contract produces the private-handle ABI
required by the Flyme r15p0 `libGLES_mali.so` blob:

- `sizeof(private_handle_t) == 160`
- `numFds + numInts == 37`
- `magic == 0x3141592` at offset `0x18`
- `internal_format` at offset `0x90`

`a10-contract/` carries the imported allocator/mapper/chooser/header. The m86
fbdev post path is owned locally; the local framebuffer implementation is
derived from the same Nougat `framebuffer.cpp` and validates mapper results,
copy bounds, and the persistent framebuffer mapping established by `init_fb`.
