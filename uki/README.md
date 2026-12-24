# The ZWAF unified kernel image: command line and initrd

Our shim starts systemd-boot, which starts one unified kernel image (UKI) per ZWAF version. This
file gives the kernel command line and the initrd units of ZWAF 0.1.152, the release tested here, and of
its installer. They were read from that version's UKI, `zwaf_0.1.152.efi` (SHA256
`86a02136611e2f291195889a377f78f68646ede2b536d4f7c83ee450973eb6cf`, as released, signed with our
field lab key and our firmware db key): the `.cmdline` section, and the archives of the `.initrd` section. mkosi builds the
UKI from the appliance image's configuration: `mkosi.conf` (`KernelCommandLine=`, `UnifiedKernelImages=`),
mkosi's default initrd, and `mkosi.finalize`, which adds an initrd archive of our own.

In 0.1.153 and 0.1.154, the current release, the appliance's UKI is signed with our firmware db key
alone. Its command line differs only in `<roothash>` and `<version>`, and the list of unit files, unit
links and generators in its initrd is the same.

## Kernel command line

One line in the UKI, wrapped here. `<roothash>` and `<version>` change with every build:

```
roothash=<roothash> root=/dev/mapper/root ro
systemd.verity_root_data=PARTLABEL=zwaf_<version> systemd.verity_root_hash=PARTLABEL=zwaf_<version>_verity
console=ttyS0,115200 console=tty0 quiet loglevel=2 nomodeset
earlyprintk=ttyS0,115200 rootdelay=300
splash plymouth.ignore-serial-consoles plymouth.use-simpledrm
systemd.machine_id=firmware systemd.default_device_timeout_sec=300
systemd.getty_auto=0
systemd.import_credentials=no
lockdown=integrity
intel_iommu=on iommu=pt
module.sig_enforce=1
slab_nomerge init_on_alloc=1 init_on_free=1 page_alloc.shuffle=1 randomize_kstack_offset=on
pti=on vsyscall=none debugfs=off oops=panic panic=10
systemd.show_status=error
```

- `roothash=` is the dm-verity root hash of that version's read-only root, which mkosi computes when
  it builds the image (in 0.1.152:
  `871edce665dddefed82a08c0737dc921636f089e8675c319784ef2f5ed723077`). The kernel and
  systemd-veritysetup check every block of the root against it.
- `<version>` is the ZWAF version (`0.1.152`): the root partition and its hash tree are found by
  their partition labels, which the updater sets to the version it writes.
- The rest is fixed in `mkosi.conf`. For Secure Boot the parts that matter are `lockdown=integrity`,
  `module.sig_enforce=1` and `systemd.import_credentials=no` (neither the initrd nor the system
  imports a credential, from the ESP, SMBIOS, the hypervisor's fw_cfg or this line).
- Under Secure Boot systemd-stub ignores a command line that systemd-boot passes, because the UKI
  has its own (`src/boot/stub.c` in systemd 257). Since 0.1.150 the UKI is built on our stub at
  `systemd-stub.zeroday,2`, which also ignores the SMBIOS string
  `io.systemd.stub.kernel-cmdline-extra` under Secure Boot (`stub-no-smbios-cmdline.patch`,
  `stub-sbat-generation.patch`; both in `systemd-boot/README.md`). Up to 0.1.149 the stub appended
  that string, which a VM's hypervisor sets, after this line; for a parameter given twice systemd
  takes the last value, so it could turn `systemd.import_credentials` back on.

## The appliance's initrd

The `.initrd` section holds three archives, unpacked by the kernel in this order (a later one
overrides an earlier one):

1. mkosi's default initrd (zstd-compressed cpio), built from AlmaLinux 10.3's packages: systemd 257
   with its units and generators, udev and systemd-cryptsetup.
2. Our archive, `50-zwaf.cpio`, made by `mkosi.finalize`.
3. The kernel modules the initrd needs (storage, device mapper, file systems, TPM, crypto). It holds
   no unit.

`initrd-units-0.1.152.txt` lists every unit file, unit link and generator of archives 1 and 2.

### What our archive adds and masks

```
etc/systemd/system/systemd-sysext.service -> /dev/null
etc/systemd/system/systemd-confext.service -> /dev/null
usr/lib/systemd/system/zwaf-boot-failed.service
usr/lib/systemd/system/emergency.target.d/zwaf-boot-failed.conf
usr/lib/systemd/system/initrd.target.d/zwaf-timeout.conf
usr/lib/systemd/system.conf.d/zwaf-watchdog.conf
usr/lib/systemd/journald.conf.d/zwaf-serial.conf
usr/libexec/zwaf/trial-fallback
```

- `systemd-sysext.service` and `systemd-confext.service` are masked. mkosi's initrd enables both
  (`etc/systemd/system/sysinit.target.wants/`); the mask in `/etc` wins over that link and over the
  units in `/usr/lib`, so the initrd merges no system or configuration extension that systemd-stub
  finds on the ESP. `systemd-sysext.socket` stays enabled: it answers Varlink requests on a socket
  that only root can open (`SocketMode=0600`), and nothing in the initrd makes one. These are the
  only masked units.
- `zwaf-boot-failed.service` (with `trial-fallback` and the drop-in on `emergency.target`): a start
  that ends in emergency mode shows what failed on the console and, when the version is on trial and
  an earlier version confirmed good is on the ESP, restarts after a minute, so that systemd-boot
  counts the try and, once the tries are spent, starts the earlier version. Both files are below.
- `initrd.target.d/zwaf-timeout.conf`: an initrd that has not reached the root after 20 minutes
  restarts the machine.
- `zwaf-watchdog.conf` and `zwaf-serial.conf`: the hardware watchdog, and the journal's warnings
  copied to the serial console.

`mkosi.finalize` fails the build if the archive does not hold both masks as links to `/dev/null`,
and the image build checks the finished UKI again: its command line has
`systemd.import_credentials=no` and its initrd masks both units.

### The emergency target's drop-in and `zwaf-boot-failed.service`

Without their comments, `emergency.target.d/zwaf-boot-failed.conf`:

```
[Unit]
Wants=zwaf-boot-failed.service
```

and `zwaf-boot-failed.service`:

```
[Unit]
Description=ZWAF: a start failed, restarting when that helps
DefaultDependencies=no

[Service]
Type=oneshot
StandardOutput=journal+console
SyslogLevel=warning
ExecStart=/usr/bin/bash /usr/libexec/zwaf/trial-fallback emergency
TimeoutStartSec=120
```

The root account is locked, so emergency mode gives no shell.

### systemd-repart

`systemd-repart.service` is in this initrd and enabled, as mkosi's default initrd has it, but it does
not run. The unit starts only if one of these directories exists and is not empty
(`ConditionDirectoryNotEmpty=`): `/usr/lib/repart.d`, `/usr/local/lib/repart.d`, `/etc/repart.d`,
`/run/repart.d`, `/sysusr/usr/lib/repart.d`, `/sysusr/usr/local/lib/repart.d`. The initrd has none of
them, and neither does the appliance's root. In a boot of this initrd with systemd's debug log
(started by QEMU directly; `tests/logs/repart-initrd.log` and the `.gpt` files beside it) the unit was not started, and the partition table at the switch to the
root was the one the disk had before.

The appliance makes its `/var` partition once, after the switch to the root, not in the initrd.
`zwaf-var-repart.service` in the verified root runs `systemd-repart` with definitions of its own,
`/usr/lib/zwaf/repart.d/50-var.conf` (one partition: LUKS2 bound to the TPM, ext4, label `zwaf-var`, in the
free space after the root slots). `ConditionPathExists=!/dev/disk/by-partlabel/zwaf-var` skips it
once the partition exists.

### What starts after the initrd

The root is an EROFS image on dm-verity (`/dev/mapper/root`), read-only and checked against the
`roothash=` of the signed command line. The initrd switches to it and starts its `/usr/lib/systemd/systemd`.

### Units enabled in the initrd

From mkosi's default initrd, by the links in `etc/systemd/system/*.wants/` and
`usr/lib/systemd/system/*.wants/` (targets that the initrd never reaches, such as
`multi-user.target` and `graphical.target`, are left out):

- `initrd.target`: `systemd-battery-check.service`, `systemd-pcrphase-initrd.service`
- `initrd-root-device.target`: `remote-cryptsetup.target`, `remote-veritysetup.target`
- `initrd-root-fs.target`: `systemd-repart.service`
- `sysinit.target`: `cryptsetup.target`, `integritysetup.target`, `veritysetup.target`,
  `dev-hugepages.mount`, `dev-mqueue.mount`, `proc-sys-fs-binfmt_misc.automount`,
  `sys-fs-fuse-connections.mount`, `sys-kernel-config.mount`, `sys-kernel-debug.mount`,
  `sys-kernel-tracing.mount`, `kmod-static-nodes.service`, `ldconfig.service`,
  `systemd-ask-password-console.path`, `systemd-binfmt.service`, `systemd-boot-random-seed.service`,
  `systemd-firstboot.service`, `systemd-hibernate-clear.service`, `systemd-hwdb-update.service`,
  `systemd-journal-catalog-update.service`, `systemd-journal-flush.service`,
  `systemd-journald.service`, `systemd-machine-id-commit.service`, `systemd-modules-load.service`,
  `systemd-pcrmachine.service`, `systemd-pcrphase-sysinit.service`, `systemd-pcrphase.service`,
  `systemd-random-seed.service`, `systemd-repart.service`, `systemd-sysctl.service`,
  `systemd-sysusers.service`, `systemd-tmpfiles-setup-dev-early.service`,
  `systemd-tmpfiles-setup-dev.service`, `systemd-tmpfiles-setup.service`,
  `systemd-tpm2-setup-early.service`, `systemd-tpm2-setup.service`,
  `systemd-udev-trigger.service`, `systemd-udevd.service`, `systemd-update-done.service`,
  `systemd-update-utmp.service`, `fips-crypto-policy-overlay.service`,
  `systemd-network-generator.service`, `systemd-pstore.service`; `systemd-sysext.service` and
  `systemd-confext.service` are linked here too, and masked by our archive
- `sockets.target`: `dbus.socket`, `systemd-bootctl.socket`, `systemd-coredump.socket`,
  `systemd-creds.socket`, `systemd-hostnamed.socket`, `systemd-initctl.socket`,
  `systemd-journald-dev-log.socket`, `systemd-journald.socket`, `systemd-pcrextend.socket`,
  `systemd-pcrlock.socket`, `systemd-sysext.socket`, `systemd-udevd-control.socket`,
  `systemd-udevd-kernel.socket`, `systemd-userdbd.socket`
- `timers.target`: `fstrim.timer`, `systemd-tmpfiles-clean.timer`

Generators: `systemd-bless-boot-generator`, `systemd-cryptsetup-generator`,
`systemd-debug-generator`, `systemd-fstab-generator`, `systemd-getty-generator`,
`systemd-gpt-auto-generator`, `systemd-hibernate-resume-generator`,
`systemd-integritysetup-generator`, `systemd-rc-local-generator`, `systemd-run-generator`,
`systemd-ssh-generator`, `systemd-system-update-generator`, `systemd-sysv-generator`,
`systemd-tpm2-generator`, `systemd-veritysetup-generator`.

## The installer's UKI

The installation ISO boots a UKI of its own (in 0.1.152: SHA256
`4357a7f1c0f1346c3b77800b73fe6e7b4f3416fc7682299deb46c14a27e761a8`), built on the same stub and
kernel, with its own `uki.zeroday` entry, and signed with the same keys. Today the firmware starts it
as `EFI/BOOT/BOOTX64.EFI` of the ISO's ESP. Its command line, one line in the UKI:

```
console=tty0 console=ttyS0,115200 quiet loglevel=3 nosoftlockup systemd.show_status=error
systemd.getty_auto=0 systemd.firstboot=off systemd.gpt_auto=0 systemd.import_credentials=no
lockdown=integrity module.sig_enforce=1
```

Its initrd differs from the appliance's:

- It is one zstd-compressed cpio, and it is the installer's whole system. It has no
  `/etc/initrd-release` and no `root=`, so systemd runs from it as the main system: there is no switch
  to another root, and no other root file system follows. `installer-units-0.1.152.txt` lists its
  unit files, unit links and generators.
- `systemd-sysext.service` and `systemd-confext.service` are masked here too, by the same links to
  `/dev/null` in `/etc/systemd/system`. They are the only masked units.
- `multi-user.target` starts `zwaf-installer@tty1.service` and `zwaf-installer@ttyS0.service`, which run
  `/usr/libexec/zwaf-installer`: the wizard mounts the ISO read-only, checks the appliance image on it
  against the SHA256 in the signed initrd, and after a typed confirmation writes it to the disk the
  administrator chose. That is the only thing in it meant to change a disk.
- `systemd-repart.service` is present and enabled, and does not run for the same reason: none of the
  directories its condition names exists.
