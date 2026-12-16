# systemd-boot and systemd-stub (ZERODAY build)

Our shim starts `\systemd-bootx64.efi` (its DEFAULT_LOADER). systemd-boot then starts our unified
kernel images, which are built on the systemd-stub in `linuxx64.efi.stub`. This directory holds
both binaries, the Dockerfile that builds them and the log of a build that reproduced them.

## Source

AlmaLinux's systemd source package, the one the appliance's systemd comes from:

- `systemd-257-33.el10.alma.2.src.rpm` from
  https://vault.almalinux.org/10.3/BaseOS/Source/Packages/systemd-257-33.el10.alma.2.src.rpm
- SHA256 `8da506d9ddcdaee7830a3bb8c378da358c179a8549bcf90ac6ff295576675f27`
- signed with the AlmaLinux OS 10 key (key ID `c2a1e572`); the Dockerfile checks the signature
  with `rpm -K` against `/etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux-10` from the base image.

The package holds the upstream systemd 257 tarball and 900 patches. The Dockerfile applies them
in the spec's order, each with `git apply --index` and a commit, as the spec's
`%autosetup -S git` does, then the one command the spec's `%prep` runs after it (`sed` on
`sysusers.d`). We add no patches of our own.

## Build options

Only the EFI targets are built, with every optional feature off:

```
meson setup build -Dauto_features=disabled -Dmode=release -Dtests=false -Dman=disabled \
    -Dhtml=disabled -Defi=true -Dbootloader=enabled -Dukify=disabled -Dsplit-bin=true \
    -Dversion-tag=257-33.el10.alma.2.zeroday -Dvcs-tag=false \
    -Dsbat-distro=zeroday -Dsbat-distro-generation=1 \
    -Dsbat-distro-summary='ZERODAY TECHNOLOGIES' -Dsbat-distro-pkgname=systemd \
    -Dsbat-distro-version=257-33.el10.alma.2.zeroday \
    -Dsbat-distro-url=mailto:security@zer0day.ro
meson compile -C build systemd-bootx64.efi linuxx64.efi.stub
```

The version tag and the SBAT options are the only settings that are ours. `-Dvcs-tag=false` keeps
the commit of the patched tree (`-g<hash>`) out of the version string, so the binaries report
`257-33.el10.alma.2.zeroday`. `SOURCE_DATE_EPOCH` is fixed to the source package's build time
(1788787935), which goes into the PE header and is the date of the patch commits.

The toolchain is AlmaLinux 10.3's own (gcc 14.4.1, binutils 2.41, meson 1.7.2,
python3-pyelftools 0.30), installed at fixed versions from the 10.3 repositories only, on the
`almalinux:10.3` image pinned by digest.

## Reproducing

From the repository root:

```
docker build --no-cache --progress=plain systemd-boot
```

The last step prints the SHA256 and the `.sbat` section of each built binary and fails unless
both match the committed files. `build.log` is the output of such a run. To get the built
binaries alone:

```
docker build --target artifacts --output out systemd-boot
```

## Binaries

Both are unsigned. We sign them with the ZERODAY vendor key in a separate step, in the key vault
that holds the key, so the hashes below are those of the binaries before signing.

| File | SHA256 | DllCharacteristics |
|---|---|---|
| `systemd-bootx64.efi` | `3e2856e13a6d72fbac0eba9bc85ced4636d5bbdd09a8c5a0945b7a047b97dd51` | `0x0160` |
| `linuxx64.efi.stub` | `bf881753d23730cffd54fb71b299340c26c9dbedd6e2da9bdf842ebc107c6a40` | `0x0160` |

`.sbat` of `systemd-bootx64.efi`:

```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-boot,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-boot.zeroday,1,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
```

`.sbat` of `linuxx64.efi.stub`:

```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-stub,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-stub.zeroday,1,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
```

DllCharacteristics `0x0160` is DYNAMIC_BASE, HIGH_ENTROPY_VA and NX_COMPAT. Both binaries are
built with `SOURCE_DATE_EPOCH` as their PE timestamp, and two builds from nothing
(`--no-cache`) gave the same hashes.
