# m86 USB gadget suspend wakelock repair

The USB gadget could keep `dwc3-gadget` held after a physical cable removal.
The earlier enable path acquired an unconditional hold, while the notifier only
released it for `USB_HOST_DETACH`. MUIC can classify a connected host as an
adapter and emit only the generic port-detach event.

## Source and behavior

Kernel repository: `meizu-pro5-dev/android_kernel_meizu_m86`, branch
`camera/m86-uhd-20260907`, commit
`f306bac5edbdca0b29c946d2ed55432bbece1858`.
Only `drivers/usb/gadget/android.c` changes:

- Bound the initial, unenumerated enable hold to ten seconds.
- Acquire the connection hold on the first control request, including hosts
  without a MUIC host-attach notification.
- Release the hold on gadget disconnect and generic port detach.
- Preserve `usb_attach` on unrelated notifier events.

The manifest and revision lock now pin this kernel commit, retaining the
previous camera fixes.

## Validation (2026-09-07)

`git diff --check` and the full arm64 Image build passed:

```sh
make -C kernel/meizu/m86 O="$PWD/out/target/product/m86/obj/KERNEL_OBJ" \
  ARCH=arm64 \
  CROSS_COMPILE="$PWD/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9/bin/aarch64-linux-android-" \
  HOSTCC=gcc -j4 Image
```

Boot #25 was packed with the original ramdisk and flashed through TWRP after
backing up boot #24. The full partition readback matched the padded image:
`4625b73407c6ec1be4f48063f13aafd8702c90c91976c901da989e3831ac2d31`.
The separate DTB and camera system files were retained.

Android boot, ADB/root restart, and a configured connection lasting longer than
the ten-second provisional timeout passed. A captured physical disconnect and
reconnect lasted about 1.5 seconds; the gadget activation count increased from
two to three, showing release and reacquisition, and ADB recovered.

The device owner subsequently reported that the fix succeeded and requested
publication. This is recorded as user-confirmed acceptance. The final collected
snapshot still has zero kernel suspend successes and zero SystemSuspend
attempts, so these logs do not independently demonstrate a sustained suspend
cycle or deep Doze entry. No claim of deep Doze acceptance is made.

Local build and validation records are under `doze-diagnosis/usb-fix/`
(`build.log`, `flash.txt`, `before-unplug.txt`, `after-unplug.txt`,
`after-unplug-kernel.txt`, `final-state.txt`). Raw device evidence and boot images
are excluded from the repository.
