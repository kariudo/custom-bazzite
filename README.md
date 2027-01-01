# custom-bazzite

[![Build container image](https://github.com/kariudo/custom-bazzite/actions/workflows/build.yml/badge.svg?branch=master)](https://github.com/kariudo/custom-bazzite/actions/workflows/build.yml)

A personal [bootc](https://github.com/bootc-dev/bootc) image: [Bazzite DX](https://github.com/ublue-os/bazzite-dx) with GNOME, plus the packages and repositories listed below.

- **Image:** `ghcr.io/kariudo/custom-bazzite:latest`
- **Base:** `ghcr.io/ublue-os/bazzite-dx-gnome:stable`
- **Testing image:** `ghcr.io/kariudo/custom-bazzite:testing`, the same additions on the `testing` base
- **Built from:** the [Universal Blue image template](https://github.com/ublue-os/image-template)

# What's Added

Everything here is on top of what the base image already ships.

## Packages

| Group | Packages |
| --- | --- |
| Xfce components | `xfce4-panel`, `xfce4-session`, `xfce4-settings`, `xfce4-terminal`, `xfdesktop`, `xfwm4` |
| VNC and X11 support | `tigervnc-server`, `tigervnc-server-minimal`, `dbus-x11`, `xorg-x11-xauth`, `xdpyinfo`, `xsetroot` |
| Fonts | `dejavu-sans-fonts` |
| Tools | `ghostty`, `gh`, `iwd` |
| Libraries | `libayatana-appindicator-gtk3`, `libgda`, `libgda-sqlite`, `mpv-libs` |
| Music | [limusic](https://github.com/SimoHypers/limusic), the latest GitHub release at build time |

## Repositories

These repo files are copied from [`system_files/etc/yum.repos.d`](./system_files/etc/yum.repos.d):

| Repository | State in the image |
| --- | --- |
| Visual Studio Code | Enabled |
| Docker CE (stable) | Enabled |
| NodeSource (Node.js and N\|Solid) | Enabled |
| Tailscale (stable) | Enabled |
| Terra | Enabled |
| negativo17 Fedora Multimedia | Disabled |

The `che/nerd-fonts`, `scottames/ghostty` and `ycollet/audinux` COPRs are enabled during the build and disabled again before it finishes.

## Services

`podman.socket` is enabled.

# Using the Image

From a system already running a bootc image, such as Bazzite:

```bash
sudo bootc switch ghcr.io/kariudo/custom-bazzite:latest
```

Then reboot. To go back to the previous deployment, run `sudo bootc rollback` and reboot again.

> [!NOTE]
> Packages layered with `rpm-ostree` can stop bootc from managing the system. Check `rpm-ostree status` first, and remove any layers this image already includes.

## Tags

| Tag | Points to |
| --- | --- |
| `latest` | The newest build on the `stable` base |
| `testing` | The newest build on the `testing` base |
| `latest-YYYYMMDD`, `YYYYMMDD` | The newest `latest` build from that date |
| `latest-<commit>`, `YYYYMMDD-<commit>` | A `latest` build of a specific commit |
| `testing-YYYYMMDD`, `testing-<commit>` | The same for `testing` builds |

## Verifying the Signature

Images are signed with [cosign](https://docs.sigstore.dev/cosign/). The image includes its own public key and a policy requiring a valid signature, so once you are running it, you can turn on verified updates:

```bash
sudo bootc switch --enforce-container-sigpolicy ghcr.io/kariudo/custom-bazzite:latest
```

To check an image by hand, from a clone of this repository:

```bash
cosign verify --key cosign.pub ghcr.io/kariudo/custom-bazzite:latest
```

# How It's Built

[`build.yml`](./.github/workflows/build.yml) builds, rechunks, publishes and signs both images on every push to `master` and daily at 10:05 UTC. Pushes that only change the README are skipped. Pull requests are built but not published.

| File | Purpose |
| --- | --- |
| [`Containerfile`](./Containerfile) | Sets the base image and runs the build script |
| [`build_files/build.sh`](./build_files/build.sh) | Installs packages and enables services |
| [`system_files/`](./system_files) | Files copied to `/` in the image |
| [`image-template.env`](./image-template.env) | Image name, description and default tag |
| [`cosign.pub`](./cosign.pub) | Public key for verifying the image |

Signing uses the `COSIGN_PRIVATE_KEY` Actions secret. It must be in cosign's own key format with an empty password. To convert an existing PEM key:

```bash
COSIGN_PASSWORD="" cosign import-key-pair --key <key.pem> --output-key-prefix cosign
gh secret set COSIGN_PRIVATE_KEY < cosign.key
```

Never commit `cosign.key`. If the key pair changes, commit the new `cosign.pub`.

# Justfile Documentation

The `Justfile` contains various commands and configurations for building and managing container images and virtual machine images using Podman and other utilities. It is also used inside Github Actions.

## Required Utilities

Container build:
- [just](https://just.systems/man/en/introduction.html)
- [podman](https://docs.podman.io/en/latest)
- [jq](https://jqlang.org)

These are usually preinstalled on Universal Blue's Bootc Images.

Linting:
- shfmt
- shellcheck

## Environment Variables

These are all sourced from the `image-template.env` file.

- `image_name`: The name of the image (default: "custom-bazzite").
- `default_tag`: The default tag for the image (default: "latest").
- `bib_image`: The Bootc Image Builder (BIB) image (default: "quay.io/centos-bootc/bootc-image-builder:latest").

## Building The Image

All these recipes will work (with default values) without supplying any arguments to them, e.g. `just build`

### `just build`

Builds a container image using Podman.

```bash
just build $target_image $tag
```

Arguments:
- `$target_image`: The tag you want to apply to the image (default: `$image_name`).
- `$tag`: The tag for the image (default: `$default_tag`).

### Rechunking
We can flatten the layers of container images to make sure there isn't a single huge layer when your image gets published.
This does not make your image faster to download, just provides better resumability.

#### `just rechunk`
Rechunks the existing Image with [chunkah](https://github.com/coreos/chunkah).

```bash
just rechunk $target_image $tag
```

#### `just ostree-rechunk` (legacy)
Rechunks the existing Image with [rpm-ostree](https://coreos.github.io/rpm-ostree/build-chunked-oci/)

```bash
just ostree-rechunk $target_image $tag
```

### Switching to the locally built image for testing

The image has to be in the containers-storage owned by root, to be able to rebase to it, see the `_rootful_load_image` recipe.

`sudo just build` and `sudo just rechunk` builds directly as root and allows you to skip the transfer to the root containers-storage.

You can rebase to all the images that are in your containers-storage:

```
sudo podman image list --filter=label=containers.bootc=1
```

See [man bootc switch](https://bootc.dev/bootc/man/bootc-switch.8.html) for more info.

```
sudo bootc switch --transport containers-storage localhost/custom-bazzite:latest
```

and reboot your system!

## Building and Running Virtual Machines and ISOs

The below commands all build QCOW2 images. To produce or use a different type of image, substitute in the command with that type in the place of `qcow2`. The available types are `qcow2`, `iso`, and `raw`.

### `just build-qcow2`

Builds a QCOW2 virtual machine image.

```bash
just build-qcow2 $target_image $tag
```

### `just rebuild-qcow2`

Rebuilds a QCOW2 virtual machine image.

```bash
just rebuild-vm $target_image $tag
```

### `just run-vm-qcow2`

Runs a virtual machine from a QCOW2 image.

```bash
just run-vm-qcow2 $target_image $tag
```

### `just spawn-vm`

Runs a virtual machine using systemd-vmspawn.

```bash
just spawn-vm rebuild="0" type="qcow2" ram="6G"
```

## File Management

### `just check`

Checks the syntax of all `.just` files and the `Justfile`.

### `just fix`

Fixes the syntax of all `.just` files and the `Justfile`.

### `just clean`

Cleans the repository by removing build artifacts.

### `just lint`

Runs shell check on all Bash scripts.

### `just format`

Runs shfmt on all Bash scripts.
