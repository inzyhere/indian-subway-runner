import bpy,sys,math
from pathlib import Path
from mathutils import Vector
source=Path(sys.argv[sys.argv.index('--')+1]);out=source/'modular20';out.mkdir(exist_ok=True)
def clear():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def export(path):
 bpy.ops.object.select_all(action='SELECT')
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_tangents=True,export_materials='EXPORT')
def convert(name):
 clear();bpy.ops.import_scene.gltf(filepath=str(source/name))
 for ob in list(bpy.context.scene.objects):
  if ob.type!='MESH': continue
  pts=[ob.matrix_world@v.co for v in ob.data.vertices]
  low=min(p.y for p in pts);high=max(p.y for p in pts);center=(low+high)*.5
  # All source geometry is already in the game's artistic axis orientation.
  # Keep local prop depth; relocate their center. Only long continuous
  # strips are resized to the exact 20-unit modular grid.
  long=high-low>18.5
  inv=ob.matrix_world.inverted()
  for v,p in zip(ob.data.vertices,pts):
   p.y=p.y*(20/36) if long else p.y+center*(20/36-1)
   v.co=inv@p
  ob.data.update()
 export(out/name)
for n in ['SM_Track_Kit.glb','SM_Platform_Kit.glb','SM_Station_Kit.glb']:convert(n)
clear();bpy.ops.import_scene.gltf(filepath=str(source/'SM_Track_Kit.glb'))
orig=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.startswith('Sleeper'))
mesh=orig.data.copy()
pts=[orig.matrix_world@v.co for v in orig.data.vertices]
center=Vector(((min(v.x for v in pts)+max(v.x for v in pts))/2,(min(v.y for v in pts)+max(v.y for v in pts))/2,0))
for v,pos in zip(mesh.vertices,pts):
 v.co=pos-center
 v.co.x*=1.78/(max(p.x for p in pts)-min(p.x for p in pts))
clear()
for i in range(3):
 me=mesh.copy();o=bpy.data.objects.new('WeatheredSleeper%d'%i,me);bpy.context.collection.objects.link(o)
 # Slight wear and chamfer variants retain base footprint and rail height.
 zmin=min(v.co.z for v in me.vertices);zmax=max(v.co.z for v in me.vertices)
 if i:
  for v in me.vertices:
   if v.co.z>(zmin+zmax)*.5:
    v.co.z-=.014*(.5+.5*math.sin(v.co.x*7+i))
    v.co.y*=.96 if i==1 else 1.02
 bpy.context.view_layer.objects.active=o;o.select_set(True)
 weld=o.modifiers.new('join coincident edges','WELD');weld.merge_threshold=.0001
 bpy.ops.object.modifier_apply(modifier=weld.name)
 mod=o.modifiers.new('Weathered bevel','BEVEL');mod.width=.018+i*.004;mod.segments=2;mod.limit_method='NONE'
 bpy.ops.object.modifier_apply(modifier=mod.name)
 me=o.data
 for p in me.polygons:p.use_smooth=True
 # Repeat-safe photographed concrete in Trim A slot 0, with matched gutters.
 uv=me.uv_layers.active or me.uv_layers.new(name='UVMap')
 for poly in me.polygons:
  n=poly.normal
  for li in poly.loop_indices:
   v=me.vertices[me.loops[li].vertex_index].co
   if abs(n.z)>.5:u=(v.x+.89)/1.78;vv=(v.y+.5)/1.0
   else:u=(v.x+.89)/1.78 if abs(n.y)>.5 else (v.y+.5);vv=(v.z-zmin)/max(.01,zmax-zmin)
   uv.data[li].uv=(.012+max(0,min(1,u))*.976,.762+max(0,min(1,vv))*.226)
export(out/'WeatheredSleepers.glb')
