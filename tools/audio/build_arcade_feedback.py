#!/usr/bin/env python3
"""Build small, real CC0 arcade foley clips from verified official previews."""
import hashlib
import subprocess
import argparse
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/"godot/assets/audio/environment/real"
SOURCES={
    "761725.mp3":"a8ffe1ed5926d9e646f4889847e4a849ddd7f8b862f9ddcc7fd29e6fc6e10603",
    "830814.mp3":"e377fd0c204ac91a8cad7d370b1d61e259fa6037f1cf616227634d9c000dbfbd",
    "734612.mp3":"01ab4cd7af3d18f49857efd87ec74a956b9d486f2d6e45dcbb64e3f5967a9bec",
    "442527.mp3":"3ef3c4b8ac05979cbfd2feed22e9aafb7e4c2d7aa29fa39267e988183f8a3256",
    "352719.mp3":"5dc0966b3f689fde08955ab18a3b8dc636cc3db96d105e90b427af54184c3016",
}
# filename, source, start, duration, additional gain dB, fade in/out seconds
TRIMS=[
    ("arcade_box_open.ogg","761725.mp3",0.15,1.95,1.0,0.03,0.15),
    ("arcade_unlock.ogg","830814.mp3",0.0,0.7,-10.0,0.005,0.11),
    ("arcade_record_clap.ogg","734612.mp3",0.25,2.25,-2.0,0.02,0.2),
    ("arcade_power_on.ogg","442527.mp3",4.03,0.20,0.0,0.006,0.025),
    ("arcade_power_off.ogg","442527.mp3",6.28,0.18,8.0,0.006,0.025),
    ("arcade_magnet_on.ogg","442527.mp3",6.83,0.24,0.0,0.006,0.04),
    ("arcade_close_whoosh.ogg","352719.mp3",0.0,0.56,0.0,0.015,0.04),
]
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
def main():
    p=argparse.ArgumentParser()
    p.add_argument("preview_directory",type=Path)
    args=p.parse_args()
    for source,expected in SOURCES.items():
        if digest(args.preview_directory/source)!=expected:
            raise SystemExit(f"Source mismatch: {source}")
    for name,source,start,dur,gain,fi,fo in TRIMS:
        target=OUT/name
        af=f"volume={gain}dB,highpass=f=85,lowpass=f=7800,afade=t=in:d={fi},afade=t=out:st={dur-fo}:d={fo}"
        subprocess.run(["ffmpeg","-hide_banner","-v","error","-nostdin","-y","-ss",str(start),"-i",str(args.preview_directory/source),"-t",str(dur),"-af",af,"-ac","1","-ar","32000","-map_metadata","-1","-c:a","libvorbis","-q:a","4",str(target)],check=True)
        subprocess.run(["ffmpeg","-v","error","-xerror","-i",str(target),"-f","null","-"],check=True)
        print(digest(target),name)
if __name__=="__main__":
    main()
