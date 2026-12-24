# boot.sh NAME key=value...   one QEMU boot under TCG; one result line in /w/boots/results.txt, the console in /w/boots/NAME.log
#  fw=secboot|strictnx cpu=... first=FILE (the ESP's BOOTX64.EFI) boot=FILE|- uki=FILE|- mm=FILE db=a,b (crt names; pub:PATH for a public one) sbat=FILE
#  expect=runs|ud|refused|text:REGEX|good  disk=release (the 0.1.152 disk with this chain on its ESP)  keep=1: guest memory dumped for the TCG log
. /w/scripts/lib.sh
name=$1; shift
fw=secboot cpu=max first= boot=- uki=- mm=- db=ms-ca-2023,vendor-ca sbat= dbx= verbose= expect=runs disk= dump= tag=
for a in "$@"; do declare "${a%%=*}=${a#*=}"; done
path() { case "$1" in *.efi) for d in $S $V/uki; do [ -e $d/$1 ] && { echo $d/$1; return; }; done;; esac; die "no $1"; }
c=$V/run/$name; rm -rf $c; mkdir -p $c/tpm /w/boots
log=/w/boots/$name.log; : > $c/console
case $fw in secboot) code=$FW/OVMF_CODE_4M.secboot.fd;; strictnx) code=$FW/OVMF_CODE_4M.secboot.strictnx.fd;; esac
args=(-i $FW/OVMF_VARS_4M.fd -o $c/vars.fd --set-pk $OWNER $K/pk.crt --add-kek $OWNER $K/kek.crt --sb)
for d in ${db//,/ }; do case $d in pub:*) args+=(--add-db $OWNER /pubcerts/${d#pub:});; *) args+=(--add-db $OWNER $K/$d.crt);; esac; done
[ -n "$dbx" ] && args+=(--set-dbx $V/sbat/$dbx)
[ -n "$verbose" ] && args+=(--set-shim-verbose)
[ -n "$sbat" ] && args+=(--set-sbat-level $V/sbat/$sbat)
virt-fw-vars "${args[@]}" >$c/vars.txt 2>&1 || { cat $c/vars.txt; die vars; }
fill() { # image spec for mtools
  local i="$1"
  mcopy -o -i $i $(path $first) ::/EFI/BOOT/BOOTX64.EFI
  [ $boot = - ] || mcopy -o -i $i $(path $boot) ::/EFI/BOOT/systemd-bootx64.efi
  [ $mm = - ] || mcopy -o -i $i $(path $mm) ::/EFI/BOOT/mmx64.efi
}
if [ -z "$disk" ]; then
  img=$c/esp.img; mkfs.vfat -C -F 32 -n ESP $img 131072 >/dev/null
  mmd -i $img ::/EFI ::/EFI/BOOT ::/EFI/Linux ::/loader
  printf 'timeout 0\neditor no\n' > $c/loader.conf; mcopy -i $img $c/loader.conf ::/loader/loader.conf
  fill $img; [ $uki = - ] || mcopy -i $img $(path $uki) ::/EFI/Linux/test.efi
  drive=(-drive file=$img,if=virtio,format=raw); net=(-net none); mem=1024
else
  # the release's own disk, a sparse copy; its ESP (partition 1) changed as asked, nothing else
  cp --sparse=always /a/zwaf_0.1.152.raw $c/disk.raw
  off=$(sfdisk -J $c/disk.raw | python3 -c 'import json,sys; print(json.load(sys.stdin)["partitiontable"]["partitions"][0]["start"]*512)')
  i=$c/disk.raw@@$off
  echo "== ESP before"; mdir -/ -b -i $i ::/ | grep -i -E 'efi$|conf$'
  if [ "$first" != - ] && [ -n "$first" ]; then fill $i; for p in EFI/systemd/systemd-bootx64.efi; do mcopy -o -i $i $(path $boot) ::/$p; done; fi
  if [ $uki != - ]; then u=$(mdir -b -i $i ::/EFI/Linux | head -1 | tr -d '\r'); echo "replacing $u"; mdel -i $i "$u"; mcopy -i $i $(path $uki) "$u"; fi
  sfdisk -d $c/disk.raw > /w/boots/$name.gpt-before.txt 2>/dev/null
  qemu-img create -q -f qcow2 -b $c/disk.raw -F raw $c/disk.qcow2 32G
  drive=(-drive file=$c/disk.qcow2,if=virtio,format=qcow2); mem=2048
  net=(-nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:18443-:443 -nic user,model=virtio-net-pci,restrict=on -nic user,model=virtio-net-pci,restrict=on)
fi
swtpm socket --tpm2 --tpmstate dir=$c/tpm --ctrl type=unixio,path=$c/tpm/sock --flags startup-clear --daemon
case ${ACCEL:-icount} in icount) acc=(-accel tcg,thread=single -icount shift=0,sleep=off,align=off);; single) acc=(-accel tcg,thread=single);; multi) acc=(-accel tcg,thread=multi);; esac
t0=$SECONDS
qemu-system-x86_64 -machine q35,smm=on "${acc[@]}" -cpu $cpu -smp ${SMP:-1} -m ${MEMG:-$mem} \
  -global driver=cfi.pflash01,property=secure,value=on -global ICH9-LPC.disable_s3=1 \
  -drive if=pflash,format=raw,unit=0,file=$code,readonly=on -drive if=pflash,format=raw,unit=1,file=$c/vars.fd \
  -chardev socket,id=chrtpm,path=$c/tpm/sock -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 \
  "${drive[@]}" -smbios type=1,uuid=5a1f0c3e-2f6b-4d1a-9c7e-0d2b7a6e4f10,serial=ZWPROBE01 "${net[@]}" \
  -no-reboot -display none -monitor unix:$c/mon,server,nowait -serial file:$c/console 2>$c/qemu.err &
q=$!; trap 'kill $q 2>/dev/null || true' EXIT
got=timeout; limit=${TIMEOUT:-400}
g() { tr -d '\r\000' < $c/console | sed 's/\x1b\[[0-9;?]*[A-Za-z]/ /g' | grep -aE -m1 "$1"; }
while [ $((SECONDS-t0)) -lt $limit ]; do
  sleep 3
  if g 'X64 Exception Type' >$c/m; then sleep 3; got="fault: $(g 'X64 Exception Type')"; break; fi
  if g '^PROBE END' >$c/m; then got=runs; break; fi
  if [ $expect = good ] && g 'zwaf-boot-check: good' >$c/m; then got=good; break; fi
  if g 'zwaf-boot-check: FAILED|Please enter (passphrase|recovery)|the machine stays here' >$c/m; then sleep 60; got="FAILED: $(cat $c/m)"; break; fi
  if g 'Kernel panic|Fatal glibc' >$c/m; then sleep 2; got="kernel started, then: $(cat $c/m)"; break; fi
  case $expect in text:*) if g "${expect#text:}" >$c/m; then got="text: $(cat $c/m)"; break; fi;; esac
  if ! g 'Linux version|^PROBE' >/dev/null && g 'Security (Policy )?Violation|Access Denied|SBAT self-check failed|Verification failed|No bootable' >$c/m; then sleep 12; got="refused: $(g 'Error loading|SBAT self-check failed|SBAT data failed|Security (Policy )?[Vv]iolation|Access Denied')"; break; fi
  kill -0 $q 2>/dev/null || { got="qemu stopped"; break; }
done
if [ "$got" = good ]; then
  for _ in $(seq 60); do code204=$(curl -sk -o /dev/null -w '%{http_code}' --max-time 15 https://127.0.0.1:18443/sanctum/csrf-cookie 2>/dev/null || true); [ "$code204" = 204 ] && break; sleep 5; done; got="good, management port ${code204:-not asked}"
fi
if [ -n "$dump" ]; then
  python3 - $c/mon $c/mem ${MEMG:-$mem} <<'P' || true
import socket,sys,time
s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); time.sleep(.5); s.recv(65536)
n=int(sys.argv[3])<<20
s.sendall(f'stop\npmemsave {n//2} {n//2} "{sys.argv[2]}" \n'.encode()); b=b''
time.sleep(5)
while b.count(b'(qemu)')<2: b+=s.recv(65536)
P
  python3 /w/scripts/tcglog.py $c/mem /w/boots/$name.eventlog.bin > /w/boots/$name.pcr7.txt 2>&1 || true; rm -f $c/mem
fi
kill $q 2>/dev/null || true; wait $q 2>/dev/null || true; pkill swtpm 2>/dev/null || true
if [ -n "$disk" ]; then qemu-img convert -O raw $c/disk.qcow2 $c/after.raw && sfdisk -d $c/after.raw > /w/boots/$name.gpt-after.txt 2>/dev/null; mdir -/ -b -i $c/after.raw@@$off ::/ | grep -i -E 'efi$' > /w/boots/$name.esp-after.txt; rm -f $c/after.raw; fi
cat $c/qemu.err | grep -v warning: | head -5 || true
{ echo "# $name: $* $tag"; echo "# qemu $(qemu-system-x86_64 --version | head -1 | sed 's/.*version //'), ovmf $(dpkg-query -W -f '${Version}' ovmf) $(basename $code), swtpm $(dpkg-query -W -f '${Version}' swtpm), TCG ${ACCEL:-icount}, -smp ${SMP:-1}"
  if [ -z "$disk" ]; then for f in BOOTX64.EFI:$first systemd-bootx64.efi:$boot test.efi:$uki mmx64.efi:$mm; do n=${f#*:}; [ $n = - ] || echo "# ${f%%:*} = $n sha256 $(sha256sum < $(path $n) | cut -d' ' -f1)"; done; fi
  echo "# firmware db: $db${dbx:+, dbx: $dbx}${sbat:+, SbatLevel: $(tr '\n' ' ' < $V/sbat/$sbat)}"; echo "# result: $got"; echo; tr -d '\r\000' < $c/console | sed 's/\x1b\[[0-9;?]*[A-Za-z]/ /g; s/  *$//' | grep -av '^ *$' || true; } > $log
sed -n 's/^PROBE-EL //p' $log | base64 -d > $c/el 2>/dev/null || true
if [ -s $c/el ]; then cp $c/el /w/boots/$name.eventlog.bin; python3 /w/scripts/tcglog.py $c/el - > /w/boots/$name.pcr7.txt; fi
case "$expect" in runs) [ "$got" = runs ];; good) [[ $got == good* ]];; ud) [[ $got == *Invalid\ Opcode* ]];; pf) [[ $got == *'#PF'* ]];; refused) [[ $got == refused* ]];; text:*) [[ $got == text* ]];; observe) true;; esac && v=PASS || v=FAIL
[ "$expect" = observe ] && v=INFO
echo "$name | $v | fw=$fw cpu=$cpu | expect=$expect | got=$got | $((SECONDS-t0)) s | $first $boot $uki db=$db ${dbx:+dbx=$dbx} ${sbat:+sbat=$sbat} $tag" | tee -a /w/boots/results.txt
grep -aE '^PROBE (cpu|bmi2|SecureBoot|StubInfo|SbatLevelRT|pcr7)' $log | cut -c1-160 || true
rm -rf $c
