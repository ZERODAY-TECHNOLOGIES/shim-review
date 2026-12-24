. /w/scripts/lib.sh
mkdir -p $S $V/uki $V/esp $V/vars $V/sbat
# the submitted binaries (sub), the ones submitted before (old), the same recipe with the test CA (tca)
sign /w/shim-build1/shimx64.efi $S/sub-shim.efi ms-signer-2023
sign /w/old/shimx64.efi $S/old-shim.efi ms-signer-2023
sign /w/shim-testca/shimx64.efi $S/tca-shim-ms.efi ms-signer-2023
sign /w/shim-testca/shimx64.efi $S/tca-shim.efi ms-signer-2023 zeroday-db
sign /w/shim-testca/shimx64.efi $S/tca-shim-2011.efi ms-signer-2011 zeroday-db
sign /w/shim-build1/mmx64.efi $S/sub-mm.efi vendor-signer
sign /w/shim-build1/fbx64.efi $S/sub-fb.efi vendor-signer
sign /w/old/mmx64.efi $S/old-mm.efi vendor-signer
sign /w/old/fbx64.efi $S/old-fb.efi vendor-signer
sign /w/sd-build1/systemd-bootx64.efi $S/boot.efi vendor-signer
sign /w/sd-build1/systemd-bootx64.efi $S/boot-other.efi vendor-other
sign /w/sd-build1/systemd-bootx64.efi $S/boot-zd.efi zeroday-db
# AlmaLinux's own systemd-boot and stub, for the "today" and "alma" cases
sign /w/alma/systemd-bootx64.efi $S/boot-alma.efi vendor-signer
sign /w/alma/systemd-bootx64.efi $S/boot-alma-zd.efi zeroday-db
# the probe's initrd: a static baseline busybox, so that userspace runs on every -cpu
r=$(mktemp -d); mkdir -p $r/{bin,dev,proc,sys,tmp}; cp /usr/bin/busybox $r/bin/busybox
for a in sh mount cat od tr base64 echo sync sleep uname grep sed; do ln -s busybox $r/bin/$a; done
cp /w/scripts/probe-init $r/init; chmod 755 $r/init
(cd $r && find . | sort | cpio -o -H newc --quiet) | zstd -q > $V/uki/probe-initrd
R=/w/docs-facts/zwaf_0.1.152.efi
for s in linux initrd cmdline osrel uname splash; do objcopy -O binary --only-section=.$s $R $V/uki/r.$s; done
truncate -s -0 $V/uki/r.linux; kver=$(tr -d '\0' < $V/uki/r.uname); echo "kernel $kver"
printf 'sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md\nuki.zeroday,1,ZERODAY TECHNOLOGIES,zwaf,0.1.152-test,mailto:security@zer0day.ro\n' > $V/uki/uki.sbat
uki() { ukify build --linux=$V/uki/r.linux --stub="$2" --uname="$kver" --sbat=@$V/uki/uki.sbat --os-release=@$V/uki/r.osrel "${@:3}" --output=$V/uki/$1.unsigned >/dev/null; }
P=(--initrd=$V/uki/probe-initrd --cmdline="console=ttyS0,115200 loglevel=4 panic=-1 lockdown=integrity module.sig_enforce=1")
uki probe /w/sd-build1/linuxx64.efi.stub "${P[@]}"
uki probe-oldstub /w/old/linuxx64.efi.stub "${P[@]}"
uki probe-almastub /w/alma/linuxx64.efi.stub "${P[@]}"
# a splash whose masks run read_channel_maks(): a 32 bit BMP with channel masks
python3 /w/scripts/bmp.py $V/uki/masks.bmp
uki probe-splash /w/sd-build1/linuxx64.efi.stub "${P[@]}" --splash=$V/uki/masks.bmp
uki probe-splash-old /w/old/linuxx64.efi.stub "${P[@]}" --splash=$V/uki/masks.bmp
# the release's own sections on the rebuilt stub: what the next image will hold
uki rel-newstub /w/sd-build1/linuxx64.efi.stub --initrd=$V/uki/r.initrd --cmdline=@$V/uki/r.cmdline --splash=$V/uki/r.splash
cd $V/uki
sign probe.unsigned probe.efi vendor-signer; cp probe.unsigned probe-none.efi
sign probe-oldstub.unsigned probe-oldstub.efi vendor-signer
sign probe-almastub.unsigned probe-almastub.efi vendor-signer
sign probe-almastub.unsigned probe-almastub-zd.efi zeroday-db
sign probe.unsigned probe-dual.efi zeroday-db vendor-signer
sign probe.unsigned probe-zd.efi zeroday-db
sign probe-splash.unsigned probe-splash.efi vendor-signer; sign probe-splash-old.unsigned probe-splash-old.efi vendor-signer
sign rel-newstub.unsigned rel-newstub.efi vendor-signer
cp $R rel-asis.efi                              # as released: the field lab key's and the db 2026 key's signatures
sign $R rel-vendor.efi vendor-signer             # the same file, the test vendor signature appended as the third
for f in probe.unsigned rel-newstub.unsigned; do objcopy -O binary --only-section=.sbat $f t; echo "== $f .sbat"; tr -d '\0' < t; done
cd $V/sbat; b='sbat,1,2099010100\nshim,4\ngrub,5\ngrub.proxmox,2\n'
printf "$b" > ok; printf "${b}systemd-boot.zeroday,2\n" > boot; printf "${b}systemd-stub.zeroday,3\n" > stub3; printf "${b}systemd-stub.zeroday,2\n" > stub2; printf "${b}shim.zeroday,2\n" > shim
# the NX control: an EFI program that calls code it wrote into EfiLoaderData pool memory
cd $V/uki && as -o nx.o /w/scripts/nxtest.S && ld -m i386pep --subsystem=10 --entry=efi_main --image-base=0x10000000 -o nxtest.unsigned nx.o && sign nxtest.unsigned nxtest.efi vendor-signer

