# m86 native Camera3 capture and UHD acceptance

The paired kernel, Exynos HAL, m86 overlay and media profiles now pass front/rear
JPEG delivery and repeated UHD capture after a complete reboot. Aperture also
saved a JPEG through its normal shutter. This is partial camera acceptance, not
completion of every capability. The device has no OIS hardware.

## Changes and dependencies

- Exynos HAL: retain dirty Bayer frames following the repository's 88xx flow,
  preserve error completion, select fences by buffer index, fix the JPEG trailer
  and result timestamp, keep eight requests in flight, and configure OTF nodes.
- m86 overlay: apply BCROP/BDS/ISP geometry to OV5670 and expose the native IMX230
  UHD mode through guarded stream metadata and routing.
- Kernel: allow a 3840x2160 OTF envelope; retain the active static INT/MIF/CAM QoS
  floor during reprocessing so JPEG capture does not starve UHD preview.
- VL6180: return the correct ARM32 GETDATA width and serialize INIT/STOP/close
  against polling. A worker observing shutdown exits without touching the bus or
  scheduling itself again.
- DRC: enable the kernel handler and a default-off `vendor.camera.m86.drc` test
  control. This does not advertise HDR or demonstrate HDR image quality.
- Product: enable UHD for the native HAL and select a 2160p30 H.264, 12 Mbps
  CamcorderProfile. Disabling `M86_ENABLE_CAMERA_UHD_BRINGUP` selects the original
  FHD profiles. UHD requires the matching kernel fixes.

The exact repository revisions and trees are pinned in
[`../locks/lineage-20.0-revisions.tsv`](../locks/lineage-20.0-revisions.tsv).
The manifest pins the three source repositories to their camera commits; the
m86 overlay lives in this repository. The tested baseline also includes the
previous FunctionFS cancellation fix recorded in
[`lineage-20.0-adb-root-functionfs.md`](lineage-20.0-adb-root-functionfs.md).

## Device results (2026-09-07)

| Case | Result |
| --- | --- |
| Final reboot, UHD preview and two still captures | 450 frames, no failed callbacks, 29.67 fps, two 5312x3984 JPEGs |
| Final reboot, front camera | 150 frames, no failures, 29.81 fps, 2592x1944 JPEG |
| Rear 4:3 preview at 24 fps with torch | 150 frames, no failures, 23.72 fps, 5312x3984 JPEG, flash state FIRED |
| UHD H.264 at 12 Mbps | 450 frames, no failures, 29.94 fps, 15,098 ms MP4; a video frame decoded on device |
| DRC enabled, UHD preview and two captures | 450 frames, no failures, 29.74 fps |
| 10 ARM32 plus 10 ARM64 ranging cycles | 20 successful GETDATA calls; I2C errors decreased from 63 on the prior kernel to zero |
| Final reboot, CamcorderProfile query | 3840x2160, 30 fps, 12 Mbps |
| Aperture normal shutter | New 5312x2988 JPEG, 3,819,326 bytes; host pixel decode succeeded |

The final system files were installed persistently through TWRP, preserving
ownership, mode and SELinux labels. After reboot their hashes matched, and no
camera file bind mounts remained. Boot #24 used the original ramdisk; the full
boot partition hash matched the padded image. Original boot and system files
were backed up. The original independent DTB remained installed: the candidate
change disabling unwired sensor2/3 was built but **not device-validated**.

| Artifact | SHA-256 |
| --- | --- |
| Padded boot #24 | `8440e5b66a63f030ccfe6ab620e8c66d03de483182a27b159ba9254229705ab4` |
| libexynoscamera3_m86.so | `5f11522e6f5f7c08707c477ee21f435256cc3b4f606fd8543acb92d17eb263e0` |
| camera.m86.so | `7275d393406c9833f6bba6ae37bb4f24a9051e072fbf8e2c544626d4be3c9df4` |
| media_profiles_V1_0.xml | `1f52013a87d4258c2082ffbadc48f9fe488dde9cc5ccdd0aa4e9509596b6c021` |

Raw logs, phone photos, proprietary files and boot images are not committed.
Local evidence is retained under `camera-diagnosis/features/kernel-acceptance/`,
including `results/`, `jpeg-decode.txt`, `laser22-stress.dmesg`,
`laser24-stress.dmesg`, `installed-state.txt` and `flash-log.txt`.

## Validation and limits

Publication checks passed `git diff --check` and XML parsing. The hardware
installer was run twice into a temporary checkout with identical results; all
installed camera source files matched the tested Android build tree byte-for-byte.

The full Image build and full HAL build passed. Final product rules were
regenerated with UHD enabled by default. The final Ninja build passed for
`libexynoscamera3_m86`, `camera.m86`, and
`out/target/product/m86/system/vendor/etc/media_profiles_V1_0.xml`.
An earlier target using `m86/vendor/` failed with "unknown target"; the correct
output for this system-as-root device is `m86/system/vendor/`.

```sh
source build/envsetup.sh
lunch lineage_m86-userdebug
m libexynoscamera3_m86 camera.m86 -j4
make -C kernel/meizu/m86 O="$PWD/out/target/product/m86/obj/KERNEL_OBJ" \
  ARCH=arm64 \
  CROSS_COMPILE="$PWD/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9/bin/aarch64-linux-android-" \
  HOSTCC=gcc -j4 Image
```

- Callback frame rates include capture stalls. They do not establish long-term
  thermal performance or per-frame latency bounds.
- UHD uses an approximately 8 MP sensor readout. A 5312x3984 JPEG during UHD
  does not imply native 21 MP detail. Full 4:3 sensor capture was tested at 24 fps.
- Current rear samples are dark. Exposure, focus accuracy and image quality need
  a well-lit physical target. Pixel decoding alone is not image-quality acceptance.
- A front sensor I2C initialization failure occurred once in this session.
  Rebooting restored the same HAL, and subsequent switching tests passed; its
  root cause was not established.
- PDAF still reports no valid map/reliability. Laser-assisted AF integration,
  positive face detection, HDR imaging, EIS, temporal denoising, RAW, high-speed
  recording, distortion correction and dynamic setfiles remain incomplete.
- DRC and PDAF diagnostic properties are left at zero. Torch was validated;
  single/automatic flash timing and near/far AF accuracy were not.
