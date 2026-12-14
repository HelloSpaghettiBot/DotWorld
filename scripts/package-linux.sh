#!/usr/bin/env bash
set -euo pipefail
project_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
godot_bin=${GODOT_BIN:-/run/media/Luls/SURFACE_DATA/Projects/.dotworld-tools/godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64}
cd "$project_root"
"$godot_bin" --headless --path native --export-release Linux ../outputs/native-linux/DotWorld.x86_64
cp native/scripts/linux_tray.py native/scripts/dot_bridge.py native/scripts/dotlink.py outputs/native-linux/
cp native/assets/icon.svg outputs/native-linux/
cp native/README-LINUX.txt outputs/native-linux/README.txt
cp native/itch.toml outputs/native-linux/.itch.toml
mkdir -p outputs/native-linux/licenses
cp native/licenses/* outputs/native-linux/licenses/
cat > outputs/native-linux/DotWorld.sh <<'LAUNCH'
#!/usr/bin/env bash
set -euo pipefail
app_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
project_root=$(cd "$app_dir/../.." && pwd)
default_data="$app_dir/dotworld-data"
if [[ -f "$project_root/native/project.godot" ]]; then default_data="$project_root/.data/native"; fi
export DOTWORLD_DATA_DIR=${DOTWORLD_DATA_DIR:-$default_data}
mkdir -p "$DOTWORLD_DATA_DIR"
chmod 700 "$DOTWORLD_DATA_DIR"
# Keep a single application instance; the second launch restores the tray window.
exec 9>"$DOTWORLD_DATA_DIR/app.lock"
if ! flock -n 9; then
 python3 - "$DOTWORLD_DATA_DIR" "$@" <<'PY'
import json,os,pathlib,sys,uuid
p=pathlib.Path(sys.argv[1])/'tray-command.json';t=p.with_suffix('.tmp')
fd=os.open(t,os.O_WRONLY|os.O_CREAT|os.O_TRUNC,0o600)
with os.fdopen(fd,'w') as f:json.dump({'id':uuid.uuid4().hex,'action':'widget' if '--widget' in sys.argv[2:] else 'show'},f)
os.replace(t,p)
PY
 exit 0
fi
export GODOT_SILENCE_ROOT_WARNING=1
exec systemd-run --user --scope --quiet -p CPUQuota=100% -p MemoryMax=2G -p MemorySwapMax=512M "$app_dir/DotWorld.x86_64" --display-driver x11 "$@"
LAUNCH
chmod +x outputs/native-linux/DotWorld.sh outputs/native-linux/DotWorld.x86_64
printf 'Packaged native Linux game at %s\n' "$project_root/outputs/native-linux/DotWorld.sh"
