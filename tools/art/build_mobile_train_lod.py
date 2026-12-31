"""Create offline mobile LODs of the game's *existing* CC0-derived rail art.
Run: blender -b -t 2 -P tools/art/build_mobile_train_lod.py -- godot/assets/models/rail_island
Never modifies originals. Uses material/constant vertex-color partitions so
visible livery borders can't bleed while decimating. Small disconnected detail
can be omitted in the LOD; authored close-up originals are retained.
"""
import bmesh, bpy, hashlib, json, math, pathlib, struct, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SOURCE = pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve()
DEST = SOURCE / 'lod_mobile'
DEST.mkdir(exist_ok=True)
REPORT = {}
FORMATS = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
SIZES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
TARGET = 4000

def sha(data): return hashlib.sha256(data).hexdigest()

def read_glb(path):
    data = path.read_bytes()
    magic, version, total = struct.unpack_from('<4sII', data)
    assert magic == b'glTF' and version == 2 and total == len(data)
    length, kind = struct.unpack_from('<II', data, 12)
    assert kind == 0x4e4f534a
    doc = json.loads(data[20:20+length])
    offset = 20+length
    n, typ = struct.unpack_from('<II', data, offset)
    assert typ == 0x004e4942
    return data, doc, data[offset+8:offset+8+n]

def read(doc, raw, index):
    a=doc['accessors'][index]; v=doc['bufferViews'][a['bufferView']]
    dtype=np.dtype(FORMATS[a['componentType']]); n=SIZES[a['type']]
    assert v['buffer']==0 and not a.get('sparse')
    return np.ndarray((a['count'],n),dtype=dtype,buffer=raw,
        offset=v.get('byteOffset',0)+a.get('byteOffset',0),
        strides=(v.get('byteStride',dtype.itemsize*n),dtype.itemsize)).copy()

def components(verts, faces):
    # Vertices are already welded within exactly one material and color partition.
    parent=list(range(len(verts)))
    def find(i):
        while parent[i]!=i:
            parent[i]=parent[parent[i]]; i=parent[i]
        return i
    for a,b,c in faces:
        pa=find(a)
        for idx in [b,c]: parent[find(idx)]=pa
    groups={}
    for face in faces: groups.setdefault(find(face[0]),[]).append(face)
    for fs in groups.values():
        ix=np.asarray(fs,dtype=np.int32); keys, inverse=np.unique(ix, return_inverse=True)
        yield np.asarray(verts)[keys], inverse.reshape(-1,3).astype(np.int32)

def weld_planar(pos, faces):
    # Exact dedup of positions at 10 um tolerance in fictional game units.
    vert=np.asarray(pos)[faces].reshape(-1,3)
    _, first, ids=np.unique(np.round(vert,5),axis=0,return_index=True,return_inverse=True)
    verts=vert[first]
    faces=ids.reshape(-1,3)
    distinct=np.all(np.diff(np.sort(faces,axis=1),axis=1)>0,axis=1)
    faces=faces[distinct]
    _, unique=np.unique(np.sort(faces,axis=1),axis=0,return_index=True)
    faces=faces[np.sort(unique)]
    if not len(faces): return []
    me=bpy.data.meshes.new('LodPlanarTemp')
    me.from_pydata(verts.tolist(),[],faces.tolist()); me.update()
    bm=bmesh.new();bm.from_mesh(me)
    bm.normal_update()
    # Dissolve coplanar seams, not material/paint edges or open silhouettes.
    bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(0.5),use_dissolve_boundaries=False,
        verts=list(bm.verts),edges=list(bm.edges))
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.verts.index_update(); verts=[tuple(v.co) for v in bm.verts]
    faces=[tuple(v.index for v in face.verts) for face in bm.faces if len(face.verts)==3]
    bm.free();bpy.data.meshes.remove(me)
    return list(components(np.asarray(verts,dtype=np.float32),faces))

def decimate(pos, faces, target):
    if len(faces)<=target: return pos, faces
    me=bpy.data.meshes.new('LodCollapseTemp')
    me.from_pydata(pos.tolist(),[],faces.tolist());me.update()
    obj=bpy.data.objects.new('LodCollapseTemp',me);bpy.context.collection.objects.link(obj)
    mod=obj.modifiers.new('Quadric collapse','DECIMATE')
    mod.decimate_type='COLLAPSE';mod.ratio=max(.01,target/len(faces));mod.use_collapse_triangulate=True
    deps=bpy.context.evaluated_depsgraph_get()
    ev=obj.evaluated_get(deps);result=ev.to_mesh()
    result.calc_loop_triangles()
    p=np.array([tuple(v.co) for v in result.vertices],dtype=np.float32)
    f=np.array([tuple(t.vertices) for t in result.loop_triangles],dtype=np.int32)
    ev.to_mesh_clear();bpy.data.objects.remove(obj,do_unlink=True);bpy.data.meshes.remove(me)
    if len(f)<1: return pos,faces
    return p,f

def sheet(pos, faces, original_center):
    """Collapse *only exact thin axis-aligned six-sided panels* to the outward
    quad. Materials in this pack are two-sided. Preserve the important outer
    plane rather than extruding an approximate rectangle or deleting the sign."""
    if len(pos)!=8 or len(faces)!=12:return pos,faces,False
    if not all(len(np.unique(np.round(pos[:,axis],5)))==2 for axis in range(3)):return pos,faces,False
    lo=pos.min(0);hi=pos.max(0);ext=hi-lo;axis=int(np.argmin(ext))
    if ext[axis]>.045:return pos,faces,False
    others=[i for i in range(3) if i!=axis]
    if min(ext[others])<.025:return pos,faces,False
    # No flattening of the running envelope extrema. The thin panel sits on
    # the same side of the train and retains its original outward surface.
    direction=1 if (lo[axis]+hi[axis])*.5>=original_center[axis] else -1
    q=lo.copy();q[axis]=hi[axis] if direction==1 else lo[axis]
    v=np.tile(q,(4,1));v[1,others[0]]=hi[others[0]];v[2,others]=hi[others];v[3,others[1]]=hi[others[1]]
    out=np.array([[0,1,2],[0,2,3]],dtype=np.int32)
    if np.cross(v[1]-v[0],v[2]-v[0])[axis]*direction<0:
        out=out[:,::-1].copy()
    return v,out,True

def prune_buried(result):
    # A triangle's outward hemisphere must be occluded at all samples by
    # neighbouring geometry within 8 cm. Very conservative on the exterior:
    # retain any triangle facing free space or partly exposed at an edge.
    tris=np.concatenate([q for rows in result.values() for q,c,protected in rows])
    tree=BVHTree.FromPolygons([Vector(row) for row in tris.reshape(-1,3)],
                            [(3*i,3*i+1,3*i+2) for i in range(len(tris))],all_triangles=True)
    removed=0
    for key,rows in result.items():
        for idx,(q,color,protected) in enumerate(rows):
            # Protect measured wheel/tread components in their entirety,
            # rather than exempting an entire livery material from pruning.
            if protected: continue
            keep=[]
            for tri in q:
                a,b,c=[Vector(row) for row in tri];e=b-a;normal=e.cross(c-a)
                if normal.length<1e-9:continue
                normal.normalize();tangent=e.normalized();bit=normal.cross(tangent).normalized()
                rays=[normal,(normal+tangent*.8).normalized(),(normal-tangent*.8).normalized(),
                      (normal+bit*.8).normalized(),(normal-bit*.8).normalized()]
                samples=[(a+b+c)/3,a*.7+b*.15+c*.15,b*.7+a*.15+c*.15,c*.7+a*.15+b*.15]
                hidden=True
                for point in samples:
                    for direction in rays:
                        hit=tree.ray_cast(point+normal*.0003,direction,.08)
                        if hit[0] is None:
                            hidden=False;break
                    if not hidden:break
                if hidden:removed+=1
                else:keep.append(tri)
            # Preserve a legitimate color component even when hidden.
            if keep: rows[idx]=(np.array(keep,dtype=np.float32),color,protected)
            else: removed-=len(q)
    return removed

def asset(path):
    data,doc,raw=read_glb(path)
    assert len(doc.get('images',[]))==0, 'Only approved vertex/tint PAL assets supported'
    entries=[]
    original_points=[]
    old_triangles=0
    for mi,m in enumerate(doc['meshes']):
        for pi,pr in enumerate(m['primitives']):
            attr=pr['attributes'];p=read(doc,raw,attr['POSITION']).astype(np.float32)
            faces=read(doc,raw,pr['indices']).reshape(-1,3).astype(np.int32)
            col=read(doc,raw,attr['COLOR_0']) if 'COLOR_0' in attr else None
            original_points.append(p);old_triangles+=len(faces)
            groups={}
            for row in faces:
                key=tuple(float(x) for x in col[row[0]]) if col is not None else None
                if col is not None:
                    assert np.all(col[row]==col[row[0]]), 'Gradient colors require different optimizer'
                groups.setdefault(key,[]).append(row)
            for color,rows in groups.items():
                for pos,tri in weld_planar(p,np.asarray(rows)):
                    if not len(tri): continue
                    ext=np.ptp(pos,axis=0)
                    v=pos[tri]
                    area=float(np.linalg.norm(np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]),axis=1).sum()*.5)
                    entries.append({'mi':mi,'pi':pi,'color':color,'pos':pos,'tri':tri,'extent':ext,
                        'diam':float(max(ext)),'area':area,'dropped':False,'material':str(doc['materials'][pr['material']].get('name',''))})
    original=np.concatenate(original_points);omin,omax=original.min(0),original.max(0)
    # Retain all landmark color groups, wheels, large silhouette pieces, trim and large open surfaces.
    # Cull only sub-pixel disconnected detail to earn the lower mobile budget. Small boundary components
    # representing a unique material/color are always retained. No collision mesh uses this LOD.
    group_count={}
    for e in entries:
        k=(e['mi'],e['pi'],e['color']);group_count[k]=group_count.get(k,0)+1
    # Prefer preservation of broad plates and stripes; fine repeated bolts, text curves and greebles are distance LOD.
    def proposed(e, ratio):
        n=len(e['tri'])
        if n<=12 or e.get('shell',False) or e.get('glass',False):return n
        if e.get('wheel',False):return n # tread/axle silhouette is collision-independent but visually authoritative
        floor=48 if e['diam']>1.5 and n>48 else 12 if e['diam']>.24 else 8
        return min(n,max(floor,math.ceil(n*ratio)))
    # Main hull/roof panels on a connected open shell must never be collapsed:
    # the planar pass already removes coplanar triangles without holes.
    for e in entries:
        y_low=float(e['pos'][:,1].min()); ext=e['extent']
        e['glass']=path.name.startswith('vande-bharat') and e['material'].lower().endswith('_glass') and abs(float(e['pos'][:,2].mean()))>4.5 and e['diam']>.2
        e['shell']=e['diam']>5.0 and e['area']>3.5
        # Protect the complete wheel component, not just a few minima
        # elsewhere in the car. Contact vertices must survive decimation.
        center=(omin[0]+omax[0])*.5
        tread=(np.abs(np.abs(e['pos'][:,0]-center)-.52)<.075)&(e['pos'][:,1]<=omin[1]+.002)
        e['wheel']=bool(np.any(tread)) or (y_low<.10 and .26<float(ext[1])<.85 and .26<float(ext[2])<.85 and ext[0]<.55)
    for e in entries:
        # Painted ICF grille slats run across the side opening; do not cull
        # them independently, or windows become randomly solid dark holes.
        p=e['pos']; e['grille']=path.name.startswith('icf') and abs(float(p[:,0].mean()))>.90 and 1.0<float(p[:,1].mean())<2.4 and .05<e['diam']<.6 and e['extent'][0]<.04
        e['sheet']=False
        if not e['wheel'] and not e['shell']:
            e['pos'],e['tri'],e['sheet']=sheet(e['pos'],e['tri'],(omin+omax)*.5)
    ratio=.27
    estimate=sum(proposed(e,ratio) for e in entries)
    for e in sorted(entries,key=lambda e:(e['area'],e['diam'])):
        if estimate<=TARGET:break
        key=(e['mi'],e['pi'],e['color'])
        if group_count[key]<=1 or e['wheel'] or e['shell'] or e['grille'] or e['glass'] or e['diam']>.34 or e['area']>.045:continue
        e['dropped']=True;group_count[key]-=1;estimate-=proposed(e,ratio)
    while estimate>TARGET and ratio>.12:
        ratio=max(.12,ratio-.03)
        estimate=sum(proposed(e,ratio) for e in entries if not e['dropped'])
    print(path.name, 'planar_components',len(entries),'planned_tri',estimate,'ratio',ratio,
        'dropped',sum(e['dropped'] for e in entries),flush=True)
    result={}
    for e in entries:
        if e['dropped']:continue
        p,f=decimate(e['pos'],e['tri'],proposed(e,ratio))
        pts=p[f]
        # Defensive discard of degenerate faces from imported/decimated geometry.
        n=np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0])
        keep=np.linalg.norm(n,axis=1)>1e-10
        pts=pts[keep]
        if not len(pts):continue
        result.setdefault((e['mi'],e['pi']),[]).append((pts,e['color'],e['wheel'] or e['glass']))
    buried_faces=prune_buried(result)
    allp=np.concatenate([q.reshape(-1,3) for rows in result.values() for q,c,protected in rows])
    bounds_min,bounds_max=allp.min(0),allp.max(0)
    max_drift=float(max(abs(bounds_min-omin).max(),abs(bounds_max-omax).max()))
    assert max_drift<=.10, f'LOD geometry bounds drift {max_drift} too large'
    factor=(omax-omin)/np.maximum(bounds_max-bounds_min,1e-9)
    # Restore tiny collapse-bound drift to precise wheel seating / centered fit.
    # Original GLB nodes all identity; no scene transform or collision-authoritative bounds modified.
    del doc['accessors'];del doc['bufferViews'];doc['accessors']=[];doc['bufferViews']=[]
    out=bytearray()
    def add(arr, typ, component=5126, target=34962, bounds=False):
        arr=np.ascontiguousarray(arr,dtype=FORMATS[component]);out.extend(b'\0'*((-len(out))%4));start=len(out);out.extend(arr.tobytes())
        bv=len(doc['bufferViews']);doc['bufferViews'].append({'buffer':0,'byteOffset':start,'byteLength':arr.nbytes,'target':target})
        idx=len(doc['accessors']);a={'bufferView':bv,'componentType':component,'count':len(arr),'type':typ}
        if bounds:a['min']=arr.min(axis=0).tolist();a['max']=arr.max(axis=0).tolist()
        doc['accessors'].append(a);return idx
    new_tri=0
    for mi,m in enumerate(doc['meshes']):
        for pi,pr in enumerate(m['primitives']):
            rows=result[(mi,pi)]
            pts=np.concatenate([q for q,c,protected in rows])
            pts=(pts-bounds_min)*factor+omin
            n=np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]);n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
            normals=np.repeat(n,3,axis=0)
            pos=pts.reshape(-1,3);ax=np.argmax(abs(normals),axis=1);uv=np.zeros((len(pos),2),dtype=np.float32)
            for axis,cols in enumerate([(2,1),(0,2),(0,1)]):
                mask=ax==axis;uv[mask]=pos[mask][:,cols]*.55
            u=uv.reshape(-1,3,2);e1=pts[:,1]-pts[:,0];e2=pts[:,2]-pts[:,0];du=u[:,1]-u[:,0];dv=u[:,2]-u[:,0]
            det=du[:,0]*dv[:,1]-du[:,1]*dv[:,0];inv=np.divide(1.,det,out=np.zeros_like(det),where=abs(det)>1e-10)
            tan=(e1*dv[:,1,None]-e2*du[:,1,None])*inv[:,None];bit=(e2*du[:,0,None]-e1*dv[:,0,None])*inv[:,None]
            tan-=n*np.sum(n*tan,axis=1,keepdims=True)
            bad=np.linalg.norm(tan,axis=1)<1e-8;alt=np.tile([0.,1.,0.],(len(n),1));alt[abs(n[:,1])>.9]=[1,0,0]
            tan[bad]=np.cross(alt[bad],n[bad]);tan/=np.maximum(np.linalg.norm(tan,axis=1,keepdims=True),1e-8)
            sign=np.where(np.sum(np.cross(n,tan)*bit,axis=1)<0,-1,1)
            tangent=np.repeat(np.column_stack((tan,sign)),3,axis=0)
            # Dedup exactly identical complete vertex tuples; normals and UV seams remain split.
            blocks=[pos,normals,uv,tangent];cols=None
            if rows[0][1] is not None:
                cols=np.concatenate([np.tile(np.array(c),(len(q)*3,1)) for q,c,protected in rows])
                blocks.append(cols)
            vertices=np.concatenate(blocks,axis=1).astype('<f4');vertices[vertices==0]=0
            _,first,index=np.unique(vertices,axis=0,return_index=True,return_inverse=True)
            pr['attributes']={'POSITION':add(pos[first],'VEC3',bounds=True),'NORMAL':add(normals[first],'VEC3'),
                'TEXCOORD_0':add(uv[first],'VEC2'),'TANGENT':add(tangent[first],'VEC4')}
            if cols is not None: pr['attributes']['COLOR_0']=add(cols[first], 'VEC4' if cols.shape[1]==4 else 'VEC3')
            ctype=5123 if len(first)<65536 else 5125
            pr['indices']=add(index.astype(FORMATS[ctype]),'SCALAR',ctype,34963)
            new_tri+=len(index)//3
    # Preserve material and scene metadata verbatim; only generated buffers/accessors differ.
    doc['buffers']=[{'byteLength':len(out)}]
    doc['asset']['generator']='Indian Subway Runner offline mobile LOD / Blender '+bpy.app.version_string
    j=json.dumps(doc,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*((-len(j))%4);out.extend(b'\0'*((-len(out))%4))
    dest=DEST/path.name
    body=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(out))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(out),0x004e4942)+out
    dest.write_bytes(body)
    # Independent reread: verify bounds from actual output and attributes finite.
    _,check,binary=read_glb(dest)
    final=np.concatenate([read(check,binary,pr['attributes']['POSITION']) for m in check['meshes'] for pr in m['primitives']])
    assert np.allclose(final.min(0),omin,atol=1e-6) and np.allclose(final.max(0),omax,atol=1e-6)
    assert np.isfinite(final).all()
    record={'source_sha256':sha(data),'lod_sha256':sha(body),'source_triangles':old_triangles,'lod_triangles':new_tri,
        'source_min':omin.tolist(),'source_max':omax.tolist(),'lod_min':final.min(0).tolist(),'lod_max':final.max(0).tolist(),
        'before_bound_fit_max_drift':max_drift,'material_count':len(doc['materials']),
        'buried_faces_removed':buried_faces,'flattened_exact_panels':sum(e['sheet'] and not e['dropped'] for e in entries),'protected_shells':sum(e.get('shell',False) for e in entries),'protected_wheels':int(sum(e.get('wheel',False) for e in entries)),'dropped_micro_components':sum(e['dropped'] for e in entries),'retained_components':sum(not e['dropped'] for e in entries),
        'bytes':len(body)}
    print('LOD_RESULT',path.name,json.dumps(record),flush=True)
    return record

bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for path in sorted(SOURCE.glob('*.glb')):
    REPORT[path.name]=asset(path)
(DEST/'LOD_PROVENANCE.json').write_text(json.dumps(REPORT,indent=2)+'\n')
