"""Actual authored runner mobile variants. Open existing exact source runner.blend
with Blender 4.3+ and the pinned MPFB extension installed before running.
Arguments after --: variant source_assets texture_output glb_output.
Only the garment and LOD mesh data change; reuse the existing rig/NLA."""
import bpy,sys,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Quaternion
import numpy as np

variant,source_assets,textures,output=sys.argv[sys.argv.index('--')+1:]
assets=Path(source_assets);textures=Path(textures);out=Path(output)
variants={'tc':None,'classic':None,'metro':'male_casualsuit01','monsoon':'male_casualsuit02','sunset':'male_casualsuit03'}
assert variant in variants
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
original_meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
assert len(rig.data.bones)==56
rig.data.pose_position='REST'
def active(o):
    bpy.ops.object.select_all(action='DESELECT');o.hide_set(False);o.select_set(True);bpy.context.view_layer.objects.active=o

def tri(o):
    return sum(len(p.vertices)-2 for p in o.data.polygons)

def group_map():
    m={'Root':'Root','pelvis':'Body','spine_01':'Abdomen','spine_02':'Torso','spine_03':'Chest','neck_01':'Neck','head':'Head'}
    for dst,src in [('clavicle','Shoulder'),('upperarm','UpperArm'),('lowerarm','LowerArm'),('hand','Wrist'),('thigh','UpperLeg'),('calf','LowerLeg'),('foot','Foot'),('ball','Toe')]:
        for s in ('l','r'):m[f'{dst}_{s}']=f'{src}.{s.upper()}'
    for finger in ('index','middle','ring','pinky','thumb'):
        for side in ('l','r'):
            for k in range(1,4):m[f'{finger}_0{k}_{side}']=f'{finger.capitalize()}{k}.{side.upper()}'
    return m

if variants[variant]:
    if 'bl_ext.user_default.mpfb' not in bpy.context.preferences.addons:
        bpy.ops.preferences.addon_enable(module='bl_ext.user_default.mpfb')
    from bl_ext.user_default.mpfb.services.humanservice import HumanService
    from bl_ext.user_default.mpfb.services.targetservice import TargetService
    macro=TargetService.get_default_macro_info_dict()
    macro.update(gender=1.,age=.43,muscle=.38,weight=.43,proportions=.55,height=.63)
    macro['race']={'asian':.55,'caucasian':.2,'african':.25}
    body=HumanService.create_human(macro_detail_dict=macro,scale=.1)
    tmp_rig=HumanService.add_builtin_rig(body,'game_engine')
    tmp_rig.data.pose_position='REST'
    m=group_map()
    # Exact bind pose equality: new garment template must use the same humanoid
    # proportions and orientation as the original game rig.
    for bone in tmp_rig.data.bones:
        expected=rig.data.bones.get(m.get(bone.name,bone.name))
        if expected is None or max(abs(a-b) for row_a,row_b in zip(bone.matrix_local,expected.matrix_local) for a,b in zip(row_a,row_b))>1e-4:
            raise RuntimeError('Bind mismatch '+bone.name)
    model=variants[variant]
    cloth=HumanService.add_mhclo_asset(str(assets/'clothes'/model/(model+'.mhclo')),body,asset_type='Clothes',subdiv_levels=0,material_type='GAMEENGINE')
    active(cloth)
    if cloth.data.shape_keys:
        bpy.ops.object.shape_key_remove(all=True,apply_mix=True)
    for mod in list(cloth.modifiers):
        if mod.type in {'MASK','WELD'}:bpy.ops.object.modifier_apply(modifier=mod.name)
    for g in cloth.vertex_groups:
        if g.name in m:g.name=m[g.name]
    world=cloth.matrix_world.copy();cloth.parent=rig;cloth.matrix_world=world
    for mod in cloth.modifiers:
        if mod.type=='ARMATURE':mod.object=rig
    # Preserve the source cloth UV; full 1024² texture maps for this garment.
    orig_cloth=next(o for o in original_meshes if 'casualsuit05' in o.name)
    original_meshes.remove(orig_cloth);bpy.data.objects.remove(orig_cloth,do_unlink=True)
    for o in (body,tmp_rig):
        bpy.data.objects.remove(o,do_unlink=True)
    cloth.data.materials.clear()
    mat=bpy.data.materials.new('ActorCloth_'+variant);mat.use_nodes=True
    nodes=mat.node_tree.nodes;nodes.clear();links=mat.node_tree.links
    output_node=nodes.new('ShaderNodeOutputMaterial')
    shader=nodes.new('ShaderNodeBsdfPrincipled');links.new(shader.outputs['BSDF'],output_node.inputs['Surface'])
    def tex(kind):
        t=nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(textures/f'skin_{variant}_{kind}.webp'),check_existing=False)
        if kind!='base':t.image.colorspace_settings.name='Non-Color'
        return t
    links.new(tex('base').outputs['Color'],shader.inputs['Base Color'])
    orm=tex('orm')
    sep=nodes.new('ShaderNodeSeparateColor');links.new(orm.outputs['Color'],sep.inputs['Color'])
    links.new(sep.outputs['Green'],shader.inputs['Roughness']);links.new(sep.outputs['Blue'],shader.inputs['Metallic'])
    norm=nodes.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.55
    links.new(tex('normal').outputs['Color'],norm.inputs['Color']);links.new(norm.outputs['Normal'],shader.inputs['Normal'])
    cloth.data.materials.append(mat)
    for poly in cloth.data.polygons:poly.material_index=0
    col=cloth.data.color_attributes.new(name='COLOR_0',type='BYTE_COLOR',domain='CORNER')
    uv=cloth.data.uv_layers.active
    assert uv is not None
    ao=np.zeros(1024*1024*4,dtype=np.float32);orm.image.pixels.foreach_get(ao);ao=ao.reshape((1024,1024,4))
    for i,loop in enumerate(uv.data):
        u,v=loop.uv
        if not math.isfinite(u) or not math.isfinite(v): raise RuntimeError('Bad garment uv')
        shade=.86+.14*float(ao[min(1023,max(0,int(v*1024))),min(1023,max(0,int(u*1024))),0])
        col.data[i].color=(shade,shade,shade,1)
    cloth.data.color_attributes.active_color=col
    original_meshes.append(cloth)

# Per-part budget, not blind uniform simplification: eyebrow and eye meshes
# retain exact source topology. Hair cards preserve alpha-tested silhouette.
targets={'skin':4000,'cloth':4200,'shoes':1800,'hair':1500,'eyebrow':192,'eyes':172} if variant=='tc' else {'skin':2650,'cloth':2580,'shoes':1200,'hair':1050,'eyebrow':192,'eyes':172}
def part(o):
    n=o.name.lower()
    if 'casualsuit' in n or 'elegantsuit' in n:return 'cloth'
    if 'shoe' in n:return 'shoes'
    if 'eyebrow' in n:return 'eyebrow'
    if 'short04' in n or 'short01' in n:return 'hair'
    if 'low-poly' in n:return 'eyes'
    return 'skin'
stats={}
bones={b.name for b in rig.data.bones}
for o in original_meshes:
    active(o)
    category=part(o);before=tri(o);target=targets[category]
    if before>target:
        dec=o.modifiers.new('OfflineGameplayLOD','DECIMATE')
        dec.ratio=min(1.0,target/before);dec.use_collapse_triangulate=True
        bpy.ops.object.modifier_move_up(modifier=dec.name)
        bpy.ops.object.modifier_apply(modifier=dec.name)
    for v in o.data.vertices:
        top=sorted(((g.weight,g.group) for g in v.groups if o.vertex_groups[g.group].name in bones and g.weight>.0001),reverse=True)[:4]
        total=sum(g[0] for g in top)
        if total<1e-7:raise RuntimeError('Unweighted vertex '+o.name)
        for g in list(v.groups):o.vertex_groups[g.group].remove([v.index])
        for w,i in top:o.vertex_groups[i].add([v.index],w/total,'REPLACE')
    if not o.data.uv_layers or not o.data.color_attributes.active_color:
        raise RuntimeError('Missing UV/color after simplification')
    for face in o.data.polygons:face.use_smooth=True
    stats[category]={'before':before,'after':tri(o)}
    print('SKIN_PART',variant,category,before,tri(o))

# Author short in-place stumble on the exact existing armature. Other six
# motion actions/NLA are retained verbatim from source blend.
rig.data.pose_position='POSE';scene=bpy.context.scene;scene.render.fps=60
ad=rig.animation_data
if variant!='tc':
    ad.use_nla=False;ad.action=bpy.data.actions.get('idle')
    scene.frame_set(0);bpy.context.view_layer.update()
    base={b.name:(b.rotation_quaternion.copy(),b.location.copy()) for b in rig.pose.bones}
    rest={b.name:b.matrix_local.to_quaternion().normalized() for b in rig.data.bones}
    ad.action=bpy.data.actions.new('stumble')
    # Forward dip + opposite arm flare, followed by recovery. Root displacement
    # stays at authored idle origin; gameplay collision remains independent.
    curves={'Body':(17,(1,0,0)),'Abdomen':(8,(1,0,0)),'Torso':(10,(1,0,0)),'Chest':(8,(1,0,0)),
            'UpperArm.L':(24,(0,1,0)),'UpperArm.R':(-24,(0,1,0)),
            'LowerArm.L':(20,(1,0,0)),'LowerArm.R':(20,(1,0,0)),
            'UpperLeg.L':(-12,(1,0,0)),'UpperLeg.R':(12,(1,0,0)),
            'LowerLeg.L':(17,(1,0,0)),'LowerLeg.R':(9,(1,0,0)) }
    for frame,amount in [(0,0.),(4,1.),(10,.63),(15,.28),(21,0.)]:
        scene.frame_set(frame)
        for pb in rig.pose.bones:
            n=pb.name;q,loc=base[n];pb.rotation_mode='QUATERNION';pb.location=loc
            delta=Quaternion()
            if n in curves:
                deg,axis=curves[n];delta=rest[n].inverted()@Quaternion(axis,math.radians(deg*amount))@rest[n]
            pb.rotation_quaternion=(q@delta).normalized()
            pb.keyframe_insert('rotation_quaternion',frame=frame,group=n)
            if n in ('Root','Body'):pb.keyframe_insert('location',frame=frame,group=n)
    stumble=ad.action;ad.action=None
    track=ad.nla_tracks.new();track.name='stumble'
    strip=track.strips.new('stumble',0,stumble);strip.blend_type='REPLACE';strip.extrapolation='NOTHING';track.mute=True
    ad.use_nla=True
active(rig)
for o in original_meshes:o.hide_set(False);o.select_set(True)
scene.frame_set(0)
out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out.with_suffix('.blend')))
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_yup=True,export_materials='EXPORT',export_image_format='NONE',export_tangents=True,export_def_bones=False,export_vertex_color='ACTIVE')
print('MOBILE_SKIN_RESULT',json.dumps({'id':variant,'parts':stats,'triangles':sum(tri(o) for o in original_meshes),'bones':len(rig.data.bones),'sha256':hashlib.sha256(out.read_bytes()).hexdigest()}))
