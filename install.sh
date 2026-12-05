#!/usr/bin/env bash
set -Eeuo pipefail

readonly REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly APP_NAME="omarchy-jekyll-toggle"
readonly HYPR_START='-- omarchy-jekyll-toggle:start'
readonly HYPR_END='-- omarchy-jekyll-toggle:end'

die() {
  echo "Error: $*" >&2
  exit 1
}

(( EUID != 0 )) || die "Run this installer as your desktop user, not with sudo."

site_dir=""
port=4000
while (( $# > 0 )); do
  case $1 in
    --port)
      (( $# >= 2 )) || die "--port needs a value."
      port=$2
      shift
      ;;
    --help|-h)
      echo "Usage: $0 [--port PORT] [SITE_DIR]"
      echo "Default SITE_DIR: \$HOME/AGit/ic-htw.github.io"
      exit 0
      ;;
    -*)
      die "Unknown option: $1"
      ;;
    *)
      [[ -z $site_dir ]] || die "Only one site directory can be specified."
      site_dir=$1
      ;;
  esac
  shift
done

site_dir=${site_dir:-$HOME/AGit/ic-htw.github.io}
site_dir=${site_dir/#\~/$HOME}
site_dir=$(readlink -f -- "$site_dir") || die "Site directory not found."
[[ -d $site_dir && -f $site_dir/Gemfile ]] || die "No Gemfile in $site_dir."
[[ $port =~ ^[0-9]+$ ]] && (( port > 0 && port < 65536 )) || die "Invalid port: $port"

declare -a missing_commands=()
for command in bundle hyprctl jq journalctl notify-send omarchy omarchy-menu-select \
    omarchy-shell ss systemctl systemd-run uwsm-app xdg-open xdg-terminal-exec; do
  command -v "$command" >/dev/null 2>&1 || missing_commands+=("$command")
done
(( ${#missing_commands[@]} == 0 )) || die "Missing required commands: ${missing_commands[*]}"

(cd "$site_dir" && bundle check >/dev/null) \
  || die "Gems are not installed. Run 'bundle install' in $site_dir first."

readonly config_dir="$HOME/.config/$APP_NAME"
readonly omarchy_root="${OMARCHY_PATH:-/usr/share/omarchy}"
readonly shell_dir="$HOME/.config/omarchy"
readonly shell_config="$shell_dir/shell.json"
readonly shell_defaults="$omarchy_root/config/omarchy/shell.json"
readonly bar_scripts="$shell_dir/bar/scripts"
readonly hyprland_config="$HOME/.config/hypr/hyprland.lua"
readonly backup_dir="$HOME/.local/state/$APP_NAME/backup-$(date +%Y%m%d-%H%M%S)"

[[ -f $hyprland_config ]] || die "Hyprland config not found at $hyprland_config."
if [[ -f $shell_config ]]; then
  shell_source=$shell_config
elif [[ -f $shell_defaults ]]; then
  shell_source=$shell_defaults
else
  die "Omarchy shell defaults not found at $shell_defaults."
fi
jq empty "$shell_source" || die "Omarchy shell config is not valid JSON."

install -d -m 0700 "$backup_dir"
[[ ! -f $shell_config ]] || cp -a "$shell_config" "$backup_dir/shell.json"
cp -a "$hyprland_config" "$backup_dir/hyprland.lua"

install -d -m 0755 "$config_dir" "$shell_dir" "$bar_scripts"
{
  printf 'SITE_DIR=%q\n' "$site_dir"
  printf 'PORT=%q\n' "$port"
} >"$config_dir/config"

install -m 0644 "$REPO_DIR/src/bar/common.sh" "$bar_scripts/jekyll-common.sh"
install -m 0755 "$REPO_DIR/src/bar/status.sh" "$bar_scripts/jekyll-status.sh"
install -m 0755 "$REPO_DIR/src/bar/toggle.sh" "$bar_scripts/jekyll-toggle.sh"
install -m 0755 "$REPO_DIR/src/bar/logs.sh" "$bar_scripts/jekyll-logs.sh"

shell_tmp=$(mktemp "$shell_config.XXXXXX")
trap 'rm -f "$shell_tmp"' EXIT
jq -f "$REPO_DIR/src/install-shell.jq" "$shell_source" >"$shell_tmp"
mv -f "$shell_tmp" "$shell_config"
trap - EXIT

hypr_tmp=$(mktemp "$hyprland_config.XXXXXX")
awk -v start="$HYPR_START" -v end="$HYPR_END" '
  $0 == start { removing = 1; blanks = ""; next }
  $0 == end { removing = 0; next }
  removing { next }
  /^[[:space:]]*$/ { blanks = blanks $0 ORS; next }
  { printf "%s", blanks; blanks = ""; print }
' "$hyprland_config" >"$hypr_tmp"
mv -f "$hypr_tmp" "$hyprland_config"
printf '\n' >>"$hyprland_config"
cat "$REPO_DIR/src/hyprland.lua" >>"$hyprland_config"

hyprctl reload >/dev/null
hypr_errors=$(hyprctl configerrors)
[[ -z $hypr_errors ]] || die "Hyprland configuration error: $hypr_errors"

omarchy restart shell

echo
echo "Installation complete. Click the Jekyll icon in the Omarchy bar to start the server."
echo "Site:  $site_dir"
echo "Port:  $port"
echo "Configuration backup: $backup_dir"
