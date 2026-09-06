# r22p0：S6 A13 历史与 m86 额外适配差异

审查日期：2026-09-06。此次仅分析源码和历史，不修改产品驱动。

## 历史依据及适用范围

以本项目锁定的 S6/Exynos7420 A13 配套为准：kernel `24266d1a`、vendor
`4a02f8fa`、SLSI exynos `27e920e3`。远端 `lineage-20.0-unify` 的 vendor/exynos
头分别仍是上述后两者；不混用同组织其他 Android 版本分支的全部提交。

- [3c1a47b：更新 r22p0 Mali blobs](https://github.com/samsungexynos7420/proprietary_vendor_samsung/commit/3c1a47b174f2a969e4ebf6de349cbe6d2f6d13f4)：
  使用 A810F 的 Mali-T760 Oreo 库，说明需配合内核和 SLSI 更新。GitHub compare
  确认它是锁定 vendor 的祖先，之后的比较文件列表中没有 GLES 库变化。
- [845fccf：修正相机二进制](https://github.com/samsungexynos7420/proprietary_vendor_samsung/commit/845fccf11ce2e3bbcc03ac172c996dbc114cd658)：
  同一迁移序列修改两种 ABI 的 exynoscamera/exynoscamera3，原因是新 gralloc
  打破旧相机库的 lock 契约。它也是锁定 vendor 的祖先。
- [99bda7d：defconfig 选择 r22](https://github.com/samsungexynos7420/android_kernel_samsung_universal7420/commit/99bda7deedb75a681a4e9395ec41e37107eb4be1)：
  切换 DDK selector 和 MALI_R22P0；已确认在锁定 kernel 的祖先链上。
- [27e920e：回退 gralloc 实现到 A10 版本](https://github.com/samsungexynos7420/android_hardware_samsung_slsi-linaro_exynos/commit/27e920e3fe24abdcd73f9be2601857ad8b4c2d11)：
  本项目已使用此基线，其中恢复 BoardConfigCFlags 的包含及 USES_LEGACY_CAMERA。
  此次提交没有修改 gralloc_priv.h；不能将标题中的 A10 理解成 m86 的 160 字节 r15 契约。
- [A13 2026-04-09 发布说明](https://github.com/fakemanoan/LineageOS-Releases/releases/tag/A13-09042026)
  明确记录因缺失定义造成相机异常、发绿而回退 gralloc 改动。
- [9724ff0：恢复 OpenMAX gralloc0](https://github.com/samsungexynos7420/android_hardware_samsung_slsi-linaro_openmax/commit/9724ff039167b8f214e0b2a996cefd3f5c95b541)：
  使用 mapper@2.0 并通过 GRALLOC_VERSION0 分支读取私有 handle；该支持已在当前源码中。

## m86 必须额外修改的部分

### 1. 统一一个可选择的 gralloc 契约入口

`hardware/meizu/m86/graphics/gralloc/Android.mk` 仍直接编译 a10-contract 源码，
`mapper_compat.cpp` / `format_chooser_compat.cpp` 也硬编码包含旧实现。
仅向 Samsung 目录放入新文件不会改变实际 gralloc.m86。

迁移应增加明确的 r22 契约选择，成套选择 allocator、mapper、format chooser、
头文件和布局断言；保留模块名 gralloc.m86。新的私有头文件必须供以下入口一致使用：

- device/meizu/m86/BoardConfigPlatform.mk 的 BOARD_EXYNOS_OMX_GRALLOC_PRIV_INCLUDE。
- graphics/base/libhwc1/Android.mk 的 m86 专用 COMMON_C_INCLUDES。
- 本仓库 camera/camera3/Android.mk。
- 本仓库 camera/libexynoscamera3_m86/Android.mk。

这些路径目前全部优先选择 a10-contract；必须核对 ARM32/ARM64 实际编译命令。
候选 168 字节布局与当前 160 字节布局的构造函数和字段不同，不应追加填充凑大小。

### 2. 修改实际启用的 native HAL3 构造路径

当前 lineage_m86.mk 默认启用 M86_USE_NATIVE_EXYNOS_HAL3，预编译 HAL3 默认关闭。
实际入口为 camera_m86_native3_module.cpp + libexynoscamera3_m86，后者编译
SLSI 74xx/hal3 和 common_v2。此前检查点提到的 camera_m86_module.cpp 属于旧的
备选路径，不应作为本轮主修改入口。

common_v2/ExynosCameraMemory.cpp 的 m_alloc() 在 M86_NATIVE_HAL3 下显式调用
旧 private_handle_t 构造函数。切换 r22 契约时必须改用匹配的新构造，正确传入
fd/size 各平面、format/internal_format/frameworkFormat 和真实 stride。
不能直接删除 M86_NATIVE_HAL3 宏，因为它同时控制 Meizu 的 sensor/topology 适配；
也不能退回上游默认把 width 充当 stride 的实参而丢失本地步长处理。

保留 m86 sensor ID、旋转、fimc-is2 topology、shot metadata、JPEG 和 NO_VRA
行为。S6 的相机二进制修改不是 m86 源码相机的替代品。

### 3. 分清 lock 接口行为，不整包复制旧相机兼容绕行

旧 m86 mapper 的普通 lock() 会额外填充 vaddr[1]/vaddr[2]；锁定的候选普通
lock() 只返回 base。USES_LEGACY_CAMERA 主要放宽普通 lock 的格式拒绝，并不
自动恢复多平面返回行为。

当前 native ExynosCameraStreamAllocator 已对单平面 RGB/RAW/BLOB 调用 lock，
对 YUV 调用 lock_ycbcr；应保留并验证这个分流和错误处理，不自动退回旧 blob 的做法。
扫描其他调用者后，仅对仍依赖旧多平面 lock 行为的启用路径提供适配。

### 4. 保留本地 framebuffer 和显示约束

保留 m86 framebuffer.cpp 的持续 fb 映射、copy bounds、lock 返回值检查，以及
/dev/graphics/fb0 路径。其 fb_post 已使用数组接收地址，但实际只消费第一个平面；
普通 lock 的返回差异本身不意味着需要重写 fb_post。须适配新 handle 的构造/字段。

HWC 保留 m86 模块命名、1080p 面板及现有 virtual-display/HDMI 约束，调整共享
头文件并重编译消费者。保留当前已继承的 9de6232 mmap/munmap 长度修复；
没有证据要求更换三星面板驱动或重写整个 HWC。

### 5. 延续 m86 OMX/NV12M 修复

保留当前 OpenMAX 六补丁队列：板级私有 ABI 入口、MFC 控制及时间戳适配、
mapper callback 错误传播、普通 NV12M 输出和 chroma/metadata 区分。
先维持 BOARD_EXYNOS_OMX_USE_NONPRIVATE_NV12=true；只有证明新链路完整支持
private NV12 的分配、lockYCbCr、metadata 和 HWC 导入后才单独考虑取消。

新布局具有 size1/size2，后续重点核对每个 fd 的平面容量、stride/vstride 和
metadata 用途；不能因为出现第三个 fd，就把它一律解释为图像平面或 metadata。

### 6. 保留 m86 内核平台适配并完成成套选择

已完成的隔离内核保留了 m86 GPU overrides、CPU/GPU 解耦、MIF QoS 修复、
3.10 DMA segment 处理及 coarse-demand 默认策略。后续集成时不能被 donor
目录覆盖掉。正式产品在用户态 gate 通过后选择候选 defconfig，双架构 GLES
和新的 gralloc/HWC/相机/OMX 一起打包。

donor 的 DDK_VERSION_OS="o" 是其 DDK 选择约定，不是 Android 产品版本。
m86 已通过自己的显式 MALI_R22P0 配置完成选择，不必照搬整份 Samsung defconfig。
boot 几何参数、独立 DTB 分区、Power HAL 的 sysfs 路径和权限仍按 m86 保留。

## 无需重复完成的事项

gralloc0/mapper@2.0 支持、validateBufferSize/getTransportSize 的 NULL 接口槽、
HWC1 的 mmap 修复均已有。r22 内核 Image 已构建，但不是整栈实机验收。
目前没有证据要求修改 SurfaceFlinger/Framework，也不应仅因 GLES 库导出 Vulkan
入口就新增 Vulkan 能力声明。后续工作首先是现有 EGL/GLES 和缓冲区链路闭环。
