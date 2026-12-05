def entry_id:
  if type == "object" then (.id // "" | tostring) else tostring end;

def jekyll_module:
  {
    "id": "jekyll",
    "type": "command",
    "exec": "$HOME/.config/omarchy/bar/scripts/jekyll-status.sh",
    "interval": 2,
    "tooltip": "Jekyll",
    "onClick": "$HOME/.config/omarchy/bar/scripts/jekyll-toggle.sh",
    "onRightClick": "$HOME/.config/omarchy/bar/scripts/jekyll-logs.sh"
  };

.version = 1
| .bar = (if (.bar | type) == "object" then .bar else {} end)
| .bar.layout = (if (.bar.layout | type) == "object" then .bar.layout else {} end)
| .bar.layout.left = (if (.bar.layout.left | type) == "array" then .bar.layout.left else [] end)
| .bar.layout.center = (if (.bar.layout.center | type) == "array" then .bar.layout.center else [] end)
| .bar.layout.right = (if (.bar.layout.right | type) == "array" then .bar.layout.right else [] end)
| .plugins = (if (.plugins | type) == "array" then .plugins else [] end)
| .bar.layout.left |= map(select((. | entry_id) != "jekyll"))
| .bar.layout.center |= map(select((. | entry_id) != "jekyll"))
| .bar.layout.right |= map(select((. | entry_id) != "jekyll"))
| (.bar.layout.right | map(entry_id)) as $ids
| ($ids | index("htw-vpn") // index("omarchy.network")) as $anchor
| (($anchor // (($ids | length) - 1)) + 1) as $index
| .bar.layout.right |= .[:$index] + [jekyll_module] + .[$index:]
