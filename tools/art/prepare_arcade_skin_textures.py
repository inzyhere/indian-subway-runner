"""Prepare the authorized system-pack garment material maps. Offline only."""
from pathlib import Path
import sys
from PIL import Image, ImageFilter
import numpy as np

VARIANTS = {"metro": "male_casualsuit01", "monsoon": "male_casualsuit02", "sunset": "male_casualsuit03"}
def main(source: Path, output: Path) -> None:
    output.mkdir(parents=True, exist_ok=True)
    for key, folder in VARIANTS.items():
        src = source / "clothes" / folder
        diffuse = Image.open(src / f"{folder}_diffuse.png").convert("RGB").resize((1024,1024), Image.Resampling.LANCZOS)
        rgb = np.asarray(diffuse).astype(float)
        # Only recolor saturated blue fabric on Monsoon. Original photographic
        # contrast, stitching, trim, and all other texture regions retained.
        if key == "monsoon":
            mask = (rgb[:,:,2] > rgb[:,:,0]*1.22) & (rgb[:,:,1] > rgb[:,:,0]*1.08)
            hsv = np.asarray(diffuse.convert("HSV")).copy()
            hsv[:,:,0][mask] = ((hsv[:,:,0][mask].astype(int) - 43) % 256).astype(np.uint8)
            diffuse = Image.fromarray(hsv, "HSV").convert("RGB")
        diffuse.save(output / f"skin_{key}_base.webp", quality=93, method=6)
        ao = np.asarray(Image.open(src / f"{folder}_ao.png").convert("L").resize((1024,1024),Image.Resampling.LANCZOS)).astype(float)
        ao = (ao*.62+255*.38).astype("uint8")
        lum = np.asarray(diffuse.convert("L"),dtype=float)/255
        rough = (np.clip(.80+(lum-.5)*.15,.25,.95)*255).astype("uint8")
        orm = Image.fromarray(np.stack((ao,rough,np.zeros_like(ao)),axis=2),"RGB")
        orm.save(output / f"skin_{key}_orm.webp",lossless=True,method=6)
        norm = Image.open(src / f"{folder}_normal.png").convert("RGB").resize((1024,1024), Image.Resampling.LANCZOS)
        norm.save(output / f"skin_{key}_normal.webp",lossless=True,method=6)
if __name__ == "__main__":
    main(Path(sys.argv[1]),Path(sys.argv[2]))
