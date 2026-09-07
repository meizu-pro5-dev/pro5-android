# A13 adb root 后 FunctionFS 无法重新初始化

2026-09-07 手机实测：旧 adbd 正常退出，新 root adbd 启动后，每秒重复
`failed to write USB descriptors: No such process`。root worker 的内核栈停在
`hrtimer_nanosleep` 的重试等待，而非 AIO 销毁等待。普通 adbd 重启和 USB
none -> adb 也不能恢复；重启系统能恢复。不要把本次现象描述为认证失败或
旧 adbd 退出死锁。

## 修复

内核提交 `c5424940` 在 `drivers/usb/gadget/f_fs.c:ffs_aio_cancel` 中，
于释放 eps_lock 后调用 `aio_put_req(kiocb)`。

本仓库 3.10 `fs/aio.c:kiocb_cancel` 在调用取消回调前增加 ki_users，
由取消回调负责释放；同内核 `drivers/usb/gadget/inode.c:ep_aio_cancel`
已遵守这一规则。A12 基线引入的 FunctionFS AIO 回调遗漏释放，导致被取消
请求仍持有 endpoint file，最终 `ffs_data_closed` 无法把 opened 减至零，
FunctionFS 无法重置到 FFS_READ_DESCRIPTORS。新 adbd 写描述符被作为
FFS_ACTIVE 下的无待处理 SETUP 写操作，返回 ESRCH，吻合实测日志。

该补丁只释放取消调用额外持有的引用；I/O 完成仍由 completion worker 处理，
不能在取消回调中再执行一次 aio_complete。

## 证据与验证

本地证据目录 `/root/work/pro5-adb-root-20260907/`：

- `device/logcat.txt`：12:28:21 旧 adbd 2770 退出，新 adbd 6657 启动并报 ESRCH。
- `device/state-*.txt`：后台采集的 adbd 状态与线程栈。
- `device/dmesg-before.txt`、`device/dmesg-after.txt`。
- `kernel-functionfs-cancel-reference.patch`：源码补丁。
- `usb-build.log`：USB gadget 模块编译通过。
- `bootimage-build.log`：完整 bootimage 构建日志。

以上是原内核问题的实测证据。修复内核尚需设备上 root/unroot、普通 adbd
重启及 USB 重连回归，并确认描述符错误不再出现。现场记录不上传公开仓库。
当前调试可用普通 ADB 配合 Magisk `su -c`，无需切换 adbd 身份。
