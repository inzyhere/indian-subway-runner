"""Use a public HTTPS origin supplied at build time. No provider secrets."""
import os
from pathlib import Path
import re

origin=os.environ.get('RUNNER_ORIGIN','').rstrip('/')
if origin and not re.fullmatch(r'https://[A-Za-z0-9.-]+(:[0-9]{1,5})?',origin):
    raise ValueError('Expected a public HTTPS origin')
project=Path(__file__).resolve().parents[1]/'godot/project.godot'
settings=project.read_text()
if '[rail]' not in settings:settings+='\n[rail]\n\nsocial/origin=""\n'
project.write_text(re.sub(r'(?m)^social/origin=.*$',f'social/origin="{origin}"',settings))
