"""Materialize the tracked model packs before Godot scans the project."""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ALLOWED = ('godot/assets/models/v19/', 'godot/assets/models/v20/',
           'godot/assets/models/v21/', 'godot/assets/skins/v19/')

def prepare(root=ROOT, check=False):
    folder = root / 'content'
    packs = []
    for line in (folder / 'SHA256SUMS').read_text().splitlines():
        digest, name = line.split()
        path = folder / name
        if path.resolve().parent != folder or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f'Damaged content pack {name}')
        packs.append(path)
    if not packs:
        raise ValueError('No model packs')
    seen = set()
    written = 0
    for path in packs:
        with zipfile.ZipFile(path) as archive:
            for item in archive.infolist():
                name = item.filename
                parts = PurePosixPath(name)
                target = root / parts
                if (not name.startswith(ALLOWED) or '..' in parts.parts or '\\' in name
                    or target.resolve() != target or name in seen or item.file_size > 8_000_000
                    or parts.suffix not in ('.glb','.png','.import')):
                    raise ValueError(f'Unexpected resource {name}')
                seen.add(name)
                data = archive.read(item)
                if target.exists() and target.read_bytes() == data:
                    continue
                if check and parts.suffix != '.import':
                    raise ValueError(f'Incorrect or missing game asset {name}')
                if check:
                    continue
                target.parent.mkdir(parents=True, exist_ok=True)
                tmp = target.with_suffix(target.suffix+'.tmp')
                with tmp.open('xb') as fh:
                    fh.write(data)
                tmp.replace(target)
                written += 1
    print(f'{len(packs)} verified packs, {len(seen)} game resources, {written} written')
    return seen

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    prepare(check=parser.parse_args().check)
