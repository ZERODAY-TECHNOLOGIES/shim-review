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
ZWAF, a web application firewall and application delivery controller. It ships as a hardware appliance (ZWAF R28)
and as a virtual appliance image for VMware vSphere, Proxmox/KVM, Nutanix AHV, OpenShift Virtualization, Azure and
AWS. The OS image is based on AlmaLinux 10, has a dm-verity protected read-only root and boots one signed UKI per
version through systemd-boot.

*******************************************************************************
### What's the justification that this really does need to be signed for the whole world to be able to boot it?
*******************************************************************************
Our appliance image has to boot with Secure Boot on firmware we do not control: Azure Trusted Launch and AWS, and
hypervisors whose VM templates ship Microsoft's keys and never enter setup mode. There we cannot enrol our own
PK/KEK/db, and MOK enrolment needs a person at each console, which does not work for cloud images. A shim signed by
the Microsoft UEFI CA 2023 is the only way to boot there with Secure Boot on. On our own R28 hardware we enrol our keys
at the factory.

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
None. Only build settings: VENDOR_CERT_FILE (our CA), DEFAULT_LOADER=\systemd-bootx64.efi, ENABLE_CODESIGN_EKU=1,
POST_PROCESS_PE_FLAGS=-n (NX_COMPAT), SOURCE_DATE_EPOCH set to the 16.1 release date for a reproducible build, and our
SBAT entry in data/sbat.zeroday.csv. shim 16.1 is the latest upstream release as of 2026-12-16; if a newer
release appears before review, we will rebuild on it.

*******************************************************************************
### Do you have the NX bit set in your shim? If so, is your entire boot stack NX-compatible and what testing have you done to ensure such compatibility?

See https://techcommunity.microsoft.com/t5/hardware-dev-center/nx-exception-for-shim-community/ba-p/3976522 for more details on the signing of shim without NX bit.
*******************************************************************************
Yes. shimx64.efi, mmx64.efi and fbx64.efi have NX_COMPAT (0x0100); our systemd-boot and systemd-stub have 0x0160;
the AlmaLinux kernel has NX_COMPAT. We booted the whole chain (shim, systemd-boot, UKI) in QEMU with OVMF (edk2
20260221) and swtpm, with test keys, in a matrix of 19 cases. We will repeat it on Azure Trusted Launch and our R28
hardware before release.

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
toolchain and fails unless the result matches the committed shimx64.efi. systemd-boot/ holds the same for our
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
41b979a5ab2fcbf201f584ef644138fc25207493e57313c8571e3cca2ec625db

*******************************************************************************
### How do you manage and protect the keys used in your shim?
Describe the security strategy that is used for key protection. This can range from using hardware tokens like HSMs or Smartcards, air-gapped vaults, physical safes to other good practices.
*******************************************************************************
Both keys (CA and signing) were generated on 2026-12-16 in an Azure Key Vault Premium HSM, RSA 4096, not exportable,
sign and verify only; no private key exists outside the HSM. Access is through Entra PIM roles that need MFA and the
approval of the other security contact; the two of us created them together and signed a record of the ceremony.
Soft-delete and purge protection are on. The EV certificate is on a Certum hardware token.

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
(RSA 4096, CA:FALSE, codeSigning, valid to 2029-12-16), which signs systemd-boot, MokManager and our UKIs.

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
Our UKI (example: version 0.1.148; kernel line follows the AlmaLinux kernel in that version):
```
sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md
systemd-stub,1,The systemd Developers,systemd,257,https://systemd.io/
systemd-stub.almalinux,1,AlmaLinux Kitten,systemd,257-33.el10.alma.2-g6a45444,mailto:security@almalinux.org
systemd-stub.zeroday,1,ZERODAY TECHNOLOGIES,systemd,257-33.el10.alma.2.zeroday,mailto:security@zer0day.ro
kernel.almalinux,1,AlmaLinux,kernel-core,6.12.0-264.27.1.el10_3.x86_64,mailto:security@almalinux.org
uki.zeroday,1,ZERODAY TECHNOLOGIES,zwaf,0.1.148,mailto:security@zer0day.ro
```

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
systemd-boot 257 from AlmaLinux 10.3's source package systemd-257-33.el10.alma.2 (SHA256 8da506d9...7f27, signature
checked against the AlmaLinux 10 key), with all of AlmaLinux's patches and two small ones of ours: our SBAT entry added next to AlmaLinux's, and a backport
of upstream commit b4a1854397e4 that pads the stub's .sbat to 1 KiB so the UKI's entries fit. We build only the EFI
targets; recipe and log in systemd-boot/.

*******************************************************************************
### If your shim launches any other components apart from your bootloader, please provide further details on what is launched.
Hint: The most common case here will be a firmware updater like fwupd.
*******************************************************************************
Only MokManager (mmx64.efi from this build, signed with our signing key). We do not install fallback
(fbx64.efi) on the ESP: shim runs from the removable path and starts systemd-boot directly through DEFAULT_LOADER.

*******************************************************************************
### If your GRUB2 or systemd-boot launches any other binaries that are not the Linux kernel in SecureBoot mode, please provide further details on what is launched and how it enforces Secureboot lockdown.
Skip this, if you're not using GRUB2 or systemd-boot.
*******************************************************************************
systemd-boot launches only our UKIs; we ship no addons, and under Secure Boot systemd-stub loads an addon only if shim
or the firmware verifies it. Credentials found next to the UKI go to systemd's encrypted credential store and are used
only if they decrypt with the appliance's TPM2; sealed-to-nothing credentials are refused with Secure Boot on. System
and configuration extensions from the ESP extend only the initrd, and systemd 257 requires their dm-verity root hash
to carry a signature the kernel trusts. Our image goes further: its initrd masks systemd-sysext and systemd-confext, and the signed command line sets
systemd.import_credentials=no, so nothing from the ESP but the signed UKI is used.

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
AlmaLinux 10.3 kernel-core (6.12.0-264.27.1.el10_3 in our next version), unchanged, inside our signed UKI. When AlmaLinux publishes a kernel
security update we build, sign and ship a new image.

*******************************************************************************
### What contributions have you made to help us review the applications of other applicants?
The reviewing process is meant to be a peer-review effort and the best way to have your application reviewed faster is to help with reviewing others. We are in most cases volunteers working on this venue in our free time, rather than being employed and paid to review the applications during our business hours. 

A reasonable timeframe of waiting for a review can reach 2-3 months. Helping us is the best way to shorten this period. The more help we get, the faster and the smoother things will go.

For newcomers, the applications labeled as [*easy to review*](https://github.com/rhboot/shim-review/issues?q=is%3Aopen+is%3Aissue+label%3A%22easy+to+review%22) are recommended to start the contribution process.
*******************************************************************************
We reproduced and reviewed two open submissions:
- #603 Memtest86+: https://github.com/rhboot/shim-review/issues/603#issuecomment-7801395500
- #599 AmZetta Technologies: https://github.com/rhboot/shim-review/issues/599#issuecomment-7801423137

*******************************************************************************
### Add any additional information you think we may need to validate this shim signing application.
*******************************************************************************
Today our images boot systemd-boot directly, signed with our own db key, on firmware where we enrol our keys. Once
Microsoft signs this shim, the image puts shim at EFI/BOOT/BOOTX64.EFI with systemd-boot and MokManager beside it,
signed with the key under the CA embedded in this shim. After Microsoft signs shim we will append a second signature with our own db key, so our R28 hardware and VMs
enrolled with our keys (which do not trust the Microsoft UEFI CA) keep booting it; we tested this dual-signed form in
QEMU/OVMF. Shim 16.1 is required: our tests show shim 16.0 refuses the UKI's embedded kernel, 16.1 boots it.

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
