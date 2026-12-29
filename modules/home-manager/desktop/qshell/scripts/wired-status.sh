set -euo pipefail

ip_bin="${IP_BIN:-ip}"
net_dir="${SYS_CLASS_NET:-/sys/class/net}"

interface=""
carrier=0
address=""

for path in "$net_dir"/*; do
  # Only interfaces backed by hardware have a device link; this skips VPNs,
  # bridges and other virtual links without a name list.
  [[ -e "$path/device" && ! -e "$path/wireless" && ! -e "$path/phy80211" ]] || continue
  [[ "$(cat "$path/type" 2>/dev/null || true)" == 1 ]] || continue

  candidate="${path##*/}"
  # Reading carrier fails while the interface is administratively down.
  if [[ "$(cat "$path/carrier" 2>/dev/null || true)" != 1 ]]; then
    interface="${interface:-$candidate}"
    continue
  fi

  candidate_address="$(
    "$ip_bin" -o address show dev "$candidate" scope global 2>/dev/null | awk '
      $3 == "inet" && ipv4 == "" { ipv4 = $4 }
      END { print ipv4 }
    ' || true
  )"
  if [[ "$carrier" == 0 || -n "$candidate_address" ]]; then
    interface="$candidate"
    carrier=1
    address="$candidate_address"
  fi
  [[ -z "$address" ]] || break
done

state="disconnected"
speed=""
if [[ "$carrier" == 1 ]]; then
  state="connected"
  speed="$(cat "$net_dir/$interface/speed" 2>/dev/null || true)"
  # Drivers report -1 when the speed is unknown.
  if [[ ! "$speed" =~ ^[1-9][0-9]*$ ]]; then
    speed=""
  elif ((speed < 1000)); then
    state="degraded"
  fi
  # Without an address the link speed is secondary.
  [[ -n "$address" ]] || state="no-ipv4"
fi

printf '%s\n%s\n%s\n%s\n' "$state" "$interface" "$address" "$speed"
