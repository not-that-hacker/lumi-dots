#!/usr/bin/env bash
set -euo pipefail
R=$(cd "$(dirname "$0")" && pwd)
sudo pacman -Syu --needed base-devel git
command -v yay >/dev/null || { T=$(mktemp -d); git clone https://aur.archlinux.org/yay-bin.git "$T"; (cd "$T" && makepkg -si); }
yay -S --needed $(cat "$R/packages/list.txt" "$R/packages/laptop.txt")
B="$HOME/config-backup-$(date +%s)"; mkdir -p "$B" "$HOME/.config" "$HOME/.local/bin" "$HOME/Pictures/Wallpapers"
for d in "$R"/config/*; do
  n=$(basename "$d")
  if [ -e "$HOME/.config/$n" ]; then mv "$HOME/.config/$n" "$B/"; fi
  cp -r "$d" "$HOME/.config/"
done
cp "$R"/bin/* "$HOME/.local/bin/"; chmod +x "$HOME"/.local/bin/*
find "$R/wallpapers" -type f -exec cp {} "$HOME/Pictures/Wallpapers/" \;
sed -i "s|/home/__USER__|$HOME|g" "$HOME/.config/fastfetch/config.jsonc"
sudo systemctl enable NetworkManager bluetooth power-profiles-daemon
chsh -s /usr/bin/fish
read -rp "Install your apps too (brave, discord, codium...)? [y/N] " a
if [[ $a == y ]]; then yay -S --needed $(cat "$R/packages/apps.txt"); fi
if [ -f "$R/system/greetd.toml" ]; then
  yay -S --needed greetd greetd-agreety
  sed "s/__USER__/$USER/g" "$R/system/greetd.toml" | sudo tee /etc/greetd/config.toml >/dev/null
  sudo systemctl enable greetd
fi
echo "Done. Now reboot."
