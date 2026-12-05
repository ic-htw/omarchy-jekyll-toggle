def entry_id:
  if type == "object" then (.id // "" | tostring) else tostring end;

if (.bar | type) == "object" and (.bar.layout | type) == "object" then
  reduce ("left", "center", "right") as $section (.;
    if (.bar.layout[$section] | type) == "array" then
      .bar.layout[$section] |= map(select((. | entry_id) != "jekyll"))
    else . end)
else . end
