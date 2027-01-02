extends Node3D
## Original abstract narrative prop, no gameplay inventory or collectible.
## A single prewarmed phone changes narrative owner; no real-world technique.
const PHONE_MODEL=preload("res://assets/models/story_props/phone-cc0.glb")
const TRANSFER_SECONDS := 0.58
const RECOVERY_SECONDS := 0.85
enum Holder { OWNER, RUNNER }
var holder := Holder.OWNER
var transfer_count := 0
var _body: MeshInstance3D
var _screen: MeshInstance3D
var _sockets:Dictionary={}
var _visual:Node3D
var _timeline:AnimationPlayer


func configure() -> void:
	name = "StoryPhone"
	_visual=Node3D.new()
	_visual.name="PhoneMesh"
	add_child(_visual)
	_timeline=AnimationPlayer.new()
	_timeline.name="HolderTimeline"
	_timeline.callback_mode_method=AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	add_child(_timeline)
	var library:=AnimationLibrary.new()
	for row:Array in [["full",11.4,4.10],["short",2.4,0.48]]:
		var clip:=Animation.new()
		clip.length=float(row[1])
		var track:=clip.add_track(Animation.TYPE_METHOD)
		clip.track_set_path(track,NodePath("."))
		clip.track_insert_key(track,float(row[2]),{"method":&"transfer","args":[]})
		library.add_animation(StringName(row[0]),clip)
	_timeline.add_animation_library(&"",library)
	# Source asset is a horizontal CC0 handset; import once, keep its actual
	# bevel, side buttons and baked texture instead of two featureless boxes.
	var phone_source:=PHONE_MODEL.instantiate()
	var parts:=phone_source.find_children("*","MeshInstance3D",true,false)
	if phone_source is MeshInstance3D:parts.push_front(phone_source)
	assert(not parts.is_empty(),"CC0 smartphone must provide a mesh")
	var original:=parts[0] as MeshInstance3D
	_body=MeshInstance3D.new()
	_body.name="Handset"
	_body.mesh=original.mesh
	_body.rotation.x=PI*0.5
	_body.scale=Vector3.ONE*0.7368
	_body.position.z=-0.0054
	_body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(_body)
	phone_source.free()
	# Readable original glass UI, without a copyrighted app screenshot.
	_screen = _part("Screen",Vector3(0.064,0.143,0.001),Color("#416a92"))
	_screen.position.z = 0.0060
	var glass:=_screen.material_override as StandardMaterial3D
	glass.roughness=0.25
	glass.emission_enabled=true
	glass.emission=Color("#274e79")
	glass.emission_energy_multiplier=0.55
	for i in range(3):
		var line:=_part("ScreenLine%d"%i,Vector3(0.043-0.004*i,0.006,0.0008),Color("#b9dce7"))
		line.position=Vector3(0.0,0.035-float(i)*0.017,0.0069)
		var line_mat:=line.material_override as StandardMaterial3D
		line_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func _part(label:String,size:Vector3,color:Color)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=label
	var box:=BoxMesh.new()
	box.size=size
	part.mesh=box
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.48
	part.material_override=mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(part)
	return part

## Create once for every pooled character before the first playable frame.
func prewarm_rig(rig:Skeleton3D)->bool:
	if not is_instance_valid(rig):return false
	var key:=rig.get_instance_id()
	if _sockets.has(key):return true
	var wrist:=rig.find_bone("Wrist.R")
	if wrist<0:return false
	var attachment:=BoneAttachment3D.new()
	attachment.name="NarrativePhoneSocket"
	rig.add_child(attachment)
	attachment.bone_idx=wrist
	attachment.override_pose=false
	_sockets[key]=attachment
	return true

# Release a menu-evicted skeleton before freeing its socket. Reparent
# the persistent visible prop first, so it cannot be destroyed with a rig.
func release_rig(rig:Skeleton3D)->void:
	if not is_instance_valid(rig):return
	var key:=rig.get_instance_id()
	var attachment:=_sockets.get(key) as BoneAttachment3D
	if is_instance_valid(attachment) and is_instance_valid(_visual) and _visual.get_parent()==attachment:
		_visual.reparent(self,true)
	_sockets.erase(key)

func begin_timeline(full:bool)->void:
	_timeline.play(&"full" if full else &"short")
	_timeline.pause()
	_timeline.seek(0.0,true)

func advance_timeline(elapsed:float)->void:
	# Force deterministic evaluation from the sampled visual clock. Method track
	# runs at the authored editorial event, regardless of render frame rate.
	if not is_instance_valid(_timeline) or _timeline.assigned_animation.is_empty():return
	var delta:=maxf(0.0,elapsed-_timeline.current_animation_position)
	if delta>0.0:
		_timeline.advance(delta)

func reset() -> void:
	if is_instance_valid(_timeline):_timeline.stop()
	holder=Holder.OWNER
	transfer_count=0
	show()
	if is_instance_valid(_visual):_visual.show()

func visual_parent()->Node:
	return _visual.get_parent() if is_instance_valid(_visual) else null

func transfer() -> void:
	if holder==Holder.OWNER:
		holder=Holder.RUNNER
		transfer_count+=1

func recover() -> void:
	holder=Holder.OWNER

func update_pose(runner:Node3D,owner:Node3D,runner_rig:Skeleton3D,owner_rig:Skeleton3D) -> void:
	var actor:=runner if holder==Holder.RUNNER else owner
	var rig:=runner_rig if holder==Holder.RUNNER else owner_rig
	if not is_instance_valid(actor):
		hide()
		if is_instance_valid(_visual):_visual.hide()
		return
	var wrist: int=-1
	if is_instance_valid(rig):
		wrist=rig.find_bone("Wrist.R")
	if wrist>=0:
		var attachment:=_sockets.get(rig.get_instance_id()) as BoneAttachment3D
		if is_instance_valid(attachment) and _visual.get_parent()!=attachment:
			_visual.reparent(attachment,true)
		# Sync the stable prop to the current animated wrist, including fixed-tick
		# AnimationPlayer.seek calls made before Skeleton3D modifier callbacks.
		var pose:Transform3D=rig.global_transform*rig.get_bone_global_pose(wrist)
		# Derive the display prop's static presentation socket from this
		# rig's palm proportions, not the wrist joint centre. This is ordinary
		# isolated prop attachment; no transfer/interaction motion is authored.
		var middle:=rig.find_bone("Middle1.R")
		var palm_length:=0.085
		if middle>=0:
			palm_length=clampf(rig.get_bone_rest(middle).origin.length(),0.075,0.115)
		global_basis=pose.basis.orthonormalized()
		global_position=pose.origin+global_basis*Vector3(0.0,palm_length*0.72,0.022)
	else:
		if is_instance_valid(_visual) and _visual.get_parent()!=self:
			_visual.reparent(self,true)
		global_position=actor.global_position+Vector3(0.32,0.95,0.0)
		global_basis=actor.global_basis.orthonormalized()
	if is_instance_valid(_visual):
		_visual.global_transform=global_transform
		_visual.show()
	show()
