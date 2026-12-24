# Reproduces the ZERODAY build of systemd-boot and systemd-stub (x86_64), the binaries our shim
# loads (systemd-bootx64.efi) and the stub our unified kernel images are built with
# (linuxx64.efi.stub).
#
#   docker build --no-cache --progress=plain systemd-boot
#
# It prints the SHA256 of the built and of the committed binaries and fails if they differ.
# The built binaries alone: docker build --target artifacts --output out systemd-boot
#
# Source: AlmaLinux's systemd-257-33.el10.alma.2.src.rpm from the AlmaLinux 10.3 source
# repository, checked by SHA256 and by its AlmaLinux signature. Its 900 patches are applied in
# the spec's order, as the spec's %autosetup -S git applies them. The only ZERODAY changes are
# the meson options for the version tag and our SBAT entries, sbat-almalinux.patch, which
# keeps AlmaLinux's SBAT entry next to ours, stub-sbat-padding.patch, upstream systemd's
# padding of the stub's .sbat section to 1024 bytes (room for the unified kernel image's SBAT
# entries), stub-no-smbios-cmdline.patch, which makes the stub ignore the SMBIOS string
# io.systemd.stub.kernel-cmdline-extra when Secure Boot is enabled,
# stub-sbat-generation.patch, which raises the stub's own SBAT generation for that fix, and
# stub-baseline-x86-64.patch, which keeps libgcc's popcnt out of the stub. The check stage compares
# the AlmaLinux entry with AlmaLinux's own systemd-boot-unsigned binaries, and fails if a binary
# holds an instruction that baseline x86-64 does not have.
# Toolchain: AlmaLinux 10.3 packages at fixed versions.

FROM almalinux:10.3@sha256:ccf217024b3d5e268cc208d1edb384a1edee6359370cf6ea1ecbc42254e57375 AS build

# Only the AlmaLinux 10.3 repositories, so the versions below stay installable after 10.4
# is released (10.3 then moves to vault.almalinux.org). meson, ninja-build and
# python3-pyelftools are in CRB.
RUN rm -f /etc/yum.repos.d/*.repo \
 && for r in BaseOS AppStream CRB; do \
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
      python3-3.12.16-3.el10_3 \
      python3-libs-3.12.16-3.el10_3 \
      python3-jinja2-3.1.6-1.el10_0 \
      python3-pyelftools-0.30-7.el10 \
      meson-1.7.2-1.el10.alma.1 \
      ninja-build-1.11.1-9.el10 \
      gperf-3.1-21.el10 \
      pkgconf-pkg-config-2.1.0-3.el10 \
      libcap-devel-2.69-7.el10_2.1 \
      libmount-devel-2.40.2-24.el10_3.24 \
      libxcrypt-devel-4.4.36-10.el10 \
      git-core-2.52.1-1.el10_3 \
      cpio-2.15-3.el10 \
      diffutils-3.10-8.el10 \
 && dnf clean all \
 && rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort > /build-env.txt \
 && grep -E '^(gcc|binutils|glibc-devel|python3|python3-pyelftools|meson|ninja-build|rpm)-[0-9]' /build-env.txt

# SOURCE_DATE_EPOCH is the SRPM's build time (rpm -qp --qf '%{BUILDTIME}'): elf2efi writes it
# into the PE header, and the patch commits below carry it as their date.
ENV SOURCE_DATE_EPOCH=1788787935

WORKDIR /build
RUN curl -fsSLO https://vault.almalinux.org/10.3/BaseOS/Source/Packages/systemd-257-33.el10.alma.2.src.rpm \
 && echo '8da506d9ddcdaee7830a3bb8c378da358c179a8549bcf90ac6ff295576675f27  systemd-257-33.el10.alma.2.src.rpm' | sha256sum -c - \
 && rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux-10 \
 && rpm -Kv systemd-257-33.el10.alma.2.src.rpm \
 && rpm -K systemd-257-33.el10.alma.2.src.rpm > /tmp/rpm.status \
 && grep -q ': digests signatures OK$' /tmp/rpm.status \
 && test "$(rpm -qp --qf '%{BUILDTIME}' systemd-257-33.el10.alma.2.src.rpm)" = "$SOURCE_DATE_EPOCH"

# The SRPM's patches in the spec's order, each applied with git apply --index and committed,
# as %autosetup -S git does, then the spec's own %prep step that follows %autosetup.
RUN mkdir srpm && cd srpm \
 && rpm2cpio ../systemd-257-33.el10.alma.2.src.rpm | cpio -idm --quiet \
 && cd .. && tar -xzf srpm/systemd-257.tar.gz \
 && cd systemd-257 \
 && export GIT_AUTHOR_DATE="@$SOURCE_DATE_EPOCH" GIT_COMMITTER_DATE="@$SOURCE_DATE_EPOCH" \
 && git init -q && git config user.name build && git config user.email build@localhost \
 && git add -A && git commit -q -m 'systemd 257 (upstream tarball)' \
 && n=0 \
 && for p in $(awk '/^Patch[0-9]+:/ {print $2}' ../srpm/systemd.spec); do \
      git apply --index -p1 "../srpm/$p" && git commit -q -m "$p" || exit 1; \
      n=$((n + 1)); \
    done \
 && echo "applied $n patches from the spec" \
 && test "$n" = 900 \
 && sed -r -i 's/^u!/u/' sysusers.d/*.conf* \
 && git log -1 --format='last patch: %s'

# systemd's meson takes one sbat-distro only: this patch adds AlmaLinux's entry to the .sbat
# text in src/fundamental/sbat.h, before ours. git update-index --refresh before each of our patches:
# podman rewrites the files' metadata between layers, and git apply --index would then find every
# file changed against the index.
COPY sbat-almalinux.patch /build/
RUN cd systemd-257 \
 && export GIT_AUTHOR_DATE="@$SOURCE_DATE_EPOCH" GIT_COMMITTER_DATE="@$SOURCE_DATE_EPOCH" \
 && git update-index -q --refresh \
 && git apply --index -p1 ../sbat-almalinux.patch \
 && git commit -q -m sbat-almalinux.patch \
 && git show --stat --format='applied %s' HEAD

# ukify writes the unified kernel image's merged SBAT data into the stub's .sbat section: this
# patch (upstream systemd's padding of the stub's .sbat, backported) gives that section room.
COPY stub-sbat-padding.patch /build/
RUN cd systemd-257 \
 && export GIT_AUTHOR_DATE="@$SOURCE_DATE_EPOCH" GIT_COMMITTER_DATE="@$SOURCE_DATE_EPOCH" \
 && git update-index -q --refresh \
 && git apply --index -p1 ../stub-sbat-padding.patch \
 && git commit -q -m stub-sbat-padding.patch \
 && git show --stat --format='applied %s' HEAD

# The stub appends the SMBIOS type 11 string io.systemd.stub.kernel-cmdline-extra to the UKI's
# signed command line. No signature covers SMBIOS data, so this patch makes the stub ignore the
# string when Secure Boot is enabled, as it already does in a confidential VM.
COPY stub-no-smbios-cmdline.patch /build/
RUN cd systemd-257 \
 && export GIT_AUTHOR_DATE="@$SOURCE_DATE_EPOCH" GIT_COMMITTER_DATE="@$SOURCE_DATE_EPOCH" \
 && git update-index -q --refresh \
 && git apply --index -p1 ../stub-no-smbios-cmdline.patch \
 && git commit -q -m stub-no-smbios-cmdline.patch \
 && git show --stat --format='applied %s' HEAD

# A security fix in the stub raises systemd-stub.zeroday's generation (ZERODAY's record:
# sbat-generations). meson's sbat-distro-generation sets both ZERODAY entries: this patch
# gives the stub's its own generation, 2, and systemd-boot keeps meson's, 1, and its binary.
COPY stub-sbat-generation.patch /build/
RUN cd systemd-257 \
 && export GIT_AUTHOR_DATE="@$SOURCE_DATE_EPOCH" GIT_COMMITTER_DATE="@$SOURCE_DATE_EPOCH" \
 && git update-index -q --refresh \
 && git apply --index -p1 ../stub-sbat-generation.patch \
 && git commit -q -m stub-sbat-generation.patch \
 && git show --stat --format='applied %s' HEAD

# systemd's meson compiles the EFI targets with -march=x86-64, but the stub's splash code calls
# __popcountdi2, and AlmaLinux 10's libgcc is built for x86-64-v3: its __popcountdi2 is a popcnt
# instruction. This patch counts the bits in plain C.
COPY stub-baseline-x86-64.patch /build/
RUN cd systemd-257 \
 && export GIT_AUTHOR_DATE="@$SOURCE_DATE_EPOCH" GIT_COMMITTER_DATE="@$SOURCE_DATE_EPOCH" \
 && git update-index -q --refresh \
 && git apply --index -p1 ../stub-baseline-x86-64.patch \
 && git commit -q -m stub-baseline-x86-64.patch \
 && git show --stat --format='applied %s' HEAD

# The EFI targets only. Every optional feature off, the boot loader on, the version tag and
# the SBAT vendor entries (systemd-boot.zeroday, systemd-stub.zeroday) ours. -Dvcs-tag=false
# keeps "-g<commit>" of the patch tree out of the version string, so it reads exactly
# 257-33.el10.alma.2.zeroday.
RUN cd systemd-257 \
 && ver=257-33.el10.alma.2.zeroday \
 && meson setup build \
      -Dauto_features=disabled -Dmode=release -Dtests=false -Dman=disabled -Dhtml=disabled \
      -Defi=true -Dbootloader=enabled -Dukify=disabled -Dsplit-bin=true \
      -Dversion-tag="$ver" -Dvcs-tag=false \
      -Dsbat-distro=zeroday \
      -Dsbat-distro-generation=1 \
      -Dsbat-distro-summary='ZERODAY TECHNOLOGIES' \
      -Dsbat-distro-pkgname=systemd \
      -Dsbat-distro-version="$ver" \
      -Dsbat-distro-url=mailto:security@zer0day.ro \
 && meson compile -C build -j 2 systemd-bootx64.efi linuxx64.efi.stub

FROM scratch AS artifacts
COPY --from=build /build/systemd-257/build/src/boot/systemd-bootx64.efi /build/systemd-257/build/src/boot/linuxx64.efi.stub /

FROM build AS check
COPY systemd-bootx64.efi linuxx64.efi.stub /committed/
# AlmaLinux's own binaries, to compare their SBAT entry with the one the patch adds.
RUN mkdir /alma && cd /alma \
 && rpm=systemd-boot-unsigned-257-33.el10.alma.2.x86_64.rpm \
 && { curl -fsSLO "https://repo.almalinux.org/almalinux/10.3/AppStream/x86_64/os/Packages/$rpm" \
      || curl -fsSLO "https://vault.almalinux.org/10.3/AppStream/x86_64/os/Packages/$rpm"; } \
 && echo "cc6ada9bff3821d36652f625214a5249e2756d57a682dae94a8cb62a02728d68  $rpm" | sha256sum -c - \
 && rpm -Kv "$rpm" \
 && rpm -K "$rpm" > /tmp/rpm.status \
 && grep -q ': digests signatures OK$' /tmp/rpm.status \
 && rpm2cpio "$rpm" | cpio -idm --quiet \
 && cp usr/lib/systemd/boot/efi/systemd-bootx64.efi usr/lib/systemd/boot/efi/linuxx64.efi.stub /alma/
# Baseline x86-64 only: no instruction of x86-64-v2 or later (int: general purpose ones, sse: SSE3 to
# SSE4.2, AES and SHA, and everything VEX or EVEX coded). A failed or empty disassembly counts as a
# failure, not as "none found".
RUN cd systemd-257/build/src/boot \
 && int='andn|bextr|blsi|blsmsk|blsr|bzhi|lzcnt|movbe|mulx|pdep|pext|rorx|sarx|shlx|shrx|tzcnt|popcnt|crc32|cmpxchg16b|adcx|adox' \
 && sse='addsub|p?h(add|sub)|lddqu|mov(ddup|shdup|sldup|ntdqa)|pshufb|palignr|pabs|psign|pmulhrsw|pmaddubsw|p?blend|dpp[sd]|extractps|insertps|mpsadbw|packusdw|pcmp(eqq|gtq|[ei]str)|p(extr|insr)[bdq]|phminpos|pm(ax|in)(sb|sd|uw|ud)|pmov[sz]x|pmul(dq|ld)|ptest|round[ps]|aes|pclmul|sha(1|256)' \
 && newer="[[:space:]](($int)[bwlq]?([[:space:]]|\$)|($sse)[a-z0-9]*[[:space:]]|v[a-z0-9]+[[:space:]].*%[xyz]mm)" \
 && for f in systemd-bootx64.efi linuxx64.efi.stub; do \
      objdump -d --no-show-raw-insn "$f" > /tmp/dis.txt || { echo "$f: objdump failed"; exit 1; }; \
      all="$(grep -cE '^ *[0-9a-f]+:[[:space:]]+[a-z]' /tmp/dis.txt)"; \
      [ "${all:-0}" -ge 1000 ] || { echo "$f: only ${all:-0} instructions disassembled"; exit 1; }; \
      n="$(grep -cE "$newer" /tmp/dis.txt)"; \
      echo "$f: $all instructions, $n beyond baseline x86-64"; \
      [ "$n" = 0 ] || { grep -m 20 -E "$newer" /tmp/dis.txt; \
                        echo "$f is not baseline x86-64"; exit 1; }; \
    done

# objcopy writes the .sbat section to a separate file: without an output file it would
# rewrite the binary in place.
RUN cd systemd-257/build/src/boot \
 && echo '--- built' \
 && sha256sum systemd-bootx64.efi linuxx64.efi.stub \
 && echo '--- committed' \
 && sha256sum /committed/systemd-bootx64.efi /committed/linuxx64.efi.stub \
 && rc=0 \
 && for f in systemd-bootx64.efi linuxx64.efi.stub; do \
      echo "--- .sbat of the built $f"; \
      objcopy -O binary --only-section=.sbat "$f" /tmp/sbat.txt || exit 1; \
      tr -d '\000' < /tmp/sbat.txt; \
      objdump -p "$f" | grep DllCharacteristics || exit 1; \
      objcopy -O binary --only-section=.sbat "/alma/$f" /tmp/sbat-alma.txt || exit 1; \
      ours="$(tr -d '\000' < /tmp/sbat.txt | grep '^systemd-[a-z]*\.almalinux,')"; \
      theirs="$(tr -d '\000' < /tmp/sbat-alma.txt | grep '^systemd-[a-z]*\.almalinux,')"; \
      if [ -n "$ours" ] && [ "$ours" = "$theirs" ]; then \
           echo "$f: the AlmaLinux entry is the one in AlmaLinux's binary"; \
         else \
           echo "$f: the AlmaLinux entry DIFFERS from AlmaLinux's binary: $theirs"; rc=1; \
         fi; \
      if [ "$(sha256sum < "$f")" = "$(sha256sum < "/committed/$f")" ]; then \
           echo "$f: the build matches the committed binary"; \
         else \
           echo "$f: the build DIFFERS from the committed binary"; rc=1; \
         fi; \
    done \
 && exit "$rc"
