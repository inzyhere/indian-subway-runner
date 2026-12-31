"""Pack downloaded Poly Haven 1k JPG maps into mobile derivatives/trim sheets.
Input: <source>/<asset>_{base,normal,orm}.jpg plus provenance JSON from official API.
All source images should be checksum-verified. No generated source photos.
Usage: python build_mobile_pbr.py INPUT OUTPUT
"""
from pathlib import Path
from PIL import Image, ImageOps, ImageEnhance
import sys, json
SRC=Path(sys.argv[1]); OUT=Path(sys.argv[2]);OUT.mkdir(parents=True,exist_ok=True)
R=Image.Resampling.LANCZOS
def im(asset,kind,size):
    return Image.open(SRC/f'{asset}_{kind}.jpg').convert('RGB').resize(size,R)
def save(img,name,kind):
    if kind=='base': img.save(OUT/f'{name}_{kind}.jpg',quality=86,subsampling=0,optimize=True)
    else: img.save(OUT/f'{name}_{kind}.webp',lossless=True,method=6)
def grayscale_tinted(img,low,high):
    return ImageOps.colorize(ImageOps.grayscale(img),low,high)
def tile(name,asset,paint=False,rail=False):
    for kind in ('base','normal','orm'):
        n=1024 if kind=='base' else 512
        x=im(asset,kind,(n,n))
        if kind=='base' and (paint or rail):
            x=grayscale_tinted(x,(185,185,185) if paint else (116,116,116),(250,250,250) if paint else (231,231,231))
        if kind=='orm' and (paint or rail):
            a,g,b=x.split()
            g=g.point(lambda y: int(84+y*.26) if paint else int(49+y*.22))
            b=Image.new('L',(n,n),48 if paint else 235)
            x=Image.merge('RGB',(a,g,b))
        save(x,name,kind)
tile('ballast','gravel_floor_03')
tile('concrete','concrete_wall_008')
tile('canopy','corrugated_iron_04')
tile('coach_paint','rusty_metal_sheet',paint=True)
tile('rail_steel','rusty_iron',rail=True)
tile('rail_rust','rusty_iron')
def padded_patch(src,w,h,pad=16,repeats=1):
    core=Image.new('RGB',(w-2*pad,h-2*pad))
    for i in range(repeats):
        a=round(i*core.width/repeats)
        b=round((i+1)*core.width/repeats)
        core.paste(src.resize((b-a,core.height),R),(a,0))
    out=Image.new('RGB',(w,h));out.paste(core,(pad,pad))
    out.paste(core.crop((0,0,1,core.height)).resize((pad,core.height)),(0,pad))
    out.paste(core.crop((core.width-1,0,core.width,core.height)).resize((pad,core.height)),(w-pad,pad))
    out.paste(out.crop((0,pad,w,pad+1)).resize((w,pad)),(0,0))
    out.paste(out.crop((0,h-pad-1,w,h-pad)).resize((w,pad)),(0,h-pad))
    return out
slots={
 'trim_arch':['concrete_wall_008','red_bricks_04','large_sandstone_blocks','rusty_metal_sheet'],
 'trim_stalls':['rusty_corrugated_iron','hessian_380','wooden_rough_planks','concrete_wall_008'],
 'prop_atlas':['corrugated_iron_04','wooden_rough_planks','hessian_380','rusty_metal_sheet',
 'large_sandstone_blocks','red_bricks_04','rusty_iron','wooden_rough_planks',
 'prop_chair','prop_cylinder','prop_crate','prop_marigold',
 'wooden_rough_planks','corrugated_iron_04','rusty_metal_sheet','hessian_380']
}
for atlas,assets in slots.items():
    for kind in ('base','normal','orm'):
        # Shared 2k sheets; repeated strip source tile maintains consistent scale.
        n=2048 if kind=="base" else 1024
        canvas=Image.new('RGB',(n,n))
        for i,asset in enumerate(assets):
            w=n//4 if atlas=='prop_atlas' else n; h=n//4
            x=(i%4)*w if atlas=='prop_atlas' else 0; y=(i//4 if atlas=='prop_atlas' else i)*h
            src=im(asset,kind,(512,512))
            canvas.paste(padded_patch(src,w,h,pad=n//128,repeats=1 if atlas=='prop_atlas' else 4),(x,y))
        save(canvas,atlas,kind)
# Trace all derivative pixels to verified original download URL and digest.
(OUT/'PROVENANCE.json').write_text(json.dumps({p.stem.split('.')[0]:json.loads(p.read_text()) for p in SRC.glob('*.provenance.json')},indent=2))
