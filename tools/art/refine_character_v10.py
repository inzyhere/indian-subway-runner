#!/usr/bin/env python3
"""Original V10 character sculpt pass and portable self-contained PBR GLBs.

Uses the licensed existing MakeHuman derivatives as source, not a new
unverified library. No dependency on Blender for reproducibility. Preserves
joint order, inverse binds, animation data, material UVs and four skin weights.
The same smooth anatomical field is applied to the head, eyes, brows and hair
and every sparse facial target so eyelids remain registered with eyes.
"""
import argparse, copy, hashlib, io, json, struct
from pathlib import Path
import numpy as np
from PIL import Image

# jaw width, cranial width, lower-face length, nose projection, chin projection
# All amplitudes are restrained human-scale differences in rest mesh space.
SPECS = {
    "hero": (0.065, 0.022, 0.004, 0.002, 0.001),
    "aarav": (-0.085, -0.025, 0.009, 0.003, 0.001),
    "kabir": (0.11, 0.035, 0.002, 0.001, 0.004),
    "meera": (0.055, 0.030, -0.007, -0.001, -0.002),
    "anaya": (-0.07, -0.022, 0.006, 0.002, 0.003),
    "kavya": (-0.038, 0.035, -0.002, 0.001, -0.003),
    "tc": (0.04, 0.012, 0.003, 0.002, 0.002),
}
FILES = {
    "runner-classic-mobile.glb":"hero", "runner-metro-mobile.glb":"hero",
    "runner-monsoon-mobile.glb":"hero", "runner-sunset-mobile.glb":"hero",
    "runner_aarav.glb":"aarav", "runner_kabir.glb":"kabir",
    "runner_meera.glb":"meera", "runner_anaya.glb":"anaya",
    "runner_kavya.glb":"kavya", "detective-mobile-lod.glb":"tc",
}
PORTABLE = {f:r for f,r in FILES.items() if not any(k in f for k in ("metro","monsoon","sunset","detective"))}
DS={5121:np.dtype("u1"),5123:np.dtype("<u2"),5125:np.dtype("<u4"),5126:np.dtype("<f4")}
NC={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}

def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

class GLB:
    def __init__(self,p):
        b=p.read_bytes()
        magic,ver,n=struct.unpack_from("<4sII",b)
        assert (magic,ver,n)==(b"glTF",2,len(b))
        n,typ=struct.unpack_from("<I4s",b,12); assert typ==b"JSON"
        self.d=json.loads(b[20:20+n])
        size,typ=struct.unpack_from("<I4s",b,20+n); assert typ==b"BIN\x00"
        self.b=bytearray(b[28+n:28+n+size])
    def _view(self,view,dtype,n,offset=0):
        v=self.d["bufferViews"][view]
        return np.frombuffer(self.b,dtype=dtype,count=n,offset=v.get("byteOffset",0)+offset)
    def array(self,idx):
        a=self.d["accessors"][idx]; n,nc=a["count"],NC[a["type"]]; dt=DS[a["componentType"]]
        assert not self.d["bufferViews"][a["bufferView"]].get("byteStride") if "bufferView" in a else True
        out=(self._view(a["bufferView"],dt,n*nc,a.get("byteOffset",0)).reshape(n,nc).copy()
             if "bufferView" in a else np.zeros((n,nc),dt))
        if "sparse" in a:
            s=a["sparse"]; i=s["indices"]; v=s["values"]
            ids=self._view(i["bufferView"],DS[i["componentType"]],s["count"],i.get("byteOffset",0))
            out[ids]=self._view(v["bufferView"],dt,s["count"]*nc,v.get("byteOffset",0)).reshape(s["count"],nc)
        return out
    def update(self,idx,array,positions=False):
        a=self.d["accessors"][idx]; v=array.astype(DS[a["componentType"]]); assert v.shape==(a["count"],NC[a["type"]])
        if "bufferView" in a:
            self._view(a["bufferView"],v.dtype,v.size,a.get("byteOffset",0))[:]=v.flatten()
        else:
            assert "sparse" in a
        if "sparse" in a:
            s=a["sparse"]; i=s["indices"]; vv=s["values"]
            ids=self._view(i["bufferView"],DS[i["componentType"]],s["count"],i.get("byteOffset",0))
            self._view(vv["bufferView"],v.dtype,len(ids)*v.shape[1],vv.get("byteOffset",0))[:]=v[ids].flatten()
        if positions or "min" in a:
            a["min"]=v.min(0).tolist(); a["max"]=v.max(0).tolist()
    def write(self,p):
        while len(self.b)%4:self.b.append(0)
        self.d["buffers"][0]["byteLength"]=len(self.b)
        s=json.dumps(self.d,separators=(",",":"),ensure_ascii=False).encode()
        s+=b" "*(-len(s)%4)
        n=28+len(s)+len(self.b)
        p.parent.mkdir(parents=True,exist_ok=True)
        p.write_bytes(struct.pack("<4sII",b"glTF",2,n)+struct.pack("<I4s",len(s),b"JSON")+s+struct.pack("<I4s",len(self.b),b"BIN\x00")+self.b)
    def append_image(self,path):
        im=Image.open(path)
        raw=io.BytesIO()
        im.save(raw,format="PNG",compress_level=7)
        while len(self.b)%4:self.b.append(0)
        offset=len(self.b); data=raw.getvalue(); self.b.extend(data)
        vi=len(self.d["bufferViews"]); self.d["bufferViews"].append({"buffer":0,"byteOffset":offset,"byteLength":len(data)})
        images=self.d.setdefault("images",[]); i=len(images)
        images.append({"name":path.stem,"mimeType":"image/png","bufferView":vi})
        tex=self.d.setdefault("textures",[]); j=len(tex)
        tex.append({"source":i,"sampler":0}); return j

def norm(a):
    return a/np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1.e-12)

def field(p,ey,eh,shape):
    # Relative face coordinates normalized to actual eye-to-crown distance.
    # The jaw and chin fade out before the garment collar/neck. Eyes,
    # forehead, brow, hair inherit the same coherent rest-space morph.
    jaw,skull,fl,nose,chin=shape; q=p.copy().astype(np.float64)
    t=(p[:,1]-ey)/eh
    center=np.exp(-((t+0.56)/0.34)**2)
    temple=np.exp(-((t-0.16)/0.60)**2)
    chinmask=np.exp(-((t+0.78)/0.24)**2)*np.exp(-(p[:,0]/0.048)**2)
    nosemask=np.exp(-((t+0.26)/0.23)**2)*np.exp(-(p[:,0]/0.024)**2)
    forward=1/(1+np.exp(-np.clip((p[:,2]-0.095)/0.012,-40,40)))
    taper=np.clip((t+1.15)/0.20,0,1); taper=taper*taper*(3-2*taper)
    q[:,0]*=1+taper*(jaw*center+skull*temple)
    q[:,1]+=taper*fl*center*(-1)
    q[:,2]+=taper*forward*(nose*nosemask+chin*chinmask)
    return q

def jacobian(p,ey,eh,shape):
    eps=1.e-5; j=[]
    for k in range(3):
        n=np.zeros_like(p); n[:,k]=eps
        j.append((field(p+n,ey,eh,shape)-field(p-n,ey,eh,shape))/(2*eps))
    return np.stack(j,axis=2)

def material(g,template,name):
    for i,m in enumerate(g.d["materials"]):
        if m.get("name")==name:return i
    m=copy.deepcopy(g.d["materials"][template]);m["name"]=name
    g.d["materials"].append(m);return len(g.d["materials"])-1

def refine(infile,outfile,role):
    g=GLB(infile);shape=SPECS[role]
    assert not g.d.get("extras",{}).get("character_v10_sculpt"), "already refined"
    meshes=g.d["meshes"]
    eye=next(m for m in meshes if m["name"].startswith("low-poly"))
    body=next(m for m in meshes if m["name"].startswith("base"))
    eye_p=g.array(eye["primitives"][0]["attributes"]["POSITION"])
    body_p=g.array(body["primitives"][0]["attributes"]["POSITION"])
    ey=(float(eye_p[:,1].max())+float(eye_p[:,1].min()))*.5
    eh=float(body_p[:,1].max())-ey
    assert .085<eh<.17
    changes={}
    for mesh in meshes:
        for primitive in mesh["primitives"]:
            name=mesh["name"].lower()
            # Separate eyes and shoes from per-skin shading (all still share
            # the same atlas and low draw count). Runtime recognizes names.
            if name.startswith("low-poly"):
                primitive["material"]=material(g,primitive["material"],"ActorEye")
            if name.startswith("shoes"):
                primitive["material"]=material(g,primitive["material"],"ActorShoe")
            if "casualsuit" in name or "elegantsuit" in name or "sportsuit" in name or name.startswith("shoes"):continue
            a=primitive["attributes"]; p=g.array(a["POSITION"]).astype(np.float64)
            normals=g.array(a["NORMAL"]).astype(np.float64)
            tangents=g.array(a["TANGENT"]).astype(np.float64)
            newp=field(p,ey,eh,shape)
            j=jacobian(p,ey,eh,shape)
            invt=np.linalg.inv(j).transpose(0,2,1)
            newn=norm(np.einsum("ijk,ik->ij",invt,normals))
            newt=np.einsum("ijk,ik->ij",j,tangents[:,:3])
            newt=norm(newt-np.sum(newt*newn,axis=1)[:,None]*newn)
            # Sparse source expression deltas are rest-relative; preserve
            # registration by transforming the absolute morphed coordinates.
            for target in primitive.get("targets",[]):
                d=g.array(target["POSITION"]).astype(np.float64)
                morphed=p+d; md=field(morphed,ey,eh,shape)-newp
                g.update(target["POSITION"],md,True)
                if "NORMAL" in target:
                    n=g.array(target["NORMAL"]).astype(np.float64)
                    mj=jacobian(morphed,ey,eh,shape)
                    mn=norm(np.einsum("ijk,ik->ij",np.linalg.inv(mj).transpose(0,2,1),normals+n))
                    g.update(target["NORMAL"],mn-newn)
            g.update(a["POSITION"],newp,True)
            g.update(a["NORMAL"],newn)
            g.update(a["TANGENT"],np.column_stack([newt,tangents[:,3]]))
            changes[name]={"max_position_delta_m":round(float(np.linalg.norm(newp-p,axis=1).max()),6)}
    g.d.setdefault("extras",{})["character_v10_sculpt"]=role
    g.write(outfile)
    return changes,sha(outfile)

def make_portable(infile,outfile,role,textures):
    g=GLB(infile)
    g.d["samplers"]=[{"magFilter":9729,"minFilter":9987,"wrapS":33071,"wrapT":33071}]
    base=g.append_image(textures/f"{role}_base.webp")
    orm=g.append_image(textures/f"{role}_orm.webp")
    normal=g.append_image(textures/f"{role}_normal.webp")
    for m in g.d["materials"]:
        name=m["name"].lower()
        eye="actoreye" in name; hair="actorhair" in name; shoe="actorshoe" in name
        cloth="actorcloth" in name
        m["pbrMetallicRoughness"]={"baseColorTexture":{"index":base},"baseColorFactor":[1,1,1,1],"metallicFactor":0.0,"roughnessFactor":1.0,"metallicRoughnessTexture":{"index":orm}}
        m["occlusionTexture"]={"index":orm,"strength":.65 if eye else 1.0}
        m["normalTexture"]={"index":normal,"scale":.16 if eye else (.72 if cloth else .46)}
        if hair:
            m["alphaMode"]="MASK";m["alphaCutoff"]=.44;m["doubleSided"]=True
    g.d["extras"]["license"]="CC0 MakeHuman/MPFB source, custom derivative"
    g.d["extras"]["source"]="https://static.makehumancommunity.org/about/license.html"
    g.write(outfile)
    return sha(outfile)

def main():
    p=argparse.ArgumentParser();p.add_argument("source",type=Path);p.add_argument("destination",type=Path);p.add_argument("--textures",type=Path);p.add_argument("--portable",type=Path);a=p.parse_args()
    receipt={}
    for name,role in FILES.items():
        before=a.source/name; after=a.destination/name
        changes,hashout=refine(before,after,role)
        receipt[name]={"role":role,"input_sha256":sha(before),"output_sha256":hashout,"mesh_changes":changes}
        if name in PORTABLE and a.portable:
            assert a.textures
            out=a.portable/f"{role}.glb"
            receipt[name]["portable_sha256"]=make_portable(after,out,role,a.textures)
        print(name,role,changes,flush=True)
    (a.destination/"CHARACTER_V10_PROVENANCE.json").write_text(json.dumps({"license":"CC0", "source":"https://static.makehumancommunity.org/about/license.html","pipeline":"tools/art/refine_character_v10.py","models":receipt},indent=2)+"\n")
if __name__=="__main__":main()
