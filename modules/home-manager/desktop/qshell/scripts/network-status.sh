set -euo pipefail

iwctl_bin="${IWCTL_BIN:-iwctl}"

devices="$("$iwctl_bin" device list 2>/dev/null | sed 's/\x1B\[[0-9;]*m//g' || true)"
device="$(
  awk '
    ($3 == "on" || $3 == "off") && $NF == "station" {
      if ($3 == "on") {
        selected = $1
        exit
      }
      if (fallback == "")
        fallback = $1
    }
    END { print selected != "" ? selected : fallback }
  ' <<<"$devices"
)"
powered="$(awk -v device="$device" '$1 == device { print $3; exit }' <<<"$devices")"

state="off"
if [[ "$powered" == "on" ]]; then
  station="$("$iwctl_bin" station "$device" show 2>/dev/null | sed 's/\x1B\[[0-9;]*m//g' || true)"
  # iwd already reports the network while it is still connecting to it.
  case "$(awk '$1 == "State" { print $2; exit }' <<<"$station")" in
    connected | roaming) state="connected" ;;
    connecting) state="connecting" ;;
    *) state="disconnected" ;;
  esac
  ssid="$(
    awk '/Connected network/ {
      sub(/^.*Connected network[[:space:]]+/, "")
      print
      exit
    }' <<<"$station"
  )"
else
  ssid="Wi-Fi off"
fi

printf '%s\n%s\n%s\n%s\n' "${ssid:-Disconnected}" "${powered:-off}" "$device" "$state"
