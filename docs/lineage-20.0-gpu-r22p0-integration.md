# PRO5 Android 13 r22p0 integration — 2026-09-06

产品现默认选择 r22p0。整栈源码已接入，Luna 正在进行局部编译，随后执行 bacon。
尚无本候选的实机验证；旧版本设备通过记录不适用于本候选。

## 接入范围

- `device/meizu/m86/gpu-config.mk` 同时选择 r22 内核 defconfig、双 ABI GLES
  和 gralloc private header；`M86_GPU_DDK=r15p0` 可选择原整栈。
- kernel 保留 PRO5 的 DVFS、MIF、电源与 CPU/GPU 解耦适配。
- `hardware/meizu/m86/graphics/gralloc/r22-contract` 固定 S6 A13 来源，
  ARM32/64 均通过头文件静态断言约束 168 字节/39 transport slots。
- HWC、native Camera3、OpenMAX 统一使用所选 private header。Camera3 新构造
  函数保留真实 stride，保留 M86_NATIVE_HAL3、传感器拓扑和 NO_VRA 配置。
- 保留本机 fbdev 映射/边界保护、HWC mmap 长度修复、现有六个 OMX 补丁，
  特别是普通 NV12M 输出及独立 chroma/metadata 处理。
- r22 默认路径要求源代码 native HAL3；旧 prebuilt camera ABI 不可与之混用。

历史依据与具体 ABI 差异见 [S6 提交审查](lineage-20.0-gpu-r22p0-s6-history-review.md)。
导入源码原始许可证保留；vendor 二进制不纳入公开提交。

## 用户态输入

运行（可重复校验）：

```sh
python3 tools/stage-lineage-20.0-gpu.py /root/pro5-android \
  /root/work/proprietary_vendor_samsung-lineage-20.0-unify
bash tools/install-lineage-20.0-hardware.sh /root/pro5-android
bash tools/apply-lineage-20.0-patches.sh /root/pro5-android
```

脚本从固定 donor commit `4a02f8fa24cad769b0208ddc1f25524aba07ceeb` 读取，
验证 SHA-256 后存入 `vendor/meizu/m86/proprietary/gpu/r22p0/vendor`。
原 Flyme r15 文件保留；缺少 r22 输入时构建应失败，不回退混用。

| ABI | GLES SHA-256 |
| --- | --- |
| ARM32 | `9d6a02557055ec1b145269cb39f602bce102da74ae4d71bd0a6169d8a4573da9` |
| ARM64 | `78411f9894554e0e85bc1d4b7b4394aa3d427be86a5d50eff77b346740111a39` |

## 验证和编译交接

已通过：staging 两次、hardware installer 两次、patch installer 两次、
完整 graphics 补丁队列临时 index 重放两次、patch SHA-256、shell 语法、
产品 selector 默认/r15/非法值检查。局部图形模块构建由 Luna 执行后再进行 bacon。

- 局部日志：`/root/work/pro5-r22p0-graphics-camera-omx.log`
- 整包日志：`/root/work/pro5-r22p0-bacon.log`
- 本次记录：`/root/work/pro5-gpu-r22p0-integration-20260906/`
- 源码版本：`locks/lineage-20.0-revisions.tsv`（tree 锁不表示实机通过）

构建工作树仍包含用户原有未提交的
`kernel/meizu/m86/drivers/cpufreq/exynos_march_cpu_hotplug.c` 与
`device/meizu/m86/rootdir/etc/init.m86.rc` 修改；未纳入本次 GPU 提交，原始差异
保存于本次记录目录的 baseline JSON/patch。构建产物将包含这些改动，不能仅由
各仓库 HEAD 重现；复现时还须应用记录的这两个原始补丁。

实机验收仍需开机/合成、旋转、息屏唤醒、前后相机拍照录像、视频编解码及功耗回归。
