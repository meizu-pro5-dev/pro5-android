# PT update1 source publication — 2026-09-11

This update follows the September 8 independent-vendor checkpoint. Use the
pinned Treble manifest, install the integration hardware, and run the existing
prepare-independent-vendor.py before lunch lineage_m86_vendor_experiment-userdebug
and m -j8 bacon. The hardware/ril upstream base is pinned by extend-project;
the device preparation step applies its hash-locked Radio patch idempotently.
No proprietary binaries, raw device logs or identifiers are published.

## Changes and validation

- Radio: real HIDL 1.4 callbacks with legacy SITRIL data-call forwarding and
  the m86 60-byte signal layout. The fake-modem fixture passed 109 checks on
  device and QEMU; QEMU rerun passed before publication. User confirmed RIL
  recovery on the GSI. Unsupported modem features return errors; emergency
  calls, SIM/data/call/IMS acceptance are not established by the fixture.
- Sensors: ALS/PS REALTIME timestamps are converted to BOOTTIME at the vendor
  boundary; host ASan/UBSan timestamp tests pass. Physical proximity problems
  on the affected handset persist across stock firmware and are not fixed.
- Camera: complete OTF S_FMT with REQBUFS(0), permitting repeated configuration
  on the existing kernel. Built library SHA256:
  c55e30e7acf469f19048b6597cbca487ab7b3ce3a73e062f2f0096ee3407d6ea.
  Recovery installation and subsequent zero-buffer transitions/configuration
  succeeded. No high-speed modes were enabled. JPEG delivery succeeds but
  CameraX disk processing can still stall; this remains unresolved.
- Kernel: same-thread-group procfs/ptrace access, CAPEX dm-verity options and
  skb_load_bytes socket-filter support. Kernel/full ROM builds passed; A14
  CAPEX integrity tests passed previously. Deliberate corruption-triggered
  reboot was not tested, and the separate socket-filter microprobe did not
  pass its full acceptance gate. The kernel remains permissive.
- TFA: retain complete firmware filename suffixes when relocating embedded
  paths. Speaker acceptance remains separate.

The complete default-codec PT build succeeded in 8m24s. ZIP CRC, partition
entries and extracted vendor Radio/camera/sensor hashes passed. New full ZIP
has not been flashed as a complete ROM. No c2inputsurface override is included,
as requested. GSI-specific runtime codec adjustments are not product defaults.

Artifact: lineage-20.0-20260909-UNOFFICIAL-m86-PT-update1.zip (905426093 bytes).
SHA256: b3a0197bd1347544503139d092e210243f03c94392a8a13c5ce3644ada41bfb0.
Current development handset has a 6 GiB system and 512 MiB custom/vendor;
this update does not repartition devices. Historical 2.5 GiB instructions
in the prior checkpoint are not the current handset layout.

Before publication the Radio patch passed clean-base git apply --check and
application; a second hash-based pass skipped the already-applied patch.
Full vendor preparation also passed twice. Known remaining issues include
4K frame stalls, unimplemented high-frame-rate modes, CameraX photo saving
and Aperture pause-after-stop exception handling.
