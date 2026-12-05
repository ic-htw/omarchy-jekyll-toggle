#!/usr/bin/env bash
set -Eeuo pipefail

readonly REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly APP_NAME="omarchy-jekyll-toggle"
readonly HYPR_START='-- omarchy-jekyll-toggle:start'
readonly HYPR_END='-- omarchy-jekyll-toggle:end'

(( EUID != 0 )) || { echo "Run this uninstaller as your desktop user." >&2; exit 1; }
(( $# == 0 )) || { echo "Usage: $0" >&2; exit 2; }

for command in hyprctl jq; do
  command -v "$command" >/dev/null 2>&1 \
    || { echo "Missing required command: $command" >&2; exit 1; }
done

shell_config="$HOME/.config/omarchy/shell.json"
hyprland_config="$HOME/.config/hypr/hyprland.lua"
backup_dir="$HOME/.local/state/$APP_NAME/uninstall-backup-$(date +%Y%m%d-%H%M%S)"

if [[ -f $shell_config ]]; then
  jq empty "$shell_config" || { echo "Invalid Omarchy shell config: $shell_config" >&2; exit 1; }
fi

install -d -m 0700 "$backup_dir"
[[ ! -f $shell_config ]] || cp -a "$shell_config" "$backup_dir/shell.json"
[[ ! -f $hyprland_config ]] || cp -a "$hyprland_config" "$backup_dir/hyprland.lua"

systemctl --user stop jekyll-serve.service 2>/dev/null || true
systemctl --user reset-failed jekyll-serve.service 2>/dev/null || true

if [[ -f $shell_config ]]; then
  shell_tmp=$(mktemp "$shell_config.XXXXXX")
  jq -f "$REPO_DIR/src/uninstall-shell.jq" "$shell_config" >"$shell_tmp"
  mv -f "$shell_tmp" "$shell_config"
fi

if [[ -f $hyprland_config ]]; then
  hypr_tmp=$(mktemp "$hyprland_config.XXXXXX")
  awk -v start="$HYPR_START" -v end="$HYPR_END" '
    $0 == start { removing = 1; blanks = ""; next }
    $0 == end { removing = 0; next }
    removing { next }
    /^[[:space:]]*$/ { blanks = blanks $0 ORS; next }
    { printf "%s", blanks; blanks = ""; print }
  ' "$hyprland_config" >"$hypr_tmp"
  mv -f "$hypr_tmp" "$hyprland_config"
fi

rm -f \
  "$HOME/.config/omarchy/bar/scripts/jekyll-common.sh" \
  "$HOME/.config/omarchy/bar/scripts/jekyll-status.sh" \
  "$HOME/.config/omarchy/bar/scripts/jekyll-toggle.sh" \
  "$HOME/.config/omarchy/bar/scripts/jekyll-logs.sh"
rm -rf "$HOME/.config/$APP_NAME"

if command -v omarchy >/dev/null 2>&1; then
  omarchy restart shell
fi

hyprctl reload >/dev/null
hypr_errors=$(hyprctl configerrors)
[[ -z $hypr_errors ]] || { echo "Hyprland configuration error: $hypr_errors" >&2; exit 1; }

echo "Uninstallation complete."
echo "Configuration backup: $backup_dir"
