#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT

find "$repo_dir" -type f -name '*.sh' -not -path '*/.git/*' | while IFS= read -r script; do
  bash -n "$script"
done

cat >"$test_dir/shell.json" <<'JSON'
{
  "version": 1,
  "bar": {
    "layout": {
      "left": [{"id":"omarchy.workspaces"}],
      "center": [{"id":"omarchy.clock"}],
      "right": [{"id":"omarchy.tray"},{"id":"omarchy.network"},{"id":"omarchy.audio"}]
    }
  },
  "plugins": []
}
JSON

# Installs after omarchy.network, idempotently.
jq -f "$repo_dir/src/install-shell.jq" "$test_dir/shell.json" >"$test_dir/once.json"
jq -f "$repo_dir/src/install-shell.jq" "$test_dir/once.json" >"$test_dir/twice.json"
jq -e '
  ([.bar.layout[][] | select((.id // .) == "jekyll")] | length) == 1
  and .bar.layout.right[2].id == "jekyll"
  and .bar.layout.right[2].type == "command"
' "$test_dir/twice.json" >/dev/null

# Prefers the slot after the HTW VPN widget when present.
jq '.bar.layout.right |= .[:2] + [{"id":"htw-vpn"}] + .[2:]' "$test_dir/shell.json" \
  | jq -f "$repo_dir/src/install-shell.jq" >"$test_dir/vpn.json"
jq -e '.bar.layout.right[3].id == "jekyll"' "$test_dir/vpn.json" >/dev/null

# Removes duplicates in other sections.
jq '.bar.layout.center += [{"id":"jekyll","exec":"old"}]' "$test_dir/twice.json" \
  | jq -f "$repo_dir/src/install-shell.jq" >"$test_dir/dedup.json"
jq -e '([.bar.layout[][] | select((.id // .) == "jekyll")] | length) == 1' \
  "$test_dir/dedup.json" >/dev/null

jq -f "$repo_dir/src/uninstall-shell.jq" "$test_dir/twice.json" >"$test_dir/removed.json"
jq -e '([.bar.layout[][] | select((.id // .) == "jekyll")] | length) == 0
  and (.bar.layout.right | length) == 3' "$test_dir/removed.json" >/dev/null

printf '{}\n' | jq -f "$repo_dir/src/install-shell.jq" \
  | jq -e '.bar.layout.right[0].id == "jekyll" and .plugins == []' >/dev/null

# Status output for each unit state, with mocked systemctl and ss.
mkdir "$test_dir/bin" "$test_dir/scripts"
cp "$repo_dir/src/bar/common.sh" "$test_dir/scripts/jekyll-common.sh"
cp "$repo_dir/src/bar/status.sh" "$test_dir/scripts/jekyll-status.sh"
printf '%s\n' '#!/usr/bin/env bash' 'echo "${MOCK_STATE:-inactive}"' >"$test_dir/bin/systemctl"
printf '%s\n' '#!/usr/bin/env bash' '[[ ${MOCK_LISTEN:-0} == 1 ]] && echo "LISTEN 0 0 0.0.0.0:4000"' 'true' \
  >"$test_dir/bin/ss"
chmod +x "$test_dir/bin/"*
printf 'PORT=4000\n' >"$test_dir/config"

status() {
  JEKYLL_TOGGLE_CONFIG="$test_dir/config" PATH="$test_dir/bin:$PATH" \
    MOCK_STATE=$1 MOCK_LISTEN=$2 "$test_dir/scripts/jekyll-status.sh"
}
status active 1 | jq -e '.class == "active" and (.tooltip | test("serving on port 4000"))' >/dev/null
status active 0 | jq -e '.class == "active" and (.tooltip | test("building"))' >/dev/null
status inactive 0 | jq -e '.class == "inactive" and .tooltip == "Jekyll stopped"' >/dev/null
status failed 0 | jq -e '.class == "inactive" and (.tooltip | test("failed"))' >/dev/null

grep -q 'bundle exec jekyll serve -H 0.0.0.0 -P "$PORT" --incremental' "$repo_dir/src/bar/toggle.sh"

if grep -RIEq '/home/[[:alnum:]_-]+' "$repo_dir" --exclude-dir=.git --exclude=check.sh; then
  echo "Hard-coded home directory found." >&2
  exit 1
fi

echo "Checks passed."
