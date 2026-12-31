import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
src,dest=map(Path,sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3])
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(src))
objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
before=sum(sum(max(0,len(poly.vertices)-2) for poly in o.data.polygons) for o in objs)
for o in objs:
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 modifier=o.modifiers.new('Mobile silhouette decimate','DECIMATE');modifier.ratio=.40
 bpy.ops.object.modifier_apply(modifier=modifier.name)
for im in bpy.data.images:
 if im.size[0]<=0 or im.size[1]<=0 or im.type!='IMAGE':continue
 width,height=im.size
 if max(width,height)>512:
  scale=512/max(width,height)
  im.scale(max(1,int(width*scale)),max(1,int(height*scale)));im.pack()
bpy.ops.object.select_all(action='DESELECT')
for o in objs:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_materials='EXPORT',export_image_format='AUTO',export_keep_originals=False)
corners=[o.matrix_world@Vector(c) for o in objs for c in o.bound_box]
lo=[min(c[i] for c in corners) for i in range(3)];hi=[max(c[i] for c in corners) for i in range(3)]
print('SCENERY_OPTIMIZED',json.dumps(dict(source=src.name,source_sha256=hashlib.sha256(src.read_bytes()).hexdigest(),output_sha256=hashlib.sha256(dest.read_bytes()).hexdigest(),before=before,after=sum(sum(max(0,len(poly.vertices)-2) for poly in o.data.polygons) for o in objs),bounds=[lo,hi],images=[list(im.size) for im in bpy.data.images if im.size[0]>0 and im.type=='IMAGE'])))
