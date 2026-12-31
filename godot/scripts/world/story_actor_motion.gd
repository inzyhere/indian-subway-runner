extends RefCounted
## Original menu-warmed, short in-place acting beats; not a motion-controller.
## Root movement, contact event and prop ownership remain story-state authority.
## Existing imported animation streams are never modified.
const CLIPS:Array[StringName]=[&"phone_handoff",&"owner_react",&"owner_recover"]
const DURATIONS:Dictionary={"phone_handoff":.35,"owner_react":.35,"owner_recover":.70}
# Small non-graphic gesture offsets relative to each character's own idle
# and bone rest axes. No root translations, no collision behaviour.
const GESTURES:Dictionary={
	"phone_handoff":{"Body":Vector3(-5,0,-3),"Chest":Vector3(-7,0,7),"Head":Vector3(4,0,-5),"UpperArm.R":Vector3(-32,0,-13),"LowerArm.R":Vector3(-24,0,0),"Wrist.R":Vector3(8,0,0)},
	"owner_react":{"Body":Vector3(7,0,0),"Chest":Vector3(12,0,-3),"Head":Vector3(-8,0,7),"UpperArm.L":Vector3(-26,0,15),"UpperArm.R":Vector3(-30,0,-15),"LowerArm.L":Vector3(-24,0,0),"LowerArm.R":Vector3(-24,0,0)},
	"owner_recover":{"Body":Vector3(-12,0,0),"Abdomen":Vector3(-13,0,0),"Chest":Vector3(-10,0,3),"Head":Vector3(8,0,-5),"UpperArm.R":Vector3(-33,0,-11),"LowerArm.R":Vector3(-18,0,0),"Wrist.R":Vector3(8,0,0)}
}

static func _copy_idle_pose(idle:Animation, skeleton:Skeleton3D, clip:StringName)->Animation:
	var a:=Animation.new()
	var length:float=DURATIONS[String(clip)]
	a.length=length
	a.loop_mode=Animation.LOOP_NONE
	var times:Array[float]=[0.0,length*.38,length*.72,length]
	var amounts:Array[float]=[0.0,1.0,.52,0.0]
	var gestures:Dictionary=GESTURES[String(clip)]
	for idx in range(idle.get_track_count()):
		var typ:=idle.track_get_type(idx)
		if typ not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D] or idle.track_get_key_count(idx)==0:
			continue
		var path:=idle.track_get_path(idx)
		if path.get_subname_count()==0:
			continue
		var bone_name:=String(path.get_subname(path.get_subname_count()-1))
		var bone:=skeleton.find_bone(bone_name)
		if bone<0:
			continue
		var dest:=a.add_track(typ)
		a.track_set_path(dest,path)
		a.track_set_interpolation_type(dest,Animation.INTERPOLATION_LINEAR)
		var pose:Variant=idle.track_get_key_value(idx,0)
		var basis:=skeleton.get_bone_global_rest(bone).basis.orthonormalized()
		var rest_q:=basis.get_rotation_quaternion()
		for k in range(times.size()):
			var value:Variant=pose
			if typ==Animation.TYPE_ROTATION_3D and pose is Quaternion and gestures.has(bone_name):
				var angles:Vector3=gestures[bone_name]*amounts[k]
				var actor_delta:=Quaternion.from_euler(angles*PI/180.0)
				var local_delta:=rest_q.inverse()*actor_delta*rest_q
				value=(pose*local_delta).normalized()
			a.track_insert_key(dest,times[k],value)
	return a

static func install(player:AnimationPlayer,skeleton:Skeleton3D)->bool:
	if not is_instance_valid(player) or not is_instance_valid(skeleton) or not player.has_animation_library(&"") or not player.has_animation(&"idle"):
		return false
	var lib:=player.get_animation_library(&"")
	var idle:=lib.get_animation(&"idle")
	for clip in CLIPS:
		if lib.has_animation(clip):
			continue
		var motion:=_copy_idle_pose(idle,skeleton,clip)
		if motion.get_track_count()<3 or lib.add_animation(clip,motion)!=OK:
			return false
	return true
