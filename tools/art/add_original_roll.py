"""Add an original grounded tuck-roll to the already curated CC0 runner.
Run Blender 4.3 headless: --python add_original_roll.py -- <runner.glb> <out.glb>.
The output keeps existing clips and skin weights; all roll keys are authored
from our own crouch, not from another game's animation or video.
"""
import bpy,sys,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Quaternion,Matrix
src,dest=map(Path,sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3])
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(src))
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)]
for o in bpy.context.scene.objects:
 if o.type=='MESH' and o not in meshes:o.hide_render=True
actions={a.name.split('_CharacterArmature')[0]:a for a in bpy.data.actions}
for t in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(t)
scene=bpy.context.scene
rig.animation_data.action=actions['slide']
base=[]
for tick in range(39):
 source_frame=tick*24/60
 scene.frame_set(int(source_frame),subframe=source_frame%1)
 bpy.context.view_layer.update()
 base.append({p.name:p.matrix_basis.copy() for p in rig.pose.bones})
rig.animation_data.action=None
def smooth(t): return max(0,min(1,t))**2*(3-2*max(0,min(1,t)))
def angle(name,degrees):
 p=rig.pose.bones[name];local=p.bone.matrix_local.to_quaternion().inverted()@Vector((1,0,0))
 p.rotation_mode='QUATERNION';p.rotation_quaternion=p.rotation_quaternion@Quaternion(local,math.radians(degrees))
def loc(name,xyz):
 p=rig.pose.bones[name];p.location+=p.bone.matrix_local.to_3x3().inverted()@Vector(xyz)
def vertices():
 bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();out=[]
 for o in meshes:
  ev=o.evaluated_get(dg);m=ev.to_mesh();out.extend(ev.matrix_world@v.co for v in m.vertices);ev.to_mesh_clear()
 return out
scene.render.fps=60
roll=bpy.data.actions.new('roll');rig.animation_data.action=roll
stats=[]
for tick in range(39):
 scene.frame_set(tick)
 for p in rig.pose.bones:
  p.matrix_basis=base[tick][p.name];p.rotation_mode='QUATERNION'
 tuck=smooth((tick-5)/4)*smooth((32-tick)/4)
 angle('Torso',25*tuck);angle('Neck',10*tuck);angle('Head',12*tuck)
 for side in ('L','R'):
  angle('UpperLeg.'+side,-45*tuck);angle('LowerLeg.'+side,45*tuck)
  angle('UpperArm.'+side,20*tuck);angle('LowerArm.'+side,-15*tuck)
  loc('Foot.'+side,(0,.02*tuck,.32*tuck))
 verts=vertices()
 lo=[min(v[i] for v in verts) for i in range(3)];hi=[max(v[i] for v in verts) for i in range(3)]
 center=Vector((0,(lo[1]+hi[1])/2,(lo[2]+hi[2])/2))
 turn=smooth((tick-9)/19)*math.tau
 rotation=Matrix.Rotation(turn,4,'X')
 turned=[rotation@(v-center) for v in verts]
 bottom=min(v.z for v in turned);top=max(v.z for v in turned)
 # Slight, bounded squash during the tucked segment keeps feet/head inside
 # the original low collision envelope. Ground support is measured, not guessed.
 factor=min(1.0,1.085/max(.01,top-bottom)) if 5<=tick<=32 else 1.0
 if tick>=5 and tick<=32:
  transform=Matrix.Translation(Vector((0,center.y,-bottom*factor)))@rotation@Matrix.Scale(factor,4)@Matrix.Translation(-center)
  rig.pose.bones['Root'].matrix=transform@rig.pose.bones['Root'].matrix
  bpy.context.view_layer.update()
 z=[v.z for v in vertices()]
 stats.append({'tick':tick,'min':min(z),'max':max(z),'scale':factor,'angle':turn})
 for p in rig.pose.bones:
  p.keyframe_insert('location',frame=tick,group=p.name)
  p.keyframe_insert('rotation_quaternion',frame=tick,group=p.name)
  p.keyframe_insert('scale',frame=tick,group=p.name)
for fc in roll.fcurves:
 for k in fc.keyframe_points:k.interpolation='LINEAR'
# Preserve original authored durations after 24fps glTF import.
for name,a in actions.items():
 a.name=name
 for fc in a.fcurves:
  for k in fc.keyframe_points:
   k.co.x*=2.5;k.handle_left.x*=2.5;k.handle_right.x*=2.5
rig.animation_data.action=None
for name,a in list(actions.items())+[('roll',roll)]:
 tr=rig.animation_data.nla_tracks.new();tr.name=name
 strip=tr.strips.new(name,0,a);strip.blend_type='REPLACE';strip.extrapolation='NOTHING';tr.mute=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_yup=True,export_materials='EXPORT')
print('ROLL_RESULT',json.dumps({'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'output_sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'bones':len(rig.data.bones),'triangles':sum(sum(max(0,len(p.vertices)-2) for p in o.data.polygons) for o in meshes),'low_frames':stats[5:33],'clips':list(actions)+['roll']}))
