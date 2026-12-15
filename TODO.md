# Before the tag (delete this file before tagging)

The build is tested with a throwaway test CA only. Nothing below is in the repository yet.

## After the key ceremony

- [ ] `zeroday-sb-ca-2026.der` at the repository root: the real vendor CA, DER, from the
      ceremony (RSA-4096, CA:TRUE critical). Check it with
      `openssl x509 -inform der -in zeroday-sb-ca-2026.der -noout -text`.
- [ ] Build: `docker build --no-cache --target artifacts --output out .` and copy
      `out/shimx64.efi` to the repository root.
- [ ] Rebuild from nothing: `docker build --no-cache --progress=plain . 2>&1 | tee build.log`.
      It must end with "the build matches the committed binary". Run it once more on another
      machine if possible.
- [ ] Commit `shimx64.efi` and `build.log` (the log of the matching run).
- [ ] SHA256 of the final shimx64.efi into README.md (asked twice in the form).
- [ ] `.sbat` and DllCharacteristics of the final binary copied from build.log.

## After the EV code signing certificate (Certum)

- [ ] Issuer and subject of the EV certificate for the second question of the form
      ("The public details of both your organization and the issuer in the EV certificate").

## Before opening the issue

- [ ] README.md answers written by the responsible human submitter, including the
      AI-assisted submission declaration.
- [ ] Both security contacts: PGP keys on keyserver.ubuntu.com and/or as .asc files here.
- [ ] Our systemd-boot and systemd-stub builds (SBAT `systemd-boot.zeroday`,
      `systemd-stub.zeroday`) published with their sources and build instructions.
- [ ] Tag `zeroday-shim-x86_64-YYYYMMDD`, push, open the issue with the tag link.
