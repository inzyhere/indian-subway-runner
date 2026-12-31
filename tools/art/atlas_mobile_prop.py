"""Blender 4: convert a licensed glTF/GLB to light geometry using shared prop atlas UV.
Usage: blender -b -t 2 --python atlas_mobile_prop.py -- SOURCE DEST CELL TARGET_TRIANGLES
"""
import bpy,sys,math
from mathutils import Vector
from pathlib import Path
src,dst,slot,target=sys.argv[sys.argv.index('--')+1:]
slot=int(slot);target=int(target)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=src)
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
assert meshes
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
bpy.ops.object.join()
o=bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
tri=sum(len(p.vertices)-2 for p in o.data.polygons)
if tri>target:
 m=o.modifiers.new('MobileLOD','DECIMATE');m.ratio=target/tri
 bpy.ops.object.modifier_apply(modifier=m.name)
coords=[v.co.copy() for v in o.data.vertices]
lo=Vector(tuple(min(v[k] for v in coords) for k in range(3)))
hi=Vector(tuple(max(v[k] for v in coords) for k in range(3)))
origin=Vector(((lo.x+hi.x)*.5,(lo.y+hi.y)*.5,lo.z))
for v in o.data.vertices:v.co-=origin
assert o.data.uv_layers.active
pad=.009
cell=.25
u0=(slot%4)*cell+pad
v0=(slot//4)*cell+pad
factor=cell-2*pad
for d in o.data.uv_layers.active.data:
 d.uv.x=u0+d.uv.x*factor
 d.uv.y=1-v0-factor+d.uv.y*factor
o.data.materials.clear()
o.name=Path(dst).stem
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_materials='NONE',export_texcoords=True,export_normals=True,export_tangents=True)
print('PROP',o.name,'triangles',sum(len(p.vertices)-2 for p in o.data.polygons),'original',tri,'bounds',list(hi-lo))
