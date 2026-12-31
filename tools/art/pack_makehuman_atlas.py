from pathlib import Path
from PIL import Image
import numpy as np,json,sys
p=Path(sys.argv[1])/'maps'
o=p/'atlases';o.mkdir(exist_ok=True)
regions={'skin':(0,0,1024),'cloth':(1024,0,1024),'hair':(0,1024,1024),'shoes':(1024,1024,512),'eyes':(1536,1024,512),'eyebrow':(1536,1536,512)}
for role in ('hero','tc'):
 for kind in ('base','normal','orm'):
  canvas=Image.new('RGBA' if kind=='base' else 'RGB',(2048,2048),(0,0,0,0) if kind=='base' else ((128,128,255) if kind=='normal' else (255,180,0)))
  for part,(x,y,cell) in regions.items():
   k=part if part in ('eyes','eyebrow') else f'{role}_{part}'
   pad=12
   im=Image.open(p/f'{k}_{kind}.png').convert(canvas.mode).resize((cell-pad*2,cell-pad*2),Image.Resampling.LANCZOS)
   arr=np.asarray(im)
   filled=Image.fromarray(np.pad(arr,((pad,pad),(pad,pad),(0,0)),mode='edge'))
   canvas.paste(filled,(x,y))
  canvas.save(o/f'{role}_{kind}.png')
  canvas.save(o/f'{role}_{kind}.webp',lossless=kind!='base',quality=92,method=6,exact=True)
 print(role)
(o/'regions.json').write_text(json.dumps(regions))
