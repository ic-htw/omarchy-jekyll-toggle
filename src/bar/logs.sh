#!/usr/bin/env bash
set -Eeuo pipefail

source "$(dirname -- "$(readlink -f -- "$0")")/jekyll-common.sh"

show_logs() {
  printf 'Jekyll\n\n'
  printf 'Site:    %s\n' "${SITE_DIR:-not configured}"
  printf 'Status:  %s\n' "$(jekyll_unit_state)"
  if jekyll_listening; then
    printf 'URL:     http://localhost:%s/\n' "$PORT"
  fi
  printf '\nFull log: journalctl --user -u %s -b\n\n' "$JEKYLL_UNIT"

  if [[ ${JEKYLL_LOGS_NONINTERACTIVE:-0} == 1 ]]; then
    journalctl --user -u "$JEKYLL_UNIT" -b -n 50 --no-pager -o cat 2>/dev/null || true
  else
    printf 'Following the log. Press Ctrl+C to close.\n\n'
    journalctl --user -u "$JEKYLL_UNIT" -b -n 50 -f -o cat || true
  fi
}

case ${1:-} in
  --show)
    show_logs
    ;;
  "")
    exec setsid uwsm-app -- xdg-terminal-exec \
      --app-id=org.omarchy.jekyll-logs \
      --title="Jekyll Logs" \
      -- "$(readlink -f "$0")" --show
    ;;
  *)
    echo "Usage: $0 [--show]" >&2
    exit 2
    ;;
esac
