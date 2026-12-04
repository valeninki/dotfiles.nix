#!/usr/bin/env bash
# One-time split of the shared SOPS files (secrets.yaml, host-secrets.yaml)
# into the host-scoped files defined in .sops.yaml, and re-scoping of
# attic.yaml to desktop only. Run it on desktop, which can decrypt every legacy
# file, from the repository root:
#
#   doas env PATH="$PATH" \
#     SOPS_AGE_KEY_CMD="ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key" \
#     bash secrets/migrate-host-scoped.sh
#
# Plaintext only travels through pipes: nothing is printed or written
# unencrypted. The legacy files are left untouched.
# amneziawg/w2_private_key has no consumer left and is not carried over.
set -euo pipefail
umask 077
trap 'rm -f secrets/*.yaml.tmp' EXIT

if [ ! -f .sops.yaml ] || [ ! -f secrets/secrets.yaml ] || [ ! -f secrets/host-secrets.yaml ]; then
  echo "run this from the repository root" >&2
  exit 1
fi
for f in secrets/desktop.yaml secrets/thinkpad.yaml secrets/awg-client.yaml secrets/pi.yaml; do
  if [ -e "$f" ]; then
    echo "$f already exists; refusing to overwrite it" >&2
    exit 1
  fi
done

desktop_doc='{amneziawg: {desktop_private_key: $s.amneziawg.desktop_private_key}}'
thinkpad_doc='{amneziawg: {thinkpad_private_key: $s.amneziawg.thinkpad_private_key}}'
awg_client_doc='{amneziawg: $h.amneziawg}'
pi_doc='{pi: $h.pi, garage: $s.garage}'

# legacy FILTER: FILTER builds a document from $s (secrets.yaml) and
# $h (host-secrets.yaml).
legacy() {
  jq -cS -n \
    --slurpfile s <(sops decrypt --output-type json secrets/secrets.yaml) \
    --slurpfile h <(sops decrypt --output-type json secrets/host-secrets.yaml) \
    "\$s[0] as \$s | \$h[0] as \$h | ($1)
     | if any(.. ; . == null) then error(\"a value is missing\") else . end"
}

# split TARGET FILTER; sops picks the recipients from .sops.yaml.
split() {
  legacy "$2" |
    sops encrypt --filename-override "$1" --input-type json --output-type yaml >"$1.tmp"
  chmod 0644 "$1.tmp"
  chown --reference=.sops.yaml "$1.tmp" # run as root: keep the files user-owned
  mv "$1.tmp" "$1"
  echo "$1: written"
}

split secrets/desktop.yaml "$desktop_doc"
split secrets/thinkpad.yaml "$thinkpad_doc"
split secrets/awg-client.yaml "$awg_client_doc"
split secrets/pi.yaml "$pi_doc"

# attic.yaml keeps its path; drop every recipient but desktop and re-encrypt
# it under a new data key.
attic_before=$(sops decrypt --output-type json secrets/attic.yaml | jq -cS . | sha256sum)
sops updatekeys --yes secrets/attic.yaml
sops rotate --in-place secrets/attic.yaml
chown --reference=.sops.yaml secrets/attic.yaml
attic_after=$(sops decrypt --output-type json secrets/attic.yaml | jq -cS . | sha256sum)
if [ "$attic_before" != "$attic_after" ]; then
  echo "secrets/attic.yaml: content changed while re-keying" >&2
  exit 1
fi
echo "secrets/attic.yaml: re-keyed, decrypts on this host, content unchanged"

# Recipients per file, compared with what .sops.yaml prescribes.
expect() {
  local file=$1
  shift
  local got want
  got=$(grep -o 'recipient: age1[a-z0-9]*' "$file" | cut -d' ' -f2 | sort | paste -sd' ')
  want=$(printf '%s\n' "$@" | sort | paste -sd' ')
  if [ "$got" != "$want" ]; then
    echo "$file: unexpected recipients: $got" >&2
    exit 1
  fi
  echo "$file: $# recipient(s), as expected"
}
desktop=$(sed -n 's/^ *- &desktop //p' .sops.yaml)
thinkpad=$(sed -n 's/^ *- &thinkpad //p' .sops.yaml)
pi=$(sed -n 's/^ *- &pi //p' .sops.yaml)
expect secrets/desktop.yaml "$desktop"
expect secrets/attic.yaml "$desktop"
expect secrets/thinkpad.yaml "$thinkpad"
expect secrets/awg-client.yaml "$desktop" "$thinkpad"
expect secrets/pi.yaml "$pi"
expect secrets/pi-cups.yaml "$pi"

# Desktop reads back its own files and compares them with the legacy values
# without printing either.
same() {
  if ! cmp -s <(sops decrypt --output-type json "$1" | jq -cS .) <(legacy "$2"); then
    echo "$1: does not match the legacy values" >&2
    exit 1
  fi
  echo "$1: decrypts on this host and matches the legacy values"
}
same secrets/desktop.yaml "$desktop_doc"
same secrets/awg-client.yaml "$awg_client_doc"

# The thinkpad and pi files must stay unreadable here; check them on their own
# hosts with `sops decrypt secrets/<file>.yaml >/dev/null`.
for f in secrets/thinkpad.yaml secrets/pi.yaml secrets/pi-cups.yaml; do
  if sops decrypt "$f" >/dev/null 2>&1; then
    echo "$f: decrypts on desktop, which is not a recipient" >&2
    exit 1
  fi
  echo "$f: does not decrypt on this host, as expected"
done
