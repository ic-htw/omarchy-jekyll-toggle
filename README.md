# Omarchy Jekyll Toggle

A small Omarchy Quattro bar toggle that starts and stops a local Jekyll dev
server:

```bash
bundle exec jekyll serve -H 0.0.0.0 --incremental
```

It uses Quattro's `omarchy-shell` command-widget interface. The server runs as a
transient **user** systemd unit (`jekyll-serve.service`), so it needs no root
access, keeps running when the bar restarts, and logs to the user journal.

## Features

- Bar icon shows the state: stopped, building, or serving
- Left click: compact menu with Start, or Stop / Open in browser, plus Logs
- Right click: floating terminal that follows the server log
- Installer and uninstaller modify only their own Omarchy-shell and Hyprland blocks

## Requirements

- Omarchy Quattro
- A Jekyll site with a `Gemfile` whose gems are installed (`bundle install`)
- `bundle` reachable from the user systemd manager's `PATH`
  (with mise, `~/.local/share/mise/shims` is on it by default)

## Install

```bash
./install.sh                         # default site: ~/AGit/ic-htw.github.io
./install.sh /path/to/site           # another site
./install.sh --port 4001 /path/to/site
```

The installer writes `~/.config/omarchy-jekyll-toggle/config`, copies the bar
scripts to `~/.config/omarchy/bar/scripts/jekyll-*.sh`, adds a `jekyll` command
widget after `htw-vpn` (or `omarchy.network`) in the right bar section, adds a
window rule for the log terminal, and restarts the shell. Running it again
updates the installation without duplicating the widget. Backups go to
`~/.local/state/omarchy-jekyll-toggle/`.

## Manual control

```bash
systemctl --user status jekyll-serve.service
systemctl --user stop jekyll-serve.service
journalctl --user -u jekyll-serve.service -b -f
```

## Uninstall

```bash
./uninstall.sh
```

Stops a running server and removes the widget, scripts, configuration and
window rule.

## Development checks

```bash
./tests/check.sh
```

## License

MIT
