import bpy,sys,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Quaternion,Matrix
import bmesh
import numpy as np
args=sys.argv[sys.argv.index('--')+1:]
role,old_file,out_file,source_dir=args
p=Path(source_dir)
assets=p/'assets';maps=p/'maps/atlases'
if "bl_ext.user_default.mpfb" not in bpy.context.preferences.addons:
 bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=old_file)
old=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
old_objs=list(bpy.context.scene.objects)
actions={a.name.split('_HumanRig')[0]:a for a in bpy.data.actions}
for t in list(old.animation_data.nla_tracks):old.animation_data.nla_tracks.remove(t)
old.animation_data.use_nla=False;old.animation_data.action=None
for o in old_objs:
 if o.type=='MESH':o.hide_render=True;o.hide_set(True)
macro=TargetService.get_default_macro_info_dict()
spec={
 'aarav':(1.,.56,.54,.50,.59,.72,'male_casualsuit06','shoes05','short02','eyebrow001'),
 'meera':(0.,.48,.29,.42,.45,.64,'female_casualsuit01','shoes05','bob01','eyebrow002'),
 'anaya':(0.,.58,.44,.49,.58,.67,'female_sportsuit01','shoes05','ponytail01','eyebrow001'),
 'kabir':(1.,.48,.79,.54,.69,.65,'male_casualsuit02','shoes02','afro01','eyebrow003'),
 'kavya':(0.,.55,.36,.54,.67,.70,'female_elegantsuit01','shoes05','braid01','eyebrow003'),
}
gender,age,muscle,weight,proportions,height,cloth,shoes,hair,brow=spec[role]
macro.update(gender=gender,age=age,muscle=muscle,weight=weight,proportions=proportions,height=height)
macro['race']={'asian':.58,'caucasian':.16,'african':.26} if role not in ('kabir','kavya') else ({'asian':.54,'caucasian':.12,'african':.34} if role=='kabir' else {'asian':.68,'caucasian':.12,'african':.20})
body=HumanService.create_human(macro_detail_dict=macro,scale=.1)
rig=HumanService.add_builtin_rig(body,'game_engine')
rig.name='HumanRig'
items=[(body,'skin')]
garments=[(f'clothes/{cloth}','Clothes','cloth')]
if role=='kavya':
 garments=[('clothes/female_elegantsuit01','Clothes','cloth_top'),('clothes/female_sportsuit01','Clothes','cloth_bottom')]
for folder,kind,slot in garments+[('clothes/'+shoes,'Clothes','shoes'),('hair/'+hair,'Hair','hair'),('eyebrows/'+brow,'Eyebrows','eyebrow'),('eyes/low-poly','Eyes','eyes')]:
 f=next((assets/folder).glob('*.mhclo'))
 obj=HumanService.add_mhclo_asset(str(f),body,asset_type=kind,subdiv_levels=0,material_type='GAMEENGINE')
 items.append((obj,slot))
# Ensure body shapes baked, helper and hidden-under-clothes vertex masks applied.
def active(obj):
 bpy.ops.object.select_all(action='DESELECT');obj.hide_set(False);obj.select_set(True);bpy.context.view_layer.objects.active=obj
for obj,slot in items:
 active(obj)
 if obj.data.shape_keys:
  bpy.ops.object.shape_key_remove(all=True,apply_mix=True)
 for mod in list(obj.modifiers):
  # Kavya uses the elegant blouse, not the sports crop top. Keep the blouse
  # delete mask but discard the unused crop-top mask: it would incorrectly
  # hide the exposed V-neck surface when garments are combined.
  if role=='kavya' and slot=='skin' and mod.name=='Delete.female_sportsuit01':
   obj.modifiers.remove(mod);continue
  if mod.type in {'MASK','WELD'}:
   bpy.ops.object.modifier_apply(modifier=mod.name)
 if slot in ('cloth_top','cloth_bottom'):
  # Combine only the actual fitted blouse and leggings islands. These are
  # distinct connected source components, not newly invented / traced mesh.
  bm=bmesh.new();bm.from_mesh(obj.data)
  unvisited=set(bm.verts);components=[]
  while unvisited:
   q=[unvisited.pop()];group=set(q)
   while q:
    v=q.pop()
    for edge in v.link_edges:
     n=edge.other_vert(v)
     if n in unvisited:unvisited.remove(n);group.add(n);q.append(n)
   components.append(group)
  choose=(max if slot=='cloth_top' else min)(components,key=lambda vs:sum((obj.matrix_world@v.co).z for v in vs)/len(vs))
  remove=[v for group in components if group is not choose for v in group]
  bmesh.ops.delete(bm,geom=remove,context='VERTS')
  bm.to_mesh(obj.data);bm.free();obj.data.update()
  print('GARMENT_COMPONENT',role,slot,len(components),len(obj.data.vertices))
 if role=='kabir' and slot=='cloth':
  # Tailor the licensed lower garment into tapered jogger silhouette;
  # only below the knee, preserve the original knee and hip fit and UVs.
  for vertex in obj.data.vertices:
   c=obj.matrix_world@vertex.co
   side='l' if c.x>0 else 'r'
   knee=rig.data.bones['calf_'+side].head_local
   ankle=rig.data.bones['foot_'+side].head_local
   if ankle.z-.02<=c.z<knee.z:
    t=max(0,min(1,(knee.z-c.z)/max(.01,knee.z-ankle.z)))
    center=knee.lerp(ankle,t)
    scale=1.0-.18*t
    c.x=center.x+(c.x-center.x)*scale;c.y=center.y+(c.y-center.y)*scale
    vertex.co=obj.matrix_world.inverted()@c
 if slot=='skin':
  # After fitting, remove conservative covered remnants. The actual authored
  # clothes masks alone leave hidden lower-leg polygons which can show
  # through during aggressive LOD simplification. Preserve intended bare
  # face/neck, short-sleeve arms and the visible waistband/midriff only.
  bm=bmesh.new();bm.from_mesh(obj.data)
  neck=rig.data.bones['neck_01'].head_local.z
  pelvis=rig.data.bones['pelvis'].head_local.z
  chest=rig.data.bones['spine_03'].head_local.z
  limbs=[]
  for side in ('l','r'):
   shoulder=rig.data.bones['upperarm_'+side].head_local
   elbow=rig.data.bones['lowerarm_'+side].head_local
   wrist=rig.data.bones['hand_'+side].head_local
   limbs.append((shoulder,elbow,wrist))
  def close_segment(point,a,b,minimum,maximum,radius):
   d=b-a;u=(point-a).dot(d)/d.length_squared
   return minimum<=u<=maximum and (point-(a+d*u)).length<radius
  discard=[]
  for face in bm.faces:
   c=obj.matrix_world@face.calc_center_median()
   keep=c.z>=neck-.14 and abs(c.x)<.20
   if role=='kavya':keep=keep or (c.z>=neck-.26 and abs(c.x)<.13)
   for shoulder,elbow,wrist in limbs:
    if role in ('kabir','kavya'):
     direction=(wrist-elbow).normalized()
     keep=keep or ((c-wrist).dot(direction)>=-.035 and (c-wrist).length<.23)
    else:
     keep=keep or close_segment(c,shoulder,elbow,.27,1.22,.16) or close_segment(c,elbow,wrist,-.1,1.12,.15) or (c-wrist).length<.19
   if role=='anaya':
    keep=keep or (pelvis-.04<c.z<chest+.09 and abs(c.x)<.24)
   elif role=='meera':
    keep=keep or (pelvis-.035<c.z<pelvis+.075 and abs(c.x)<.22)
   if not keep:discard.append(face)
  bmesh.ops.delete(bm,geom=discard,context='FACES')
  loose=[v for v in bm.verts if not v.link_faces]
  if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
  bm.to_mesh(obj.data);bm.free();obj.data.update()
 if slot=='shoes':
  # System shoes05 includes a tall sock extending under trousers. Trim the
  # hidden upper sock (keep the shoe and a short ankle cuff) so low-LOD
  # pants cannot expose footwear through the calf during stride.
  bm=bmesh.new();bm.from_mesh(obj.data)
  ankle=max(rig.data.bones['foot_l'].head_local.z,rig.data.bones['foot_r'].head_local.z)
  discard=[f for f in bm.faces if (obj.matrix_world@f.calc_center_median()).z>ankle+.045]
  bmesh.ops.delete(bm,geom=discard,context='FACES')
  loose=[v for v in bm.verts if not v.link_faces]
  if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
  bm.to_mesh(obj.data);bm.free();obj.data.update()
 # Respect the system asset's authored delete_verts mask: bare forearms,
 # exposed neck and any exposed midriff belong to the outfit silhouette.
 # Simplify visible surfaces by per-part budget, preserving UVs and weights.
 target={'skin':2900 if role=='kavya' else 3000,'cloth':2400,'cloth_top':1550,'cloth_bottom':950,'shoes':1100,'hair':1050,'eyebrow':192,'eyes':172}[slot]
 triangles=sum(max(0,len(x.vertices)-2) for x in obj.data.polygons)
 if triangles>target:
  dec=obj.modifiers.new('story_roster_mobile_surface','DECIMATE')
  dec.ratio=target/triangles
  dec.use_collapse_triangulate=True
  bpy.ops.object.modifier_move_up(modifier=dec.name)
  bpy.ops.object.modifier_apply(modifier=dec.name)
 for poly in obj.data.polygons:poly.use_smooth=True
 print('VISIBLE_MESH',obj.name,slot,len(obj.data.vertices),sum(max(0,len(x.vertices)-2) for x in obj.data.polygons))
# Make a real atlas UV for each part. Shared role atlas; 3 actual surfaces.
regions=json.loads((maps/'regions.json').read_text())
def mat(label,alpha=False,normal_strength=.5):
 m=bpy.data.materials.new(label);m.use_nodes=True
 n=m.node_tree.nodes;n.clear();l=m.node_tree.links
 output=n.new('ShaderNodeOutputMaterial');bs=n.new('ShaderNodeBsdfPrincipled');l.new(bs.outputs['BSDF'],output.inputs['Surface'])
 bs.inputs['Metallic'].default_value=0;bs.inputs['Roughness'].default_value=.7
 tex=n.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(maps/f'{role}_base.png'),check_existing=True);tex.extension='EXTEND'
 l.new(tex.outputs['Color'],bs.inputs['Base Color'])
 if alpha:
  l.new(tex.outputs['Alpha'],bs.inputs['Alpha'])
  try:m.surface_render_method='DITHERED'
  except:pass
  # Godot overrides alpha scissor; export material placeholder.
 orm=n.new('ShaderNodeTexImage');orm.image=bpy.data.images.load(str(maps/f'{role}_orm.png'),check_existing=True);orm.image.colorspace_settings.name='Non-Color';orm.extension='EXTEND'
 sep=n.new('ShaderNodeSeparateColor');l.new(orm.outputs['Color'],sep.inputs['Color']);l.new(sep.outputs['Green'],bs.inputs['Roughness']);l.new(sep.outputs['Blue'],bs.inputs['Metallic'])
 normal=n.new('ShaderNodeTexImage');normal.image=bpy.data.images.load(str(maps/f'{role}_normal.png'),check_existing=True);normal.image.colorspace_settings.name='Non-Color';normal.extension='EXTEND'
 nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=normal_strength;l.new(normal.outputs['Color'],nm.inputs['Color']);l.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m
mats={'skin':mat('ActorSkin',False,.30),'cloth':mat('ActorCloth',False,.55),'hair':mat('ActorHair',True,.32)}
for obj,slot in items:
 x,y,cell=regions[slot];pad=12.;size=2048.
 uv=obj.data.uv_layers.active
 if uv is None:raise RuntimeError('missing uv '+obj.name)
 # Preserve atlas-relative orientation and pad.
 valid_by_vert={}
 for i,loop in enumerate(uv.data):
  u,v=loop.uv
  if math.isfinite(u) and math.isfinite(v):
   valid_by_vert[obj.data.loops[i].vertex_index]=(u,v)
 bad=0
 for i,loop in enumerate(uv.data):
  u,v=loop.uv
  if not math.isfinite(u) or not math.isfinite(v):
   bad+=1;u,v=valid_by_vert.get(obj.data.loops[i].vertex_index,(.5,.5))
  u=max(0,min(1,u));v=max(0,min(1,v))
  loop.uv=((x+pad+u*(cell-2*pad))/size,(size-y-cell+pad+v*(cell-2*pad))/size)
 print('UV_REPAIR',obj.name,bad)
 # Mild baked environmental vertex AO per actual skin/outfit material UV.
 col=obj.data.color_attributes.new(name='COLOR_0',type='BYTE_COLOR',domain='CORNER')
 uv=obj.data.uv_layers.active
 img=bpy.data.images.get(f'{role}_orm.png')
 a=np.zeros(2048*2048*4,dtype=np.float32);img.pixels.foreach_get(a);a=a.reshape((2048,2048,4))
 for i,loop in enumerate(uv.data):
  u,v=loop.uv
  ao=float(a[min(2047,max(0,int(v*2048))),min(2047,max(0,int(u*2048))),0])
  shade=.86+.14*ao
  col.data[i].color=(shade,shade,shade,1)
 obj.data.color_attributes.active_color=col
 obj.data.materials.clear()
 obj.data.materials.append(mats['hair' if slot in ('hair','eyebrow') else 'cloth' if slot.startswith('cloth') else 'skin'])
 for poly in obj.data.polygons:poly.material_index=0
 # collapse weights to 4 normalized influences; keep only deform vertex groups.
 bone_names={b.name for b in rig.data.bones}
 for v in obj.data.vertices:
  ranked=sorted([(g.weight,g.group) for g in v.groups if obj.vertex_groups[g.group].name in bone_names and g.weight>0.0001],reverse=True)
  chosen=ranked[:4];weight=sum(w for w,i in chosen)
  for g in list(v.groups):obj.vertex_groups[g.group].remove([v.index])
  if weight<1e-6: raise RuntimeError(f'unweighted vertex {obj.name}/{v.index}')
  for w,i in chosen:obj.vertex_groups[i].add([v.index],w/weight,'REPLACE')
# Rename essential bones to the existing game API.
mapping={'Root':'Root','pelvis':'Body','spine_01':'Abdomen','spine_02':'Torso','spine_03':'Chest','neck_01':'Neck','head':'Head'}
for dst,src in [('clavicle','Shoulder'),('upperarm','UpperArm'),('lowerarm','LowerArm'),('hand','Wrist'),('thigh','UpperLeg'),('calf','LowerLeg'),('foot','Foot'),('ball','Toe')]:
 for s in ('l','r'):mapping[f'{dst}_{s}']=f'{src}.{s.upper()}'
for finger in ('index','middle','ring','pinky','thumb'):
 for side in ('l','r'):
  for k in range(1,4):mapping[f'{finger}_0{k}_{side}']=f'{finger.capitalize()}{k}.{side.upper()}'
for name,new in mapping.items():
 if name in rig.data.bones:rig.data.bones[name].name=new
# Actual shoes' sole local markers, attached to ankle; hair tips optional.
active(rig)
bpy.ops.object.mode_set(mode='EDIT')
for side in ('L','R'):
 f=rig.data.edit_bones[f'Foot.{side}']
 b=rig.data.edit_bones.new(f'Sole.{side}')
 b.head=Vector((f.head.x,f.head.y-.065,0));b.tail=b.head+Vector((0,0,.05));b.parent=f;b.use_deform=False
# Add hair drag bone, assigned only to top half of fringe.
h=rig.data.edit_bones['Head'];b=rig.data.edit_bones.new('HairTip')
b.head=h.head+Vector((0,0,.15));b.tail=b.head+Vector((0,0,.05));b.parent=h;b.use_deform=True
bpy.ops.object.mode_set(mode='OBJECT')
for obj,slot in items:
 if slot=='hair':
  g=obj.vertex_groups.new(name='HairTip')
  hgroup=obj.vertex_groups.get('Head')
  for v in obj.data.vertices:
   # Modest drag weight on upper textured fringe. Head retains primary support.
   z=(obj.matrix_world@v.co).z
   amt=.17*min(1,max(0,(z-1.56)/.25))
   if amt<.001:continue
   if hgroup:
    try:weight=hgroup.weight(v.index)
    except RuntimeError:continue
    if weight>amt:
     hgroup.add([v.index],weight-amt,'REPLACE');g.add([v.index],amt,'REPLACE')
for obj,slot in items:
 valid={b.name for b in rig.data.bones}
 for v in obj.data.vertices:
  rank=sorted([(g.weight,g.group) for g in v.groups if obj.vertex_groups[g.group].name in valid and g.weight>0.0001],reverse=True)[:4]
  weight=sum(w for w,i in rank)
  if weight<1e-6:raise RuntimeError('unweighted final vertex')
  for g in list(v.groups):obj.vertex_groups[g.group].remove([v.index])
  for w,i in rank:obj.vertex_groups[i].add([v.index],w/weight,'REPLACE')
# Canonical mobile runner motion is retargeted by world-space segment directions and
# rest-frame orientation, rather than directly transferring local Euler angles.
source_names={b.name for b in old.data.bones}
source_map={b.name:b.name for b in rig.data.bones if b.name in source_names}
source_map['Body']='Body'
source_map['Abdomen']='Abdomen';source_map['Torso']='Torso';source_map['Chest']='Chest'
rests={b.name:b.matrix_local.to_quaternion().normalized() for b in rig.data.bones}
src_rest={b.name:b.matrix_local.to_quaternion().normalized() for b in old.data.bones}
offsets={}
for n,src in source_map.items():
 if src not in src_rest:continue
 targetq=rests[n];sourceq=src_rest[src]
 if n in ('Root','Body','Abdomen','Torso','Chest','Head','Neck') or n.startswith('Shoulder'):
  align=Quaternion((0,0,1),0)
 else:
  align=(targetq@Vector((0,1,0))).rotation_difference(sourceq@Vector((0,1,0)))
 offsets[n]=sourceq.inverted()@align@targetq
rig.animation_data_create();rig.animation_data.use_nla=False
old.animation_data.action=None
scene=bpy.context.scene;source_fps=scene.render.fps;scene.render.fps=60
# Anatomically coherent sagittal gait: in-place authored curves, clear
# contralateral arms, modest abduction, and a continuous cyclic hip.
def direction_rotation(n,direction):
 rest=rests[n]
 axis=(rest@Vector((0,1,0))).normalized()
 return axis.rotation_difference(direction.normalized())@rest
def gait_rotations(clip,phase):
 gait={}
 run=clip=='run'
 idle=clip=='idle'
 phi=phase*math.tau
 stride=0 if idle else (39 if run else 23)
 swing=0 if idle else (29 if run else 17)
 pitch=math.radians(0 if idle else (7 if run else 3))
 for n,weight in [('Body',.3),('Abdomen',.45),('Torso',.8),('Chest',1.0)]:
  rest=rests[n]
  twist=math.radians((3.5 if run else 2.0)*math.sin(phi)*(-1 if n in ('Torso','Chest') else 1))
  if idle:twist=0
  gait[n]=Quaternion((0,0,1),twist)@Quaternion((1,0,0),pitch*weight)@rest
 for side,shift,m in [('L',0,1),('R',math.pi,-1)]:
  ph=phi+shift
  thigh=math.radians(stride*math.sin(ph))
  # Swing leg bends strongly during forward recovery, stance leg relatively straight.
  flex=math.radians(8 if idle else (16+62*max(0,math.cos(ph)) if run else 10+29*max(0,math.cos(ph))))
  shin=thigh-flex
  arm=math.radians(-swing*math.sin(ph))
  elbow=math.radians(18 if idle else (76 if run else 31))+math.radians(8)*math.cos(ph)*(0 if idle else 1)
  for n,vec in [(f'UpperLeg.{side}',Vector((m*.05,-math.sin(thigh),-math.cos(thigh)))),
                (f'LowerLeg.{side}',Vector((m*.035,-math.sin(shin),-math.cos(shin)))),
                (f'UpperArm.{side}',Vector((m*(.12 if run else .08),-math.sin(arm),-math.cos(arm)))),
                (f'LowerArm.{side}',Vector((m*.075,-math.sin(arm+elbow),-math.cos(arm+elbow))))]:
   gait[n]=direction_rotation(n,vec)
  if role in ('kabir','kavya'):
   # Preserve the fitted hand-to-forearm rest relation during locomotion.
   # Avoid copying an older flexed wrist onto a distinct proportion rig.
   # The action/finger tracks and actual story socket remain untouched.
   fore=f'LowerArm.{side}';hand=f'Wrist.{side}'
   gait[hand]=(gait[fore]@rests[fore].inverted()@rests[hand]).normalized()
  for n in (f'Foot.{side}',f'Toe.{side}'):
   # Mild pitch into toe-off, flatter during stance.
   angle=math.radians(0 if idle else ((-13*math.cos(ph)) if run else -8*math.cos(ph)))
   gait[n]=Quaternion((1,0,0),angle)@rests[n]
 return gait
new_actions=[]
# Source GLB actions import at original 24 FPS. Bake fixed 60 FPS.
for clip in ('idle','run','walk','jump','slide','roll','stumble'):
 if clip not in actions:continue
 act=actions[clip]
 old.animation_data.action=act
 first,last=act.frame_range[:]
 frames=max(2,round((last-first)*60/source_fps))
 a=bpy.data.actions.new(clip);rig.animation_data.action=a
 prev={}
 for i in range(frames+1):
  sf=first+(last-first)*i/frames
  scene.frame_set(int(sf),subframe=sf-int(sf))
  bpy.context.view_layer.update()
  desired={}
  authored=gait_rotations(clip,i/frames) if clip in ('idle','run','walk') else {}
  for pb in rig.pose.bones:
   n=pb.name;pb.rotation_mode='QUATERNION';pb.location=Vector((0,0,0));pb.scale=Vector((1,1,1))
   parent=pb.parent
   inherited=desired[parent.name]@rests[parent.name].inverted()@rests[n] if parent else rests[n]
   if n in authored:
    world=authored[n].normalized();local=(inherited.inverted()@world).normalized()
   elif n in offsets:
    src=source_map[n]
    qp=old.pose.bones[src].matrix.to_quaternion().normalized()
    world=(qp@offsets[n]).normalized()
    local=(inherited.inverted()@world).normalized()
   else:world=inherited;local=Quaternion((0,0,1),0)
   if n in prev and local.dot(prev[n])<0:local.negate()
   pb.rotation_quaternion=local;prev[n]=local.copy();desired[n]=world
   if clip not in ('idle','run','walk') and n in ('Root','Body') and n in source_map:
    src=source_map[n]
    pos=old.pose.bones[src].location
    pb.location=rests[n].inverted()@(src_rest[src]@pos)*.94
   elif n=='Body' and clip in ('run','walk'):
    pb.location=rests[n].inverted()@Vector((0,0,.025*(1-math.cos(math.tau*2*i/frames))))
  bpy.context.view_layer.update()
  # Grounded loops: pin minimum actual sole marker to the virtual model sole.
  # Roll/jump maintain their authored physics timing and root rotation.
  if clip in ('idle','run','walk','slide'):
   bottoms=[rig.pose.bones[s].head.z for s in ('Sole.L','Sole.R')]
   root=rig.pose.bones['Root']
   delta=max(-.16,min(.16,-min(bottoms)))
   root.location+=rests['Root'].inverted()@Vector((0,0,delta))
  for pb in rig.pose.bones:
   pb.keyframe_insert('rotation_quaternion',frame=i,group=pb.name)
   if pb.name in ('Root','Body'):pb.keyframe_insert('location',frame=i,group=pb.name)
 new_actions.append((clip,a))
 print('RETARGET',clip,frames)
rig.animation_data.action=None
for clip,a in new_actions:
 t=rig.animation_data.nla_tracks.new();t.name=clip
 st=t.strips.new(clip,0,a);st.blend_type='REPLACE';st.extrapolation='NOTHING';t.mute=True
rig.animation_data.use_nla=True
# Delete old visual authoring assets (only motion source), not part of output.
for obj in old_objs:
 if obj.name in bpy.data.objects:bpy.data.objects.remove(obj,do_unlink=True)
# Select exactly final rig + final meshes. GLB material identities preserved,
# textures explicitly assigned at game startup from separate shared atlases.
active(rig)
for obj,slot in items:obj.hide_set(False);obj.select_set(True)
rig.data.pose_position='POSE'
bpy.context.scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(Path(out_file).with_suffix('.blend')))
bpy.ops.export_scene.gltf(filepath=out_file,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_yup=True,export_materials='EXPORT',export_image_format='NONE',export_tangents=True,export_def_bones=False,export_vertex_color='ACTIVE')
print('ACTOR_RESULT',json.dumps(dict(role=role,bones=len(rig.data.bones),triangles=sum(sum(max(0,len(x.vertices)-2) for x in obj.data.polygons) for obj,slot in items),sha256=hashlib.sha256(Path(out_file).read_bytes()).hexdigest(),clips=[k for k,a in new_actions])))
