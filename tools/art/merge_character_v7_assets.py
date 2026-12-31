#!/usr/bin/env python3
"""Replace actual v6 gameplay meshes/locomotion while retaining exact rig, outfits,
non-locomotion clip data, node names and material contract. Source assets are
licensed CC0 MakeHuman geometry + expression units; see v7 provenance register.
Usage (after donor build): python tools/art/merge_character_v7_assets.py <base-dir> <donor-dir> <out-dir>
"""
import copy, hashlib, json, struct, sys
from pathlib import Path


def read(path):
    raw=path.read_bytes()
    assert raw[:4]==b'glTF' and struct.unpack_from('<I',raw,4)[0]==2
    n=struct.unpack_from('<I',raw,12)[0]
    j=json.loads(raw[20:20+n])
    assert raw[24+n:28+n]==b'BIN\x00'
    return j,raw[28+n:]


def write(path,j,b):
    n=len(b);j['buffers']=[{'byteLength':n}]
    payload=json.dumps(j,ensure_ascii=False,separators=(',',':')).encode('utf-8')
    payload+=b' '*((-len(payload))%4);b+=b'\x00'*((-len(b))%4)
    path.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(payload)+len(b))+struct.pack('<I4s',len(payload),b'JSON')+payload+struct.pack('<I4s',len(b),b'BIN\x00')+b)


def normalized(name):
    return name.split('.')[0].lower()


def merge(original,donor,destination,keep_outfit):
    j,b=read(original);d,db=read(donor)
    a_names={node['name']:i for i,node in enumerate(j['nodes'])}
    djoints=[d['nodes'][x]['name'] for x in d['skins'][0]['joints']]
    joints=[j['nodes'][x]['name'] for x in j['skins'][0]['joints']]
    assert djoints==joints and len(joints)==56
    for n in d['nodes']:
        if n.get('name') in joints:
            old=j['nodes'][a_names[n['name']]]
            for k,x in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]:
                assert n.get(k,x)==old.get(k,x),f'changed bind rest {n["name"]}'
    # Donor inverse bind matrices must have the same numeric values; the
    # retained skin is the original to preserve all skeleton/runtime bindings.
    def accessor_bytes(data,binary,i):
        ac=data['accessors'][i];view=data['bufferViews'][ac['bufferView']]
        offset=view.get('byteOffset',0)+ac.get('byteOffset',0)
        # The inverse-bind accessor is tightly packed float32 MAT4.
        return binary[offset:offset+ac['count']*64]
    assert accessor_bytes(j,b,j['skins'][0]['inverseBindMatrices'])==accessor_bytes(d,db,d['skins'][0]['inverseBindMatrices'])
    joined=bytearray(b);joined.extend(b'\x00'*((-len(joined))%4));base=len(joined);joined.extend(db)
    bv_offset=len(j['bufferViews']);a_offset=len(j['accessors'])
    for view in copy.deepcopy(d['bufferViews']):
        view['byteOffset']=base+view.get('byteOffset',0);j['bufferViews'].append(view)
    for ac in copy.deepcopy(d['accessors']):
        if 'bufferView' in ac:ac['bufferView']+=bv_offset
        if 'sparse' in ac:
            for k in ('indices','values'):ac['sparse'][k]['bufferView']+=bv_offset
        j['accessors'].append(ac)
    def p_map(p):
        p=copy.deepcopy(p)
        p['indices']+=a_offset
        p['attributes']={k:i+a_offset for k,i in p['attributes'].items()}
        if 'targets' in p:
            p['targets']=[{k:i+a_offset for k,i in target.items()} for target in p['targets']]
        old_mat=normalized(d['materials'][p['material']]['name'])
        p['material']=next(i for i,m in enumerate(j['materials']) if normalized(m['name'])==old_mat)
        return p
    for mesh in j['meshes']:
        name=normalized(mesh['name'])
        if keep_outfit and ('casualsuit' in name or 'elegantsuit' in name):continue
        wanted='high-poly' if name=='low-poly' else name
        src=next((m for m in d['meshes'] if normalized(m['name'])==wanted),None)
        if src is None:raise ValueError(f'Missing matching donor mesh {name}')
        mesh['primitives']=[p_map(p) for p in src['primitives']]
        if 'extras' in src:mesh['extras']=copy.deepcopy(src['extras'])
        else:mesh.pop('extras',None)
        if 'weights' in src:mesh['weights']=list(src['weights'])
        else:mesh.pop('weights',None)
    # The new gait is a loop; all action clips retain exact original samples,
    # including existing roll collider timing and all story socket paths.
    for i,clip in enumerate(j['animations']):
        if clip['name'] not in ('run','walk'):continue
        clone=copy.deepcopy(next(x for x in d['animations'] if x['name']==clip['name']))
        # Donor morph channel is ignored: facial controller is independent.
        clone['channels']=[c for c in clone['channels'] if c['target']['path']!='weights']
        for ch in clone['channels']:
            ch['target']['node']=a_names[d['nodes'][ch['target']['node']]['name']]
        for sampler in clone['samplers']:
            sampler['input']+=a_offset;sampler['output']+=a_offset
        j['animations'][i]=clone
    # Compact data to reachable accessors, preserving actual values and buffer
    # view alignment. No old mesh data or duplicate entire donor files shipped.
    attrs=[]
    def keep(obj,k):attrs.append((obj,k))
    for m in j['meshes']:
        for p in m['primitives']:
            keep(p,'indices')
            for k in p['attributes']:keep(p['attributes'],k)
            for t in p.get('targets',[]):
                for k in t:keep(t,k)
    for skin in j['skins']:keep(skin,'inverseBindMatrices')
    for a in j['animations']:
        used_samplers=sorted(set(c['sampler'] for c in a['channels']))
        remap={n:i for i,n in enumerate(used_samplers)}
        a['samplers']=[a['samplers'][n] for n in used_samplers]
        for ch in a['channels']:ch['sampler']=remap[ch['sampler']]
        for s in a['samplers']:keep(s,'input');keep(s,'output')
    assert not j.get('images') and not j.get('textures')
    used=sorted(set(o[k] for o,k in attrs));mapping={n:i for i,n in enumerate(used)}
    acc=[j['accessors'][n] for n in used]
    for o,k in attrs:o[k]=mapping[o[k]]
    view_refs=[]
    for a in acc:
        if 'bufferView' in a:view_refs.append(a)
        for k in ('indices','values'):
            if 'sparse' in a:view_refs.append(a['sparse'][k])
    views=sorted(set(a['bufferView'] for a in view_refs));vm={n:i for i,n in enumerate(views)}
    compact=bytearray();newviews=[]
    for n in views:
        v=copy.deepcopy(j['bufferViews'][n]);start=v.get('byteOffset',0);length=v['byteLength']
        compact.extend(b'\x00'*((-len(compact))%4));v['byteOffset']=len(compact)
        compact.extend(joined[start:start+length]);newviews.append(v)
    for a in view_refs:a['bufferView']=vm[a['bufferView']]
    j['accessors']=acc;j['bufferViews']=newviews
    write(destination,j,compact)
    stats={m['name']:sum(j['accessors'][p['indices']]['count']//3 for p in m['primitives']) for m in j['meshes']}
    return {'sha256':hashlib.sha256(destination.read_bytes()).hexdigest(),'bytes':destination.stat().st_size,'triangles':sum(stats.values()),'parts':stats,'rig_bones':len(joints),'face_units':['Blink','Concern','Relief'],'original_sha256':hashlib.sha256(original.read_bytes()).hexdigest(),'donor_sha256':hashlib.sha256(donor.read_bytes()).hexdigest()}


def main(base,donors,out):
    base=Path(base);donors=Path(donors);out=Path(out);out.mkdir(parents=True,exist_ok=True)
    pairs={f'runner-{outfit}-mobile.glb':('hero',outfit!='classic') for outfit in ['classic','metro','monsoon','sunset']}
    pairs.update({f'runner_{role}.glb':(role,False) for role in ['aarav','meera','anaya','kabir','kavya']})
    pairs['detective-mobile-lod.glb']=('tc',False)
    report={f:merge(base/f,donors/(role+'.glb'),out/f,keep) for f,(role,keep) in pairs.items()}
    print(json.dumps(report,indent=2))

if __name__=='__main__':main(*sys.argv[1:])
