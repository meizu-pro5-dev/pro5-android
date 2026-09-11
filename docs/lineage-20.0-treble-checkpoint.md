# LineageOS 20 independent vendor checkpoint — 2026-09-08

## Scope and source ownership

The five Meizu PRO 5 repositories publish this checkpoint on
`lineage-20.0-treble`. The device tree owns the experimental product, VINTF,
init/fstab/policy, GPS sensor adapter, path adapter, blob preparation and
packaging audits. The integration repository owns `hardware/meizu/m86`,
including vendor camera metadata, audio, gralloc and radio modules. Exynos
owns the native camera header guards. The vendor repository owns generated
makefile recipes; proprietary inputs are deliberately not published.
The kernel owns vendor firmware paths, derived defconfigs and native/compat
renameat2 support for flags=0 only (nonzero flags return EINVAL).

NXP NFC is an AOSP dependency, not a Meizu GitHub remote. Its completed
config-gated discovery correction is shipped as the device-owned,
hash-locked patch in `independent/source-patches.json`; preparation applies
it idempotently. No unrelated upstream branch is changed.

## Build

Start from the existing LineageOS 20 platform setup described in
`lineage-20.0-bringup.md`; these repositories do not replace its prerequisites.
Use `manifests/lineage-20.0-treble-m86.xml` as the m86 local manifest.
Install the integration repository hardware with
`tools/install-lineage-20.0-hardware.sh /path/to/android`, then in Android:

```sh
python3 device/meizu/m86/tools/prepare-independent-vendor.py "$PWD"
source build/envsetup.sh
lunch lineage_m86_vendor_experiment-userdebug
m -j8 systemimage vendorimage bootimage
python3 device/meizu/m86/tools/audit-independent-vendor.py out/target/product/m86
```

Use lawfully obtained original blobs matching `independent/blobs.lock.json`.
The Exynos branch already contains its native camera vendor header changes;
do not reapply the historical integration patch to that branch.
The stock custom partition is the 512 MiB vendor filesystem. System remains
2.5 GiB, cache is retained and GPT has not been modified. No partition
expansion or boot-animation modification is included.

## Tested A13 baseline

TrebleDroid ci-20230131 arm64-ab-vanilla reached boot completion in 27 seconds
on the 32 GB PRO 5, including a second boot with NFC enabled. Vendor namespace
isolation and VNDK 33 were checked. GPS/RIL/cbd/camera process maps did not
load the removed libgui/libcamera_client/libsensor private dependencies.
Front/rear camera previews, sensor events, Wi-Fi toggling/scanning, NFC
service/discovery stability, thermal and ClearKey service startup passed.
GNSS fixes, calls, end-to-end audio, photo/video capture, physical NFC tags,
HCE, Wi-Fi internet and Bluetooth peripherals were not accepted by these tests.
The kernel remains permissive; this is not Treble certification.

- Vendor v4 raw SHA-256: `0065dda1c85e36064b0a234b29d826b4d7c73c5978170ce7b21f8c0bda91adcf`.
- A13 test system SHA-256: `b272f4e409788a0ade7ce55885b09979cef0927ade7ff0ebbf40d98874730092`.
- Paired A13 boot SHA-256: `deb88b63aefaaa3c239efeac5ceb2734acdcfa6d914b7a376740fbf1845102b0`.

## A14 partial boot and remaining blocker

Test release: https://github.com/TrebleDroid/treble_experimentations/releases/tag/ci-20240508

The original arm64-ab-vanilla image (SHA-256
`0c3276a30b0a45b9b87eb629d50d90fb1dafbbb8e556f0b5dd60dcc4ef22d42d`)
failed APEX-dependent BoringSSL startup on this kernel. The host experiment
grew ext4 to 2684350464 bytes, unshared ext4 blocks, replaced all 20 CAPEX
files with their byte-identical signed embedded `original_apex` payloads,
and preserved root ownership, 0644 mode and system_file SELinux labels.
All payload hashes and final filesystem checks passed. No APEX was flattened;
`ro.apex.updatable` stayed enabled. This is a separate external GSI preparation
experiment, not a vendor source change or a redistributed system image.
Fixed image SHA-256:
`782ebc472679ed16df4600c15b57332c9672de15ffcb303275208991f094ca63`.
Both 32-bit and 64-bit BoringSSL self-tests then exited successfully.

The subsequent derive_classpath failure was traced to renameat2(flags=0)
returning ENOSYS. The kernel backport built successfully, passed native and
compat rename/replace/error probes, and produced the 3834-byte classpath file
on-device. Zygote and system_server started. Nonzero rename flags are explicitly
unsupported. Tested boot SHA-256:
`b7d8fec17a7924ace5a2b59349169fd6e02b74eaeecb1c3f47e55841eab451ad`.
This boot retains the previously tested ramdisk byte-for-byte.

A14 still does NOT reach sys.boot_completed=1. Actual RenderThread tracing
shows gralloc.m86.so opens successfully, then /proc/self/fd resolution returns
ENOENT. A non-leader thread with dumpable=0 encounters the old kernel's
ptrace check under hidepid=2. Upstream correction
73af963f9f3036dffed55c3a2898598186db1045 is the next repair target; it is
NOT applied, built or tested in this checkpoint. Bluetooth also has a
separate A14 crash requiring follow-up. Chinese ROM GSIs remain unvalidated.

## Validation before publication

Existing system/vendor builds and the later boot build passed. Preparation
was rerun twice successfully; existing hardware sources match the installed
build copy. Offline packaging gates all pass; the host NFC discovery test
passes. Git whitespace checks and Python/XML syntax checks pass.
Raw logs, device identifiers, partition dumps, firmware and credentials are
kept out of the published repositories.

## Subsequent update

See [PT update1](lineage-20.0-pt-update1.md) for the current pinned fixes,
validation limits and current development partition layout.
