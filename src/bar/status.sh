#!/usr/bin/env bash
set -u

source "$(dirname -- "$(readlink -f -- "$0")")/jekyll-common.sh"

case $(jekyll_unit_state) in
  active|activating|reloading)
    if jekyll_listening; then
      printf '{"text":"󰒋","class":"active","tooltip":"Jekyll serving on port %s"}\n' "$PORT"
    else
      printf '%s\n' '{"text":"󰔟","class":"active","tooltip":"Jekyll building…"}'
    fi
    ;;
  failed)
    printf '%s\n' '{"text":"󰒏","class":"inactive","tooltip":"Jekyll failed (right click for logs)"}'
    ;;
  *)
    printf '%s\n' '{"text":"󰒏","class":"inactive","tooltip":"Jekyll stopped"}'
    ;;
esac
