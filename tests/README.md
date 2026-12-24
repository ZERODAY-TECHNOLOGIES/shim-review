# Boot tests of the submitted binaries

QEMU boots on 2026-12-24, one line per boot in `results.txt` (but for `repart-initrd`, below). `logs/` has the serial console of each boot, with the
SHA256 of every file it started (the `F` and `P` cases name the files); `pcr7/` the PCR 7 events of the boots that
reached Linux and the value they replay to;
`scripts/` what built and ran them. The README's NX answer gives the summary.

## Setup

- Debian 13 container (`scripts/Dockerfile`): QEMU 10.0.13, OVMF 2025.02-8+deb13u1, swtpm 0.7.1. No KVM: plain
  emulation (TCG), one CPU, a new variable store and a new TPM for every boot.
- Firmware `secboot` is `OVMF_CODE_4M.secboot.fd`; `strictnx` is `OVMF_CODE_4M.secboot.strictnx.fd`, the same firmware
  with the memory attribute protocol, through which shim sets the permissions of the images it loads.
- Secure Boot is on in every case, with test keys as PK and KEK.

## What signed what

No private key of ours was used. All signatures added for these tests are from test keys made for this purpose:

| Name in `results.txt` | What it is |
|---|---|
| `sub-shim` | the submitted `shimx64.efi`, with a test signature standing in for Microsoft UEFI CA 2023 |
| `old-shim` | the `shimx64.efi` of tag `zeroday-shim-x86_64-20261218`, signed the same way |
| `tca-shim` | the same Dockerfile, with a test CA as `VENDOR_CERT_FILE`; signed by the stand-ins for Microsoft's CA 2023 and for our db key (`-ms`: Microsoft's alone; `-2011`: CA 2011 instead) |
| `boot`, `boot-zd`, `boot-other` | this repository's `systemd-bootx64.efi`, signed by the test vendor key, the test db key (no Extended Key Usage, like our real db certificate), or a key outside the vendor CA |
| `boot-alma`, `boot-alma-zd` | AlmaLinux's systemd-boot, signed by the test vendor key or the test db key |
| `sub-mm`, `sub-fb`, `old-mm`, `old-fb` | `mmx64.efi` and `fbx64.efi` of this repository and of the earlier tag |
| `probe` | a UKI on this repository's stub: the kernel of ZWAF 0.1.152 and an initrd that reports the boot. `-deb`: Debian's kernel instead. `-none`: unsigned. `-dual`: signed by the test db key and the test vendor key. `-zd`: by the test db key alone. `-almastub`, `-gen1`: on AlmaLinux's stub, on our generation 1 stub. `-splash`: with a splash image that runs the code of `stub-baseline-x86-64.patch` |
| `rel-asis`, `rel-boot` | the UKI and systemd-boot of ZWAF 0.1.152 as released, with their two real signatures |
| `rel-vendor`, `rel-boot3`, `inst-vendor` | the same UKI and systemd-boot, and the UKI of the 0.1.152 installer, with the test vendor signature added as the third |
| `rel-newstub` | the parts of the 0.1.152 UKI on this repository's stub, signed by the test vendor key |

The submitted shim embeds our real CA, whose key signed nothing here. In the `sub-shim` cases systemd-boot and the
UKI are therefore accepted through the firmware db, which holds the test vendor CA. In the `tca-shim` cases they are
accepted through the CA embedded in shim.

In the db column, `ms-ca-2023`, `ms-ca-2011`, `zeroday-db` and `vendor-ca` are the test certificates; `pub:...` are our
real public certificates (db 2026, and the field lab key's). `sbat=` is an SbatLevel set before the boot, `dbx=dbx-zd` a
dbx with the test db certificate.

## Groups

- `cpu-*`: the submitted shim on five CPU models. `old-shim-*`: the control.
- `alma-*`: the same with AlmaLinux 10's kernel, which needs x86-64-v3 and stops with `#UD` in its own EFI code below it.
- `mm-*`, `fb-*`: MokManager and fallback started directly on `qemu64`. The new ones return to the firmware or reset, as
  they do with nothing to enrol or restore; the old ones stop with `#UD`.
- `splash-*`: the stub's splash code on `qemu64`.
- `nx-shim-*`: a program that calls code in its own data section, started by shim: runs on `secboot`, page fault on
  `strictnx`. `nx-control-*`: a first version, started without shim, that calls code in pool memory. We expected a page
  fault on `strictnx`, but it ran: that firmware enforces the permissions set on loaded images, not NX on all data.
- `V1`: R1 again with shim's verbose log.
- `P*`: the 0.1.152 disk again, stopped after the kernel starts, for its PCR 7: today's chain with the db 2026
  certificate in db (P1), with the field lab certificate alone (P2), and P1 with the test vendor signature added (P3).
- `M*`: the matrix of the earlier probe. `E*`, `R*`: signatures without the Code Signing EKU, and the release. `D*`: a
  certificate in dbx. `F*`: full boots of the 0.1.152 disk.
- `logs/repart-initrd.log`: the release's kernel and initrd with systemd's debug log, up to the switch to the root, and
  the partition table before and after.
