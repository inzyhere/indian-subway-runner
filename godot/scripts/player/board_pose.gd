extends RefCounted
## Built during setup from the real idle tracks. Opposing knee and ankle
## turns put both soles on the normalized deck. Upper-body motion is cyclic.
static func install(anim:AnimationPlayer, rig:Skeleton3D)->void:
	if anim.has_animation("board_ride"): return
	var base:=anim.get_animation("idle")
	var ride:=Animation.new()
	ride.length=1.6
	ride.loop_mode=Animation.LOOP_LINEAR
	const GESTURE:={
		"Body":Vector3(0,68,0), "Chest":Vector3(6,-32,-3), "Head":Vector3(-3,-29,1),
		"UpperLeg.L":Vector3(-15,0,3), "UpperLeg.R":Vector3(-15,0,-3),
		"LowerLeg.L":Vector3(30,0,0), "LowerLeg.R":Vector3(30,0,0),
		"Foot.L":Vector3(-15,0,-3), "Foot.R":Vector3(-15,0,3),
		"UpperArm.L":Vector3(10,0,42), "UpperArm.R":Vector3(-14,0,-37),
		"LowerArm.L":Vector3(-14,0,4), "LowerArm.R":Vector3(-16,0,-6)
	}
	for index in base.get_track_count():
		var path:=base.track_get_path(index)
		if path.get_subname_count()==0 or base.track_get_key_count(index)==0: continue
		var joint:=String(path.get_subname(path.get_subname_count()-1))
		var bone:=rig.find_bone(joint)
		if bone<0: continue
		var typ:=base.track_get_type(index)
		var track:=ride.add_track(typ)
		ride.track_set_path(track,path)
		var rest:=rig.get_bone_global_rest(bone).basis.orthonormalized().get_rotation_quaternion()
		for k in range(5):
			var value:Variant=base.track_get_key_value(index,0)
			var sway:float=[0.,1.,0.,-1.,0.][k]
			if typ==Animation.TYPE_POSITION_3D and joint=="Root":
				value+=Vector3.UP*.021
			if typ==Animation.TYPE_ROTATION_3D and GESTURE.has(joint):
				var euler:Vector3=GESTURE[joint]
				if joint=="Chest": euler.z+=sway*3.0
				if joint.begins_with("UpperArm"): euler.z+=sway*7.0
				if joint=="Head": euler.y-=sway*4.0
				value=(value*rest.inverse()*Quaternion.from_euler(euler*PI/180.0)*rest).normalized()
			ride.track_insert_key(track,k*.4,value)
	anim.get_animation_library(&"").add_animation("board_ride",ride)
