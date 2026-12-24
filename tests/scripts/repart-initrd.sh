# The release's kernel and initrd, started by QEMU directly (no Secure Boot, so that the command line can ask PID 1 for
# its log), on a copy of the release's disk: does systemd-repart run in the initrd, and what changes in the GPT?
. /w/scripts/lib.sh
c=$V/run/repart2; rm -rf $c; mkdir -p $c/tpm; cp --sparse=always /a/zwaf_0.1.152.raw $c/disk.raw
sfdisk -d $c/disk.raw > /w/boots/repart-initrd.gpt-before.txt
qemu-img create -q -f qcow2 -b $c/disk.raw -F raw $c/disk.qcow2 32G
swtpm socket --tpm2 --tpmstate dir=$c/tpm --ctrl type=unixio,path=$c/tpm/sock --flags startup-clear --daemon
cp $FW/OVMF_VARS_4M.fd $c/vars.fd; : > $c/console
cmd="$(tr -d '\0' < $V/uki/r.cmdline | sed 's/ quiet / /; s/loglevel=2/loglevel=6/; s/console=tty0//; s/systemd.show_status=error/systemd.show_status=yes/') systemd.log_target=console systemd.log_level=debug"
qemu-system-x86_64 -machine q35 -accel tcg,thread=single -icount shift=0,sleep=off,align=off -cpu max -smp 1 -m 2048 \
  -drive if=pflash,format=raw,unit=0,file=$FW/OVMF_CODE_4M.fd,readonly=on -drive if=pflash,format=raw,unit=1,file=$c/vars.fd \
  -chardev socket,id=chrtpm,path=$c/tpm/sock -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 \
  -drive file=$c/disk.qcow2,if=virtio,format=qcow2 -kernel $V/uki/r.linux -initrd $V/uki/r.initrd -append "$cmd" -net none \
  -smbios type=1,uuid=5a1f0c3e-2f6b-4d1a-9c7e-0d2b7a6e4f10 -no-reboot -display none -monitor none -serial file:$c/console 2>/dev/null &
q=$!; t0=$SECONDS
while [ $((SECONDS-t0)) -lt ${TIMEOUT:-1500} ]; do sleep 5; tr -d '\r\000' < $c/console > $c/t; grep -aqE 'Switching root|Kernel panic|emergency mode' $c/t && { break; }; kill -0 $q 2>/dev/null || break; done
kill $q 2>/dev/null || true; wait $q 2>/dev/null || true
{ echo "# kernel command line: $cmd"; tr -d '\r\000' < $c/console | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g'; } > /w/boots/repart-initrd.log
qemu-img convert -O raw $c/disk.qcow2 $c/after.raw; sfdisk -d $c/after.raw > /w/boots/repart-initrd.gpt-after.txt; rm -rf $c
echo "$((SECONDS-t0)) s"; grep -anE -i 'repart|initrd-switch-root|Switching root|make /var' /w/boots/repart-initrd.log | cut -c1-220 | head -40; diff /w/boots/repart-initrd.gpt-before.txt /w/boots/repart-initrd.gpt-after.txt
