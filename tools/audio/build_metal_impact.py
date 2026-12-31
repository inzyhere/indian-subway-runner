#!/usr/bin/env python3
"""Rebuild the licensed recorded mechanical impact from the official preview."""
import hashlib
import subprocess
import sys
from pathlib import Path
source=Path(sys.argv[1])
expected="99bcc0fffc5c91f6f6376e72556c48ec602b992975806fcc498862c40a6aa7f8"
if hashlib.sha256(source.read_bytes()).hexdigest()!=expected:
    raise SystemExit("source checksum mismatch")
target=Path(__file__).resolve().parents[2]/"godot/assets/audio/environment/real/metal_impact.ogg"
subprocess.run(["ffmpeg","-v","error","-nostdin","-y","-ss","8.36","-i",str(source),"-t","0.72","-af","highpass=f=70,lowpass=f=7600,volume=-2dB,afade=t=in:d=0.006,afade=t=out:st=0.56:d=0.16","-ac","1","-ar","32000","-map_metadata","-1","-c:a","libvorbis","-q:a","4",str(target)],check=True)
subprocess.run(["ffmpeg","-v","error","-xerror","-i",str(target),"-f","null","-"],check=True)
print(hashlib.sha256(target.read_bytes()).hexdigest(),target.name)
