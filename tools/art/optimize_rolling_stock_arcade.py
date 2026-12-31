import bpy, sys, json, math, hashlib
from pathlib import Path
from mathutils import Vector, Matrix
args=sys.argv[sys.argv.index('--')+1:]
src,dest=map(Path,args[:2])
length,width,height=map(float,args[2:5])
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(src))
source_meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
# Four mobile-friendly PBR categories, original face colours retained as linear vertex colours.
groups={}
# Normalize all source geometry to fictional arcade units. This is not a real vehicle measurement.
pts=[o.matrix_world@v.co for o in source_meshes for v in o.data.vertices]
minv=[min(v[i] for v in pts) for i in range(3)];maxv=[max(v[i] for v in pts) for i in range(3)]
mid=[(a+b)/2 for a,b in zip(minv,maxv)]
factors=[length/(maxv[0]-minv[0]),width/(maxv[1]-minv[1]),height/(maxv[2]-minv[2])]
def style(m):
 n=(m.name if m else '').lower()
 bsdf=next((x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'),None) if m and m.use_nodes else None
 rgba=tuple(bsdf.inputs['Base Color'].default_value) if bsdf else tuple(m.diffuse_color) if m else (.45,.45,.45,1)
 metal=bsdf.inputs['Metallic'].default_value if bsdf else 0
 rough=bsdf.inputs['Roughness'].default_value if bsdf else .7
 kind='glass' if any(x in n for x in ('glass','screen')) else 'metal' if metal>.35 or any(x in n for x in ('steel','rail','wheel','brake')) else 'gloss' if rough<.35 or any(x in n for x in ('white','blue','paint','door')) else 'matte'
 return kind,rgba
for obj in source_meshes:
 mesh=obj.data
 world=obj.matrix_world
 for poly in mesh.polygons:
  mat=mesh.materials[poly.material_index] if poly.material_index<len(mesh.materials) else None
  kind,rgba=style(mat)
  g=groups.setdefault(kind,dict(vertices=[],faces=[],colors=[],smooth=[],mapping={}))
  # Object transforms baked; source X-longitudinal becomes Blender Y/Godot -Z.
  # Fit stylized virtual arcade envelopes; no real-world measurements.
  face=[]
  for idx in poly.vertices:
   key=(obj.name,idx,rgba)
   if key not in g["mapping"]:
    v=world@mesh.vertices[idx].co
    g["mapping"][key]=len(g["vertices"])
    g["vertices"].append((-(v.y-mid[1])*factors[1],(v.x-mid[0])*factors[0],(v.z-minv[2])*factors[2]))
    g["colors"].append(rgba)
   face.append(g["mapping"][key])
  g['faces'].append(face)
  g['smooth'].append(poly.use_smooth)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
params={'glass':(.23,.10),'metal':(.38,.60),'gloss':(.34,.12),'matte':(.72,0)}
out_objects=[]
for name,g in groups.items():
 mesh=bpy.data.meshes.new('RailCar_'+name);mesh.from_pydata(g['vertices'],[],g['faces']);mesh.update()
 ca=mesh.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
 for i,col in enumerate(g['colors']): ca.data[i].color=col
 material=bpy.data.materials.new('RailCar_'+name);material.use_nodes=True
 nodes=material.node_tree.nodes
 shader=nodes.get('Principled BSDF')
 shader.inputs['Roughness'].default_value=params[name][0];shader.inputs['Metallic'].default_value=params[name][1]
 color=nodes.new('ShaderNodeVertexColor');color.layer_name='Color'
 material.node_tree.links.new(color.outputs['Color'],shader.inputs['Base Color'])
 mesh.materials.append(material)
 for p,smooth in zip(mesh.polygons,g['smooth']):p.use_smooth=smooth
 obj=bpy.data.objects.new('RailCar_'+name,mesh);bpy.context.collection.objects.link(obj);out_objects.append(obj)
 # Retain original shared vertices within each source object and colour, preserving smooth edges.
 bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
bpy.ops.object.select_all(action='DESELECT')
for o in out_objects:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_vertex_color='ACTIVE',export_materials='EXPORT',export_yup=True)
corners=[o.matrix_world@Vector(c) for o in out_objects for c in o.bound_box]
mins=[min(c[i] for c in corners) for i in range(3)];maxs=[max(c[i] for c in corners) for i in range(3)]
print('OPTIMIZED_JSON',json.dumps(dict(source=src.name,source_sha256=hashlib.sha256(src.read_bytes()).hexdigest(),output=dest.name,output_sha256=hashlib.sha256(dest.read_bytes()).hexdigest(),groups=list(groups),source_meshes=len(source_meshes),output_meshes=len(groups),dimensions_blender=[b-a for a,b in zip(mins,maxs)],triangles=sum(sum(max(0,len(p.vertices)-2) for p in o.data.polygons) for o in out_objects),vertices=sum(len(o.data.vertices) for o in out_objects))))
