"""Repack downloaded CC0 GLB, preserving all geometry and material bindings.
Only resize embedded texture images for roadside mobile use."""
import io,json,struct,sys
from pathlib import Path
from PIL import Image

def repack(source,dest):
    raw=Path(source).read_bytes()
    magic,v,total=struct.unpack_from('<4sII',raw)
    assert magic==b'glTF' and v==2 and total==len(raw)
    size,kind=struct.unpack_from('<I4s',raw,12);assert kind==b'JSON'
    doc=json.loads(raw[20:20+size]);off=20+size
    n,kind=struct.unpack_from('<I4s',raw,off);assert kind==b'BIN\0'
    payload=raw[off+8:off+8+n]
    imageviews={x['bufferView']:x for x in doc.get('images',[]) if 'bufferView' in x}
    out=bytearray()
    for i,view in enumerate(doc['bufferViews']):
        old=view.get('byteOffset',0);data=payload[old:old+view['byteLength']]
        if i in imageviews:
            im=Image.open(io.BytesIO(data));im.thumbnail((512,512),Image.Resampling.LANCZOS)
            temp=io.BytesIO()
            if 'A' in im.getbands():
                im.save(temp,format='PNG',optimize=True);imageviews[i]['mimeType']='image/png'
            else:
                im.convert('RGB').save(temp,format='JPEG',quality=89,optimize=True)
                imageviews[i]['mimeType']='image/jpeg'
            data=temp.getvalue()
        out.extend(b'\0'*((-len(out))%4));view['byteOffset']=len(out);view['byteLength']=len(data);out.extend(data)
    doc['buffers'][0]['byteLength']=len(out)
    js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
    out.extend(b'\0'*((-len(out))%4))
    Path(dest).write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(out))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(out),b'BIN\0')+out)
    print(dest,len(Path(dest).read_bytes()))
if __name__=='__main__':repack(*sys.argv[1:])
