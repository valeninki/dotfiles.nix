import Quickshell
import Quickshell.I3
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import QtQuick

Scope {
  id: root

  required property var runtimeConfig

  property string networkTooltipString: "Disconnected"
  property string networkDevice: ""
  property bool networkEnabled: false
  property string networkState: "disconnected"
  property bool networkRefreshPending: false
  property string wiredState: "disconnected"
  property string wiredTooltipString: "Disconnected"
  property bool wiredRefreshPending: false
  // A usable link wins over one that is still coming up; cable before Wi-Fi.
  readonly property string activeNetwork: wiredState === "connected" || wiredState === "degraded"
    ? "wired" : networkState === "connected" ? "wifi"
    : wiredState === "no-ipv4" ? "wired"
    : networkState === "connecting" ? "wifi" : "none"
  readonly property PwNode audioSink: Pipewire.defaultAudioSink
  readonly property PwNode audioSource: Pipewire.defaultAudioSource
  property int volumeLevel: 0
  property bool volumeMuted: false
  property bool volumeInitialized: false
  property bool microphoneMuted: false
  property bool microphoneInitialized: false
  property string brightnessLevel: "--"
  property bool brightnessInitialized: false
  property bool brightnessRefreshPending: false
  property string brightnessTooltipString: "--"
  property string ramUsage: "--"
  property string ramTooltipString: "--"
  property string batteryLevel: "--"
  property string batteryStatus: "Discharging"
  property bool acOnline: false
  property bool powerProfileAvailable: false
  property string activePowerProfile: "balanced"
  readonly property string activePowerProfileIcon: activePowerProfile === "performance"
    ? "󰓅" : activePowerProfile === "power-saver" ? "󰌪" : "󰾆"
  property bool isCharging: batteryStatus === "Charging"
  property bool isLow: batteryStatus === "Discharging"
    && Number(batteryLevel) >= 0 && Number(batteryLevel) <= 15
  property string calendarTooltipString: ""
  property bool calendarYearly: false
  // Prefer a playing player, then a paused one. Stopped players have no active session.
  readonly property var activeMediaPlayer: {
    const players = Mpris.players.values
    let paused = null
    for (let i = 0; i < players.length; i++) {
      const player = players[i]
      if (player.playbackState === MprisPlaybackState.Playing)
        return player
      if (!paused && player.playbackState === MprisPlaybackState.Paused)
        paused = player
    }
    return paused
  }
  readonly property bool hasActiveMedia: activeMediaPlayer !== null
  readonly property string playbackStatus: !activeMediaPlayer ? ""
    : activeMediaPlayer.playbackState === MprisPlaybackState.Playing ? "Playing" : "Paused"
  readonly property string trackTitle: activeMediaPlayer ? activeMediaPlayer.trackTitle : ""
  readonly property string trackArtist: activeMediaPlayer ? activeMediaPlayer.trackArtist : ""
  readonly property bool canControl: activeMediaPlayer ? activeMediaPlayer.canControl : false
  readonly property bool canToggleMedia: canControl && activeMediaPlayer.canTogglePlaying
  readonly property bool canGoNext: canControl && activeMediaPlayer.canGoNext
  readonly property bool canGoPrevious: canControl && activeMediaPlayer.canGoPrevious
  property string focusedWindowTitle: ""
  property string focusedWindowAppId: ""
  property bool focusedWindowRefreshPending: false

  signal osdRequested(string type, var value)

  onAudioSinkChanged: {
    volumeInitialized = false
    updateVolume()
  }

  onAudioSourceChanged: {
    microphoneInitialized = false
    updateMicrophone()
  }

  onVolumeLevelChanged: {
    if (volumeInitialized)
      osdRequested("volume", volumeLevel)
  }

  onVolumeMutedChanged: {
    if (volumeInitialized)
      osdRequested("volume", volumeLevel)
  }

  onBrightnessLevelChanged: {
    if (brightnessInitialized)
      osdRequested("brightness", brightnessLevel)
  }

  onMicrophoneMutedChanged: {
    if (microphoneInitialized)
      osdRequested("microphone", microphoneMuted)
  }

  function toggleMedia() {
    if (canToggleMedia)
      activeMediaPlayer.togglePlaying()
  }

  function nextMedia() {
    if (canGoNext)
      activeMediaPlayer.next()
  }

  function previousMedia() {
    if (canGoPrevious)
      activeMediaPlayer.previous()
  }

  function formatCalendar(text, highlightToday) {
    const escaped = text.replace(/\s+$/, "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
    if (!highlightToday)
      return "<pre style=\"margin: 0\">" + escaped + "</pre>"

    const day = String(new Date().getDate())
    const dayPattern = new RegExp("(^|\\s)(" + day + ")(?=\\s|$)", "m")
    const highlighted = escaped.replace(
      dayPattern,
      "$1<font color=\"" + runtimeConfig.base0D + "\"><b>$2</b></font>"
    )

    return "<pre style=\"margin: 0\">" + highlighted + "</pre>"
  }

  function findFocusedWindow(node) {
    if (node.focused)
      return node

    const childLists = [ node.nodes || [], node.floating_nodes || [] ]
    for (let i = 0; i < childLists.length; i++) {
      for (let j = 0; j < childLists[i].length; j++) {
        const focused = findFocusedWindow(childLists[i][j])
        if (focused)
          return focused
      }
    }

    return null
  }

  function toggleCalendarView() {
    calendarYearly = !calendarYearly
    calendarTooltipProcess.running = false
    calendarTooltipProcess.running = true
  }

  // Unbinding a node reports zero volume, so only read nodes that are ready.
  function updateVolume() {
    if (!audioSink?.ready || !audioSink.audio)
      return
    volumeLevel = Math.round(audioSink.audio.volume * 100)
    volumeMuted = audioSink.audio.muted
    volumeInitialized = true
  }

  function updateMicrophone() {
    if (!audioSource?.ready || !audioSource.audio)
      return
    microphoneMuted = audioSource.audio.muted
    microphoneInitialized = true
  }

  function adjustBrightness(step) {
    if (!runtimeConfig.backlightEnabled || !Number.isFinite(step) || step === 0)
      return

    const current = Number(brightnessLevel)
    if (!brightnessInitialized || !Number.isFinite(current)) {
      refreshBrightness()
      return
    }
    const level = Math.max(1, Math.min(100, Math.round(current + step)))
    const delta = level - current
    if (delta === 0)
      return

    brightnessLevel = String(level)
    brightnessAdjustProcess.command = [runtimeConfig.brightnessctl, "set",
      Math.abs(delta) + (delta > 0 ? "%+" : "%-")]
    brightnessAdjustProcess.startDetached()
    brightnessSettleTimer.restart()
  }

  function setBrightness(percent) {
    if (!runtimeConfig.backlightEnabled || !Number.isFinite(percent))
      return

    const level = Math.max(1, Math.min(100, Math.round(percent)))
    brightnessInitialized = true
    brightnessLevel = String(level)
    brightnessSetProcess.command = [runtimeConfig.brightnessctl, "set", level + "%"]
    brightnessSetProcess.startDetached()
    brightnessSettleTimer.restart()
  }

  function toggleNetwork() {
    if (!runtimeConfig.iwdEnabled || !networkDevice)
      return

    networkEnabled = !networkEnabled
    networkState = networkEnabled ? "connecting" : "off"
    networkTooltipString = networkEnabled ? "Connecting..." : "Wi-Fi off"
    networkToggleProcess.command = [
      runtimeConfig.iwctl,
      "device",
      networkDevice,
      "set-property",
      "Powered",
      networkEnabled ? "on" : "off"
    ]
    networkToggleProcess.startDetached()
    networkRefreshTimer.restart()
  }

  function refreshNetwork() {
    if (!runtimeConfig.iwdEnabled)
      return
    if (networkDetailsProcess.running)
      networkRefreshPending = true
    else
      networkDetailsProcess.running = true
  }

  function refreshWired() {
    if (!runtimeConfig.wiredEnabled)
      return
    if (wiredProcess.running)
      wiredRefreshPending = true
    else
      wiredProcess.running = true
  }

  function formatWiredTooltip(state, device, address, speed) {
    const lines = device ? [device] : []
    if (state === "disconnected")
      return lines.concat("Disconnected").join("\n")

    const mbps = Number(speed)
    const link = !mbps ? "Unknown speed"
      : mbps >= 1000 ? mbps / 1000 + " Gbps" : mbps + " Mbps"
    return lines.concat(address || "No IPv4 address",
      mbps > 0 && mbps < 1000 ? link + " (degraded)" : link).join("\n")
  }

  function refreshBrightness() {
    if (!runtimeConfig.backlightEnabled)
      return
    if (brightnessProcess.running)
      brightnessRefreshPending = true
    else
      brightnessProcess.running = true
  }

  function refreshRamTooltip() {
    if (!ramTooltipProcess.running)
      ramTooltipProcess.running = true
  }

  function refreshCalendar() {
    if (!calendarTooltipProcess.running)
      calendarTooltipProcess.running = true
  }

  function openVolumeControl() {
    volumeControlProcess.startDetached()
  }

  function refreshPowerProfile() {
    if (!powerProfileReadProcess.running && !powerProfileWriteProcess.running)
      powerProfileReadProcess.running = true
  }

  function setPowerProfile(target) {
    if (!powerProfileAvailable || powerProfileWriteProcess.running)
      return
    const kernelValue = target === "performance" ? "performance"
      : target === "balanced" ? "balanced"
      : target === "power-saver" ? "low-power" : ""
    if (!kernelValue)
      return
    powerProfileWriteProcess.command = [runtimeConfig.shell, "-c",
      'printf "%s\n" "$1" > /sys/firmware/acpi/platform_profile',
      "power-profile-write", kernelValue]
    powerProfileWriteProcess.running = true
  }

  function poweroff() {
    shutdownProcess.startDetached()
  }

  function reboot() {
    restartProcess.startDetached()
  }

  Process {
    id: networkDetailsProcess
    command: [ root.runtimeConfig.networkStatus ]

    stdout: StdioCollector {
      onStreamFinished: {
        const details = text.trim().split("\n").map(line => line.trim())
        root.networkTooltipString = details[0] || "Disconnected"
        root.networkEnabled = details[1] === "on"
        root.networkDevice = details[2] || ""
        root.networkState = details[3] || "disconnected"
      }
    }

    onRunningChanged: {
      if (!running && root.networkRefreshPending) {
        root.networkRefreshPending = false
        linkRefreshTimer.start()
      }
    }
  }

  Process {
    id: networkToggleProcess
  }

  Process {
    id: wiredProcess
    command: [ root.runtimeConfig.wiredStatus ]

    stdout: StdioCollector {
      onStreamFinished: {
        const details = text.split("\n")
        if (!["connected", "degraded", "no-ipv4", "disconnected"].includes(details[0]))
          return
        root.wiredState = details[0]
        root.wiredTooltipString = root.formatWiredTooltip(
          details[0], details[1], details[2], details[3])
      }
    }

    onRunningChanged: {
      if (!running && root.wiredRefreshPending) {
        root.wiredRefreshPending = false
        linkRefreshTimer.start()
      }
    }
  }

  Process {
    id: linkMonitorProcess
    command: [ root.runtimeConfig.ip, "-o", "monitor", "link", "address" ]
    running: root.runtimeConfig.wiredEnabled || root.runtimeConfig.iwdEnabled

    stdout: SplitParser {
      onRead: linkRefreshTimer.start()
    }

    onStarted: linkRefreshTimer.start()
    onRunningChanged: {
      if (!running)
        linkMonitorRestartTimer.start()
    }
  }

  PwObjectTracker {
    objects: [ root.audioSink, root.audioSource ]
  }

  Connections {
    target: root.audioSink
    function onReadyChanged() { root.updateVolume() }
  }

  Connections {
    target: root.audioSink?.audio ?? null
    function onVolumesChanged() { root.updateVolume() }
    function onMutedChanged() { root.updateVolume() }
  }

  Connections {
    target: root.audioSource
    function onReadyChanged() { root.updateMicrophone() }
  }

  Connections {
    target: root.audioSource?.audio ?? null
    function onMutedChanged() { root.updateMicrophone() }
  }

  Process {
    id: brightnessProcess
    command: [ root.runtimeConfig.brightnessctl, "-m" ]

    stdout: StdioCollector {
      onStreamFinished: {
        const fields = text.trim().split(",")
        const level = fields.length > 3 ? Number(fields[3].replace("%", "")) : NaN
        if (Number.isFinite(level)) {
          root.brightnessLevel = String(Math.max(1, Math.min(100, Math.round(level))))
          root.brightnessInitialized = true
        }
        root.brightnessTooltipString = fields.length > 4
          ? fields[0] + ": " + fields[2] + " / " + fields[4] + " (" + fields[3] + ")"
          : "--"
      }
    }

    onRunningChanged: {
      if (!running && root.brightnessRefreshPending) {
        root.brightnessRefreshPending = false
        brightnessPendingTimer.start()
      }
    }
  }

  Process {
    id: brightnessMonitorProcess
    command: [ root.runtimeConfig.udevadm, "monitor", "--udev", "--subsystem-match=backlight" ]
    running: root.runtimeConfig.backlightEnabled

    stdout: SplitParser {
      onRead: root.refreshBrightness()
    }

    onStarted: root.refreshBrightness()
    onRunningChanged: {
      if (!running)
        brightnessMonitorRestartTimer.start()
    }
  }

  Process {
    id: brightnessAdjustProcess
  }

  Process {
    id: brightnessSetProcess
  }

  Process {
    id: ramProcess
    command: [
      root.runtimeConfig.shell,
      "-c",
      root.runtimeConfig.free
        + " | "
        + root.runtimeConfig.awk
        + " '/Mem:/ {printf(\"%.0f\", $3/$2 * 100.0)}'"
    ]

    stdout: StdioCollector {
      onStreamFinished: root.ramUsage = text.trim() || "--"
    }
  }

  Process {
    id: ramTooltipProcess
    command: [
      root.runtimeConfig.shell,
      "-c",
      root.runtimeConfig.free
        + " -h | "
        + root.runtimeConfig.awk
        + " '/^Mem:/ {print $3 \" / \" $2}'"
    ]

    stdout: StdioCollector {
      onStreamFinished: root.ramTooltipString = text.trim() || "--"
    }
  }

  Process {
    id: powerProfileReadProcess
    command: [root.runtimeConfig.shell, "-c",
      'if [ -r /sys/firmware/acpi/platform_profile ]; then '
        + 'IFS= read -r profile < /sys/firmware/acpi/platform_profile; '
        + 'printf "%s\n" "$profile"; fi']

    stdout: StdioCollector {
      onStreamFinished: {
        const profile = text.trim()
        root.powerProfileAvailable = ["performance", "balanced", "low-power"].includes(profile)
        if (root.powerProfileAvailable)
          root.activePowerProfile = profile === "low-power" ? "power-saver" : profile
      }
    }
  }

  Process {
    id: powerProfileWriteProcess
    onRunningChanged: {
      if (!running)
        powerProfileSettleTimer.restart()
    }
  }

  Process {
    id: batteryProcess
    command: [
      root.runtimeConfig.shell, "-c",
      'battery_dir="/sys/class/power_supply/$1"; '
        + 'if [ ! -r "$battery_dir/capacity" ] || [ ! -r "$battery_dir/status" ]; then '
        + 'printf "%s\n" -- Unknown 0; exit 0; fi; '
        + 'IFS= read -r capacity < "$battery_dir/capacity" || capacity=--; '
        + 'IFS= read -r status < "$battery_dir/status" || status=Unknown; '
        + 'ac_found=0; ac_online=0; '
        + 'for ac in /sys/class/power_supply/AC*/online; do '
        + '[ -r "$ac" ] || continue; ac_found=1; '
        + 'IFS= read -r value < "$ac" || value=0; '
        + 'if [ "$value" = 1 ]; then ac_online=1; break; fi; done; '
        + 'if [ "$ac_found" = 0 ] && [ "$status" = Charging ]; then ac_online=1; fi; '
        + 'printf "%s\n" "$capacity" "$status" "$ac_online"',
      "battery-poll", root.runtimeConfig.batteryDevice
    ]

    stdout: StdioCollector {
      onStreamFinished: {
        const lines = text.trim().split("\n")
        const level = Number(lines[0])
        root.batteryLevel = Number.isInteger(level) && level >= 0 && level <= 100
          ? String(level) : "--"
        root.batteryStatus = ["Charging", "Discharging", "Full", "Not charging"].includes(lines[1])
          ? lines[1] : "Unknown"
        root.acOnline = lines[2] === "1"
      }
    }
  }

  Process {
    id: calendarTooltipProcess
    command: [
      root.runtimeConfig.env,
      "LC_TIME=en_GB.UTF-8",
      root.runtimeConfig.cal,
      root.calendarYearly ? "-y" : "-m"
    ]

    stdout: StdioCollector {
      onStreamFinished: root.calendarTooltipString = root.formatCalendar(text, !root.calendarYearly)
    }
  }

  Process {
    id: volumeControlProcess
    command: [ root.runtimeConfig.pavucontrol ]
  }

  Process {
    id: focusedWindowProcess
    command: [ root.runtimeConfig.swaymsg, "-t", "get_tree", "-r" ]

    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const focused = root.findFocusedWindow(JSON.parse(text))
          root.focusedWindowTitle = focused && focused.name ? focused.name : ""
          root.focusedWindowAppId = focused
            ? (focused.app_id || focused.window_properties?.class || "")
            : ""
        } catch (_) {
          root.focusedWindowTitle = ""
          root.focusedWindowAppId = ""
        }

        if (root.focusedWindowRefreshPending) {
          root.focusedWindowRefreshPending = false
          focusedWindowRefreshTimer.restart()
        }
      }
    }
  }

  Process {
    id: shutdownProcess
    command: [
      root.runtimeConfig.systemdRun,
      "--user",
      "--collect",
      "--quiet",
      "--unit=quickshell-poweroff",
      root.runtimeConfig.gracefulSystemAction,
      "poweroff"
    ]
  }

  Process {
    id: restartProcess
    command: [
      root.runtimeConfig.systemdRun,
      "--user",
      "--collect",
      "--quiet",
      "--unit=quickshell-reboot",
      root.runtimeConfig.gracefulSystemAction,
      "reboot"
    ]
  }

  I3IpcListener {
    id: focusedWindowListener
    onIpcEvent: function(event) {
      if (event.type === "window" || event.type === "workspace")
        focusedWindowRefreshTimer.restart()
    }
  }

  Timer {
    interval: 0
    running: true
    onTriggered: focusedWindowListener.subscriptions = [ "window", "workspace" ]
  }

  Timer {
    id: focusedWindowRefreshTimer
    interval: 50
    repeat: false
    onTriggered: {
      if (!focusedWindowProcess.running)
        focusedWindowProcess.running = true
      else
        root.focusedWindowRefreshPending = true
    }
  }

  Timer {
    id: powerProfileSettleTimer
    interval: 250
    onTriggered: root.refreshPowerProfile()
  }

  Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      root.refreshPowerProfile()
      if (!ramProcess.running)
        ramProcess.running = true
    }
  }

  Timer {
    id: brightnessMonitorRestartTimer
    interval: 5000
    onTriggered: brightnessMonitorProcess.running = true
  }

  Timer {
    id: brightnessSettleTimer
    interval: 200
    onTriggered: root.refreshBrightness()
  }

  Timer {
    id: brightnessPendingTimer
    interval: 0
    onTriggered: root.refreshBrightness()
  }

  // start() leaves a running timer alone, so bursts of link events coalesce.
  Timer {
    id: linkRefreshTimer
    interval: 250
    onTriggered: {
      root.refreshWired()
      root.refreshNetwork()
    }
  }

  Timer {
    id: linkMonitorRestartTimer
    interval: 5000
    onTriggered: linkMonitorProcess.running = true
  }

  Timer {
    id: networkRefreshTimer
    interval: 1000
    repeat: false
    onTriggered: root.refreshNetwork()
  }

  Timer {
    interval: 60000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      root.refreshCalendar()
      if (root.runtimeConfig.batteryEnabled && !batteryProcess.running)
        batteryProcess.running = true
    }
  }

  Component.onCompleted: focusedWindowRefreshTimer.start()
}
