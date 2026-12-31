"""Build original licensed wardrobe atlas role maps (offline)."""
import sys,json
from pathlib import Path
from PIL import Image,ImageFilter,ImageDraw
import numpy as np

SPECS={
"aarav":{"skin":"skins/young_asian_male","cloth":"clothes/male_casualsuit06","shoes":"clothes/shoes05","hair":"hair/short02","eyebrow":"eyebrows/eyebrow001","eyes":"eyes/materials"},
"meera":{"skin":"skins/young_asian_female","cloth":"clothes/female_casualsuit01","shoes":"clothes/shoes05","hair":"hair/bob01","eyebrow":"eyebrows/eyebrow002","eyes":"eyes/materials"},
"anaya":{"skin":"skins/middleage_asian_female","cloth":"clothes/female_sportsuit01","shoes":"clothes/shoes05","hair":"hair/ponytail01","eyebrow":"eyebrows/eyebrow001","eyes":"eyes/materials"},
}
SPECS["kabir"]={"skin":"skins/middleage_asian_male","cloth":"clothes/male_casualsuit02","shoes":"clothes/shoes02","hair":"hair/afro01","eyebrow":"eyebrows/eyebrow003","eyes":"eyes/materials"}
SPECS["kavya"]={"skin":"skins/young_asian_female","cloth_top":"clothes/female_elegantsuit01","cloth_bottom":"clothes/female_sportsuit01","shoes":"clothes/shoes05","hair":"hair/braid01","eyebrow":"eyebrows/eyebrow003","eyes":"eyes/materials"}
REGIONS={'skin':(0,0,1024),'cloth':(1024,0,1024),'hair':(0,1024,1024),'shoes':(1024,1024,512),'eyes':(1536,1024,512),'eyebrow':(1536,1536,512),'cloth_top':(1024,0,512),'cloth_bottom':(1536,0,512)}
ROUGH={'skin':.6,'cloth':.78,'shoes':.74,'hair':.63,'eyebrow':.67,'eyes':.34,'cloth_top':.78,'cloth_bottom':.80}
def garment_component_mask(obj:Path,size:int,upper:bool)->np.ndarray:
    # Use the authorized OBJ's actual face/UV connectivity rather than
    # guessing texture islands by pixel color. The upper/lower garments
    # are disconnected components; classify their source vertical bounds.
    vertices=[];uv=[];faces=[];parent=[]
    for line in obj.read_text().splitlines():
        if line.startswith("v "):
            vertices.append(tuple(map(float,line.split()[1:4])));parent.append(len(parent))
        elif line.startswith("vt "):
            uv.append(tuple(map(float,line.split()[1:3])))
        elif line.startswith("f "):
            faces.append([tuple(int(k)-1 for k in item.split("/")[:2]) for item in line.split()[1:]])
    def root(i):
        while parent[i]!=i:
            parent[i]=parent[parent[i]];i=parent[i]
        return i
    for face in faces:
        for v,_ in face[1:]:
            parent[root(v)]=root(face[0][0])
    groups={}
    for i,v in enumerate(vertices):groups.setdefault(root(i),[]).append(v[1])
    desired=(max if upper else min)(groups,key=lambda k:sum(groups[k])/len(groups[k]))
    im=Image.new("L",(size,size),0);draw=ImageDraw.Draw(im)
    for face in faces:
        if root(face[0][0])==desired:
            draw.polygon([(uv[t][0]*(size-1),(1.0-uv[t][1])*(size-1)) for v,t in face],fill=255)
    return np.asarray(im.filter(ImageFilter.MaxFilter(5)))>0

def main(root,out):
    root=Path(root);out=Path(out);out.mkdir(parents=True,exist_ok=True)
    for role,parts in SPECS.items():
        if len(sys.argv)>3 and role!=sys.argv[3]:continue
        canvases={kind:Image.new("RGBA" if kind=="base" else "RGB",(2048,2048),(0,0,0,0) if kind=="base" else ((128,128,255) if kind=="normal" else (255,180,0))) for kind in ["base","normal","orm"]}
        for part,rel in parts.items():
            folder=root/rel;x,y,cell=REGIONS[part];pad=12;size=cell-2*pad
            src=(folder/"brown_eye.png") if part=="eyes" else (next(folder.glob("*.png")) if part=="eyebrow" else next(folder.glob("*diffuse*.png")))
            im=Image.open(src).convert("RGBA").resize((size,size),Image.Resampling.LANCZOS)
            a=np.asarray(im).astype(float)
            if part=="skin":
                a[:,:,:3]*={"aarav":[.79,.68,.60],"meera":[.88,.77,.70],"anaya":[.80,.69,.62],"kabir":[.72,.62,.56],"kavya":[.80,.68,.60]}[role]
            if part=="hair":a[:,:,:3]*={"aarav":[.63,.60,.56],"meera":[.62,.54,.46],"anaya":[.51,.48,.44],"kabir":[.45,.43,.40],"kavya":[.49,.43,.39]}[role]
            if part.startswith("cloth"):
                rgb=a[:,:,:3]
                if role=="anaya":
                    # Add coral hue only to originally blue sports top fabric.
                    mask=(rgb[:,:,2]>rgb[:,:,0]*1.22)&(rgb[:,:,1]>rgb[:,:,0]*1.08)
                    hsv=np.asarray(im.convert("RGB").convert("HSV")).copy()
                    hsv[:,:,0][mask]=((hsv[:,:,0][mask].astype(int)+95)%256).astype(np.uint8)
                    rgb[mask]=np.asarray(Image.fromarray(hsv,"HSV").convert("RGB"))[mask]
                elif role=="kabir":
                    upper=garment_component_mask(next(folder.glob("*.obj")),size,True)
                    lower=garment_component_mask(next(folder.glob("*.obj")),size,False)
                    blue=upper&(rgb[:,:,2]>rgb[:,:,0]*1.15)&(rgb[:,:,1]>rgb[:,:,0]*1.05)
                    hsv=np.asarray(im.convert("RGB").convert("HSV")).copy()
                    hsv[:,:,0][blue]=((hsv[:,:,0][blue].astype(int)-22)%256).astype(np.uint8)
                    hsv[:,:,2][blue]=(hsv[:,:,2][blue].astype(float)*.62).astype(np.uint8)
                    rgb[blue]=np.asarray(Image.fromarray(hsv,"HSV").convert("RGB"))[blue]
                    # Dark tapered sports trousers; preserve source fabric
                    # luminance details, seams and alpha on the lower UV island.
                    lum=rgb[:,:,0]*.2126+rgb[:,:,1]*.7152+rgb[:,:,2]*.0722
                    charcoal=np.stack((lum*.38+12,lum*.46+16,lum*.49+18),axis=2)
                    rgb[lower]=np.clip(charcoal[lower],0,255)
                elif role=="kavya" and part=="cloth_top":
                    # Warm terracotta/gold striped original fusion palette.
                    # Keep source weave/stripe luminance, only recolor its blouse UV island.
                    upper=garment_component_mask(next(folder.glob("*.obj")),size,True)
                    lum=rgb[:,:,0]*.2126+rgb[:,:,1]*.7152+rgb[:,:,2]*.0722
                    warm=np.stack((lum*.95+38,lum*.62+16,lum*.39+10),axis=2)
                    rgb[upper]=np.clip(warm[upper],0,255)
                elif role=="kavya" and part=="cloth_bottom":
                    lower=garment_component_mask(next(folder.glob("*.obj")),size,False)
                    lum=rgb[:,:,0]*.2126+rgb[:,:,1]*.7152+rgb[:,:,2]*.0722
                    navy=np.stack((lum*.34+12,lum*.43+20,lum*.56+32),axis=2)
                    rgb[lower]=np.clip(navy[lower],0,255)

            base=Image.fromarray(np.clip(a,0,255).astype("uint8"),"RGBA")
            ao_file=next(folder.glob("*_ao.png"),None)
            ao=np.asarray(Image.open(ao_file).convert("L").resize((size,size),Image.Resampling.LANCZOS)).astype(float) if ao_file else np.full((size,size),255)
            ao=(ao*.62+255*.38).astype('uint8')
            lum=np.asarray(base.convert("L"),dtype=float)/255
            rough=(np.clip(ROUGH[part]+(lum-.5)*.15,.25,.95)*255).astype("uint8")
            orm=Image.fromarray(np.stack((ao,rough,np.zeros_like(ao)),axis=2),"RGB")
            nf=next(folder.glob("*_normal.png"),None)
            if nf:
                norm=Image.open(nf).convert("RGB").resize((size,size),Image.Resampling.LANCZOS)
            else:
                low=np.asarray(base.convert("L").filter(ImageFilter.GaussianBlur(2)),dtype=float)/255
                dy,dx=np.gradient(lum-low)
                n=np.stack((-dx*.8,dy*.8,np.ones_like(dx)),axis=2)
                n/=np.linalg.norm(n,axis=2,keepdims=True)
                norm=Image.fromarray(np.clip((n*.5+.5)*255,0,255).astype("uint8"),"RGB")
            for kind,tex in [("base",base),("normal",norm),("orm",orm)]:
                filled=Image.fromarray(np.pad(np.asarray(tex),((pad,pad),(pad,pad),(0,0)),mode="edge"))
                canvases[kind].paste(filled,(x,y))
        for kind,canvas in canvases.items():
            canvas.save(out/f"{role}_{kind}.png")
            canvas.save(out/f"{role}_{kind}.webp",lossless=kind!="base",quality=92,method=6,exact=True)
        print(role)
    (out/"regions.json").write_text(json.dumps(REGIONS))
if __name__=="__main__":main(sys.argv[1],sys.argv[2])
