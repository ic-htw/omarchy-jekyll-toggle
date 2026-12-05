#!/usr/bin/env bash
set -Eeuo pipefail

readonly SCRIPT_DIR="$(dirname -- "$(readlink -f -- "$0")")"
source "$SCRIPT_DIR/jekyll-common.sh"

start_jekyll() {
  if [[ -z $SITE_DIR || ! -f $SITE_DIR/Gemfile ]]; then
    notify-send -u critical "Jekyll" "Site directory is not configured or has no Gemfile. Run install.sh again."
    return 1
  fi

  systemctl --user reset-failed "$JEKYLL_UNIT" 2>/dev/null || true
  if systemd-run --user --quiet --collect \
      --unit="${JEKYLL_UNIT%.service}" \
      --description="Jekyll dev server for ${SITE_DIR##*/}" \
      --working-directory="$SITE_DIR" \
      --setenv=PATH="$PATH" \
      -- bundle exec jekyll serve -H 0.0.0.0 -P "$PORT" --incremental; then
    notify-send "Jekyll" "Starting ${SITE_DIR##*/} on port $PORT"
  else
    notify-send -u critical "Jekyll" "Could not start the server"
    return 1
  fi
}

stop_jekyll() {
  if systemctl --user stop "$JEKYLL_UNIT"; then
    notify-send "Jekyll" "Stopped"
  else
    notify-send -u critical "Jekyll" "Stop failed"
    return 1
  fi
}

declare -a options
case $(jekyll_unit_state) in
  active|activating|reloading)
    options=("Stop" "Open in browser" "Logs")
    ;;
  *)
    options=("Start" "Logs")
    ;;
esac

selection=$(omarchy-menu-select "Jekyll" "${options[@]}" \
  -- --width 240 --maxheight 150) || exit 0

case $selection in
  Start)
    start_jekyll
    ;;
  Stop)
    stop_jekyll
    ;;
  "Open in browser")
    setsid xdg-open "http://localhost:$PORT/" >/dev/null 2>&1 &
    ;;
  Logs)
    "$SCRIPT_DIR/jekyll-logs.sh"
    ;;
esac
