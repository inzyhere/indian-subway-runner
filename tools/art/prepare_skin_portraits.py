"""Crop actual reviewed Blender turntable foreground frames; not synthetic art."""
from pathlib import Path
from PIL import Image
import sys
src=Path(sys.argv[1]);out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
for id in ("classic","metro","monsoon","sunset"):
    img=Image.open(src/f"{id}-preview-front.png").convert("RGB")
    w,h=img.size
    # Reviewed camera framing from render_mh_candidate; common face/torso crop.
    crop=img.crop((int(w*.29),int(h*.066),int(w*.70),int(h*.066)+int(w*.41)))
    crop.resize((256,256),Image.Resampling.LANCZOS).save(out/f"{id}.webp",quality=90,method=6)
