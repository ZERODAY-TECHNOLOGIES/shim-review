# systemd-boot and systemd-stub (ZERODAY build)

Our shim starts `\systemd-bootx64.efi` (its DEFAULT_LOADER). systemd-boot then starts our unified
kernel images, which are built on the systemd-stub in `linuxx64.efi.stub`. This directory holds
both binaries, the Dockerfile and the patch that build them, and the log of a build that
reproduced them.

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
`sysusers.d`). We add two patches of our own, both for the SBAT data only (below).

## SBAT entries

Our builds are derived from AlmaLinux's sources, so they carry AlmaLinux's SBAT entry as well as
ours: a revocation of either applies to them. systemd's meson accepts one `sbat-distro` only, so
the options below produce our entry and `sbat-almalinux.patch` adds AlmaLinux's. The patch
changes nothing but `src/fundamental/sbat.h`: it puts AlmaLinux's entry between the upstream
`systemd-boot`/`systemd-stub` line and ours. The entry is copied unchanged from AlmaLinux's own
binaries:

```
systemd-boot.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
systemd-stub.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
```

The check stage downloads `systemd-boot-unsigned-257-33.el10.alma.2.x86_64.rpm` from the 10.3
AppStream repository (SHA256
`cc6ada9bff3821d36652f625214a5249e2756d57a682dae94a8cb62a02728d68`, signature checked with
`rpm -K`) and fails unless the AlmaLinux entry in our binaries is the one in theirs.

## Room in the stub's SBAT section

ukify builds a unified kernel image on the stub and writes the image's merged SBAT data (the
stub's entries, the kernel's and the image's own `uki.zeroday` entry) into the stub's existing
`.sbat` section; it refuses when the data does not fit. With AlmaLinux's entry and ours the
stub's text is 360 bytes, in a 512-byte section, and the merged text is over 512 bytes.
`stub-sbat-padding.patch` backports the stub part of upstream systemd commit
`b4a1854397e4072f884dd23c5ec2da22bd2cf114` ("sd-boot: pad .sbat section to 1k bytes"): the stub's
`.sbat` text is followed by NUL bytes up to 1024 bytes. systemd-boot's `.sbat` is not padded, so
`systemd-bootx64.efi` is the same binary as before the patch.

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

The version tag and the SBAT options are the only settings that are ours, besides the patch. `-Dvcs-tag=false` keeps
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
both match the committed files and the AlmaLinux entry matches AlmaLinux's binaries. `build.log` is the output of such a run. To get the built
binaries alone:

```
docker build --target artifacts --output out systemd-boot
```

## Binaries

Both are unsigned. We sign them with the ZERODAY vendor key in a separate step, in the key vault
that holds the key, so the hashes below are those of the binaries before signing.

| File | SHA256 | DllCharacteristics |
|---|---|---|
| `systemd-bootx64.efi` | `59f7ce50fd23d44f94c2e488931df03363325cadb6ba6ccf506e6b9d36c5422d` | `0x0160` |
| `linuxx64.efi.stub` | `6552f64c3227bc66b4d5252a6dc8cd6455f0df0ad66de7d034e7de602032051c` | `0x0160` |

`.sbat` of `systemd-bootx64.efi`:

```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-boot,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-boot.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
systemd-boot.zeroday,1,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
```

`.sbat` of `linuxx64.efi.stub` (the text, then NUL bytes up to 1024 bytes):

```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-stub,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-stub.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
systemd-stub.zeroday,1,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
```

DllCharacteristics `0x0160` is DYNAMIC_BASE, HIGH_ENTROPY_VA and NX_COMPAT. Both binaries are
built with `SOURCE_DATE_EPOCH` as their PE timestamp, and two builds from nothing
(`--no-cache`) gave the same hashes.
