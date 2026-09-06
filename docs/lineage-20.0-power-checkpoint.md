# m86 power and preopt checkpoint — 2026-09-06

Source checkpoint for the successful `m86.20260906.a571500` full bacon build.
It includes the existing local power, preopt, incremental-package and NV12M
metadata changes. This is build validation, not device performance certification.

## Included changes

- Device: A57 `hispeed_freq=1500000` and
  `above_hispeed_delay="59000 1200000:59000 1500000:59000 1800000:19000"`.
  A53 and `target_loads` settings are unchanged. These are governor thresholds,
  not a maximum-frequency cap or a mandatory step-by-step frequency ladder.
- Power HAL: remove A57/GPU timed interaction boosts and the GPU worker; let
  March choose big-core count without a forced minimum. Keep bounded A53/HMP
  pulses, the expensive-rendering floor and low-power/sustained GPU ceiling.
  Filter screen-off interaction hints and retry failed profile writes when the
  mode is requested again. No new HAL-owned cancellation interface is added.
- Device build: enable application dexpreopt with the `speed` compiler filter.
- Incremental tooling: allow only the exact m86 Power HAL executable in addition
  to the existing library paths, with executable mode and SELinux labeling.
- Kernel: fix interactive microsecond/jiffy comparisons, default automatic
  parameter switching to off, and prevent shorter legacy pulses from truncating
  longer ones. Reconcile March cluster/total limits and validate profile indices.
  Keep GPU MIF floor requests within their own ceiling and release stale caps.
- OpenMAX: do not treat ordinary NV12M chroma as private metadata; guard the
  optional CSC metadata callback. Publish this as patch 0006 in the existing
  upstream-based queue, not as a push to the third-party OpenMAX repository.

## Validation and artifact

- `m bacon -j4`: success, 10m55s; kernel jobs 4, ART boot-image jobs 1.
- ZIP CRC and OTA incremental-version metadata checks passed.
- The generated ext4 system image contains the exact A57 settings above and
  `ro.build.version.incremental=m86.20260906.a571500`.
- Existing six-test codec suite and eight-test NV12M suite passed; changed
  incremental shell script passed `bash -n`.
- OpenMAX's six-patch queue replayed twice from its pinned upstream base and
  matched the locked tree. The platform installer accepted all current locked
  trees twice. Committed device/kernel/OpenMAX trees match the build snapshots.

Local OTA: `lineage_m86-ota-m86.20260906.a571500.zip`, 899855737 bytes.
SHA-256: `4345175c21d7ba79e817b2b86935af4be19a62de175e4f594eb1b48d2070e5b0`.

Revision and tree IDs are in `locks/lineage-20.0-revisions.tsv`. Raw logs and
artifacts remain local under `/root/work/pro5-a57-1500-bacon-vVihxJ` and the
Android output directory. No firmware, proprietary binary or flashable artifact
is committed. No device flashing or runtime validation was performed; frame
times, thermals, battery life and hardware-decoder behavior still need testing.
