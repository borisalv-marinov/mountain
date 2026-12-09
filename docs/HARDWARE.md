# Hardware support (Phase 5, 2026-12-09)

Goal 5 was: standard Linux kernel, linux-firmware and Mesa, no drivers of our own, software video decode as a fallback.
This page says what the image really does, what was checked, and what is still unverified.

## What Mountain inherits from Bazzite (checked in the Bazzite sources on GitHub, `build_files/bazzite/`, 2026-12-09)
| Part | What Bazzite does | Consequence for goal 5 |
|------|-------------------|------------------------|
| Kernel | **Not Fedora's stock kernel.** It removes `kernel-core/modules/...` and installs the ublue `ogc` kernel RPMs (a gaming/handheld-patched kernel) from the `akmods` images, plus prebuilt out-of-tree modules (`akmods-extra`; NVIDIA from `akmods-nvidia`) | Mountain writes no drivers, but the kernel is Bazzite's, not "standard". Switching to Fedora's kernel would drop handheld and controller support and would have to be maintained against a moving target. **Decision (assumption, owner may overrule): keep Bazzite's kernel.** |
| Firmware | Installs extra non-free firmware blobs from its own tree on top of `linux-firmware` (`02-install-nonfree-firmware-blobs.sh`) | Good for hardware coverage; Mountain adds nothing. |
| Mesa | Patched Mesa from the **Terra** repo (`terra-mesa`, repo priority 1); Fedora's `mesa-*` is excluded; `mesa-va-drivers` is removed because it conflicts with Terra's Mesa | Mountain must not install Fedora `mesa-*` (it is excluded anyway). Hardware video decode on AMD/Intel depends on what Terra's Mesa ships: **verify, see the script below.** |
| Codecs | Installs `openh264` (x86_64 and i686). Whether `ffmpeg` with `libdav1d` is in the image was **not found in the build scripts**; it may come from a package list or Flatpak runtimes | Unverified. Run `tests/vm/hardware-decode.sh` in the built image. |
| NVIDIA | Separate image (`mountain-nvidia`, from `bazzite-nvidia`), driver from `akmods-nvidia` | Not testable in CI (no GPU). Same support as Bazzite's NVIDIA image. |

## Software decode fallback
Players: Haruna (mpv). mpv falls back to software decoding by itself when hardware decode fails if `hwdec=auto-safe` is used. Check, do not assume:
`tests/vm/hardware-decode.sh` prints PASS/FAIL for each of: an AV1 decoder (`libdav1d`) in the system ffmpeg, an H.264 decoder, `mpv` or Haruna present, and, with no GPU in the VM, that mpv plays a 1-second test clip with `--hwdec=no`.
If AV1 software decode is missing, the fix is a package, not code: add the codec package to `recipes/common.yml` `dnf` (the build then proves it installs).

## Supported hardware list
Mountain supports what Bazzite supports (x86_64, UEFI; Secure Boot works with Bazzite's signed shim and MOK enrolment of its akmods key). Mountain-specific tested set so far: **QEMU/KVM only** (CI). Real hardware is the owner's single PC. A list of tested machines does not exist yet; add rows to the table below when a machine has booted the ISO and passed `tests/vm/hardware-decode.sh` natively.

| Machine | GPU | Boots | Video decode (HW / SW) | Notes |
|---------|-----|-------|------------------------|-------|
| QEMU/KVM, virtio-gpu, UEFI (CI) | virtio | yes (vm-test) | SW only | CI target |
| Owner's PC | iGPU | not recorded | not recorded | owner to fill in |

## VM test checklist (QEMU, never the real disk)
1. UEFI boot of the ISO, unattended install (exists: `iso.yml`). 2. First boot reaches the lock screen and signs in (exists: `vm-test.yml`). 3. `tests/vm/hardware-decode.sh` PASS. 4. BIOS-only and no-GPU (`-vga none`, software rendering) boot: not covered yet, add to `vm-test.yml` before claiming "runs on as many machines as possible". 5. Low-RAM boot (2 GB, 4 GB): idle RAM is measured by `tests/perf/baseline.sh`.
