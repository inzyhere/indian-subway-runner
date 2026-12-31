"""Export a small original recolour of a CC0 Quaternius skinned character, idle/walk only.

Usage: blender -b -t 4 --python tools/art/build_platform_character.py --        Casual_2.gltf vendor.glb vendor
"""
import bpy,sys,json,hashlib
from pathlib import Path

source,dest,role=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+4]
source,dest=Path(source),Path(dest)
assert role in ('vendor','rail_worker','commuter')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(source))
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)]
assert len(meshes)==(5 if role=='commuter' else 4), [o.name for o in meshes]
actions={a.name.split('_CharacterArmature')[0]:a for a in bpy.data.actions}
for tr in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(tr)
rig.animation_data.action=None;rig.data.pose_position='REST'
bpy.context.scene.frame_set(0)

# Warm hand-authored palette. Keep worker high-visibility clothing and helmet,
# and give the chai seller a distinct teal cotton shirt, navy trousers and sandals palette.
common={'Skin':(.38,.19,.087,1),'Skin_Darker':(.24,.105,.052,1),'Hair':(.026,.018,.014,1),
        'Eyebrows':(.027,.018,.014,1),'Moustache':(.05,.035,.025,1)}
palette=common|({'LightBrown':(.034,.26,.24,1),'LightBlue':(.06,.081,.12,1),'Red_Dark':(.13,.08,.04,1),'White':(.58,.45,.31,1)} if role=='vendor' else
                {'Worker_Yellow':(.75,.43,.032,1),'Worker_Vest':(.94,.22,.028,1),'LightBrown':(.28,.25,.16,1),'Brown':(.09,.105,.13,1),'Brown2':(.065,.078,.09,1),'Grey':(.14,.15,.16,1),'Black':(.025,.025,.025,1)})
if role == 'commuter':
 palette=common|{'Green':(.13,.22,.51,1),'LightGreen':(.68,.63,.47,1),'Grey':(.13,.15,.20,1),'Black':(.04,.035,.04,1),'Brown':(.18,.12,.09,1),'Brown2':(.32,.24,.12,1),'Gold':(.52,.37,.11,1)}
for mat in bpy.data.materials:
 stem=mat.name.split('.')[0]
 if stem not in palette or not mat.use_nodes:continue
 shader=next((n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
 if shader:
  shader.inputs['Base Color'].default_value=palette[stem]
  shader.inputs['Roughness'].default_value=.78
 mat.diffuse_color=palette[stem]
for o in meshes:
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Weld seams','WELD');mod.merge_threshold=.00001
 bpy.ops.object.modifier_move_up(modifier=mod.name)
 bpy.ops.object.modifier_apply(modifier=mod.name)
 try:bpy.ops.mesh.customdata_custom_splitnormals_clear()
 except RuntimeError:pass
 for p in o.data.polygons:p.use_smooth=True
 if 'Head' in o.name:
  mod=o.modifiers.new('Smooth facial silhouette','SUBSURF');mod.levels=1;mod.render_levels=1
  bpy.ops.object.modifier_move_up(modifier=mod.name)
  bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.context.scene.render.fps=60
for name,key in [('idle','Idle'),('walk','Walk')]:
 a=actions[key];a.name=name
 for fc in a.fcurves:
  for kp in fc.keyframe_points:
   kp.co.x*=2.5;kp.handle_left.x*=2.5;kp.handle_right.x*=2.5
 tr=rig.animation_data.nla_tracks.new();tr.name=name
 strip=tr.strips.new(name,0,a);strip.blend_type='REPLACE';strip.extrapolation='NOTHING';tr.mute=True
rig.data.pose_position='POSE'
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_yup=True,export_materials='EXPORT')
print('NPC_RESULT',json.dumps({'role':role,'src_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'bones':len(rig.data.bones),'triangles':sum(sum(max(0,len(p.vertices)-2) for p in o.data.polygons) for o in meshes),'animations':['idle','walk']}))
