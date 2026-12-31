"""Render a material-lit original/LOD comparison from both quarter angles.
Usage: blender -b -t 4 -P tools/art/render_mobile_train_lod_review.py -- godot/assets/models/rail_island /tmp/rail-review
No source or project modifications. Output PNGs have transparent backgrounds.
"""
import bpy,sys
from mathutils import Vector
from pathlib import Path
root=Path(sys.argv[-2]).resolve();out=Path(sys.argv[-1]).resolve()
out.mkdir(exist_ok=True,parents=True)
for src in sorted(root.glob('*.glb')):
    for lod,path in [(False,src),(True,root/'lod_mobile'/src.name)]:
        bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
        bpy.ops.import_scene.gltf(filepath=str(path))
        objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
        coords=[o.matrix_world@Vector(c) for o in objects for c in o.bound_box]
        lo=Vector([min(c[i] for c in coords) for i in range(3)])
        hi=Vector([max(c[i] for c in coords) for i in range(3)])
        center=(lo+hi)/2;span=max(hi-lo)
        bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=span*1.15
        scene=bpy.context.scene;scene.camera=cam
        for energy,c,size in [(1600,(6,-8,10),10),(750,(-5,6,6),8),(550,(6,7,4),10)]:
            bpy.ops.object.light_add(type='AREA',location=c)
            light=bpy.context.object;light.data.energy=energy;light.data.size=size
            light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler()
        scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=10
        scene.cycles.use_denoising=False;scene.world.color=(.45,.45,.45)
        scene.render.resolution_x=640;scene.render.resolution_y=280;scene.render.resolution_percentage=100
        scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
        for label,sign in [('end_a',-1),('end_b',1)]:
            cam.location=center+Vector((1.2,sign*.82,.48))*span
            cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
            scene.render.filepath=str(out/(src.stem+'-'+label+('-lod' if lod else '-original')+'.png'))
            bpy.ops.render.render(write_still=True)
