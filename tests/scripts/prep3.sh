. /w/scripts/lib.sh
cd $V/uki; kver=$(tr -d '\0' < r.uname)
P=(--initrd=$V/uki/probe-initrd --cmdline="console=ttyS0,115200 loglevel=4 panic=-1 lockdown=integrity module.sig_enforce=1")
ukify build --linux=r.linux --stub=/w/old/stub-gen1.efi.stub --uname="$kver" --sbat=@uki.sbat --os-release=@r.osrel "${P[@]}" --output=probe-gen1.unsigned >/dev/null
sign probe-gen1.unsigned probe-gen1.efi vendor-signer
e=/a/zwaf_0.1.152.raw; o=$(sfdisk -J $e | python3 -c 'import json,sys; print(json.load(sys.stdin)["partitiontable"]["partitions"][0]["start"]*512)'); e=$e@@$o; mdir -/ -b -i $e ::/
mcopy -o -i $e ::/EFI/BOOT/BOOTX64.EFI $S/rel-boot.efi; mtype -i $e ::/loader/loader.conf
{ sbverify --list $S/rel-boot.efi 2>/dev/null || true; } | grep -E "signature [0-9]|subject" || true
# the release's systemd-boot without its signatures is the committed binary
cp $S/rel-boot.efi b; sbattach --remove b; sbattach --remove b 2>/dev/null || true; sha256sum b /w/sd-build1/systemd-bootx64.efi
sign $S/rel-boot.efi $S/rel-boot3.efi vendor-signer
sbverify --cert /pubcerts/secure-boot/db.crt $S/rel-boot3.efi; sbverify --cert /pubcerts/lab/secure-boot-lab-2026.crt $S/rel-boot3.efi; sbverify --cert $K/vendor-signer.crt $S/rel-boot3.efi
for c in /pubcerts/secure-boot/db.crt /pubcerts/lab/secure-boot-lab-2026.crt; do sbverify --cert $c rel-vendor.efi; done; sbverify --cert $K/vendor-signer.crt rel-vendor.efi
{ sbverify --list rel-vendor.efi 2>/dev/null || true; } | grep -E "signature [0-9]|subject" || true
# the installer's UKI with the test vendor signature
xorriso -osirrox on -indev /a/zwaf_0.1.152.iso >/dev/null 2>&1 || true
dd if=/a/zwaf_0.1.152.iso of=/tmp/esp.img bs=2048 skip=257630 count=32926 status=none; mcopy -o -i /tmp/esp.img ::/EFI/BOOT/BOOTX64.EFI /tmp/inst.efi; sign /tmp/inst.efi inst-vendor.efi vendor-signer
