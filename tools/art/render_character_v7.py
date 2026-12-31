"""Render visual artist witnesses from the unmodified v7 Blender donor."""
import bpy,sys,math
from mathutils import Vector
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.parent.mkdir(parents=True,exist_ok=True)
r=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False
scene.render.resolution_x=448;scene.render.resolution_y=448;scene.render.resolution_percentage=100;scene.world.color=(.12,.12,.12)
for pos,power,size in [((3,-4,4),700,4),((-3,-2,2.8),350,4),((1,3,3.8),600,3)]:
 bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(Vector((0,0,1.5))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(.8,-3.,1.6));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=.49
r.animation_data.use_nla=False;r.animation_data.action=bpy.data.actions.get('idle');scene.frame_set(0);bpy.context.view_layer.update()
focus=r.matrix_world@r.pose.bones['Head'].head+Vector((0,0,.098));cam.location=focus+Vector((.85,-3.,.025));cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=str(out)+'-close.png';bpy.ops.render.render(write_still=True)
if out.name in ('hero','meera'):
 r.animation_data.action=bpy.data.actions.get('run');scene.frame_set(14);bpy.context.view_layer.update();cam.data.ortho_scale=2.03
 focus=Vector((0,0,.95));cam.location=(3.8,-2.4,1.15);cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=str(out)+'-run.png';bpy.ops.render.render(write_still=True)
