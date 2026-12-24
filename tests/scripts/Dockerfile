FROM debian:trixie
RUN apt-get update && apt-get -y install --no-install-recommends \
      qemu-system-x86 qemu-utils ovmf swtpm swtpm-tools tpm2-tools sbsigntool openssl mtools dosfstools gdisk fdisk \
      python3-virt-firmware python3-pefile systemd-ukify systemd-boot-efi erofs-utils cpio zstd binutils gcc libc6-dev \
      busybox-static xorriso procps file bsdextrautils xxd \
 && dpkg-query -W ovmf qemu-system-x86 swtpm sbsigntool > /versions.txt && cat /versions.txt && ls -la /usr/share/OVMF/
