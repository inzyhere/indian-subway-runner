"""Independently inspect emitted GLBs without Blender or runtime modifications."""
import ast,hashlib,json,pathlib,re,struct,sys
import numpy as np
root=pathlib.Path(sys.argv[1])
report=json.loads((root/'lod_mobile/LOD_PROVENANCE.json').read_text())
datum_file=root.parent.parent.parent/'scripts/world/rail_datum.gd'
datum_text=datum_file.read_text()
baked={name:ast.literal_eval(coords) for name,coords in re.findall(r'"([^"]+\.glb)": (\[[^\]]+\])',datum_text)}
assert set(baked)==set(report), 'Baked Godot datum inventory mismatch'
format_map={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}
sizes={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}

def parse(f):
    data=f.read_bytes()
    n=struct.unpack_from('<I',data,12)[0]
    doc=json.loads(data[20:20+n]);raw=data[28+n:]
    def read(idx):
        a=doc['accessors'][idx];bv=doc['bufferViews'][a['bufferView']]
        dt=np.dtype(format_map[a['componentType']]);k=sizes[a['type']]
        return np.ndarray((a['count'],k),dtype=dt,buffer=raw,
              offset=bv.get('byteOffset',0)+a.get('byteOffset',0),strides=(bv.get('byteStride',dt.itemsize*k),dt.itemsize))
    return data,doc,read
for name,rec in report.items():
    orig,old,oread=parse(root/name);lod,new,nread=parse(root/'lod_mobile'/name)
    assert hashlib.sha256(orig).hexdigest()==rec['source_sha256']
    assert hashlib.sha256(lod).hexdigest()==rec['lod_sha256']
    assert old['materials']==new['materials'] and old['nodes']==new['nodes']
    positions=[];source_positions=[];total=0
    for mo,mn in zip(old['meshes'],new['meshes']):
        assert mo['name']==mn['name'] and len(mo['primitives'])==len(mn['primitives'])
        for po,pn in zip(mo['primitives'],mn['primitives']):
            assert po['material']==pn['material']
            assert po['attributes'].keys()==pn['attributes'].keys()
            a=pn['attributes'];p=nread(a['POSITION']);n=nread(a['NORMAL']);t=nread(a['TANGENT']);uv=nread(a['TEXCOORD_0']);i=nread(pn['indices']).ravel()
            assert all(np.isfinite(x).all() for x in (p,n,t,uv))
            assert len(p)==len(n)==len(t)==len(uv)
            assert i.dtype.kind=='u' and len(i)%3==0 and i.max()<len(p)
            assert np.allclose(np.linalg.norm(n,axis=1),1,atol=.01)
            assert np.allclose(np.linalg.norm(t[:,:3],axis=1),1,atol=.01)
            assert np.allclose((t[:,:3]*n).sum(-1),0,atol=.01)
            assert np.all(np.isclose(np.abs(t[:,3]),1))
            if 'COLOR_0' in a:
                op=oread(po['attributes']['COLOR_0']);npalette=nread(a['COLOR_0'])
                opalette={tuple(x) for x in np.unique(op,axis=0)}
                assert all(tuple(x) in opalette for x in np.unique(npalette,axis=0)), 'Paint color mutation'
            positions.append(p[np.unique(i)])
            oi=oread(po['indices']).ravel()
            source_positions.append(oread(po['attributes']['POSITION'])[np.unique(oi)])
            total+=len(i)//3
    pos=np.concatenate(positions)
    assert np.allclose(pos.min(0),rec['source_min'],atol=1e-6)
    assert np.allclose(pos.max(0),rec['source_max'],atol=1e-6)
    assert total==rec['lod_triangles'] and total<rec['source_triangles']*.65
    # Detect every individual tread from the ORIGINAL triangles, not from
    # the optimized car's global AABB. Compare each contact against the
    # rendered/indexed mobile triangles.
    source=np.concatenate(source_positions)
    center=(source[:,0].min()+source[:,0].max())*.5
    rail_offset=.52
    max_error=0.0;expected_contacts=0
    for side in (-1,1):
        rail=center+side*rail_offset
        source_rail=source[(abs(source[:,0]-rail)<.075)&(abs(source[:,1]-source[:,1].min())<.003)]
        zs=np.sort(np.unique(source_rail[:,2]))
        clusters=np.split(zs,np.where(np.diff(zs)>.36)[0]+1)
        assert len(clusters)==(6 if name in ('wap7-arcade.glb','wdm2-arcade.glb') else 4)
        assert np.allclose([(g.min()+g.max())*.5 for g in clusters],baked[name],atol=.0005), (name,'Baked Godot axle coordinates no longer match source')
        for cluster in clusters:
            z=(cluster.min()+cluster.max())*.5
            wheel=pos[(abs(pos[:,0]-rail)<.075)&(abs(pos[:,2]-z)<.35)]
            assert len(wheel)>0,(name,side,z,'missing wheel')
            error=abs(float(wheel[:,1].min()-source[:,1].min()))
            assert error<=.003,(name,side,z,'tread gap',error)
            expected_contacts+=1
            max_error=max(max_error,error)
    for asset in (root/name,root/'lod_mobile'/name):
        settings=pathlib.Path(str(asset)+'.import').read_text()
        assert 'meshes/generate_lods=false' in settings,asset
    print(name,rec['source_triangles'],'->',total,'triangles; bounds, palette, tangents, hashes PASS; contacts',expected_contacts,'max gap',max_error)
