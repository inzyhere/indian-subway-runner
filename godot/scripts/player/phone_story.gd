extends Node3D
## Original abstract narrative prop, no gameplay inventory or collectible.
## A single prewarmed phone changes narrative owner; no real-world technique.
const TRANSFER_SECONDS := 0.58
const RECOVERY_SECONDS := 0.85
enum Holder { OWNER, RUNNER }
var holder := Holder.OWNER
var transfer_count := 0
var _body: MeshInstance3D
var _screen: MeshInstance3D

func configure() -> void:
	name = "StoryPhone"
	_body = _part("Case",Vector3(0.085,0.166,0.012),Color("#182b3d"))
	_screen = _part("Screen",Vector3(0.075,0.151,0.002),Color("#355167"))
	_screen.position.z = 0.007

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
	add_child(part)
	return part

func reset() -> void:
	holder=Holder.OWNER
	transfer_count=0
	show()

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
		return
	var wrist: int=-1
	if is_instance_valid(rig):
		wrist=rig.find_bone("Wrist.R")
	if wrist>=0:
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
		global_position=actor.global_position+Vector3(0.32,0.95,0.0)
		global_basis=actor.global_basis.orthonormalized()
	show()
