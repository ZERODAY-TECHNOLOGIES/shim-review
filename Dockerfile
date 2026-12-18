# Reproduces the ZERODAY shim 16.1 build (x86_64).
#
#   docker build --no-cache --progress=plain .
#
# It prints the SHA256 of the built and of the committed shimx64.efi, mmx64.efi and fbx64.efi and
# fails if any of them differ.
# The built binaries alone: docker build --target artifacts --output out .
#
# Source: the shim 16.1 release tarball, checked against the SHA256 and SHA512 sums in
# README.md and against Peter Jones's release signature (pjones.asc in this repository).
# No patches. Toolchain: AlmaLinux 10.3 packages at fixed versions.

FROM almalinux:10.3@sha256:ccf217024b3d5e268cc208d1edb384a1edee6359370cf6ea1ecbc42254e57375 AS build

# Only the AlmaLinux 10.3 repositories, so the versions below stay installable after 10.4
# is released (10.3 then moves to vault.almalinux.org).
RUN rm -f /etc/yum.repos.d/*.repo \
 && for r in BaseOS AppStream; do \
      printf '[alma-10.3-%s]\nname=AlmaLinux 10.3 %s\nbaseurl=https://repo.almalinux.org/almalinux/10.3/%s/x86_64/os/,https://vault.almalinux.org/10.3/%s/x86_64/os/\ngpgcheck=1\ngpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux-10\n' \
        "$r" "$r" "$r" "$r" > "/etc/yum.repos.d/alma-10.3-$r.repo"; \
    done \
 && dnf -y install --setopt=install_weak_deps=False \
      gcc-14.4.1-5.el10_3.alma.3 \
      cpp-14.4.1-5.el10_3.alma.3 \
      libgcc-14.4.1-5.el10_3.alma.3 \
      binutils-2.41-66.el10_3.alma.1 \
      glibc-devel-2.39-147.el10_3.alma.1 \
      kernel-headers-6.12.0-264.25.1.el10_3 \
      make-4.4.1-9.el10 \
      elfutils-libelf-devel-0.195-1.el10 \
      dos2unix-7.5.2-3.el10 \
      bzip2-1.0.8-25.el10 \
      gnupg2-2.4.5-5.el10 \
 && dnf clean all \
 && rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > /build-env.txt \
 && grep -E '^(gcc|binutils|make|glibc-devel|elfutils-libelf-devel)-[0-9]' /build-env.txt

WORKDIR /build
ADD https://github.com/rhboot/shim/releases/download/16.1/shim-16.1.tar.bz2 /build/
ADD https://github.com/rhboot/shim/releases/download/16.1/shim-16.1.tar.bz2.asc /build/
RUN echo '46319cd228d8f2c06c744241c0f342412329a7c630436fce7f82cf6936b1d603  shim-16.1.tar.bz2' | sha256sum -c - \
 && echo 'ca5f80e82f3b80b622028f03ef23105c98ee1b6a25f52a59c823080a3202dd4b9962266489296e99f955eb92e36ce13e0b1d57f688350006bba45f2718f159fb  shim-16.1.tar.bz2' | sha512sum -c -

COPY . /shim-review

RUN export GNUPGHOME="$(mktemp -d)" \
 && gpg --batch --quiet --import /shim-review/pjones.asc \
 && gpg --batch --status-fd 1 --verify shim-16.1.tar.bz2.asc shim-16.1.tar.bz2 \
      | grep 'VALIDSIG 02093E0D19DDE0F7DFFBB53C1FD3F540256A1372 ' \
 && rm -rf "$GNUPGHOME"

RUN test -s /shim-review/zeroday-sb-ca-2026.der \
      || { echo 'zeroday-sb-ca-2026.der is missing'; exit 1; } \
 && tar -xjf shim-16.1.tar.bz2 \
 && cp /shim-review/data/sbat.zeroday.csv shim-16.1/data/

# SOURCE_DATE_EPOCH is the 16.1 release date. DEFAULT_LOADER gets four backslashes here, the
# same escaping as shim's own default (\\\\grub$(ARCH_SUFFIX).efi in Make.defaults).
# POST_PROCESS_PE_FLAGS=-n sets NX_COMPAT.
RUN cd shim-16.1 \
 && SOURCE_DATE_EPOCH=1755116379 make -j2 ARCH=x86_64 \
      VENDOR_CERT_FILE=/shim-review/zeroday-sb-ca-2026.der \
      DEFAULT_LOADER='\\\\systemd-bootx64.efi' \
      ENABLE_CODESIGN_EKU=1 \
      POST_PROCESS_PE_FLAGS=-n \
      shimx64.efi mmx64.efi fbx64.efi

FROM scratch AS artifacts
COPY --from=build /build/shim-16.1/shimx64.efi /build/shim-16.1/mmx64.efi /build/shim-16.1/fbx64.efi /

FROM build AS check
# objcopy writes the .sbat section to a separate file: without an output file it would
# rewrite shimx64.efi in place.
RUN cd shim-16.1 \
 && echo '--- built' \
 && sha256sum shimx64.efi mmx64.efi fbx64.efi \
 && echo '--- committed' \
 && sha256sum /shim-review/shimx64.efi /shim-review/mmx64.efi /shim-review/fbx64.efi \
 && echo '--- vendor certificate' \
 && sha256sum /shim-review/zeroday-sb-ca-2026.der \
 && echo '--- .sbat of the built shimx64.efi' \
 && objcopy -O binary --only-section=.sbat shimx64.efi /tmp/sbat.txt \
 && tr -d '\000' < /tmp/sbat.txt \
 && objdump -p shimx64.efi | grep DllCharacteristics \
 && rc=0 \
 && for f in shimx64.efi mmx64.efi fbx64.efi; do \
      if [ "$(sha256sum < "$f")" = "$(sha256sum < "/shim-review/$f")" ]; then \
        echo "$f: the build matches the committed binary"; \
      else \
        echo "$f: the build DIFFERS from the committed binary"; rc=1; \
      fi; \
    done \
 && exit "$rc"
