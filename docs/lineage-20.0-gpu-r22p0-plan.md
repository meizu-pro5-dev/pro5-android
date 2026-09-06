# PRO 5 Android 13：Mali r22p0 升级编排

日期：2026-09-06。本文保留初始编排；后续已完成隔离内核移植和完整 Image 编译，
见 [r22p0 编译检查点](lineage-20.0-gpu-r22p0-checkpoint.md)。用户态集成及实机验收仍待执行。

目标是把 m86 的 GPU 栈从 r15p0 迁移到 r22p0-01rel0，交付可复现源码、
配套镜像及回退材料。内核、32/64 位 GLES 和缓冲区接口作为一个兼容性单元验收。
本计划不把驱动版本提升等同于视频卡顿修复，也不预设性能一定提升。

## 已核实的起点

Android 源码位于 `/root/pro5-android`，集成仓库位于 `/root/meizu-pro5-dev`，
集成分支为 `lineage-20.0`。本次盘点时的版本：

| 组件 | revision / 状态 |
| --- | --- |
| 集成仓库 | `5246c1c4b7aa0632ea3ec3ef9b9281c7cf1de0a8` |
| kernel/meizu/m86 | `34bec483cc78e7090db36d6a75c2614ddbe3d2ae`，有 CPU 热插拔未提交修改 |
| device/meizu/m86 | `56fc9797cda537ac83b33a8d6d3d661b6c796fae`，有 init.m86.rc 未提交修改 |
| vendor/meizu/m86 | `c0cfce12051df252131d8dddc9f1e3589a8bd45e`，盘点时 clean |

这些 HEAD 不等于当前工作树快照。执行前必须重新盘点，选择完整的已验证基线，
保留未提交修改及其哈希，不能通过 reset/stash 擅自丢弃或隐藏其他工作的变更。
当前锁文件记录的是此前验证版本，不能据此声称后续 screen-off 构建已通过。

- 生成的内核 `.config` 选择 `CONFIG_MALI_R15P0=y`；驱动目录为
  `drivers/gpu/arm/t7xx/r15p0`，release 为 `r15p0-00rel0`，UK 接口为 10.6。
- 当前 vendor 的 ARM32/AArch64 `libGLES_mali.so` 均含 `r15p0-00rel0` 标记。
- `hardware/meizu/m86/graphics/gralloc/a10-contract` 使用 r15 私有 handle：
  `sizeof=160`、`numFds+numInts=37`、magic 位于 `0x18`、internal_format 位于 `0x90`。
  这是当前契约，不能直接当成候选 r22 库的契约。
- `device/meizu/m86/BoardConfigPlatform.mk` 将此头文件提供给媒体栈；因此替换
  gralloc 还涉及 HWC、Camera、OMX、NV12M，而不只是桌面 GLES。
- Power HAL 使用 `/sys/devices/14ac0000.mali/dvfs_min_lock` 和 `dvfs_max_lock`，
  init 权限和 SELinux 标签也绑定这些路径。

## 候选来源与确定性

内核候选使用本地 `/root/work/android_kernel_samsung_universal7420`，
分支 `lineage-20`，锁定 `24266d1a3e8c860c763faaa28b0749a3a5b403f7`。
[上游 Kbuild](https://github.com/samsungexynos7420/android_kernel_samsung_universal7420/blob/24266d1a3e8c860c763faaa28b0749a3a5b403f7/drivers/gpu/arm/t7xx/r22p0/Kbuild)
声明 `r22p0-01rel0`；本地 `mali_kbase_ioctl.h` 声明 UK 11.5。
已有 `platform/exynos` 适配，但同 SoC 不能证明 Meizu 电源、显示和内存路径兼容。

用户态候选来自本地 `/root/work/proprietary_vendor_samsung-lineage-20.0-unify`
的 Git 对象，revision `4a02f8fa24cad769b0208ddc1f25524aba07ceeb`，远端为
`https://github.com/samsungexynos7420/proprietary_vendor_samsung.git`。
路径为 `universal7420-common/proprietary/vendor/lib{,64}/egl/libGLES_mali.so`。

| ABI | 标记 | SHA-256 |
| --- | --- | --- |
| ARM32 | r22p0-01rel0 | `9d6a02557055ec1b145269cb39f602bce102da74ae4d71bd0a6169d8a4573da9` |
| AArch64 | r22p0-01rel0 | `78411f9894554e0e85bc1d4b7b4394aa3d427be86a5d50eff77b346740111a39` |

已静态检查 ELF 架构、版本字符串及 DT_NEEDED。两者均依赖
`android.hardware.graphics.common@1.0.so`、`libion.so`、`libc++.so`、
`libcutils.so` 等。尚未验证符号解析、linker namespace、handle 布局和设备加载。
相同 release 标记只是候选筛选结果，不是 ABI 通过证据；源码公开也不代表
专有库可自由再分发。专有输入继续保存在本地，公开仓库只记来源和哈希。

## 执行顺序与门槛

| 阶段 | 工作及归属 | 交付与通过条件 | 依赖 |
| --- | --- | --- | --- |
| G0 基线 | 集成：固定完整源码状态、工具链、原 OTA/boot 与两套 ABI 库；记录当前设备 build ID | 可重建的 r15 基线、哈希清单、可用恢复入口；设备基线单独标记是否已验证 | 首先执行 |
| G1 兼容性审查 | 图形：核对 r22 库符号/依赖/namespace、native_handle、ION、sync/fence、像素格式及候选配套 gralloc | ARM32/64 ABI 对照表；确定保留或适配 gralloc 的证据和修改范围 | G0；可与 G2 的源码审查同时推进 |
| G2 内核移植 | 内核：导入锁定 r22 目录；接入 Kconfig/Kbuild；迁移 m86 平台适配与既有 GPU 修复 | 独立提交、defconfig 检查、GPU 对象及完整 Image 链接通过；候选配置只链接一个 DDK | G0；不需要先将候选用户库装入产品树 |
| G3 图形集成 | device/vendor/hardware：成套接入两种 ABI 库，按 G1 结果适配 gralloc/mapper/HWC 及相关消费者 | 相关 HAL、SurfaceFlinger 依赖和媒体模块构建通过；ELF/安装路径/格式契约检查通过 | G1 + G2 |
| G4 配套打包 | 集成：独立 OUT_DIR，构建 bootimage、systemimage，最后 bacon | 完整日志、实际镜像内版本/库哈希、ZIP CRC、OTA 元数据和分区布局检查；补丁队列双跑可复现 | G3 |
| G5 实机 | 设备验证：记录安装组合，进行首次启动、图形/媒体与待机回归 | 下表测试有日志与结论；失败时回退到 G0 完整组合 | G4 + 已核实恢复材料 |
| G6 收口 | 集成：按最终实现更新 manifests、revision locks、checkpoint；ownership 变化时更新 ledger | 来源、提交、构建和实机结论可追溯；遗留项明确，最终包哈希固定 | G5 |

以上是工作包划分，当前未创建或派发额外任务。关键路径为
`G0 → (G1, G2) → G3 → G4 → G5 → G6`。G1 不通过时仍可做隔离的内核编译，
但不得将“内核编译成功”标记为整栈可刷机。实现分支建议命名
`gpu-r22p0-m86`；共享 Android 源码/输出有其他工作时使用隔离 checkout/worktree
及独立 OUT_DIR，不能让多个构建同时写相同输出。

## 移植必须保留或重新验证的行为

1. 保留 r15 源码和配置选择以支持源码回退；r22 作为新选项接入。
   延续现有 Kbuild 对通用 Midgard 重复链接的防护；检查标准及 raw-navigation
   配置入口，验证实际生成配置而不只检查 defconfig 文本。
2. 逐项核对 m86 的 GPU clock/regulator、DT、runtime PM、suspend/resume、
   DVFS/thermal、ASV、MIF QoS 和 secure rendering 接口。把近期 MIF floor/ceiling
   修复移植到对应 r22 路径，保留 Power HAL 的有效频率约束语义。
3. 检查 Linux 3.10 环境中的 DMA-BUF/ION、sync/fence 和缓存一致性接口。
   对 ioctl 版本协商和 compat 路径作 ABI 审查，不通过改版本号伪造兼容。
4. 以实证决定是否迁移 gralloc 私有布局；所有使用 handle 的组件同步审查。
   保护已有 NV12M 普通 chroma/私有 metadata 区分及 framebuffer post 路径。
5. 保留正常的设备访问权限和 GPU accounting；出现 AVC、服务崩溃或计数失败
   时定位具体接口，不把关闭 SELinux/BPF、全局最大频率作为通过标准。

## 实机验收与回退

| 项目 | 最低验收内容 |
| --- | --- |
| 加载与启动 | kernel release、实际加载库哈希、EGL/GL renderer/version；SurfaceFlinger、bootanim、32/64 位 GLES 应用正常；无软件回退冒充 GPU 成功 |
| 缓冲区与合成 | 滚动/旋转、截图/录屏、多窗口、HWC 与 GLES 合成路径；无花屏、绿屏、fence timeout、buffer import 失败 |
| 媒体与相机 | Camera 预览/拍照/录像；固定 H.264/HEVC 样片，核实实际解码器；覆盖现有 NV12M 修复用例 |
| 功耗与恢复 | 连续 20 次亮灭屏、至少 30 分钟息屏观察、至少 30 分钟持续图形负载；记录温度、GPU/总线频率、锁约束是否释放及恢复后画面 |
| 对照性能 | 相同亮度/温度起点/应用/样片，r15 与 r22 各重复 3 次；比较帧时间 p50/p95/p99、丢帧、温升和可取得的功耗指标，记录采集开销 |
| 稳定性 | 无新增 GPU fault/reset、内核异常、SurfaceFlinger tombstone 或相关持续 AVC；GPU accounting 可用性按原项目 gate 单独核实 |

以上时长是首轮准入标准，不等于长期稳定性认证。性能优劣需记录实测与波动，
没有对照数据时结论只能是“功能验证通过，性能未定”。

刷机前从实际 target-files/OTA 核实库位于哪个物理分区；当前产品使用
`TARGET_COPY_OUT_VENDOR`，不能凭路径假定有独立 vendor 分区。测试安装与回退
都应覆盖 boot 和实际承载 GLES/gralloc/HWC 的镜像，避免 KMD/UMD 混配。
准备与 G0 匹配的恢复材料并验证可进入 recovery；不假设此设备支持临时
`fastboot boot`。首轮采用可核验的配套完整包，组件增量包在组合验证后再考虑。
出现黑屏、循环重启或持续 GPU fault 时终止该轮，保存可取得的日志并整套回退。

## 本次产物和下一执行点

- 本文为编排交付；本次没有替换产品驱动、构建 r22 镜像或刷机。
- 本地候选静态检查：`/root/work/pro5-gpu-r22p0-plan-20260906/candidate-userspace.json`。
- 本地基线盘点及未提交差异：同目录 `baseline.json` 和 `*.patch`。
- 下一执行点：G0 固定后续 screen-off 工作收口后的基线（或明确选定此前完整基线），
  随即进入 G1 的 handle/依赖审查和 G2 的隔离移植。r22 用户态候选已找到，
  当前技术未知项是兼容性验证，而非缺少版本字符串匹配的库。
