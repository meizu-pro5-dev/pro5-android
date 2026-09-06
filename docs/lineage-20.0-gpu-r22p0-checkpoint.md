# m86 r22p0 内核编译检查点 — 2026-09-06

已完成隔离的 r22p0 内核移植、GPU 对象和完整 ARM64 Image 编译。
本页记录隔离内核阶段。后续已接入产品的 r22 整栈候选，见
[整栈集成与编译记录](lineage-20.0-gpu-r22p0-integration.md)。实机测试尚未完成。

## 源码和基线

工作树：`/root/work/pro5-gpu-r22p0/kernel`；本地分支：`gpu-r22p0-m86`。

| 内容 | revision |
| --- | --- |
| 已验证 a571500 检查点的 kernel 基线 | `34bec483cc78e7090db36d6a75c2614ddbe3d2ae` |
| 原样导入 r22p0-01rel0 | `bd9d4d2b` |
| m86 接入和适配 | `aae6edcce4998213c17db3d1ca4b69dbad56010f` |
| 最终 tree | `951aa50d713389566506b2c95a894213b7b655ba` |

导入来源为 samsungexynos7420/android_kernel_samsung_universal7420
`24266d1a3e8c860c763faaa28b0749a3a5b403f7` 的
`drivers/gpu/arm/t7xx/r22p0`。源码许可和原始标记保留，未推送远端。
当前产品树中的 CPU 热插拔和 init 未提交改动保存为本地 patch，并留在原树中；
隔离内核没有混入这些后续修改。因此此候选不是 a571700 的完整源码组合。

## 已完成改动

- 增加 Kconfig/Kbuild r22 入口；保留避免通用 Midgard 重复链接的条件。
- 新增 `cm_pro5_r22p0_defconfig` 和 `cm_pro5_raw_navigation_r22p0_defconfig`。
  标准及 raw-navigation 原配置保持 r15p0，此隔离阶段尚未切换产品 BoardConfig。
- 迁移 m86 GPU min/max/screen-off override、CPU/GPU 解耦频率表、MIF floor/ceiling
  协调和释放逻辑，以及可选 NOC notifier 的编译保护。
- 在 Linux 3.10 的 DMA-BUF 导入路径使用映射后的 DMA segment 长度，延续 r15 适配。
- 将 adaptive policy 使用的时间读取适配为 `ktime_to_ns(ktime_get())`。
- 显式选择原有 coarse-demand 默认电源策略，避免上游 `policy_list[1]`
  因数组布局改变而选中另一策略；初始化默认 shader poweroff tick 值。

## 验证结果

- GPU 子目录编译、完整 ARM64 `Image` 链接成功；历史 host 工具警告仍存在。
- vmlinux 含 `r22p0-01rel0 (UK version 11.5)`，不含 r15p0 release 字符串；
  `kbase_device_alloc` 符号只有一份。
- 标准及 raw-navigation 候选配置均只选择 r22；原标准配置仍选择 r15。
  raw-navigation 本轮验证到配置生成，未单独构建其完整 Image。
- 重跑 `olddefconfig` 后 `.config` 哈希不变。
- 汇总补丁从基线在两个独立临时 Git index 中重放，均得到最终 tree。
  这验证源码重放一致性，不代表二进制可重复构建认证。
- `git diff --check` 通过，隔离 kernel 工作树 clean。

产物：`/root/work/pro5-gpu-r22p0/kernel-out/arch/arm64/boot/Image`。
大小：17901096 bytes。
SHA-256：`ab47f8eceeb34fd054c078a8606a7b2ffec8f3bfd74b19e31b62cb9159114939`。
没有生成 r22 boot/OTA 包，也没有刷机。

## 用户态检查与下一道门槛

已将锁定 vendor revision `4a02f8fa24cad769b0208ddc1f25524aba07ceeb`
的 ARM32/AArch64 r22p0-01rel0 GLES 库暂存到本地 `userspace-candidate/`。
文件哈希与升级计划一致。没有覆盖当前 vendor 输入。

按当前安装树做依赖闭包检查，两种 ABI 含候选本体各检查 16 个库，没有缺失的 DT_NEEDED
库或候选库未解析的强符号名称。此检查只比较符号名称；symbol version、
linker namespace 和实际加载尚未验证。readelf 的旁路 debug 文件 CRC 提示
不属于候选库的加载结果，也不能当作运行时错误结论。

使用当前 Android 编译器和 gralloc 实际编译参数，对两套真实头文件分别生成
ARM32/ARM64 record layout，四次编译均成功：

| 契约 | sizeof | numFds + numInts | internal_format | base |
| --- | --- | --- | --- | --- |
| 当前 m86 a10-contract | 160 | 37 | 144 / 0x90 | 80 / 0x50 |
| 当前 SLSI exynos/gralloc 候选 | 168 | 39 | 56 / 0x38 | 144 / 0x90 |

两种 ABI 上结果一致。候选头文件不能直接替换现有私有布局；仍须确认该 r22
二进制实际要求的契约，而不能仅凭同一 SoC 或头文件名称宣告匹配。
后续需统一审查 allocator/mapper、m86 framebuffer、HWC、默认启用的 native
Camera3（`camera_m86_native3_module.cpp`、`libexynoscamera3_m86` 及其编译的
`common_v2/ExynosCameraMemory.cpp`）、OpenMAX `Exynos_OSAL_Android.cpp`，并保护 NV12M 修复。
`camera_m86_module.cpp` 属于旧备选路径，详见
[S6 历史与 m86 额外适配差异](lineage-20.0-gpu-r22p0-s6-history-review.md)。
隔离阶段的 `BoardConfigPlatform.mk` 把 a10-contract 头文件供给相关消费者。

下一执行顺序：确认 r22 UMD 与候选 gralloc 的对应关系 → 在隔离图形工作树
实现统一 handle 契约 → 构建和验证相关 HAL/媒体模块 → 成套 boot/system/OTA
打包 → 实机图形、媒体、息屏与功耗回归。不要只安装本次 Image 或只替换 GLES 库。

## 本地复现与交接

工作目录统一为 `/root/work/pro5-gpu-r22p0`，包含：

- `build-kernel.sh`：固定现有 GCC 4.9 与 host Clang 工具链的构建入口。
- `validate-kernel.py`、`kernel-validation.json`：源码重放、配置和 Image 检查。
- `kernel-r22p0.patch`、`kernel-r22p0.bundle`：完整移植差异和两个提交；bundle
  需要接收仓库已有上述基线 commit。
- `stage-userspace.py`：按固定 revision 和 SHA-256 暂存候选库，重复执行校验已有文件。
- `check-userspace-dependencies.py`、`userspace-dependencies.json`：静态依赖结果。
- `check-handle-layout.py`、`handle-layout-summary.txt`：真实头文件布局探测。
  此探测使用当前生成的 Ninja 编译命令，重建 workspace 后应重新验证入口。
- `defconfig.log`、`gpu-build-2.log`、`image-build.log` 等：完整构建记录。
- `kernel-working-baseline.patch`、`device-working-baseline.patch`：执行前原树未提交差异。

复现命令：

```sh
cd /root/work/pro5-gpu-r22p0
bash build-kernel.sh cm_pro5_r22p0_defconfig
bash build-kernel.sh drivers/gpu/
bash build-kernel.sh Image
```

历史产物清理后，最新 a571700 和此前 a571500 回退 OTA/target-files ZIP 保留；
旧检查点目录已清理的路径不能继续假定存在。清理记录在
`/root/work/pro5-artifacts-cleanup-20260906/result.json`。
