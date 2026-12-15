# Mountain

A Windows 11-looking desktop OS built on Bazzite (Fedora Atomic, KDE Plasma 6, Wayland), made with BlueBuild.

## Install

**Installer ISO: not available yet.** It is on hold until the OS is done. For now, install Fedora Atomic or Bazzite first, then rebase as below.

What is still wrong or missing: [Problems and Bugs](PROBLEMS-AND-BUGS.md).

**From an existing Fedora Atomic / Bazzite install (rebase).**

```
rpm-ostree rebase ostree-unverified-registry:ghcr.io/borisalv-marinov/mountain:latest
systemctl reboot
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/borisalv-marinov/mountain:latest
systemctl reboot
```

The first rebase installs the signing keys and policy; the second switches to the signed image. With an NVIDIA GPU use `mountain-nvidia` instead of `mountain` in both commands.

## Verification

These images are signed with [Sigstore](https://www.sigstore.dev/)'s [cosign](https://github.com/sigstore/cosign). You can verify the signature by downloading the `cosign.pub` file from this repo and running the following command:

```bash
cosign verify --key cosign.pub ghcr.io/borisalv-marinov/mountain
```
