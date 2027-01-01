"""Blender witness of the portable GLBs, using imported rig and PBR textures."""
import bpy,sys,math
from mathutils import Vector
from pathlib import Path
source=Path(sys.argv[sys.argv.index('--')+1]); output=Path(sys.argv[sys.argv.index('--')+2]);output.mkdir(parents=True,exist_ok=True)
for model in sorted(source.glob("*.glb")):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(model))
    rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    assert len(rig.data.bones)==56
    assert len(bpy.data.images)==3 and all(x.packed_file and x.size[:]==(2048,2048) for x in bpy.data.images)
    actions={a.name.split('_HumanRig')[0]:a for a in bpy.data.actions}
    assert {"idle","run","walk","jump","slide","roll","stumble"}==set(actions)
    for o in bpy.context.scene.objects:
        if o.name=="Icosphere":o.hide_render=True
    rig.animation_data.use_nla=False
    rig.animation_data.action=actions["idle"]
    scene=bpy.context.scene; scene.frame_set(4);bpy.context.view_layer.update()
    scene.render.engine='CYCLES'; scene.cycles.samples=48;scene.cycles.use_denoising=False
    scene.render.resolution_x=500;scene.render.resolution_y=650;scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG';scene.world=bpy.data.worlds.new('Studio');scene.world.color=(.14,.14,.14)
    for pos,power,size,color in [((2.6,-3.6,4),650,3.6,(1,.88,.76)),((-3.2,-1.8,2.8),430,4.0,(.77,.88,1)),((.8,3.0,3.6),500,3.0,(1,.92,.79))]:
        bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=color
        o.rotation_euler=(Vector((0,0,1.2))-o.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(.8,-3.,1.6));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
    focus=rig.matrix_world@rig.pose.bones['Head'].head+Vector((0,0,.085))
    cam.location=focus+Vector((.65,-3.,.025));cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=.57
    scene.render.filepath=str(output/(model.stem+"-face.png"))
    bpy.ops.render.render(write_still=True)
    cam.data.ortho_scale=2.23
    focus=Vector((0,0,1.02));cam.location=focus+Vector((1.1,-4,0.10))
    cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(output/(model.stem+"-body.png"));bpy.ops.render.render(write_still=True)
    print("PORTABLE_CHARACTER_WITNESS_OK",model.name,len(rig.data.bones),sorted(actions),flush=True)
