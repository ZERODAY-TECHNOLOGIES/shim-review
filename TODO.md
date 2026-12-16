# Before the tag (delete this file before tagging)

The build is tested with a throwaway test CA only. Nothing below is in the repository yet.

## After the key ceremony

- [x] `zeroday-sb-ca-2026.der` at the repository root: the real vendor CA, DER, from the
      ceremony (RSA-4096, CA:TRUE critical). Check it with
      `openssl x509 -inform der -in zeroday-sb-ca-2026.der -noout -text`.
- [x] Build: `docker build --no-cache --target artifacts --output out .` and copy
      `out/shimx64.efi` to the repository root.
- [x] Rebuild from nothing: `docker build --no-cache --progress=plain . 2>&1 | tee build.log`.
      It must end with "the build matches the committed binary". Run it once more on another
      machine if possible.
- [x] Commit `shimx64.efi` and `build.log` (the log of the matching run).
- [ ] SHA256 of the final shimx64.efi into README.md (asked twice in the form).
- [ ] `.sbat` and DllCharacteristics of the final binary copied from build.log.

## After the EV code signing certificate (Certum)

- [x] Issuer and subject of the EV certificate for the second question of the form
      ("The public details of both your organization and the issuer in the EV certificate").

## Before opening the issue

- [ ] README.md answers written by the responsible human submitter, including the
      AI-assisted submission declaration.
- [x] Both security contacts have PGP keys on keyserver.ubuntu.com and keys.openpgp.org:
      Teodor-Cristian RADOI 83BB439C113F59928710F2E754EFC7F658A7CA37,
      Gunal Sadic A883F65E2B8A16B5A0998AAEE56C9EEDAA1A93F5.
- [x] Their exported public keys as .asc files here (teodor-radoi.asc, gunal-sadic.asc).
- Note: shim 16.1 or later only, never 16.0. Under 16.0 the AlmaLinux stub cannot load its
  kernel; 16.1 caches the sections it verified and loads it. So the systemd PR #174 is optional
  hardening for us, not a requirement.
- [x] Our systemd-boot and systemd-stub builds (SBAT `systemd-boot.zeroday`,
      `systemd-stub.zeroday`) with their sources and build instructions: `systemd-boot/`
      (AlmaLinux 257-33, no PR #174, AlmaLinux's SBAT entry kept next to ours, unsigned
      binaries and build.log).
- [ ] Tag `zeroday-shim-x86_64-YYYYMMDD`, push, open the issue with the tag link.
