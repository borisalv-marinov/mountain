# Gaming stack on the image: what is there, what is not, what stays untested

Source: `tests/test-gaming-stack.sh` (run it on any installed system: `bash tests/test-gaming-stack.sh`), first CI run vm-test 49675818244
(image `mountain`, base Bazzite `stable-45.20261207`, Plasma 6.8.4, kernel 7.3.6-ogc4.1). Rule from the plan: do not rebuild what Bazzite
ships; for each missing piece decide *add* or *document*.

| Piece | Result in the VM | Decision |
|---|---|---|
| `steam`, `gamescope`, `mangohud` | present | nothing to do (Bazzite ships them) |
| `gamemoderun` | **absent** | **Document, do not add.** Bazzite removes the `gamemode` package on purpose (`build_files/bazzite/08-install-steam-lutris.sh`; `tests/check-image.sh` already says so). Mountain's own `mountain-gamemode.service` does Game Mode. Record only whether Steam launches through a wrapper on the burner PC (plan Task 7: no `gamemoded` wrapper, YAGNI). The test row is INFO, not FAIL. |
| `steam-devices` udev rules | present | nothing to do |
| `vulkaninfo --summary` | runs | nothing to do (VM: software/virtual Vulkan; says nothing about the RX 570) |
| `vainfo` | fails in the VM (virtual GPU, no VA-API driver) | **UNTESTED in the VM**; must be read on the burner PC (RX 570 should show a `radeonsi` VA-API driver). The first run called this FAIL because a VM has a render node (virtio-gpu); the test now treats a virtual GPU as "cannot judge". |
| `ffmpeg` decoders `libdav1d`, `h264` | both present | nothing to do |
| Heroic Flatpak | installed | nothing to do |
| `scx_loader.service` | active | nothing to do (the sched_ext scheduler loads in the VM kernel too) |
| `mountain-gamemode.service` (user) | active in the session | nothing to do |
| `nvidia-smi` | not on the `mountain` image (correct) | the NVIDIA image is **not tested yet**: its row needs `--flavor mountain-nvidia`, run on the `mountain-nvidia` VM |
| Split-lock behaviour | `cmdline` has no `split_lock_detect=`; `kernel.split_lock_mitigate=0` | **Record only, no kernel argument added** (plan). Meaning of 0: the kernel does not slow down programs that cause split locks (good for old games under Wine/Proton; bad only for latency on a shared server). Re-read it on the burner PC. |

## Not verified here
- Anything that needs the real GPU: hardware video decode (VA-API), real Vulkan device name and driver, MangoHud overlay, gamescope session, Steam launching a game, Wine/Proton (`reaper`), controller input beyond the udev rule.
- The `mountain-nvidia` image (all rows).
- Whether `scx_loader` really improves frame times: only active/inactive is checked; the burner kit (docs/BURNER-DAY.md, plan Task 9) measures it.
