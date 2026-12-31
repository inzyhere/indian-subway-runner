#!/usr/bin/env python3
"""Build launcher icons using the existing runner splash and licensed Gumdrop UI frame.
No third-party game artwork or new generated images are used.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[2]
UI = ROOT / 'godot/assets/ui'
OUT = UI / 'launcher'
OUT.mkdir(exist_ok=True)
RESAMPLE = Image.Resampling.LANCZOS
portrait = Image.open(UI / 'runner_splash.png').convert('RGBA')
# Close-up from approved story artwork; foreground reads at Android launcher size.
portrait = portrait.crop((498, 298, 1010, 810))
frame = Image.open(UI / 'arcade/panel-purple.png').convert('RGBA')
# Use the actual Gumdrop border and gloss, making it square with a 9-patch.
def nine_square(source: Image.Image, size: int, margin: int = 18, output_margin: int = 24) -> Image.Image:
    w, h = source.size
    result = Image.new('RGBA', (size, size))
    xs, ys = [0, margin, w-margin, w], [0, margin, h-margin, h]
    ds = [0, output_margin, size-output_margin, size]
    for iy in range(3):
        for ix in range(3):
            tile = source.crop((xs[ix],ys[iy],xs[ix+1],ys[iy+1]))
            result.alpha_composite(tile.resize((ds[ix+1]-ds[ix],ds[iy+1]-ds[iy]), RESAMPLE), (ds[ix],ds[iy]))
    return result

def avatar_badge(size: int) -> Image.Image:
    margin = max(9, round(size * .055))
    result = nine_square(frame, size, 18, max(24, round(size*.095)))
    inner = size - 2*margin
    crop = portrait.resize((inner,inner), RESAMPLE)
    mask = Image.new('L', (inner,inner), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0,0,inner-1,inner-1), radius=round(size*.10), fill=255)
    result.paste(crop, (margin,margin), mask)
    return result

# Classic icon is the same Gumdrop-framed character as the adaptive foreground.
main = Image.new('RGBA',(512,512))
main.alpha_composite(avatar_badge(492),(10,10))
main.save(OUT/'main.png', optimize=True)

# Android masks adaptive images in many ways. Keep the face and frame in the central safe zone.
foreground = Image.new('RGBA',(432,432))
foreground.alpha_composite(avatar_badge(272),(80,80))
foreground.save(OUT/'adaptive_foreground.png', optimize=True)

# Full-bleed background is the actual Gumdrop violet panel interior, with its gradient intact.
background = frame.crop((18,18,frame.width-18,frame.height-18)).resize((432,432),RESAMPLE).convert('RGB')
background.save(OUT/'adaptive_background.png', optimize=True)

# Optional Android themed icon: clear runner-game train silhouette, same geometry as the old project icon.
mono = Image.new('RGBA',(432,432))
draw = ImageDraw.Draw(mono)
draw.rounded_rectangle((125,107,307,283),radius=43,fill='white')
draw.rounded_rectangle((148,137,284,190),radius=14,fill=(0,0,0,0))
draw.ellipse((154,224,181,251),fill=(0,0,0,0));draw.ellipse((251,224,278,251),fill=(0,0,0,0))
draw.polygon([(165,273),(190,273),(158,321),(127,321)],fill='white');draw.polygon([(242,273),(267,273),(305,321),(274,321)],fill='white')
mono.save(OUT/'adaptive_monochrome.png', optimize=True)

assert main.size == (512,512) and foreground.size == background.size == mono.size == (432,432)
assert foreground.getbbox() and foreground.getbbox()[0]>=72 and foreground.getbbox()[2]<=360
print('Launcher icon assets: classic, adaptive foreground/background, monochrome')
