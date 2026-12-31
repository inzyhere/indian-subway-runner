import bpy,sys
from pathlib import Path
from mathutils import Vector
base=Path(sys.argv[sys.argv.index('--')+1]);out=sys.argv[sys.argv.index('--')+2]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(base/'godot/assets/models/makehuman/detective-mobile-lod.glb'))
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
for o in bpy.context.scene.objects:
 if o.type!='MESH':continue
 for m in o.data.materials:
  if not m:continue
  hair='actorhair' in m.name.lower()
  m.use_nodes=True;n=m.node_tree.nodes;n.clear();l=m.node_tree.links
  bs=n.new('ShaderNodeBsdfPrincipled');outn=n.new('ShaderNodeOutputMaterial');l.new(bs.outputs['BSDF'],outn.inputs['Surface'])
  t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(base/'godot/assets/textures/characters/tc_base.webp'),check_existing=True)
  l.new(t.outputs['Color'],bs.inputs['Base Color'])
  if hair:l.new(t.outputs['Alpha'],bs.inputs['Alpha'])
  bs.inputs['Roughness'].default_value=.65
rig.animation_data.use_nla=False;rig.animation_data.action=next(a for a in bpy.data.actions if a.name.startswith('run'))
scene=bpy.context.scene;scene.frame_set(4);bpy.context.view_layer.update()
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False
scene.render.resolution_x=400;scene.render.resolution_y=480;scene.render.resolution_percentage=100;scene.world.color=(.18,.18,.18)
bpy.ops.mesh.primitive_plane_add(size=200);floor=bpy.context.object;floor.location.z=-.02
m=bpy.data.materials.new('preview-floor');m.diffuse_color=(.15,.18,.20,1);floor.data.materials.append(m)
for pos,power,size in [((3,-4,5),800,4),((-3,-3,3),550,4),((1,3,4),850,3)]:
 bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(Vector((0,0,1))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(2.2,-4.5,1.5));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.15
for view,pos in [('front',(2.2,-4.5,1.45)),('back',(-2.2,4.5,1.45))]:
 cam.location=pos;cam.rotation_euler=(Vector((0,0,.87))-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=out+'-'+view+'.png';bpy.ops.render.render(write_still=True)
