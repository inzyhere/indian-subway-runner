"""Crop actual inspected 400x480 studio renders for menu cards."""
from pathlib import Path
from PIL import Image
import sys
source=Path(sys.argv[1]);out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
for role,top in {"aarav":10,"meera":66,"anaya":53,"rohan":35,"kabir":28,"kavya":47}.items():
    if len(sys.argv)>3 and role not in sys.argv[3:]:continue
    img=Image.open(source/f"{role}-front.png").convert("RGB")
    assert img.size==(400,480)
    # Centre source framing per actual model height.
    img.crop((112,top,268,top+156)).resize((256,256),Image.Resampling.LANCZOS).save(out/f"{role}.webp",quality=92,method=6)
