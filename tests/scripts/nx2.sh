. /w/scripts/lib.sh
cd $V/uki && as -o nx2.o /w/scripts/nxtest2.S && ld -m i386pep --subsystem=10 --entry=efi_main --image-base=0x10000000 --dynamicbase --enable-reloc-section -o nx2.unsigned nx2.o; objdump -h nx2.unsigned | grep -A1 -E '^ +[0-9]'; objdump -p nx2.unsigned | grep -E 'DllChar'; sign nx2.unsigned nxtest2.efi vendor-signer
