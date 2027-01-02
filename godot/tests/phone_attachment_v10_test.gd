extends SceneTree
const Phone=preload("res://scripts/player/phone_story.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("_run")

func require(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func actor(parent:Node3D,x:float)->Dictionary:
	var root_actor:=Node3D.new()
	parent.add_child(root_actor)
	root_actor.position.x=x
	var rig:=Skeleton3D.new()
	root_actor.add_child(rig)
	rig.add_bone("Wrist.R")
	rig.set_bone_rest(0,Transform3D(Basis.IDENTITY,Vector3(0.2,1.0,0.1)))
	rig.add_bone("Middle1.R")
	rig.set_bone_parent(1,0)
	rig.set_bone_rest(1,Transform3D(Basis.IDENTITY,Vector3(0,0.1,0)))
	rig.reset_bone_poses()
	rig.force_update_all_bone_transforms()
	return {"actor":root_actor,"rig":rig}

func _run()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var runner:=actor(stage,-2.0)
	var owner:=actor(stage,2.0)
	var phone:=Phone.new()
	stage.add_child(phone)
	phone.configure()
	var handset:MeshInstance3D=phone._body
	require(handset.mesh is ArrayMesh and not handset.mesh is BoxMesh,"actual sourced curved handset rather than block")
	var tri:=0
	for part in range(handset.mesh.get_surface_count()):
		var arrays:=handset.mesh.surface_get_arrays(part)
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		tri+=indices.size()/3
		var material:=handset.mesh.surface_get_material(part) as StandardMaterial3D
		require(material!=null and material.albedo_texture!=null,"source handset material is texture-backed")
	require(tri==182,"source handset triangle count")
	require(phone._screen.material_override.emission_enabled,"original readable luminous display")
	var handset_id:=handset.get_instance_id()
	require(phone.prewarm_rig(runner.rig) and phone.prewarm_rig(owner.rig),"both imported wrist attachment sockets prewarmed")
	phone.reset()
	phone.update_pose(runner.actor,owner.actor,runner.rig,owner.rig)
	var id:=phone.get_instance_id()
	var owner_socket:=phone.visual_parent()
	require(owner_socket is BoneAttachment3D and owner_socket.get_parent()==owner.rig,"owner holds physical bone-attached prop")
	phone.begin_timeline(true)
	phone.advance_timeline(4.0)
	require(phone.transfer_count==0,"method event not yet triggered")
	phone.advance_timeline(4.2)
	require(phone.transfer_count==1 and phone.holder==Phone.Holder.RUNNER,"authored method event changes holder exactly once")
	phone.update_pose(runner.actor,owner.actor,runner.rig,owner.rig)
	require(phone.visual_parent() is BoneAttachment3D and phone.visual_parent().get_parent()==runner.rig and phone.get_instance_id()==id,"same prop reparented to runner rig")
	phone.advance_timeline(10.0)
	phone.transfer()
	require(phone.transfer_count==1,"late ticks and duplicate calls cannot double transfer")
	require(phone._body.get_instance_id()==handset_id,"same prewarmed handset after holder change")
	phone.recover()
	phone.update_pose(runner.actor,owner.actor,runner.rig,owner.rig)
	require(phone.visual_parent()==owner_socket,"recovery returns to prewarmed owner socket")
	phone.reset()
	phone.begin_timeline(false)
	phone.advance_timeline(0.49)
	require(phone.transfer_count==1,"short intro uses its own authored event")
	stage.free()
	print("PHONE_ATTACHMENT_V10 checks=",checks," failures=",failures)
	quit(1 if failures else 0)
