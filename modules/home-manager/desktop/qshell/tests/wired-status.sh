set -euo pipefail

root_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$root_dir/tests/fixtures"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

printf '#!%s\n' "$BASH" >"$work_dir/ip"
cat >>"$work_dir/ip" <<'EOS'
set -euo pipefail

[[ "$*" == "-o address show dev enp34s0 scope global" ]] || exit 2
[[ -z "${ADDRESS_FIXTURE:-}" ]] || cat "$ADDRESS_FIXTURE"
EOS
chmod +x "$work_dir/ip"

# Each fixture line is a path below /sys/class/net followed by its content.
run_case() {
  local fixture="$1"
  local address_fixture="$2"
  local expected="$3"
  local net_dir="$work_dir/$fixture"
  local path value actual

  mkdir -p "$net_dir"
  while read -r path value; do
    mkdir -p "$net_dir/${path%/*}"
    printf '%s\n' "$value" >"$net_dir/$path"
  done <"$fixture_dir/$fixture.txt"

  actual="$(
    ADDRESS_FIXTURE="${address_fixture:+$fixture_dir/$address_fixture.txt}" \
      IP_BIN="$work_dir/ip" \
      SYS_CLASS_NET="$net_dir" \
      bash "$root_dir/scripts/wired-status.sh"
  )"

  if [[ "$actual" != "$expected" ]]; then
    printf 'wired-status case %s (address: %s) failed\nexpected:\n%s\nactual:\n%s\n' \
      "$fixture" "${address_fixture:-none}" "$expected" "$actual" >&2
    return 1
  fi
}

run_case wired-connected wired-address $'connected\nenp34s0\n192.0.2.50/24\n1000'
run_case wired-connected "" $'no-ipv4\nenp34s0\n\n1000'
run_case wired-connected wired-address-no-ipv4 $'no-ipv4\nenp34s0\n\n1000'
run_case wired-degraded wired-address-no-ipv4 $'no-ipv4\nenp34s0\n\n100'
run_case wired-degraded wired-address $'degraded\nenp34s0\n192.0.2.50/24\n100'
run_case wired-unknown-speed wired-address $'connected\nenp34s0\n192.0.2.50/24'
run_case wired-second-port wired-address $'connected\nenp34s0\n192.0.2.50/24\n2500'
run_case wired-disconnected wired-address $'disconnected\nenp34s0'
run_case wired-none wired-address 'disconnected'
