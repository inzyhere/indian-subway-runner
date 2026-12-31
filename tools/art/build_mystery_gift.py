#!/usr/bin/env python3
"""Original, deterministic low-poly collectible GLB. No external assets."""
import json, math, struct
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "godot/assets/models/SM_Powerup_MysteryGift.glb"
# All faces use outward winding; material-grouped primitives minimize draw calls.
groups = {key: ([], [], []) for key in ("box","ribbon","badge")}

def box(center, size, material, angle=0.0):
    positions, normals, indices = groups[material]
    sx, sy, sz = (x/2 for x in size)
    corners = [(-sx,-sy,-sz),(sx,-sy,-sz),(sx,sy,-sz),(-sx,sy,-sz),(-sx,-sy,sz),(sx,-sy,sz),(sx,sy,sz),(-sx,sy,sz)]
    faces = [([0,3,2,1],(0,0,-1)),([4,5,6,7],(0,0,1)),([0,4,7,3],(-1,0,0)),([1,2,6,5],(1,0,0)),([0,1,5,4],(0,-1,0)),([3,7,6,2],(0,1,0))]
    c,s = math.cos(angle),math.sin(angle)
    for ids,n in faces:
        start = len(positions)
        for i in ids:
            x,y,z = corners[i]
            positions.append((center[0]+c*x-s*y,center[1]+s*x+c*y,center[2]+z))
            normals.append((c*n[0]-s*n[1],s*n[0]+c*n[1],n[2]))
        indices.extend([start,start+1,start+2,start,start+2,start+3])
# Center-origin, front/rear readable even while rotating.
box((0,-0.035,0),(.55,.47,.55),"box")
box((0,.205,0),(.62,.12,.62),"box")
box((0,-0.02,0),(.105,.53,.56),"ribbon")
box((0,-0.02,0),(.56,.53,.105),"ribbon")
box((0,.205,0),(.11,.13,.63),"ribbon")
box((0,.205,0),(.63,.13,.11),"ribbon")
box((-.115,.3,0),(.245,.095,.12),"ribbon",-.4)
box((.115,.3,0),(.245,.095,.12),"ribbon",.4)
box((0,.31,0),(.105,.12,.12),"badge")
# Raised stylized ? glyph on both sides, offset from center ribbon.
for z in (-.287,.287):
    for cx,cy,w,h in [(0.155,.112,.10,.025),(.193,.06,.025,.10),(.155,.013,.09,.025),(.12,-.022,.025,.065),(.12,-.105,.035,.035)]:
        box((cx if z>0 else -cx,cy,z),(w,h,.016),"badge")
# Write glTF 2.0 binary little endian; no texture dependencies.
blob=bytearray(); views=[]; accessors=[]
def add(buf, component_type, count, typ, target, extrema=None):
    while len(blob)%4: blob.append(0)
    offset=len(blob); blob.extend(buf)
    views.append({"buffer":0,"byteOffset":offset,"byteLength":len(buf),"target":target})
    data={"bufferView":len(views)-1,"componentType":component_type,"count":count,"type":typ}
    if extrema: data.update(extrema)
    accessors.append(data); return len(accessors)-1
def pack_vecs(v): return b"".join(struct.pack("<3f",*x) for x in v)
primitives=[]
for material, (pos,norm,indices) in groups.items():
    extrema={"min":[min(v[i] for v in pos) for i in range(3)],"max":[max(v[i] for v in pos) for i in range(3)]}
    pa=add(pack_vecs(pos),5126,len(pos),"VEC3",34962,extrema)
    na=add(pack_vecs(norm),5126,len(norm),"VEC3",34962)
    ia=add(struct.pack("<"+"H"*len(indices),*indices),5123,len(indices),"SCALAR",34963)
    primitives.append({"attributes":{"POSITION":pa,"NORMAL":na},"indices":ia,"material":len(primitives)})
palette=[("TealGift",[.025,.40,.36,1],.05,.62),("GoldenRibbon",[.99,.64,.12,1],.22,.48),("BrightBadge",[1,.92,.65,1],0,.52)]
materials=[{"name":name,"pbrMetallicRoughness":{"baseColorFactor":color,"metallicFactor":metal,"roughnessFactor":rough}} for name,color,metal,rough in palette]
while len(blob)%4: blob.append(0)
doc={"asset":{"version":"2.0","generator":"Indian Subway Runner original authored gift"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"name":"MysteryGift","mesh":0}],"meshes":[{"primitives":primitives}],"materials":materials,"buffers":[{"byteLength":len(blob)}],"bufferViews":views,"accessors":accessors}
jb=json.dumps(doc,separators=(",",":")).encode()
jb+=b" " * (-len(jb)%4)
out=struct.pack("<4sII",b"glTF",2,12+8+len(jb)+8+len(blob))+struct.pack("<I4s",len(jb),b"JSON")+jb+struct.pack("<I4s",len(blob),b"BIN\x00")+blob
TARGET.write_bytes(out)
print(f"{TARGET}: {sum(len(x[2])//3 for x in groups.values())} triangles, 3 materials, {len(out)} bytes")
