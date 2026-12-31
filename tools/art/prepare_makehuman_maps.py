from pathlib import Path
from PIL import Image,ImageEnhance,ImageFilter
import numpy as np
import sys
root=Path(sys.argv[1])/'assets'
out=Path(sys.argv[1])/'maps';out.mkdir(exist_ok=True)
spec={
'hero_skin':('skins/young_asian_male','*diffuse*',.60,1024),
'tc_skin':('skins/middleage_asian_male','*diffuse*',.63,1024),
'hero_cloth':('clothes/male_casualsuit05','*diffuse*',.80,1024),
'tc_cloth':('clothes/male_elegantsuit01','*diffuse*',.79,1024),
'hero_shoes':('clothes/shoes05','*diffuse*',.73,512),
'tc_shoes':('clothes/shoes04','*diffuse*',.67,512),
'hero_hair':('hair/short04','*diffuse*',.64,1024),
'tc_hair':('hair/short01','*diffuse*',.62,1024),
'eyebrow':('eyebrows/eyebrow001','*.png',.67,256),
'eyes':('eyes/materials','brown_eye.png',.34,512)}
for key,(folder,pat,rough,size) in spec.items():
 d=root/folder
 f=next(d.glob(pat+'.png' if not pat.endswith('.png') else pat))
 im=Image.open(f).convert('RGBA').resize((size,size),Image.Resampling.LANCZOS)
 a=np.array(im).astype(np.float32)
 if 'skin' in key:
  a[:,:,:3]*=[.85,.75,.69] if 'hero' in key else [.83,.73,.66]
 if key=='hero_cloth':
  # Colorize neutral green-gray fabric, preserve original blue denim and plaid lining.
  rgb=a[:,:,:3]
  lum=rgb.mean(2)
  yy,xx=np.mgrid[0:size,0:size]
  jacket_region=(yy<size*.55)|(xx>size*.60)
  greenish=((rgb[:,:,1]>=rgb[:,:,2]*.83)&(rgb[:,:,0]>=rgb[:,:,2]*.80)&(lum>25)&(lum<190)&jacket_region)
  rgb[greenish]=np.clip(rgb[greenish]*[1.48,.70,.57],0,255)
 if key=='hero_hair': a[:,:,:3]*=[.48,.43,.39]
 if key=='tc_hair': a[:,:,:3]*=[.65,.64,.62]
 base=Image.fromarray(np.clip(a,0,255).astype('uint8'),'RGBA')
 base.save(out/f'{key}_base.png',optimize=True)
 ao_file=next(d.glob('*_ao.png'),None)
 if ao_file:
  oc=np.array(Image.open(ao_file).convert('L').resize((size,size),Image.Resampling.LANCZOS)).astype(float)
  oc=(oc*.62+255*.38).astype('uint8')
 else: oc=np.full((size,size),255,np.uint8)
 g=np.array(base.convert('L'),dtype=float)/255
 rgh=np.clip(rough+(g-.5)*.15,.25,.95)*255
 orm=np.stack((oc,rgh.astype('uint8'),np.zeros_like(oc)),axis=2)
 Image.fromarray(orm).save(out/f'{key}_orm.png',optimize=True)
 nf=next(d.glob('*_normal.png'),None)
 if nf:
  norm=Image.open(nf).convert('RGB').resize((size,size),Image.Resampling.LANCZOS)
 else:
  # Soft micro detail derivative of authorized photographic base. No fabricated scan.
  gray=np.asarray(base.convert('L'),dtype=float)/255
  low=np.asarray(base.convert('L').filter(ImageFilter.GaussianBlur(2)),dtype=float)/255
  hi=gray-low
  yy,xx=np.gradient(hi)
  strength=.8 if 'skin' in key else 1.4
  n=np.stack((-xx*strength,yy*strength,np.ones_like(xx)),axis=2)
  n/=np.linalg.norm(n,axis=2,keepdims=True)
  norm=Image.fromarray(np.clip((n*.5+.5)*255,0,255).astype('uint8'))
 norm.save(out/f'{key}_normal.png',optimize=True)
 print(key, f.name, size)
