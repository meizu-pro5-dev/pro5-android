# m86 r22 gralloc contract

Imported `format_chooser.cpp`, `format_chooser.h`, `gralloc.cpp`, `mapper.cpp`,
`gr.h` and `gralloc_priv.h` from samsungexynos7420/
android_hardware_samsung_slsi-linaro_exynos revision
`27e920e3fe24abdcd73f9be2601857ad8b4c2d11`, directory `gralloc/`.
Original Apache-2.0 notices are retained.

The private header adds the `M86_GRALLOC_R22P0` marker and layout assertions:
168 bytes, 39 fd/int slots, internal_format at 0x38 and base at 0x90, for
both ARM32 and AArch64. The marker selects the corresponding native Camera3
constructor without disabling other `M86_NATIVE_HAL3` behavior.

m86 owns `../framebuffer.cpp` and the module name. Product `gpu-config.mk`
selects this contract together with the kernel and both hash-locked GLES
libraries. Ordinary `lock` returns the first address; multi-plane YUV users
must use `lock_ycbcr`. Ordinary NV12M remains the OMX output format.
