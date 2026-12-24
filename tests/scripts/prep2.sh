. /w/scripts/lib.sh
cd $V/uki; kver=$(sed 's/vmlinuz-//' /w/debkernel/version)
objcopy -O binary --only-section=.sbat /w/debkernel/vmlinuz t 2>/dev/null && echo "debian kernel .sbat: $(tr -d '\0' < t)"
P=(--initrd=$V/uki/probe-initrd --cmdline="console=ttyS0,115200 loglevel=4 panic=-1 lockdown=integrity")
uki() { ukify build --linux=/w/debkernel/vmlinuz --stub="$2" --uname="$kver" --sbat=@$V/uki/uki.sbat --os-release=@$V/uki/r.osrel "${@:3}" --output=$V/uki/$1.unsigned >/dev/null; sign $1.unsigned $1.efi vendor-signer; }
uki probe-deb /w/sd-build1/linuxx64.efi.stub "${P[@]}"
uki probe-deb-splash /w/sd-build1/linuxx64.efi.stub "${P[@]}" --splash=$V/uki/masks.bmp
uki probe-deb-splash-old /w/old/linuxx64.efi.stub "${P[@]}" --splash=$V/uki/masks.bmp
for c in qemu64 kvm64 Nehalem IvyBridge Haswell max; do echo "$c"; done; qemu-system-x86_64 -cpu help | grep -E 'qemu64|kvm64|Nehalem |IvyBridge |Haswell |max'
