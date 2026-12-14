#!/usr/bin/env bash
set -euo pipefail
project_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
app_dir="$project_root/outputs/native-linux"
[[ -x "$app_dir/DotWorld.sh" ]] || { printf 'Build the Linux package first.\n' >&2; exit 1; }
cat > "$app_dir/DotWorld.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Dot World
Comment=Your Dot’s home, neighborhood and portal adventures
Exec="$app_dir/DotWorld.sh"
Icon=$app_dir/icon.svg
Terminal=false
Categories=Game;RolePlaying;
StartupWMClass=Dot World
Actions=Widget;

[Desktop Action Widget]
Name=Open as desktop widget
Exec="$app_dir/DotWorld.sh" -- --widget
DESKTOP
chmod +x "$app_dir/DotWorld.desktop"
mkdir -p "$HOME/.local/share/applications"
ln -sfn "$app_dir/DotWorld.desktop" "$HOME/.local/share/applications/dot-world.desktop"
desktop_dir=$(xdg-user-dir DESKTOP 2>/dev/null || printf '%s/Desktop' "$HOME")
mkdir -p "$desktop_dir"
ln -sfn "$app_dir/DotWorld.desktop" "$desktop_dir/Dot World.desktop"
if command -v gio >/dev/null; then gio set "$desktop_dir/Dot World.desktop" metadata::trusted true 2>/dev/null || true; fi
if command -v update-desktop-database >/dev/null; then update-desktop-database "$HOME/.local/share/applications"; fi
printf 'Installed Dot World application-menu launcher. Project data stays at %s\n' "$project_root"
