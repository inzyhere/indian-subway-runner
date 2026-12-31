"""Offline UV/tangent bake for existing CC0-derived game train assets.
Preserves every original mesh position, index, normal, vertex color, material
and transform byte, appends only UV/tangent data where needed."""
import pathlib,struct,json,hashlib,sys
import numpy as np
root=pathlib.Path(sys.argv[1]); report={}
formats={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
sizes={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
for p in sorted(root.glob('*.glb')):
 data=p.read_bytes(); ln,ty=struct.unpack_from('<II',data,12); doc=json.loads(data[20:20+ln]); offset=20+ln
 bl,bt=struct.unpack_from('<II',data,offset); raw=bytearray(data[offset+8:offset+8+bl])
 before=hashlib.sha256(data).hexdigest()
 def read(i):
  a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']];dtype=np.dtype(formats[a['componentType']]).newbyteorder('<');n=sizes[a['type']]
  start=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',dtype.itemsize*n)
  return np.ndarray((a['count'],n),dtype=dtype,buffer=raw,offset=start,strides=(stride,dtype.itemsize)).copy()
 def add(arr,typ):
  while len(raw)%4:raw.append(0)
  start=len(raw);arr=np.asarray(arr,dtype='<f4');raw.extend(arr.tobytes())
  v=len(doc['bufferViews']);doc['bufferViews'].append({'buffer':0,'byteOffset':start,'byteLength':arr.nbytes,'target':34962})
  i=len(doc['accessors']);doc['accessors'].append({'bufferView':v,'componentType':5126,'count':len(arr),'type':typ})
  return i
 count=0
 for mesh in doc['meshes']:
  for prim in mesh['primitives']:
   attr=prim['attributes'];pos=read(attr['POSITION']).astype(float);n=read(attr['NORMAL']).astype(float)
   n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-8)
   # Offline dominant plane per authored normal; tiling uses model-local
   # virtual coordinates and preserved existing material/livery groups.
   axis=np.argmax(np.abs(n),axis=1);uv=np.zeros((len(pos),2))
   for ax,cols in enumerate([(2,1),(0,2),(0,1)]):
    mask=axis==ax;uv[mask]=pos[mask][:,cols]*.55
   ids=read(prim['indices']).reshape(-1,3).astype(np.int64) if 'indices' in prim else np.arange(len(pos)).reshape(-1,3)
   v0,v1,v2=pos[ids[:,0]],pos[ids[:,1]],pos[ids[:,2]]
   a,b=v1-v0,v2-v0;du=uv[ids[:,1]]-uv[ids[:,0]];dv=uv[ids[:,2]]-uv[ids[:,0]]
   det=du[:,0]*dv[:,1]-du[:,1]*dv[:,0]
   valid=np.abs(det)>1e-10;r=np.zeros_like(det);r[valid]=1/det[valid]
   t=(a*dv[:,1,None]-b*du[:,1,None])*r[:,None]
   b2=(b*du[:,0,None]-a*dv[:,0,None])*r[:,None]
   ts=np.zeros_like(pos);bs=np.zeros_like(pos)
   for k in range(3):
    np.add.at(ts,ids[:,k],t);np.add.at(bs,ids[:,k],b2)
   ts-=n*np.sum(n*ts,axis=1,keepdims=True);norm=np.linalg.norm(ts,axis=1)
   bad=norm<1e-8;alt=np.tile([0.,1.,0.],(len(pos),1));alt[np.abs(n[:,1])>.9]=[1,0,0]
   ts[bad]=np.cross(alt[bad],n[bad]);ts/=np.maximum(np.linalg.norm(ts,axis=1,keepdims=True),1e-8)
   sign=np.where(np.sum(np.cross(n,ts)*bs,axis=1)<0,-1,1)
   tang=np.column_stack((ts,sign))
   attr['TEXCOORD_0']=add(uv,'VEC2');attr['TANGENT']=add(tang,'VEC4')
   count+=1
 doc['buffers'][0]['byteLength']=len(raw)
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
 raw.extend(b'\0'*((-len(raw))%4))
 out=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(raw))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(raw),0x004e4942)+raw
 p.write_bytes(out);report[p.name]={'source_sha256':before,'derived_sha256':hashlib.sha256(out).hexdigest(),'surfaces':count,'bytes':len(out)}
 print(p.name,count,len(out))
(root/'UV_BAKE_PROVENANCE.json').write_text(json.dumps(report,indent=2))
