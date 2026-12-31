import bpy,sys
from mathutils import Vector
out=sys.argv[sys.argv.index('--')+1]
r=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
r.animation_data.action=bpy.data.actions.get('run');r.animation_data.use_nla=False
bpy.context.scene.frame_set(11);bpy.context.view_layer.update()
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False
scene.render.resolution_x=400;scene.render.resolution_y=480;scene.render.resolution_percentage=100
scene.world.color=(.18,.18,.18)
bpy.ops.mesh.primitive_plane_add(size=200);floor=bpy.context.object;floor.location.z=-.02
m=bpy.data.materials.new('preview-floor');m.diffuse_color=(.15,.18,.20,1);floor.data.materials.append(m)
for pos,power,size in [((3,-4,5),800,4),((-3,-3,3),550,4),((1,3,4),850,3)]:
 bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(Vector((0,0,1))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(2.2,-4.5,1.5));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.15
for view,pos in [('front',(2.2,-4.5,1.45)),('back',(-2.2,4.5,1.45))]:
 cam.location=pos;cam.rotation_euler=(Vector((0,0,.87))-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=out+'-'+view+'.png';bpy.ops.render.render(write_still=True)
