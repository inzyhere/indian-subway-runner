"""Original seamless railway textures. No copied game or external texture assets."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[2] / "godot/assets/textures/railway_detail"
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(5031)

def noise(n, sigma):
    a = gaussian_filter(rng.random((n,n)),sigma,mode='wrap')
    return (a-a.mean()) / (a.std()+1e-8)

def rgb(name, a):
    Image.fromarray(np.uint8(np.clip(a,0,255)),'RGB').save(OUT/(name+'.png'),optimize=True)

def normal(name, height, amount):
    gx=(np.roll(height,-1,1)-np.roll(height,1,1))*amount
    gy=(np.roll(height,-1,0)-np.roll(height,1,0))*amount
    v=np.dstack((-gx,gy,np.ones_like(gx)));v/=np.linalg.norm(v,axis=2)[...,None]
    rgb(name, (v*.5+.5)*255)

# Crushed angular mixed granite ballast, 1.6–2m per tile.
n=512; cells=22
yy,xx=np.mgrid[:n,:n]/n*cells
ix=np.floor(xx).astype(int);iy=np.floor(yy).astype(int)
jx=rng.uniform(.12,.88,(cells,cells));jy=rng.uniform(.12,.88,(cells,cells))
colors=rng.uniform(-23,23,(cells,cells));shape=rng.uniform(.78,1.2,(cells,cells))
nearest=np.full((n,n),1e6);second=nearest.copy();tone=np.zeros((n,n))
for dy in [-1,0,1]:
 for dx in [-1,0,1]:
  cx=ix+dx;cy=iy+dy;u=cx%cells;v=cy%cells
  px=xx-(cx+jx[v,u]);py=yy-(cy+jy[v,u])
  # Blend Euclidean and Manhattan distance for chipped, hard-edged fragments.
  d=(np.abs(px)+np.abs(py))*.38+np.sqrt(px*px+py*py)*.62
  old=nearest.copy(); near=d<nearest
  second=np.minimum(second,np.where(near,old,d));nearest=np.where(near,d,nearest);tone=np.where(near,colors[v,u],tone)
boundary=np.clip((second-nearest)*5.8,0,1)
height=np.clip(boundary*.48+np.maximum(0,1-nearest)*.32+.035*noise(n,1),0,1)
macro=noise(n,15);fine=noise(n,.65)
light=height*35 + (np.roll(height,2,0)-height)*28
base=np.dstack([91+tone+light+macro*3+fine*4,82+tone*.9+light+macro*3+fine*4,70+tone*.8+light+macro*3+fine*4])
base-=((1-boundary)*25)[...,None];rgb('ballast_albedo',base);normal('ballast_normal',height,2.8)

# Fine, weathered pale concrete. Sparse pores plus broad dirt stains.
n=256; fine=noise(n,.6);coarse=noise(n,11);patch=noise(n,3)
pit=np.clip(-fine-1.15,0,2)
height=.58+fine*.025-pit*.05+patch*.018
c=164+coarse*7+patch*3+fine*3-pit*14
rgb('concrete_albedo',np.dstack([c+9,c+5,c-2]));normal('concrete_normal',height,2.0)

# Station platform stone with repeating, deliberately offset grout seams.
n=256; yy,xx=np.mgrid[:n,:n];row=yy//64;off=(row%2)*32
edge=np.minimum(np.minimum((xx+off)%64,63-(xx+off)%64),np.minimum(yy%64,63-yy%64))
grout=np.clip(edge/2.8,0,1)
fine=noise(n,.8);stain=noise(n,10);block=rng.uniform(-9,9,(4,4));shade=block[row,(xx+off)//64%4]
c=(144+shade+stain*7+fine*4)*grout+(57+fine*3)*(1-grout)
rgb('platform_albedo',np.dstack([c+10,c+5,c-2]));normal('platform_normal',.46+grout*.20+fine*.018,2.0)

# Weather-sealed corrugated steel canopy with ridged highlights.
n=256; yy,xx=np.mgrid[:n,:n];wave=(np.cos(xx*2*np.pi/32)+1)*.5
fine=noise(n,1);stain=noise(n,13);c=75+wave*24+fine*3+stain*6
rgb('canopy_albedo',np.dstack([c-10,c+12,c+16]));normal('canopy_normal',.37+wave*.22+fine*.012,2.1)

# Fine fabric grain shared across original skinned clothing materials.
rng=np.random.default_rng(14321)
n=128; y,x=np.mgrid[:n,:n]
grain=rng.random((n,n))*7
texture=222+np.sin(x*np.pi/2)*5+np.cos(y*np.pi/2)*5+grain
stain=gaussian_filter(rng.random((n,n)),8,mode='wrap')
stain=(stain-stain.mean())/(stain.std()+1e-6)
texture+=stain*5
rgb('cloth_weave',np.repeat(texture[...,None],3,2))
