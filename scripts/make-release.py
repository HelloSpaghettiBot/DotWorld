#!/usr/bin/env python3
"""Build a public, save-free Linux archive from an explicit file allowlist."""
from pathlib import Path
import hashlib
import shutil
import zipfile

ROOT=Path(__file__).resolve().parents[1]
import re
VERSION=re.search(r'^config/version="([^"]+)"', (ROOT/'native/project.godot').read_text(), re.M).group(1)
name=f'DotWorld-{VERSION}-linux-x86_64'
source=ROOT/'outputs/native-linux'
destination=ROOT/'outputs/releases'/name
destination.mkdir(parents=True,exist_ok=True)
files=['DotWorld.x86_64','DotWorld.pck','DotWorld.sh','dot_bridge.py','dotlink.py','linux_tray.py','icon.svg','README.txt','.itch.toml']
expected=set(files)
for filename in files:
 shutil.copy2(source/filename,destination/filename)
for license_file in (source/'licenses').iterdir():
 if license_file.is_file():
  target=destination/'licenses'/license_file.name
  target.parent.mkdir(exist_ok=True)
  shutil.copy2(license_file,target)
  expected.add('licenses/'+license_file.name)
actual={p.relative_to(destination).as_posix() for p in destination.rglob('*') if p.is_file()}
assert actual==expected, 'Unexpected public release files; inspect the staging directory.'
assert not any('home.json' in p or 'dotworld-data' in p or 'dotlink-key' in p or '.desktop' in p for p in actual)
archive=destination.parent/(name+'.zip')
with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=1) as z:
 for relative in sorted(actual):z.write(destination/relative,name+'/'+relative)
digest=hashlib.sha256(archive.read_bytes()).hexdigest()
archive.with_suffix('.zip.sha256').write_text(digest+'  '+archive.name+'\n')
print(f'Public Linux archive: {archive.name}; {archive.stat().st_size} bytes; {len(actual)} files; no saves or local credentials.')
