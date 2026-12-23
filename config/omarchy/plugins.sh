#!/usr/bin/env bash
# Install missing Omarchy shell plugins. Layout and settings live in shell.json.
set -euo pipefail

# "<plugin id> <git url>"
plugins=(
  "pablopunk.workspace-overview https://github.com/pablopunk/omarchy-workspace-overview.git"
  "io.github.glasschan.appimage https://github.com/glasschan/appimage-for-omarchy"
  "io.github.0x1ocean.server-mode https://github.com/0x1ocean/omarchy-server-mode.git"
)

for plugin in "${plugins[@]}"; do
  read -r id url <<<"$plugin"
  [[ -d "$HOME/.config/omarchy/plugins/$id" ]] || omarchy plugin add "$url" --yes
done
