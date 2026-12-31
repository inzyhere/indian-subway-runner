#!/usr/bin/env python3
"""Trim verified CC0 Freesound field recordings; no synthesized audio."""
import argparse
import array
import sys
import hashlib
import subprocess
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "godot/assets/audio/environment/real"
SOURCES = {
    "442528.mp3": "ff6967ceffab543f2bfd2c840a1dbc8409baea83b0f024ac7c98540041f8bde8",
    "434853.mp3": "4806788255f1503178fb17dc6b899434d84a4a7e712d701d83fd363b09ffaaad",
    "740085.mp3": "c4d9ab679239fd83c3ff2948c84705b8427a1e68040e34dd025a901faddfbfad",
}
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
def convert(path, output, trim, filter_args):
    cmd = ["ffmpeg","-hide_banner","-v","error","-nostdin","-y"] + trim + ["-i",str(path)] + filter_args + ["-map_metadata","-1","-c:a","libvorbis","-q:a","4","-ar","32000","-ac","1",str(output)]
    subprocess.run(cmd,check=True)
    subprocess.run(["ffmpeg","-v","error","-xerror","-i",str(output),"-f","null","-"],check=True)
    print(digest(output),output.name)
def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("verified_previews",type=Path)
    args=parser.parse_args()
    for filename, expected in SOURCES.items():
        actual=digest(args.verified_previews/filename)
        if actual!=expected:
            raise SystemExit(f"Source hash mismatch for {filename}: {actual}")
    convert(args.verified_previews/"442528.mp3",OUTPUT/"spatial_truck_pass.ogg",["-ss","3.5","-t","8.5"],["-af","highpass=f=75,lowpass=f=6500,volume=3dB,afade=t=in:d=0.3,afade=t=out:st=7.85:d=0.65"])
    convert(args.verified_previews/"434853.mp3",OUTPUT/"spatial_indian_street.ogg",["-ss","36","-t","6"],["-af","highpass=f=120,lowpass=f=3800,volume=12dB,afade=t=in:d=0.35,afade=t=out:st=5.5:d=0.5"])
    # Sample-accurate circular crossfade using only recorded samples.
    rate=32000
    raw=subprocess.check_output(["ffmpeg","-v","error","-nostdin","-ss","2","-i",str(args.verified_previews/"740085.mp3"),"-t","6.5","-af","highpass=f=65,lowpass=f=6500,volume=28dB","-f","f32le","-ac","1","-ar",str(rate),"-"])
    samples=array.array("f")
    samples.frombytes(raw)
    if sys.byteorder!="little":
        samples.byteswap()
    count=round(6.5*rate)
    assert len(samples)==count,(len(samples),count)
    overlap=rate//2
    loop=array.array("f",samples[overlap:-overlap])
    for i in range(overlap):
        ratio=i/float(overlap-1)
        loop.append(samples[-overlap+i]*(1.0-ratio)+samples[i]*ratio)
    assert len(loop)==6*rate
    if sys.byteorder!="little":
        loop.byteswap()
    output=OUTPUT/"magnet_transformer_loop.ogg"
    subprocess.run(["ffmpeg","-v","error","-nostdin","-y","-f","f32le","-ar",str(rate),"-ac","1","-i","-","-map_metadata","-1","-c:a","libvorbis","-q:a","4",str(output)],input=loop.tobytes(),check=True)
    subprocess.run(["ffmpeg","-v","error","-xerror","-i",str(output),"-f","null","-"],check=True)
    print(digest(output),output.name)
if __name__=="__main__":
    main()
