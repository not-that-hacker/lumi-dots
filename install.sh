#!/usr/bin/env bash
set -euo pipefail
R=$(cd "$(dirname "$0")" && pwd)
command -v yay >/dev/null || {
  sudo pacman -S --needed base-devel git
  T=$(mktemp -d); git clone https://aur.archlinux.org/yay-bin.git "$T"; (cd "$T" && makepkg -si)
}
yay -S --needed $(cat "$R/packages/list.txt")
B="$HOME/config-backup-$(date +%s)"; mkdir -p "$B" "$HOME/.config" "$HOME/.local/bin"
for d in "$R"/config/*; do
  n=$(basename "$d")
  [ -e "$HOME/.config/$n" ] && mv "$HOME/.config/$n" "$B/"
  cp -r "$d" "$HOME/.config/"
done
cp "$R"/bin/* "$HOME/.local/bin/" && chmod +x "$HOME"/.local/bin/*
echo "Done. Old configs are in $B. Log out and back in."
