# Shared settings for the Jekyll bar scripts. Sourced, not executed.
# shellcheck shell=bash

readonly JEKYLL_UNIT="jekyll-serve.service"
readonly JEKYLL_CONFIG="${JEKYLL_TOGGLE_CONFIG:-$HOME/.config/omarchy-jekyll-toggle/config}"

SITE_DIR=""
PORT=4000
if [[ -f $JEKYLL_CONFIG ]]; then
  # Written by install.sh as the desktop user.
  # shellcheck source=/dev/null
  source "$JEKYLL_CONFIG"
fi

jekyll_unit_state() {
  systemctl --user is-active "$JEKYLL_UNIT" 2>/dev/null || true
}

jekyll_listening() {
  [[ -n $(ss -Hltn "sport = :$PORT" 2>/dev/null) ]]
}
