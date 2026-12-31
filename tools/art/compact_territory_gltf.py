"""Pack selected CC0 glTF meshes into compact self-contained mobile GLBs.
Preserve skinned idle/walk/eating, not unused animation channels. Pin sources separately."""
import base64, io, json, struct, sys
from pathlib import Path
from PIL import Image

def make(src, dest):
    src=Path(src); doc=json.loads(src.read_text()); source_buffers=[]
    for b in doc['buffers']:
        uri=b['uri']
        source_buffers.append(base64.b64decode(uri.split(',',1)[1]) if uri.startswith('data:') else (src.parent/uri).read_bytes())
    doc['animations']=[a for a in doc.get('animations',[]) if a.get('name') in {'Idle','Walk','Eating'}]
    uses=set()
    for mesh in doc.get('meshes',[]):
        for p in mesh['primitives']:
            uses.update(p['attributes'].values())
            if 'indices' in p:uses.add(p['indices'])
            for target in p.get('targets',[]):uses.update(target.values())
    for s in doc.get('skins',[]):
        if 'inverseBindMatrices' in s:uses.add(s['inverseBindMatrices'])
    for a in doc['animations']:
        for sampler in a['samplers']:uses.update([sampler['input'],sampler['output']])
    mapping={old:new for new,old in enumerate(sorted(uses))}
    acc=[doc['accessors'][old] for old in sorted(uses)]
    viewset=set()
    for a in acc:
        if 'bufferView' in a:viewset.add(a['bufferView'])
        if 'sparse' in a:viewset.update([a['sparse']['indices']['bufferView'],a['sparse']['values']['bufferView']])
    image_views=[]
    for img in doc.get('images',[]):
        if 'bufferView' in img: viewset.add(img['bufferView'])
    oldviews=doc['bufferViews']; out=bytearray(); views=[]; vmap={}
    def add_view(data,template):
        while len(out)%4:out.append(0)
        i=len(views);views.append({**template,'buffer':0,'byteOffset':len(out),'byteLength':len(data)});out.extend(data);return i
    for old in sorted(viewset):
        v=oldviews[old];off=v.get('byteOffset',0)
        vmap[old]=add_view(source_buffers[v['buffer']][off:off+v['byteLength']],v)
    for a in acc:
        if 'bufferView' in a:a['bufferView']=vmap[a['bufferView']]
        if 'sparse' in a:
            for x in ['indices','values']:a['sparse'][x]['bufferView']=vmap[a['sparse'][x]['bufferView']]
    for mesh in doc.get('meshes',[]):
        for p in mesh['primitives']:
            p['attributes']={k:mapping[v] for k,v in p['attributes'].items()}
            if 'indices' in p:p['indices']=mapping[p['indices']]
            for target in p.get('targets',[]):
                for k,v in target.items():target[k]=mapping[v]
    for s in doc.get('skins',[]):
        if 'inverseBindMatrices' in s:s['inverseBindMatrices']=mapping[s['inverseBindMatrices']]
    for a in doc['animations']:
        for sampler in a['samplers']:
            sampler['input']=mapping[sampler['input']];sampler['output']=mapping[sampler['output']]
    for img in doc.get('images',[]):
        if 'bufferView' in img:img['bufferView']=vmap[img['bufferView']]
        elif 'uri' in img:
            uri=img.pop('uri');raw=base64.b64decode(uri.split(',',1)[1]) if uri.startswith('data:') else (src.parent/uri).read_bytes()
            im=Image.open(io.BytesIO(raw));im.thumbnail((512,512),Image.Resampling.LANCZOS)
            buf=io.BytesIO();im.save(buf,format='PNG',optimize=True);img['mimeType']='image/png';img['bufferView']=add_view(buf.getvalue(),{})
    doc['accessors']=acc;doc['bufferViews']=views;doc['buffers']=[{'byteLength':len(out)}]
    if not doc['animations']:doc.pop('animations')
    js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4);out.extend(b'\0'*((-len(out))%4))
    dest=Path(dest);dest.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(out))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(out),b'BIN\0')+out)
    print(dest.name,len(dest.read_bytes()),[a['name'] for a in doc.get('animations',[])])

if __name__=='__main__':make(*sys.argv[1:])
