import bpy, sys, json, math, hashlib
from pathlib import Path
from mathutils import Vector, Matrix
src, dest = map(Path, sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3])
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(src))
source_meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
# Four mobile-friendly PBR categories, original face colours retained as linear vertex colours.
groups={}
# Semantic albedo buckets are explicit PBR materials. Avoid vertex-colour-only
# shader dependence in Compatibility renderer while retaining livery contrast.
PALETTE={
 "white":((.82,.84,.82,1),.4,.1),
 "blue":((.018,.053,.275,1),.4,.1),
 "door_blue":((.05,.159,.423,1),.4,.1),
 "glass":((.025,.045,.060,1),.15,.25),
 "black":((.015,.022,.030,1),.63,.1),
 "dark_gray":((.085,.10,.125,1),.65,.1),
 "steel":((.31,.34,.37,1),.45,.3),
 "silver":((.53,.56,.58,1),.48,.1),
 "red":((.58,.035,.026,1),.4,.05),
 "amber":((.84,.29,.04,1),.42,.05),
 "green":((.014,.195,.060,1),.4,.05),
 "gold":((.839,.694,.352,1),.42,.1),
}
def style(m):
 n=(m.name if m else '').lower()
 bsdf=next((x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'),None) if m and m.use_nodes else None
 rgba=tuple(bsdf.inputs['Base Color'].default_value) if bsdf else tuple(m.diffuse_color) if m else (.45,.45,.45,1)
 r,g,b,_=rgba;avg=(r+g+b)/3
 if n in ("b1","red","lampframe","lampred"):kind="red"
 elif n in ("b0","framesilver","bumper","acgrey","roofg"):kind="silver"
 elif n in ("lettering","cabmask"):kind="black"
 elif 'glass' in n or n in ('display','markerLens'.lower(),'domelens'):kind='glass'
 elif 'gold' in n:kind='gold'
 elif r>g*1.6 and r>b*1.6 and r>.3:kind='amber' if g>.12 else 'red'
 elif g>r*1.5 and g>b*1.5:kind='green'
 elif avg>.7:kind='white'
 elif avg>.45:kind='silver'
 elif avg>.19:kind='steel'
 elif avg>.05:kind='dark_gray'
 else:kind='black'
 return kind,PALETTE[kind][0]
for obj in source_meshes:
 mesh=obj.data
 world=obj.matrix_world
 for poly in mesh.polygons:
  mat=mesh.materials[poly.material_index] if poly.material_index<len(mesh.materials) else None
  kind,rgba=style(mat)
  g=groups.setdefault(kind,dict(vertices=[],faces=[],colors=[],smooth=[],mapping={}))
  # Object transforms baked; source X-longitudinal becomes Blender Y/Godot -Z.
  # Uniform scale .68 maintains proportions and fits lane width 2.5 m.
  face=[]
  for idx in poly.vertices:
   key=(obj.name,idx,rgba)
   if key not in g["mapping"]:
    v=world@mesh.vertices[idx].co
    g["mapping"][key]=len(g["vertices"])
    g["vertices"].append((-v.y*.68,(v.x+.1075)*.68,v.z*.68))
    g["colors"].append(rgba)
   face.append(g["mapping"][key])
  g['faces'].append(face)
  g['smooth'].append(poly.use_smooth)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)

out_objects=[]
for name,g in groups.items():
 mesh=bpy.data.meshes.new('MetroCar_'+name);mesh.from_pydata(g['vertices'],[],g['faces']);mesh.update()
 material=bpy.data.materials.new('MetroCar_'+name);material.use_nodes=True
 shader=material.node_tree.nodes.get('Principled BSDF')
 color,rough,metal=PALETTE[name]
 material.diffuse_color=color
 shader.inputs['Base Color'].default_value=color
 shader.inputs['Roughness'].default_value=rough;shader.inputs['Metallic'].default_value=metal
 mesh.materials.append(material)
 for p,smooth in zip(mesh.polygons,g['smooth']):p.use_smooth=smooth
 obj=bpy.data.objects.new('MetroCar_'+name,mesh);bpy.context.collection.objects.link(obj);out_objects.append(obj)
 # Retain original shared vertices within each source object and colour, preserving smooth edges.
 bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
bpy.ops.object.select_all(action='DESELECT')
for o in out_objects:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_vertex_color='NONE',export_materials='EXPORT',export_yup=True)
corners=[o.matrix_world@Vector(c) for o in out_objects for c in o.bound_box]
mins=[min(c[i] for c in corners) for i in range(3)];maxs=[max(c[i] for c in corners) for i in range(3)]
print('OPTIMIZED_JSON',json.dumps(dict(source=src.name,source_sha256=hashlib.sha256(src.read_bytes()).hexdigest(),output=dest.name,output_sha256=hashlib.sha256(dest.read_bytes()).hexdigest(),groups=list(groups),source_meshes=len(source_meshes),output_meshes=len(groups),dimensions_blender=[b-a for a,b in zip(mins,maxs)],triangles=sum(sum(max(0,len(p.vertices)-2) for p in o.data.polygons) for o in out_objects),vertices=sum(len(o.data.vertices) for o in out_objects))))
