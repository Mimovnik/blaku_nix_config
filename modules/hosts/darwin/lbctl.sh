#!/usr/bin/env bash
set -euo pipefail

readonly launchctl_bin="/bin/launchctl"
readonly sudo_bin="/usr/bin/sudo"
readonly service="org.nixos.linux-builder"
readonly plist="/Library/LaunchDaemons/$service.plist"

usage() {
  printf '%s\n' \
    "Usage:" \
    "  lbctl start" \
    "  lbctl stop" \
    "  lbctl restart" \
    "  lbctl status"
}

is_loaded() {
  "$launchctl_bin" print "system/$service" >/dev/null 2>&1
}

require_root() {
  if [ "$EUID" -ne 0 ]; then
    exec "$sudo_bin" "$0" "$@"
  fi
}

require_plist() {
  if [ ! -f "$plist" ]; then
    printf 'Missing plist: %s\n' "$plist" >&2
    exit 1
  fi
}

case "${1:-}" in
  start)
    require_root "$@"
    require_plist

    if is_loaded; then
      printf 'linux-builder is already loaded\n'
    else
      "$launchctl_bin" bootstrap system "$plist"
    fi

    "$launchctl_bin" kickstart -k "system/$service"
    printf 'linux-builder started\n'
    ;;

  stop)
    require_root "$@"

    if is_loaded; then
      "$launchctl_bin" bootout "system/$service"
      printf 'linux-builder stopped\n'
    else
      printf 'linux-builder is already stopped\n'
    fi
    ;;

  restart)
    require_root "$@"
    require_plist

    if is_loaded; then
      "$launchctl_bin" bootout "system/$service"
    fi

    "$launchctl_bin" bootstrap system "$plist"
    "$launchctl_bin" kickstart -k "system/$service"
    printf 'linux-builder restarted\n'
    ;;

  status)
    if is_loaded; then
      printf 'linux-builder is running/loaded\n'
      "$launchctl_bin" print "system/$service"
    else
      printf 'linux-builder is stopped/unloaded\n'
      exit 3
    fi
    ;;

  "" | -h | --help | help)
    usage
    ;;

  *)
    printf 'Unknown command: %s\n' "$1" >&2
    usage >&2
    exit 2
    ;;
esac
