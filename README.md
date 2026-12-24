This repo is for review of requests for signing shim. To create a request for review:

- clone this repo (preferably fork it)
- edit the template below
- add the shim.efi to be signed
- add build logs
- add any additional binaries/certificates/SHA256 hashes that may be needed
- commit all of that
- tag it with a tag of the form "myorg-shim-arch-YYYYMMDD"
- push it to GitHub
- file an issue at https://github.com/rhboot/shim-review/issues with a link to your tag
- approval is ready when the "accepted" label is added to your issue

Note that we really only have experience with using GRUB2 or systemd-boot on Linux, so
asking us to endorse anything else for signing is going to require some convincing on
your part.

As of 27 June 2026, shims sent to Microsoft can only be signed by the Microsoft UEFI CA 2023. It is no longer possible to get your shim signed by the "old" Microsoft Corporation UEFI CA 2011 key. Up-to-date information from Microsoft about Secure Boot can be found here: https://support.microsoft.com/en-US/servicing/os/secure-boot/2026/02/updates-and-announcements

New signing requirements have also taken effect, and are available here: https://techcommunity.microsoft.com/blog/hardware-dev-center/updated-microsoft-uefi-signing-requirements/1062916 Please note that undergoing this shim review exempts you from yearly security audits, as long as your shim only hands off to open source boot loaders.

Hint: check the [docs](./docs/) directory in this repo for guidance on submission and getting your shim signed.

Here's the template:

*******************************************************************************
### What organization or people are asking to have this signed?
*******************************************************************************
Organization name and website:  
ZERODAY TECHNOLOGIES S.R.L. (Romania)
https://zer0day.ro (company), https://zwaf.zer0day.ro (product)

*******************************************************************************
### What's the legal data that proves the organization's genuineness?
The reviewers should be able to easily verify, that your organization is a legal entity, to prevent abuse.
Provide the information, which can prove the genuineness with certainty.
*******************************************************************************
Company/tax register entries or equivalent:  
(a link to the organization entry in your jurisdiction's register will do)  

Romanian Trade Register (ONRC):
- Name: ZERODAY TECHNOLOGIES SRL
- Tax ID (CUI): 50822407
- Trade Register number: J2024037823005
- EUID: ROONRC.J2024037823005
- Registered: 2024-11-05
- Public entry: https://listafirme.ro/zeroday-technologies-srl-50822407/

The public details of both your organization and the issuer in the EV certificate used for signing .cab files at Microsoft Hardware Dev Center File Signing Services.  
(**not** the CA certificate embedded in your shim binary)

Example:

```
Issuer: O=MyIssuer, Ltd., CN=MyIssuer EV Code Signing CA
Subject: C=XX, O=MyCompany, Inc., CN=MyCompany, Inc.
```

```
Issuer: CN=Certum Extended Validation Code Signing 2021 CA, O=Asseco Data Systems S.A., C=PL
Subject: CN=ZERODAY TECHNOLOGIES S.R.L., O=ZERODAY TECHNOLOGIES S.R.L., L=București, ST=București, C=RO,
         serialNumber=50822407, jurisdictionC=RO, businessCategory=Private Organization
```

*******************************************************************************
### What product or service is this for?
*******************************************************************************
ZWAF, a web application firewall and application delivery controller. It is offered as a hardware appliance, the
ZWAF R28 (key enrolment at the factory prepared; the first units ship with the first order), and ships as a virtual
appliance image for VMware vSphere, Proxmox/KVM, Nutanix AHV, OpenShift Virtualization, Azure and
AWS. The OS image is based on AlmaLinux 10, has a dm-verity protected read-only root and boots one signed UKI per
version through systemd-boot.

*******************************************************************************
### What's the justification that this really does need to be signed for the whole world to be able to boot it?
*******************************************************************************
A Microsoft-signed shim is needed where ZWAF boots on firmware that our customer, not ZERODAY, controls and that
trusts only Microsoft's keys:

- Customers' hypervisors: VMware vSphere, Proxmox VE (OVMF), Nutanix AHV and OpenShift Virtualization. Their default
  VM templates come with Microsoft's keys. Our customers do not enrol a vendor's PK, KEK or db on their virtualisation
  platform, and MOK enrolment needs a person at each VM's console. (A VM created with an empty key store, in setup
  mode, enrols our keys at its first start; few customers create VMs that way.)
- Microsoft Azure, where our images run with Secure Boot off today. Microsoft's page on custom Secure Boot UEFI keys
  (https://learn.microsoft.com/en-us/azure/virtual-machines/trusted-launch-secure-boot-custom-uefi) says the keys are
  customised only through Azure Compute Gallery resources, through the REST API, and that a Marketplace image must
  first be copied into the user's own gallery before its keys can change. The page's earlier version said it outright
  (archived on 2024-09-19:
  https://web.archive.org/web/20240919080954/https://learn.microsoft.com/en-us/azure/virtual-machines/trusted-launch-secure-boot-custom-uefi):
  "Binding UEFI keys for an Azure Marketplace image, or as part of VM deployment parameters, isn't currently
  supported". Our Azure customers deploy ZWAF from Azure Marketplace, so their VMs boot with Azure's default keys.

Our shim, signed by Microsoft UEFI CA 2023, boots where the firmware db holds that CA. VMs made from older templates
may hold only Microsoft UEFI CA 2011; their owners enrol the 2023 CA in the VM's db first (on Proxmox VE, the EFI
disk's option to enrol the updated Microsoft certificates: Hardware, EFI Disk, Disk Action, Enroll Updated
Certificates).

Where ZERODAY sets the keys, we use our own and need no shim: the ZWAF R28 hardware appliance (key enrolment at the
factory prepared; the first units ship with the first order), and AWS. The AWS images we publish carry our production keys in the AMI's UEFI store, so they need no shim.
Our images up to version 0.1.133 enrolled our field lab key (described under key custody below) as PK, KEK and db. No
appliance installed from them exists outside our company, so there is nothing to migrate to our production keys.

*******************************************************************************
### Why are you unable to reuse shim from another distro that is already signed?
*******************************************************************************
AlmaLinux's shim embeds AlmaLinux's CA, so it boots only binaries AlmaLinux signs. We boot systemd-boot (AlmaLinux
ships it unsigned) and one UKI per version: AlmaLinux's kernel unchanged, plus our initrd and a kernel command line
that carries the dm-verity root hash of that version. AlmaLinux does not sign that UKI, so we have to sign it
ourselves. MOK is not an option for cloud images (it needs a person at the console).

*******************************************************************************
### Who is the primary contact for security updates, etc.?
The security contacts need to be verified before the shim can be accepted. For subsequent requests, contact verification is only necessary if the security contacts or their PGP keys have changed since the last successful verification.

An authorized reviewer will initiate contact verification by sending each security contact a PGP-encrypted email containing random words.
You will be asked to post the contents of these mails in your `shim-review` issue to prove ownership of the email addresses and PGP keys.
Please upload the PGP keys to a well-known keyserver like keyserver.ubuntu.com and/or include them in the review as an .asc file, and point to them here.

*******************************************************************************
- Name: Teodor-Cristian RADOI
- Position: Founder and CEO
- Email address: teodor.radoi@zer0day.ro
- PGP key fingerprint: 83BB 439C 113F 5992 8710 F2E7 54EF C7F6 58A7 CA37
- File/keyserver location: teodor-radoi.asc in this repository; keyserver.ubuntu.com and keys.openpgp.org

*******************************************************************************
### Who is the secondary contact for security updates, etc.?
*******************************************************************************
- Name: Gunal Sadic
- Position: CTO
- Email address: gunal.sadic@zer0day.ro
- PGP key fingerprint: A883 F65E 2B8A 16B5 A099 8AAE E56C 9EED AA1A 93F5
- File/keyserver location: gunal-sadic.asc in this repository; keyserver.ubuntu.com and keys.openpgp.org

*******************************************************************************
### Were these binaries created from the 16.1 shim release tar?
Please create your shim binaries starting with the 16.1 shim release tar file: https://github.com/rhboot/shim/releases/download/16.1/shim-16.1.tar.bz2

This matches https://github.com/rhboot/shim/releases/tag/16.1 and contains the appropriate gnu-efi source.

Make sure the tarball is correct by verifying your download's checksum
(SHA256, SHA512) with the following ones:

```
46319cd228d8f2c06c744241c0f342412329a7c630436fce7f82cf6936b1d603  shim-16.1.tar.bz2
ca5f80e82f3b80b622028f03ef23105c98ee1b6a25f52a59c823080a3202dd4b9962266489296e99f955eb92e36ce13e0b1d57f688350006bba45f2718f159fb  shim-16.1.tar.bz2
```

Make sure that you've verified that your build process uses that file
as a source of truth (excluding external patches) and its checksum
matches. You can also further validate the release by checking the PGP
signature: there's [a detached
signature](https://github.com/rhboot/shim/releases/download/16.1/shim-16.1.tar.bz2.asc)

The release is signed by the maintainer Peter Jones - his master key
has the fingerprint `B00B48BC731AA8840FED9FB0EED266B70F4FEF10` and the
signing sub-key in the signature here has the fingerprint
`02093E0D19DDE0F7DFFBB53C1FD3F540256A1372`. A copy of his public key
is included here for reference:
[pjones.asc](https://github.com/rhboot/shim-review/blob/main/pjones.asc)

Once you're sure that the tarball you are using is correct and
authentic, please confirm this here with a simple *yes*.

A short guide on verifying public keys and signatures should be available in the [docs](./docs/) directory.
*******************************************************************************
Yes. The Dockerfile downloads shim-16.1.tar.bz2 from the GitHub release, checks its SHA256 and SHA512 and verifies
Peter Jones's signature (pjones.asc in this repository, key 0209 3E0D 19DD E0F7 DFFB B53C 1FD3 F540 256A 1372);
build.log shows all three checks.

*******************************************************************************
### URL for a repo that contains the exact code which was built to result in your binary:
Hint: If you attach all the patches and modifications that are being used to your application, you can point to the URL of your application here (*`https://github.com/YOUR_ORGANIZATION/shim-review`*).

You can also point to your custom git servers, where the code is hosted.
*******************************************************************************
https://github.com/ZERODAY-TECHNOLOGIES/shim-review (this repository). The shim source is the 16.1 release, unmodified: https://github.com/rhboot/shim/tree/16.1

*******************************************************************************
### What patches are being applied and why:
Mention all the external patches and build process modifications, which are used during your building process, that make your shim binary be the exact one that you posted as part of this application.
*******************************************************************************
None. Only build settings:
- CC='gcc -march=x86-64 -mtune=generic'. AlmaLinux 10's gcc builds for x86-64-v3 when no -march is given, and shim's
  Makefile gives none, so our earlier binaries (tag zeroday-shim-x86_64-20261218 and before) held BMI1, BMI2 and MOVBE
  instructions and stopped with #UD on a CPU older than Haswell. CC also reaches the gnu-efi that shim builds. The
  Dockerfile's check stage now disassembles the three binaries and fails on any instruction beyond baseline x86-64;
  systemd-boot/Dockerfile does the same for systemd-boot and the stub.
- POST_PROCESS_PE_FLAGS='-n -x': -n sets NX_COMPAT, -x makes shim's own NX compatibility checks fatal.
- VENDOR_CERT_FILE (our CA), DEFAULT_LOADER=\systemd-bootx64.efi, ENABLE_CODESIGN_EKU=1, SOURCE_DATE_EPOCH set to the
  16.1 release date for a reproducible build, and our SBAT entry in data/sbat.zeroday.csv.

shim 16.1 is the latest upstream release as of 2026-12-24 (17.0-rc1 is a release candidate); if a newer release
appears before review, we will rebuild on it.

*******************************************************************************
### Do you have the NX bit set in your shim? If so, is your entire boot stack NX-compatible and what testing have you done to ensure such compatibility?

See https://techcommunity.microsoft.com/t5/hardware-dev-center/nx-exception-for-shim-community/ba-p/3976522 for more details on the signing of shim without NX bit.
*******************************************************************************
Yes. shimx64.efi, mmx64.efi and fbx64.efi (all three in this repository) have NX_COMPAT (0x0100); our systemd-boot and systemd-stub have 0x0160;
the AlmaLinux kernel has NX_COMPAT.

The build runs shim's own NX checks as errors (post-process-pe -x). On 2026-12-24 we tested the submitted binaries
in QEMU 10.0.13 (TCG) with a swtpm TPM and Debian's OVMF 2025.02-8+deb13u1, Secure Boot on, with its normal firmware
(OVMF_CODE_4M.secboot.fd) and its strict NX one (OVMF_CODE_4M.secboot.strictnx.fd). Test keys stand in for
Microsoft's signature, our vendor key and our db key: the vendor key signed nothing for these tests. Every case is in
tests/ with its console log, the PCR 7 events where they were read, and the scripts.

CPU models, shim, systemd-boot and a UKI on our stub, to userspace. This UKI holds a small initrd that reports the
boot, and Debian's kernel, because AlmaLinux 10's kernel itself needs x86-64-v3:

| -cpu | shim of our earlier tag, normal firmware | this shim, normal firmware | this shim, strict NX |
|---|---|---|---|
| qemu64 | #UD | boots | boots |
| Nehalem | #UD | boots | boots |
| IvyBridge | #UD | boots | boots |
| Haswell | boots | boots | boots |
| max | boots | boots | boots |

mmx64.efi and fbx64.efi started directly on qemu64: the earlier ones stop with #UD, these run. With AlmaLinux's kernel
in the UKI, Haswell and max boot on both firmwares; on qemu64, Nehalem and IvyBridge shim, systemd-boot and the stub
run, and then the kernel's own EFI code stops with #UD (shrx). ZWAF is built from AlmaLinux 10 packages, so ZWAF needs
an x86-64-v3 CPU, whatever the shim does.

NX: a test program that calls code in its own data section, started by this shim, runs on the normal firmware and
stops with a page fault on the strict NX one, so there the section permissions that shim sets are enforced. This
firmware does not enforce NX everywhere: a control program, started without shim, ran code from pool memory on it.

The probe's matrix of 2026-12-15, repeated on the strict NX firmware (-cpu max) with this repository's systemd-boot,
stub and MokManager. Its UKI is a probe: the kernel of ZWAF 0.1.152 with the small initrd that reports the boot; the
release's own UKI is in the tests after the matrix. The shim in it is built by the same Dockerfile with a test CA in place of ours, since only our
vendor key could sign for the submitted one:
- booted as expected: M01 to M03 (db with our key, Microsoft's or both), M05 (db with UEFI CA 2011 only, shim signed
  2011 first), M14 (a newer SbatLevel with nothing of ours), M15 (AlmaLinux's systemd-boot and stub signed with the db
  key, no shim), M12b (an SbatLevel with systemd-stub.zeroday,2: our stub is at 2);
- refused as expected: M04 (db with UEFI CA 2011 only, shim signed by the 2023 stand-in), M06 (shim with only
  Microsoft's signature on firmware that trusts only our db), M07 (systemd-boot signed outside our CA), M10 (unsigned
  UKI), M11 to M13 (an SbatLevel that revokes systemd-boot.zeroday, systemd-stub.zeroday or shim.zeroday at its current
  generation), M12c (systemd-stub.zeroday,2 against a UKI on our generation 1 stub);
- observed: M08, M09, M16 and M17 booted (AlmaLinux's stub, AlmaLinux's systemd-boot, and a UKI signed with both our db
  key and the vendor key, under shim and without it).
All results were as expected at the first run. M18 and M19 of the probe were about shim 16.0 and were not repeated.

The release: on the strict NX firmware we booted the disk of ZWAF 0.1.152 from its first start until the appliance's
own boot check reported "good" (Secure Boot, lockdown, the dm-verity root, /var sealed to the TPM, all services), three
times: as released, without shim (F1); through shim, with its systemd-boot and UKI unchanged but for a test vendor
signature added as the third (F2); and through shim with the same kernel, initrd and command line on the stub in this
repository (F3, -cpu Haswell). The UKI of its installer starts through shim too (R3).

We have not tested on real hardware or on Azure with these binaries. Azure Trusted Launch comes once Microsoft has
signed the shim, before release.
*******************************************************************************
### What exact implementation of Secure Boot in GRUB2 do you have? (Either Upstream GRUB2 shim_lock verifier or Downstream RHEL/Fedora/Debian/Canonical-like implementation)
Skip this, if you're not using GRUB2.
*******************************************************************************
Not applicable: our chain has no GRUB2. shim loads systemd-boot, which loads UKIs.

*******************************************************************************
### Do you have fixes for all the following GRUB2 CVEs applied?
**Skip this, if you're not using GRUB2, otherwise make sure these are present and confirm with _yes_.**

* 2020 July - BootHole
  * Details: https://lists.gnu.org/archive/html/grub-devel/2020-07/msg00034.html
  * CVE-2020-10713
  * CVE-2020-14308
  * CVE-2020-14309
  * CVE-2020-14310
  * CVE-2020-14311
  * CVE-2020-15705
  * CVE-2020-15706
  * CVE-2020-15707
* March 2021
  * Details: https://lists.gnu.org/archive/html/grub-devel/2021-03/msg00007.html
  * CVE-2020-14372
  * CVE-2020-25632
  * CVE-2020-25647
  * CVE-2020-27749
  * CVE-2020-27779
  * CVE-2021-3418 (if you are shipping the shim_lock module)
  * CVE-2021-20225
  * CVE-2021-20233
* June 2022
  * Details: https://lists.gnu.org/archive/html/grub-devel/2022-06/msg00035.html, SBAT increase to 2
  * CVE-2021-3695
  * CVE-2021-3696
  * CVE-2021-3697
  * CVE-2022-28733
  * CVE-2022-28734
  * CVE-2022-28735
  * CVE-2022-28736
  * CVE-2022-28737
* November 2022
  * Details: https://lists.gnu.org/archive/html/grub-devel/2022-11/msg00059.html, SBAT increase to 3
  * CVE-2022-2601
  * CVE-2022-3775
* October 2023 - NTFS vulnerabilities
  * Details: https://lists.gnu.org/archive/html/grub-devel/2023-10/msg00028.html, SBAT increase to 4
  * CVE-2023-4693
  * CVE-2023-4692
* February 2025
  * Details: https://lists.gnu.org/archive/html/grub-devel/2025-02/msg00024.html, SBAT increase to 5
  * CVE-2024-45774
  * CVE-2024-45775
  * CVE-2024-45776
  * CVE-2024-45777
  * CVE-2024-45778
  * CVE-2024-45779
  * CVE-2024-45780
  * CVE-2024-45781
  * CVE-2024-45782
  * CVE-2024-45783
  * CVE-2025-0622
  * CVE-2025-0624
  * CVE-2025-0677
  * CVE-2025-0678
  * CVE-2025-0684
  * CVE-2025-0685
  * CVE-2025-0686
  * CVE-2025-0689
  * CVE-2025-0690
  * CVE-2025-1118
  * CVE-2025-1125
*******************************************************************************
Not applicable: our chain has no GRUB2. shim loads systemd-boot, which loads UKIs.

*******************************************************************************
### If shim is loading GRUB2 bootloader, and if these fixes have been applied, is the upstream global SBAT generation in your GRUB2 binary set to 5?
Skip this, if you're not using GRUB2, otherwise do you have an entry in your GRUB2 binary similar to:  
`grub,5,Free Software Foundation,grub,GRUB_UPSTREAM_VERSION,https://www.gnu.org/software/grub/`?
*******************************************************************************
Not applicable: our chain has no GRUB2. shim loads systemd-boot, which loads UKIs.

*******************************************************************************
### Were old shims hashes provided to Microsoft for verification and to be added to future DBX updates?
### Does your new chain of trust disallow booting old GRUB2 builds affected by the CVEs?
If you had no previous signed shim, say so here. Otherwise a simple _yes_ will do.
*******************************************************************************
Not applicable: this is our first shim; no earlier shim or GRUB2 of ours was ever signed.

*******************************************************************************
### If your boot chain of trust includes a Linux kernel:
### Is upstream commit [1957a85b0032a81e6482ca4aab883643b8dae06e "efi: Restrict efivar_ssdt_load when the kernel is locked down"](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=1957a85b0032a81e6482ca4aab883643b8dae06e) applied?
### Is upstream commit [75b0cea7bf307f362057cc778efe89af4c615354 "ACPI: configfs: Disallow loading ACPI tables when locked down"](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=75b0cea7bf307f362057cc778efe89af4c615354) applied?
### Is upstream commit [eadb2f47a3ced5c64b23b90fd2a3463f63726066 "lockdown: also lock down previous kgdb use"](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=eadb2f47a3ced5c64b23b90fd2a3463f63726066) applied?
Hint: upstream kernels should have all these applied, but if you ship your own heavily-modified older kernel version, that is being maintained separately from upstream, this may not be the case.  
If you are shipping an older kernel, double-check your sources; maybe you do not have all the patches, but ship a configuration, that does not expose the issue(s).
*******************************************************************************
Yes: we use AlmaLinux's 6.12 kernel unchanged, which has all three (they are upstream since 5.x).

*******************************************************************************
### How does your signed kernel enforce lockdown when your system runs with Secure Boot enabled?
Hint: If it does not, we are not likely to sign your shim.
*******************************************************************************
AlmaLinux's kernel is built with CONFIG_SECURITY_LOCKDOWN_LSM, CONFIG_SECURITY_LOCKDOWN_LSM_EARLY and
CONFIG_LOCK_DOWN_IN_EFI_SECURE_BOOT. Our signed UKI command line also sets lockdown=integrity and module.sig_enforce=1.
On a lab appliance booted with Secure Boot on, the kernel logs 'Kernel is locked down from command line' and our boot
check confirms integrity lockdown in /sys/kernel/security/lockdown at every start.

*******************************************************************************
### Do you build your signed kernel with additional local patches? What do they do?
*******************************************************************************
None. The kernel is AlmaLinux's kernel-core package, unchanged.

*******************************************************************************
### Do you use an ephemeral key for signing kernel modules?
### If not, please describe how you ensure that one kernel build does not load modules built for another kernel.
*******************************************************************************
Yes. AlmaLinux signs the modules of each kernel build with a key made for that build (the key ID changes with every
kernel version), and lockdown makes the kernel refuse unsigned modules. We add no out-of-tree modules.

*******************************************************************************
### If you use vendor_db functionality of providing multiple certificates and/or hashes please briefly describe your certificate setup.
### If there are allow-listed hashes please provide exact binaries for which hashes are created via file sharing service, available in public with anonymous access for verification.
*******************************************************************************
Not used: one CA certificate through VENDOR_CERT_FILE, no allow-listed hashes.

*******************************************************************************
### If you are re-using the CA certificate from your last shim binary, you will need to add the hashes of the previous GRUB2 binaries exposed to the CVEs mentioned earlier to vendor_dbx in shim. Please describe your strategy.
This ensures that your new shim+GRUB2 can no longer chainload those older GRUB2 binaries with issues.

If this is your first application or you're using a new CA certificate, please say so here.
*******************************************************************************
No, this is a new CA.

*******************************************************************************
### Is the Dockerfile in your repository the recipe for reproducing the building of your shim binary?
A reviewer should always be able to run `docker build .` to get the exact binary you attached in your application.

Hint: Prefer using *frozen* packages for your toolchain, since an update to GCC, binutils, gnu-efi may result in building a shim binary with a different checksum.

If your shim binaries can't be reproduced using the provided Dockerfile, please explain why that's the case, what the differences would be and what build environment (OS and toolchain) is being used to reproduce this build? In this case please write a detailed guide, how to setup this build environment from scratch.
*******************************************************************************
Yes: `docker build --no-cache --progress=plain .` rebuilds shim from the release tarball with a pinned AlmaLinux 10.3
toolchain and fails unless shimx64.efi, mmx64.efi and fbx64.efi match the committed ones. systemd-boot/ holds the same for our
systemd-boot and systemd-stub.

*******************************************************************************
### Which files in this repo are the logs for your build?
This should include logs for creating the buildroots, applying patches, doing the build, creating the archives, etc.
*******************************************************************************
build.log (shim) and systemd-boot/build.log.

*******************************************************************************
### What changes were made in the distro's secure boot chain since your SHIM was last signed?
For example, signing new kernel's variants, UKI, systemd-boot, new certs, new CA, etc..

Skip this, if this is your first application for having shim signed.
*******************************************************************************
None: first submission.

*******************************************************************************
### What is the SHA256 hash of your final shim binary?
*******************************************************************************
64901928a446e797404e3dc0ffed152be2ece19a8a3a05e94b199cd0fa789d2a

*******************************************************************************
### How do you manage and protect the keys used in your shim?
Describe the security strategy that is used for key protection. This can range from using hardware tokens like HSMs or Smartcards, air-gapped vaults, physical safes to other good practices.
*******************************************************************************
The CA key and the signing key were generated on 2026-12-16 in Azure Key Vault Premium as HSM-protected RSA 4096 keys,
not exportable, allowed to sign and verify only; no private key exists outside the HSM. The two of us generated them
together and signed a record of the ceremony. Soft-delete and purge protection are on.

Each key is usable only through its own Entra PIM group: membership is activated just in time, and the group holds
the Key Vault Crypto User role on that one key; no data role on the whole vault remains.
- The CA key: only Teodor-Cristian Radoi can activate it, with MFA and the approval of Gunal Sadic. It signs signing
  certificates and CRLs, nothing else.
- The signing key: either of us can activate it, with MFA and the approval of the other.

This is in place and we checked it on 2026-12-18: an activation without approval is refused, and Gunal Sadic cannot
reach the CA key. Issuing certificates and routine signing are therefore separate permissions on separate keys,
although both keys are in one vault.

One more key signs our binaries today, on firmware where ZERODAY sets the keys, and a second one did up to ZWAF
0.1.152. Neither is in the vault and neither is embedded in the shim. Neither certificate has an Extended Key Usage extension (they have basicConstraints
CA:TRUE and the two key identifiers, no key usage), and this shim is built with ENABLE_CODESIGN_EKU=1, so it refuses a binary that carries only
their signatures, even where the firmware db holds the certificates: in our tests shim refused the
systemd-boot and the UKI of ZWAF 0.1.152 as released, with both certificates in db (tests/, cases R1 and R2). An
earlier version of this answer said that shim accepts such a binary; that was wrong. Of these three keys only the
vendor key's signature counts under shim.
- The firmware db key "ZWAF Secure Boot db 2026" (RSA 2048). Its certificate is in the db of appliances that run with
  our own PK, KEK and db: the ZWAF R28 hardware appliance (key enrolment at the factory prepared; the first units
  ship with the first order), the AWS images we publish with our production keys, and appliances installed from our
  images after version 0.1.133 on a firmware in setup mode. It signs systemd-boot and every UKI: from
  0.1.153 on it is their only signature, from 0.1.134 to 0.1.152 it was the second.
- The field lab key "ZWAF LAB Secure Boot (not for products)" (RSA 2048). Appliances installed from our images up to
  version 0.1.133 enrolled it as their PK, KEK and db, so up to 0.1.152 it signed every image for customers, from
  0.1.134 on as the first of two signatures. Since 0.1.153 it signs none: no such appliance exists outside our company.
  The key itself is not destroyed yet.

Who can use them. The private keys of the db 2026 key, the field lab key, the PK and the KEK are files on ZERODAY's
release machine, in Teodor-Cristian Radoi's account, and only he can use them. A copy of the field lab key is kept
with the production keys; the PK and KEK also have an offline copy. The PK and KEK sign key database updates only,
never an image, and no build step mounts them. Builds use the db key read-only, alone in its directory,
only in signing and check steps that have no network. The build works this way since 2026-12-18, and 0.1.150 was the
first image built so. From then up to 0.1.152 four such steps also mounted the field lab key's volume, read-only; since
0.1.153 no build step mounts it. Until 2026-12-18 the image
build step (mkosi, with network) mounted the field lab key's volume writable, and the update bundle's signing steps
(without network) mounted the whole directory of our release key, which also holds the PK, KEK, db key and the copy of the field lab key; they now mount the release key file alone.

Who manages the vault. Teodor-Cristian Radoi owns the subscription that holds it and so holds its management-plane
rights; role changes there are recorded in the subscription's Activity log, and changes to the PIM groups in Entra's
audit logs.

The factory db prepared for the ZWAF R28 holds, beside our db certificate and our CA, Microsoft Corporation UEFI CA 2011 and
Microsoft Option ROM UEFI CA 2023 (for the option ROMs of network and storage cards); its dbx is left as the firmware
ships it.

The EV certificate is on a Certum hardware token.

*******************************************************************************
### Do you use EV certificates as embedded certificates in the shim?
A _yes_ or _no_ will do. There's no penalty for the latter.
*******************************************************************************
No.

*******************************************************************************
### Are you embedding a CA certificate in your shim?
A _yes_ or _no_ will do. There's no penalty for the latter. However,
if _yes_: does that certificate include the X509v3 Basic Constraints
to say that it is a CA? See the [docs](./docs/) for more guidance
about this.
*******************************************************************************
Yes: basicConstraints critical CA:TRUE, pathlen:0; keyUsage critical keyCertSign, cRLSign.

*******************************************************************************
### What certificates are embedded in your shim, and what are their key types and sizes?
For each certificate embedded in your shim, state whether it is newly
embedded in your shim or reused unchanged from your last accepted shim.
For each certificate in your shim, provide its algorithm
and key size.

Certificates newly embedded in your shim must use an RSA key with a modulus
of at least 4096 bits. Existing vendors reusing a certificate unchanged
are not required to replace it, but are strongly encouraged to replace
smaller RSA keys with 4096-bit or larger keys when they have an
appropriate opportunity to do so.
*******************************************************************************
One certificate: C=RO, O=ZERODAY TECHNOLOGIES S.R.L., CN=ZERODAY TECHNOLOGIES S.R.L. Secure Boot CA 2026, RSA 4096,
sha256WithRSAEncryption, valid 2026-12-16 to 2046-12-16 (zeroday-sb-ca-2026.der). It issued one signing certificate
(zeroday-sb-sign-2026.der in this repository, SHA256 3a5fa16057412e768f5acd96e2f4441a717b9188b252108360a71bc1b5ce9231:
CN=ZERODAY TECHNOLOGIES S.R.L. Secure Boot Signing 2026, RSA 4096, CA:FALSE, digitalSignature, codeSigning, valid
2026-12-16 to 2029-12-16), which is to sign exactly these binaries: systemd-boot, our UKIs (each holds our
systemd-stub, which is never signed on its own), the UKI of our installation ISO, and MokManager (mmx64.efi). Fallback
(fbx64.efi) is built but neither installed nor signed.

*******************************************************************************
### Do you add a vendor-specific SBAT entry to the SBAT section in each binary that supports SBAT metadata ( GRUB2, fwupd, fwupdate, systemd-boot, systemd-stub, shim + all child shim binaries )?
### Please provide the exact SBAT entries for all binaries you are booting directly through shim.
Hint: The history of SBAT and more information on how it works can be found [here](https://github.com/rhboot/shim/blob/main/SBAT.md). That document is large, so for just some examples check out [SBAT.example.md](https://github.com/rhboot/shim/blob/main/SBAT.example.md)

If you are using a downstream implementation of GRUB2 (e.g. from Fedora or Debian), make sure you have their SBAT entries preserved and that you **append** your own (don't replace theirs) to simplify revocation.

**Remember to post the entries of all the binaries. Apart from your bootloader, you may also be shipping e.g. a firmware updater, which will also have these.**

Hint: run `objcopy --dump-section .sbat=/dev/stdout YOUR_EFI_BINARY` to get these entries. Paste them here. Preferably surround each listing with three backticks (\`\`\`), so they render well.
*******************************************************************************
Yes. Every binary carries our vendor entry; systemd-boot and systemd-stub also keep AlmaLinux's, since we build them from AlmaLinux's sources.

shimx64.efi (mmx64.efi and fbx64.efi carry the same lines):
```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
shim,4,UEFI shim,shim,1,https://github.com/rhboot/shim
shim.zeroday,1,ZERODAY TECHNOLOGIES,shim,16.1,mailto:security@zer0day.ro
```
systemd-bootx64.efi:
```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-boot,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-boot.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
systemd-boot.zeroday,1,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
```
linuxx64.efi.stub (the text, then NUL bytes up to 1024 bytes):
```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-stub,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-stub.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
systemd-stub.zeroday,2,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
```
systemd-stub.zeroday is at generation 2 because the stub's SMBIOS fix (below) is a security fix: an SbatLevel with
systemd-stub.zeroday,2 revokes the UKIs built on our earlier stub (0.1.148 and 0.1.149). systemd-boot.zeroday stays
at 1.

Our UKI, here that of ZWAF 0.1.152, the release tested here (ukify merges the stub's entries, the kernel's and our
uki.zeroday entry; the kernel line follows the AlmaLinux kernel in each version):
```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-stub,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-stub.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
systemd-stub.zeroday,2,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
kernel.almalinux,1,AlmaLinux,kernel-core,6.12.0-264.28.1.el10_3.x86_64,mailto:security@almalinux.org
uki.zeroday,1,ZERODAY TECHNOLOGIES,zwaf,0.1.152,mailto:security@zer0day.ro
```
In the current release, ZWAF 0.1.154, only the last two lines differ: the kernel is 6.12.0-264.29.1.el10_3.x86_64 and
the version 0.1.154. 0.1.150 was the first version on a stub with systemd-stub.zeroday,2; 0.1.153 is the first on
exactly the stub in this repository, which adds stub-baseline-x86-64.patch.

The installer's UKI carries the same lines. The kernel command lines and the units of both initrds are in
uki/README.md.

*******************************************************************************
### If shim is loading GRUB2 bootloader, which modules are built into your signed GRUB2 image?
Skip this, if you're not using GRUB2.

Hint: this is about those modules that are in the binary itself, not the `.mod` files in your filesystem.
*******************************************************************************
Not applicable.

*******************************************************************************
### If you are using systemd-boot on arm64 or riscv, is the fix for [unverified Devicetree Blob loading](https://github.com/systemd/systemd/security/advisories/GHSA-6m6p-rjcq-334c) included?
*******************************************************************************
Not applicable: x86_64 only.

*******************************************************************************
### What is the origin and full version number of your bootloader (GRUB2 or systemd-boot or other)?
*******************************************************************************
systemd-boot 257 from AlmaLinux 10.3's source package systemd-257-33.el10.alma.2 (SHA256 8da506d9...5f27, signature
checked against the AlmaLinux 10 key), with all of AlmaLinux's patches and five small ones of ours:
sbat-almalinux.patch, our SBAT entry added next to AlmaLinux's; stub-sbat-padding.patch, a backport of upstream commit
b4a1854397e4 that pads the stub's .sbat to 1 KiB so the UKI's entries fit; stub-no-smbios-cmdline.patch, so that under
Secure Boot the stub ignores the SMBIOS string io.systemd.stub.kernel-cmdline-extra (see the next answers);
stub-sbat-generation.patch, which gives systemd-stub.zeroday generation 2 for that fix while systemd-boot.zeroday stays
at 1; and stub-baseline-x86-64.patch, which removes the stub's five instructions beyond baseline x86-64 (four tzcnt, one
popcnt, in the splash image code). The last three change only the stub: systemd-bootx64.efi stays the same binary
(SHA256 59f7ce50...c5422d), the stub is now 517596f8...382d07. We build only the EFI targets; recipe and log in
systemd-boot/.

*******************************************************************************
### If your shim launches any other components apart from your bootloader, please provide further details on what is launched.
Hint: The most common case here will be a firmware updater like fwupd.
*******************************************************************************
Only MokManager (mmx64.efi from this build, signed with our signing key). We do not install fallback
(fbx64.efi) on the ESP and do not sign it: shim runs from the removable path and starts systemd-boot directly through
DEFAULT_LOADER. Both are in this repository as the Dockerfile builds them, unsigned:

```
362da5831dcf2de2ff15e2fbaf84d30856f19aa5f7e9aa16423c4763818376a2  mmx64.efi
ec227494e7db657f9a71068f1422c67a0c0d16a72fec71da05065984b2a07cb4  fbx64.efi
```

*******************************************************************************
### If your GRUB2 or systemd-boot launches any other binaries that are not the Linux kernel in SecureBoot mode, please provide further details on what is launched and how it enforces Secureboot lockdown.
Skip this, if you're not using GRUB2 or systemd-boot.
*******************************************************************************
systemd-boot launches only our UKIs; we ship no addons, and under Secure Boot systemd-stub loads an addon only if shim
or the firmware verifies it. Under Secure Boot the stub also ignores a command line passed by systemd-boot, since our
UKIs carry their own. Upstream systemd 257's stub still appends the SMBIOS Type 11 string
io.systemd.stub.kernel-cmdline-extra to the command line (except in a confidential VM), and on a VM that string is
set by whoever controls the hypervisor. Our stub ignores it under Secure Boot (stub-no-smbios-cmdline.patch, see the
previous answer); ZWAF 0.1.150 was the first version built on it.

systemd-stub hands the initrd what it finds beside the UKI on the ESP: credentials and system and configuration
extensions. systemd 257 treats them so (AlmaLinux's patches do not change this code):
- Credentials: an encrypted credential is used only if it decrypts with the host key or the TPM2, with one exception.
  A credential encrypted with the null key, meant for machines without a TPM2, is refused only when the firmware
  reports a TPM2 and Secure Boot is on; with a TPM2 and Secure Boot off it is accepted with a warning, and on a
  machine without a TPM2 it is accepted (decrypt_credential_and_warn() in src/shared/creds-util.c).
- Extensions found in /.extra/ in the initrd get a strict image policy that requires a signed dm-verity root hash
  (src/sysext/sysext.c, image_policy_sysext_strict).

From 0.1.150 on, our image does not rely on either. The UKI's signed command line sets systemd.import_credentials=no,
so neither the initrd nor the system imports any credential (src/core/import-creds.c), with or without a TPM2; ZWAF
uses no system credential. The initrd masks systemd-sysext.service and systemd-confext.service, so it merges no
extension. Up to 0.1.149 the first part did not hold under Secure Boot: the stub appended the SMBIOS string after the
signed command line, and for a parameter given twice systemd takes the last value, so whoever set a VM's SMBIOS could
turn credential import back on. That is why the SMBIOS fix is a security fix and raised systemd-stub.zeroday to
generation 2.

What else is read from the ESP: systemd-boot reads loader/loader.conf (no menu, no editor), the boot entries, the boot
counters in the UKIs' file names and loader/random-seed; the stub adds what it finds beside the UKI (credentials and
extensions) to the initrd as /.extra archives, which the initrd leaves unused as above. None of it can change the
signed command line. The command line comes from mkosi.conf of the appliance image and the masks from its
mkosi.finalize; uki/README.md lists the command line of version 0.1.152 and its initrd's units.

*******************************************************************************
### How do the launched components prevent execution of unauthenticated code?
Summarize in one or two sentences, how your secure bootchain works on higher level.
*******************************************************************************
Firmware verifies shim; shim verifies systemd-boot and every UKI against our CA (codeSigning EKU required) and checks
SBAT; the UKI's signed command line carries the dm-verity root hash of the read-only root; the kernel runs in
integrity lockdown and loads only signed modules.

*******************************************************************************
### Does your shim load any loaders that support loading unsigned kernels (e.g. certain GRUB2 configurations)?
*******************************************************************************
No.

*******************************************************************************
### What kernel are you using? Which patches and configuration does it include to enforce Secure Boot?
*******************************************************************************
AlmaLinux 10.3 kernel-core (6.12.0-264.28.1.el10_3 in version 0.1.152, 6.12.0-264.29.1.el10_3 in 0.1.153 and 0.1.154), unchanged, inside our signed UKI. When AlmaLinux publishes a kernel
security update we build, sign and ship a new image.

*******************************************************************************
### What contributions have you made to help us review the applications of other applicants?
The reviewing process is meant to be a peer-review effort and the best way to have your application reviewed faster is to help with reviewing others. We are in most cases volunteers working on this venue in our free time, rather than being employed and paid to review the applications during our business hours. 

A reasonable timeframe of waiting for a review can reach 2-3 months. Helping us is the best way to shorten this period. The more help we get, the faster and the smoother things will go.

For newcomers, the applications labeled as [*easy to review*](https://github.com/rhboot/shim-review/issues?q=is%3Aopen+is%3Aissue+label%3A%22easy+to+review%22) are recommended to start the contribution process.
*******************************************************************************
We have reviewed these open submissions, each with a rebuild of the binaries:
- #603 Memtest86+: https://github.com/rhboot/shim-review/issues/603#issuecomment-7801395500
- #599 AmZetta Technologies: https://github.com/rhboot/shim-review/issues/599#issuecomment-7801423137
- #594 OpenText ZENworks: https://github.com/rhboot/shim-review/issues/594#issuecomment-7810873372
- #581 ZeronsoftN: https://github.com/rhboot/shim-review/issues/581#issuecomment-7810154545
- #605 Ivanti: https://github.com/rhboot/shim-review/issues/605#issuecomment-8005085684

*******************************************************************************
### Add any additional information you think we may need to validate this shim signing application.
*******************************************************************************
**What the vendor key signs.** systemd-boot, our UKIs (each holds our systemd-stub, the AlmaLinux kernel, our initrd
and the command line), the UKI of our installation ISO, and MokManager (mmx64.efi). Later also
the Microsoft-signed shim on the appliances that hold our own firmware keys (below). Nothing else: systemd-stub is
never signed on its own, and fallback (fbx64.efi) is built but neither installed nor signed.

The installation ISO boots a UKI of its own: AlmaLinux's kernel and the installer's initrd on our stub, with the
uki.zeroday entry, signed with the same keys as the appliance's UKIs. Today the firmware starts it directly as
EFI/BOOT/BOOTX64.EFI of the ISO's ESP. Its signed command line:

```
console=tty0 console=ttyS0,115200 quiet loglevel=3 nosoftlockup systemd.show_status=error systemd.getty_auto=0
systemd.firstboot=off systemd.gpt_auto=0 systemd.import_credentials=no lockdown=integrity module.sig_enforce=1
```

(one line in the UKI, wrapped here). Under shim, the plan is the appliance's layout: shim as EFI/BOOT/BOOTX64.EFI,
systemd-boot beside it, the installer's UKI in EFI/Linux, signed with the vendor key.

**Boot chain today and with this shim.** Today our images boot systemd-boot directly, on firmware where ZERODAY sets
the keys. From 0.1.153 on, systemd-boot and each UKI carry one signature, the db 2026 key's. From 0.1.134 to 0.1.152
they carried two, the field lab key's first and the db 2026 key's second; the firmware takes the first one its db
allows. Once Microsoft signs this shim, the image puts shim at
EFI/BOOT/BOOTX64.EFI with systemd-boot and MokManager beside it. We plan to append the vendor key's signature to
systemd-boot and the UKIs after the one they carry, so that the firmware of the appliances that start them directly
today keeps taking, and measuring into PCR 7, the same signature; MokManager carries the vendor key's alone.
Appliances that run with our own PK, KEK and db do not trust the Microsoft UEFI CA 2023, so we append a signature of
our own to the Microsoft-signed shim (cases M01 and M03, described in the NX answer), first the db 2026 key's. What
signs shim there once the db 2026 key is retired is the vendor key: on those appliances alone, its signature is
appended after Microsoft's. Shim 16.1 is required: in the probe of 2026-12-15, shim 16.0 refused the UKI's embedded
kernel and 16.1 booted it.

**PCR 7.** On an appliance with our own keys the shim adds two events to PCR 7. Read from the TCG event logs of the
0.1.152 disk (tests/pcr7/, cases P1, P3 and F2), after the unchanged SecureBoot, PK, KEK, db, dbx and separator events:

| | EV_EFI_VARIABLE_AUTHORITY events | PCR 7 (SHA256) in the test |
|---|---|---|
| Today, without shim | db (the certificate that allowed systemd-boot) | `05283e0ac95669ee63c2400b1b5922915eac336a100e8a09bcee79b01dad840b` |
| Through shim | db (the certificate that allowed shim), SbatLevel, MokListRT (our CA) | `bc7135093ae16e494ebd0fd488438d467c0af6599c226191eb1687f2e76a3aaf` |

Adding the vendor signature after those the files carry changes nothing by itself: the firmware still takes the signature
it took before, and PCR 7 stays the same (case P3, with the 0.1.152 files, where it was the third). The step to shim does change PCR 7, so an update that brings shim to an existing appliance must first
reseal what its TPM holds (the key of /var among them) to the new value. That is planned, not built yet: what
0.1.154 prepares the TPM for is a change of db or dbx (below), not this one. New
installations are sealed with shim in place, as in case F2, where the appliance sealed /var under shim at its first
start. The values above are of the test machine, where PK, KEK and part of db are test certificates. The db event also
differs between the two rows there, because a test key stands in for the db 2026 key on the shim; with the real key it
is the same certificate in both, and only the two new events are added.

**Firmware keys and dbx, per appliance generation.** This concerns only appliances whose firmware holds our own keys.
On machines with Microsoft's keys we change neither db nor dbx. The "planned" columns are not built yet; the status
below says what is.

| Appliances | PK, KEK and db today | Signature the firmware takes today | Planned in db | Planned in dbx |
|---|---|---|---|---|
| Installed from images up to 0.1.133 (none exists outside our company) | the field lab certificate, as all three | the field lab key's; from 0.1.153 on no image carries it, so these appliances cannot take the new releases | nothing planned | nothing planned |
| Installed from images 0.1.134 to 0.1.152 on a firmware in setup mode, and the AWS images (the published one is 0.1.152) | our production PK and KEK; db: db 2026, and our CA once an administrator has run the update of 0.1.154 | the db 2026 key's | the db 2026 certificate removed | the db 2026 certificate, only once no image carries its signature |
| Installed from images from 0.1.153 on, on a firmware in setup mode | our production PK and KEK; db: db 2026 and our CA | the db 2026 key's | as the row above | as the row above |
| ZWAF R28 hardware appliance (first units ship with the first order) | our production PK and KEK; db: db 2026, our CA, Microsoft Corporation UEFI CA 2011 and Microsoft Option ROM UEFI CA 2023 | the db 2026 key's | as the row above; the two Microsoft certificates stay | as the row above, beside the firmware's own dbx |

The order matters: a firmware refuses a file when dbx holds the certificate of any of its signatures, even if db
allows another one (in our tests OVMF refused a UKI signed with both the db key and the vendor key once the db
certificate was in dbx, case D1, and a shim that carries our db key's signature beside Microsoft's, case D3; started
through shim, that UKI still ran on its vendor signature, case D4). So our images stop carrying a key's signature before its certificate goes to dbx. If a single flawed image has to be revoked
on these appliances earlier, dbx takes the SHA256 Authenticode hashes of its systemd-boot or UKI instead (not built yet, see the status).

Status on 2026-12-24, with ZWAF 0.1.154:
- the KEK-signed db update: built in 0.1.154. On an installed appliance an administrator starts it, and it appends our
  CA to db. A change to db or dbx changes PCR 7, so before the write the appliance works out the new value and prepares
  its TPM keys for it. Tested in virtual machines on OVMF and on one EC2 instance, not on physical hardware;
- the KEK-signed dbx update: the same code takes one that adds certificates. It refuses one that holds hashes, so the
  revocation of a single image on these appliances is not built yet. We have issued no dbx update;
- the field lab key: it signs no image since 0.1.153, and no build step mounts it. Up to 2026-12-18 our image build, a
  step with network, mounted the volume that holds it writable (see the key custody answer). No migration is built,
  since no appliance that trusts the key exists outside our company. The key is not destroyed yet;
- an update is refused before it is installed if the appliance's firmware would not accept the signature of its UKI
  (built in 0.1.153; the installed version makes this check);
- not built yet, no date set: the step of an existing appliance to shim, the vendor key's signature on the boot files,
  the preparation of the TPM keys for a release that the firmware accepts through another db entry than today's, and
  with it the retirement of the db 2026 certificate (its removal from db, or its entry in dbx);
- none of this is part of the trust in this shim: it embeds our CA only, and refuses what only the db 2026 key or the
  field lab key signs.

**Revocation.** From 0.1.148 on, every binary that shim loads, directly or through systemd-boot, carries an SBAT entry
of ours, and every security fix in it raises that entry's generation: systemd-boot.zeroday for systemd-boot, systemd-stub.zeroday
for the stub (and so for every UKI built on it), uki.zeroday for what a UKI holds (its initrd, its command line, the
kernel it pins). In our tests, an SbatLevel that revoked systemd-boot.zeroday, systemd-stub.zeroday or shim.zeroday
made shim refuse systemd-boot, the UKI or itself (cases M11 to M13). The first such raise is already made:
systemd-stub.zeroday is at generation 2 for the stub's SMBIOS fix, so an SbatLevel with systemd-stub.zeroday,2 revokes
the UKIs built on our earlier stub (0.1.148 and 0.1.149; tested, cases M12b and M12c). The UKIs up to 0.1.147 are
built on AlmaLinux's stub and carry no entry of ours, and shim does not revoke a binary by an entry it does not carry. No UKI is signed with the
vendor key yet, so on machines that trust only Microsoft's keys shim refuses all of them anyway; on appliances with
our own keys, the UKIs up to 0.1.147 can be revoked only through dbx or by retiring the db 2026 key, both planned
(above). The raised generation reaches the machines so:

1. Machines that trust only Microsoft's keys: when a UKI or systemd-boot signed with the vendor key has to be revoked,
   we ask the shim maintainers to add our raised entry to the upstream SbatLevel revocations, which already hold
   vendor entries (shim 16.1's SbatLevel_Variable.txt has grub.debian,4 in
   2023012900 and 2024010900, grub.peimage,2 in 2024040900 and grub.proxmox,2 in 2025051000). Then we ship a new shim,
   through a new review, built with SBAT_AUTOMATIC_DATE set to that payload's date, so that it writes the payload to
   SbatLevel on every machine it boots. The submitted build leaves SBAT_AUTOMATIC_DATE at shim 16.1's default,
   2024040900. Our entry has to be in the upstream file: a later upstream payload without it, written by any newer
   shim, would replace one that only our shim carried.
   We have not sent such a request and see no need for one today: the vendor key has signed no UKI and no systemd-boot
   yet, and shim refuses one that carries only our other keys' signatures, so there is nothing to revoke.
2. Appliances that run with our own PK, KEK and db (the ZWAF R28 hardware appliance, the AWS images we publish with
   our production keys, appliances installed from our images after version 0.1.133 on a firmware in setup mode): a
   dbx update with the revoked binaries' hashes, signed with our KEK (which never signs an image), delivered with an
   image update and started by an administrator. This route is not complete: 0.1.154 has the mechanism, but it takes
   certificates only, not hashes (status above).

**An older A/B slot with an unrevoked UKI.** The appliance keeps the previous version's UKI on the ESP, so that a
failed update can fall back to it. That UKI is signed and, until it is revoked, boots if it is chosen. If its version
has a flaw, it is revoked like any other: through uki.zeroday (or the entry of the affected component) in SbatLevel on
machines that trust only Microsoft's keys, for the UKIs that carry our entries (0.1.148 on), and through dbx on
appliances with our own keys; then shim or the firmware refuses it wherever it is. In addition, an update removes the
UKIs whose generations it revokes from the ESP once the new version is confirmed (its boot blessed by systemd's boot
assessment); before that, a failed trial still falls back to the previous version. This shipped in ZWAF 0.1.150,
the first version on the new stub: once confirmed, it removes the UKIs of 0.1.149 and older from
the ESP (it counts a UKI without our entry as generation 1). It stops only the automatic fallback to a revoked UKI; it
is not itself a revocation. The appliance also keeps a security version floor in the TPM, raised after a blessed boot
(0.1.150 raised it to 3); it is checked when an update is staged, and it is not part of the TPM unseal policy, so
it does not stop an older UKI already on the ESP from booting.

If the signing key were compromised: we revoke its certificate, put it in vendor_dbx of a new shim (a new review),
raise shim.zeroday's generation so that our earlier shims no longer start, and sign with a new signing key issued by
the CA. If the CA key were compromised: a new CA and a new shim embedding it, a request to Microsoft to add the hashes
of our earlier shims to dbx, and shim.zeroday's generation raised.

*******************************************************************************
### AI-assisted submission declaration
*******************************************************************************
Did you use generative-AI tools to prepare any material in this submission?
If yes, identify the tools and the material they assisted with.

Confirm that a responsible human has reviewed and understands the entire
submission; is responsible for its correctness, security, reproducibility,
provenance, and license compliance; and will answer review questions directly.

See [docs/ai-assisted-submissions.md](docs/ai-assisted-submissions.md) for the policy.
*******************************************************************************
Yes. We designed the boot chain and the product, and made the decisions in this submission. We used Claude
(Anthropic) in Claude Code as an assistant: under our direction it wrote most of the build recipes and test scripts and
the key ceremony tool, and helped draft these answers, which I reviewed and edited. I, Teodor-Cristian Radoi, reviewed
the whole submission, understand it, am responsible for its correctness, security, reproducibility, provenance and
licence compliance, and will answer review questions myself.
