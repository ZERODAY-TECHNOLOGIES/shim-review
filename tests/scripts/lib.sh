# common paths; /w = shim-604 (host), /keys = shim-probe/keys (test keys, ro), /a = zwaf-image-out (ro), /work = volume shim604-work
set -euo pipefail
W=/w; K=/keys; V=/work; S=$V/signed; OWNER=00000000-0000-0000-0000-000000000000
FW=/usr/share/OVMF
export MTOOLS_SKIP_CHECK=1
die() { echo "ERROR: $*" >&2; exit 1; }
sign() { # IN OUT KEY [KEY...]: appends one signature per key; every one checked
  local in="$1" out="$2" k n; shift 2; cp "$in" "$out.t"
  for k in "$@"; do sbsign --key $K/$k.key --cert $K/$k.crt --output "$out.u" "$out.t" >/dev/null 2>&1 || die "sbsign $k"; mv "$out.u" "$out.t"; done
  mv "$out.t" "$out"
  n=$(sbverify --list "$out" 2>/dev/null | grep -c '^signature [0-9]')
  echo "$(basename "$out"): $n signature(s): $* $(sha256sum < "$out" | cut -c1-16)"
}
