#!/usr/bin/env bash
set -euo pipefail

# Sunshine captures the whole desktop. Match its shape to the client before
# connecting, since changing the video resolution alone leaves black bars.
configure_savior() {
  ssh -T -o ConnectTimeout=8 savior bash -s -- "$@" <<'REMOTE'
set -euo pipefail
SWAYSOCK=$(systemctl --user show-environment | sed -n 's/^SWAYSOCK=//p')
export SWAYSOCK

restore_panel() {
  swaymsg -q output eDP-1 enable power on
  swaymsg -q output "$1" unplug
}

case "$1" in
  panel) swaymsg -q output eDP-1 power on ;;
  restore) restore_panel "$2" ;;
  wide)
    if ! swaymsg -rt get_outputs | jq -e '[.[] | select(.active).name] == ["eDP-1"]' >/dev/null; then
      echo "Expected just savior's laptop panel. Check for another active display." >&2
      exit 1
    fi
    swaymsg -q create_output
    screen=$(swaymsg -rt get_outputs | jq -er '.[] | select(.active).name | select(startswith("HEADLESS-"))')
    trap 'restore_panel "$screen"' ERR
    swaymsg -q output "$screen" mode 2560x1440@60Hz scale 1.5
    swaymsg -q output eDP-1 disable
    swaymsg -q 'workspace --no-auto-back-and-forth number 2'
    printf '%s\n' "$screen"
    ;;
esac
REMOTE
}

if swaymsg -rt get_outputs | jq -e '.[] | select(.active and .name == "HDMI-A-1")' >/dev/null; then
  resolution=2560x1440
  screen=$(configure_savior wide)
  trap 'configure_savior restore "$screen"' EXIT
  swaymsg -q focus output HDMI-A-1
else
  resolution=2560x1600
  configure_savior panel
fi

# Leave room for protocol headers within Tailscale's 1280-byte MTU.
moonlight stream savior Desktop --display-mode fullscreen --resolution "$resolution" \
  --fps 60 --bitrate 35000 --packet-size 1200 --video-codec HEVC --video-decoder hardware "$@"
