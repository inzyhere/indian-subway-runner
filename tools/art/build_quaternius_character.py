import bpy,sys,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Quaternion,Matrix
src,dest,role=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+4]
src,dest=Path(src),Path(dest)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(src))
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)]
for o in list(meshes):
 if o.name.lower().startswith('pistol'):
  bpy.data.objects.remove(o,do_unlink=True);meshes.remove(o)
# Remove importer-created debug custom-shape meshes from scene/export selection.
for o in bpy.context.scene.objects:
 if o.type=='MESH' and o not in meshes:o.hide_render=True
actions={a.name.split('_CharacterArmature')[0]:a for a in bpy.data.actions}
for tr in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(tr)
rig.animation_data.action=None
rig.data.pose_position='REST'
bpy.context.scene.frame_set(0)
def make_mat(name,rgba,rough=.7):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=rgba
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=rgba;p.inputs['Roughness'].default_value=rough;return m
if role=='runner':
 colors={'Skin':(.47,.235,.115,1),'Hair':(.018,.014,.011,1),'Eyebrows':(.018,.014,.011,1),'Purple':(.36,.075,.035,1),'LightBlue':(.075,.105,.17,1),'White':(.78,.76,.68,1)}
else:
 colors={'Skin':(.45,.225,.12,1),'Hair':(.14,.14,.135,1),'Eyebrows':(.05,.045,.04,1),'Suit':(.10,.115,.14,1),'White':(.85,.81,.71,1),'Tie':(.19,.045,.025,1),'Black':(.03,.027,.025,1)}
for m in list(bpy.data.materials):
 stem=m.name.split('.')[0]
 if stem in colors and m.use_nodes:
  p=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
  if p:p.inputs['Base Color'].default_value=colors[stem];p.inputs['Roughness'].default_value=.74
  m.diffuse_color=colors[stem]
# Runner's fitted denim uses the real rigged leg silhouette with consistent fabric colour.
if role=='runner':
 for obj in meshes:
  if 'Legs' in obj.name:
   denim=make_mat('DenimFullLength',colors['LightBlue'])
   for i,m in enumerate(obj.data.materials):
    if m and m.name.split('.')[0] in ('Skin','LightBlue'):obj.data.materials[i]=denim
# Weld coincident glTF face splits while keeping the actual base geometry and weights.
for o in meshes:
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 weld=o.modifiers.new('Weld coincident seams','WELD');weld.merge_threshold=.00001
 bpy.ops.object.modifier_move_up(modifier=weld.name)
 bpy.ops.object.modifier_apply(modifier=weld.name)
 try:bpy.ops.mesh.customdata_custom_splitnormals_clear()
 except Exception:pass
 for p in o.data.polygons:p.use_smooth=True
 if 'Head' in o.name:
  sub=o.modifiers.new('Round facial silhouette','SUBSURF');sub.levels=1;sub.render_levels=1
  bpy.ops.object.modifier_move_up(modifier=sub.name)
  bpy.ops.object.modifier_apply(modifier=sub.name)
# Small original fictional detective moustache, not an actor replica.
if role=='detective':
 head=next(o for o in meshes if 'Head' in o.name)
 pts=[head.matrix_world@Vector(c) for c in head.bound_box]
 lo=Vector([min(p[i] for p in pts) for i in range(3)]);hi=Vector([max(p[i] for p in pts) for i in range(3)])
 # Actual face points near mouth: front is -Y in Blender.
 face_y=lo.y+.021
 z=lo.z+(hi.z-lo.z)*.355
 mat=make_mat('OriginalGreyMoustache',(.055,.045,.034,1))
 for side in (-1,1):
  bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=((lo.x+hi.x)/2+side*.018,face_y,z))
  o=bpy.context.object;o.name='DetectiveMoustache'+str(side)
  o.scale=(.022,.007,.007);o.rotation_euler.y=side*math.radians(9)
  bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
  world=o.matrix_world.copy();o.parent=rig;o.matrix_world=world
  group=o.vertex_groups.new(name='Head');group.add(list(range(len(o.data.vertices))),1.0,'REPLACE')
  mod=o.modifiers.new('HeadSkin','ARMATURE');mod.object=rig;o.data.materials.append(mat)
  for poly in o.data.polygons:poly.use_smooth=True
  meshes.append(o)
# Build original lightweight pose clips using the imported skeleton, not rigid blocks.
rig.data.pose_position='POSE'
base_act=actions.get('Idle_Neutral',actions['Idle']);rig.animation_data.action=base_act
bpy.context.scene.frame_set(0)
baseline={pb.name:pb.matrix_basis.copy() for pb in rig.pose.bones}
def articulation(name,angle,axis=(1,0,0)):
 pb=rig.pose.bones.get(name)
 if pb is None:return
 local=pb.bone.matrix_local.to_quaternion().inverted()@Vector(axis)
 pb.rotation_mode='QUATERNION'
 pb.rotation_quaternion=pb.rotation_quaternion@Quaternion(local,math.radians(angle))
def pose(which,amount):
 for pb in rig.pose.bones:
  pb.matrix_basis=baseline[pb.name]
  pb.rotation_mode='QUATERNION'
 if which=='jump':
  for side,factor in [('L',1),('R',.80)]:
   articulation('UpperLeg.'+side,-38*amount*factor)
   articulation('LowerLeg.'+side,72*amount*factor)
   articulation('Foot.'+side,-18*amount*factor)
   articulation('UpperArm.'+side,20*amount)
   articulation('LowerArm.'+side,-35*amount)
 elif which=='slide':
  for side in ('L','R'):
   articulation('UpperLeg.'+side,-72*amount)
   articulation('LowerLeg.'+side,94*amount)
   articulation('Foot.'+side,-20*amount)
   articulation('UpperArm.'+side,38*amount)
   articulation('LowerArm.'+side,-45*amount)
  articulation('Torso',(-70 if role=='runner' else -22)*amount)
  body=rig.pose.bones['Body']
  body.location+=body.bone.matrix_local.to_3x3().inverted()@Vector((0,0,-.44*amount))
def make_clip(name,keys):
 rig.animation_data.action=None
 action=bpy.data.actions.new(name)
 rig.animation_data.action=action
 for frame,amount in keys:
  bpy.context.scene.frame_set(frame)
  pose(name,amount)
  for pb in rig.pose.bones:
   pb.keyframe_insert('location',frame=frame,group=pb.name);pb.keyframe_insert('rotation_quaternion',frame=frame,group=pb.name);pb.keyframe_insert('scale',frame=frame,group=pb.name)
 return action
bpy.context.scene.render.fps=60
jump=make_clip('jump',[(0,0),(8,.7),(17,1),(27,.65),(36,0)])
slide=make_clip('slide',[(0,0),(5,1),(32,1),(38,0)])
# Keep only the four required clips and a walk for tuning, no combat animations.
selected_actions=[('idle',actions['Idle']),('run',actions['Run']),('walk',actions['Walk']),('jump',jump),('slide',slide)]
# Imported original animations have 24fps frame ranges; retime source to 60fps.
for name,action in selected_actions[:3]:
 action.name=name
 for fc in action.fcurves:
  for kp in fc.keyframe_points:
   kp.co.x*=2.5;kp.handle_left.x*=2.5;kp.handle_right.x*=2.5
rig.animation_data.action=None
for name,action in selected_actions:
 tr=rig.animation_data.nla_tracks.new();tr.name=name
 strip=tr.strips.new(name,0,action);strip.blend_type='REPLACE';strip.extrapolation='NOTHING';tr.mute=True
# Export NLA strips as named clips, with original true skin weights.
rig.data.pose_position='POSE'
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_yup=True,export_materials='EXPORT')
print('CANDIDATE',json.dumps({'role':role,'src_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'dest_sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'rig_bones':len(rig.data.bones),'triangles':sum(sum(max(0,len(p.vertices)-2) for p in o.data.polygons) for o in meshes),'expected_actions':[n for n,a in selected_actions]}))
