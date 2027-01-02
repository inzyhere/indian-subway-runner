extends RefCounted
## Original menu-warmed, short in-place acting beats; not a motion-controller.
## Root movement, contact event and prop ownership remain story-state authority.
## Existing imported animation streams are never modified.
const CLIPS:Array[StringName]=[&"phone_handoff",&"owner_react",&"owner_recover",&"idle_character",&"owner_waiting",&"landing",&"look_back",&"caught",&"victory"]
const DURATIONS:Dictionary={"phone_handoff":.35,"owner_react":1.8,"owner_recover":.70,"idle_character":2.2,"owner_waiting":3.3,"landing":.24,"look_back":.48,"caught":.65,"victory":1.15}
# Small non-graphic gesture offsets relative to each character's own idle
# and bone rest axes. No root translations, no collision behaviour.
const GESTURES:Dictionary={
	"owner_waiting":{"Body":Vector3(1,0,2),"Chest":Vector3(-3,0,-3),"Head":Vector3(12,1,0),"UpperArm.R":Vector3(-24,0,-8),"LowerArm.R":Vector3(-48,0,0),"Wrist.R":Vector3(7,0,0)},
	"phone_handoff":{"Body":Vector3(-5,0,-3),"Chest":Vector3(-7,0,7),"Head":Vector3(4,0,-5),"UpperArm.R":Vector3(-32,0,-13),"LowerArm.R":Vector3(-24,0,0),"Wrist.R":Vector3(8,0,0)},
	"owner_react":{"Body":Vector3(7,0,0),"Chest":Vector3(12,0,-3),"Head":Vector3(-8,0,7),"UpperArm.L":Vector3(-26,0,15),"UpperArm.R":Vector3(-30,0,-15),"LowerArm.L":Vector3(-24,0,0),"LowerArm.R":Vector3(-24,0,0)},
	"owner_recover":{"Body":Vector3(-12,0,0),"Abdomen":Vector3(-13,0,0),"Chest":Vector3(-10,0,3),"Head":Vector3(8,0,-5),"UpperArm.R":Vector3(-33,0,-11),"LowerArm.R":Vector3(-18,0,0),"Wrist.R":Vector3(8,0,0)},
	"landing":{"Body":Vector3(-7,0,0),"UpperLeg.L":Vector3(12,0,0),"UpperLeg.R":Vector3(12,0,0),"LowerLeg.L":Vector3(-14,0,0),"LowerLeg.R":Vector3(-14,0,0),"Chest":Vector3(6,0,0),"UpperArm.L":Vector3(-8,0,0),"UpperArm.R":Vector3(-8,0,0)},
	"look_back":{"Body":Vector3(0,10,0),"Chest":Vector3(0,18,0),"Head":Vector3(0,28,-4)},
	"caught":{"Body":Vector3(-12,0,0),"Abdomen":Vector3(-8,0,0),"Chest":Vector3(-10,0,0),"Head":Vector3(8,0,0),"UpperArm.L":Vector3(-22,0,8),"UpperArm.R":Vector3(-22,0,-8)},
	"victory":{"Body":Vector3(-5,0,4),"Chest":Vector3(6,0,3),"Head":Vector3(-4,0,0),"UpperArm.L":Vector3(-68,0,18),"UpperArm.R":Vector3(-70,0,-18),"LowerArm.L":Vector3(-24,0,0),"LowerArm.R":Vector3(-24,0,0)}

}

# Distinct identity poses, shared across genuine costumes of the same rig.
# All offsets return to the imported neutral pose at the loop seam.
const IDLE_GESTURES:Dictionary={
	"inzy":{"Body":Vector3(-3,0,4),"Chest":Vector3(0,5,-3),"Head":Vector3(0,8,-5),"UpperArm.R":Vector3(-12,0,-5),"Wrist.R":Vector3(9,0,0)},
	"aarav":{"Body":Vector3(2,0,-3),"Chest":Vector3(1,-4,0),"Head":Vector3(-3,-6,3),"LowerArm.L":Vector3(-13,0,0)},
	"kabir":{"Body":Vector3(-6,0,1),"Chest":Vector3(5,0,0),"UpperArm.L":Vector3(-18,0,6),"UpperArm.R":Vector3(-18,0,-6),"LowerArm.L":Vector3(-20,0,0),"LowerArm.R":Vector3(-20,0,0)},
	"meera":{"Body":Vector3(1,0,-4),"Chest":Vector3(0,6,2),"Head":Vector3(4,-12,5),"LowerArm.R":Vector3(-10,0,0)},
	"anaya":{"Body":Vector3(-2,3,4),"Chest":Vector3(-2,-8,-4),"Head":Vector3(1,12,-6),"UpperArm.L":Vector3(-21,0,8)},
	"kavya":{"Body":Vector3(2,0,4),"Chest":Vector3(0,-5,-3),"Head":Vector3(-4,10,7),"UpperArm.R":Vector3(-15,0,-6),"Wrist.R":Vector3(13,0,8)},
	"rohan":{"Body":Vector3(2,0,1),"Chest":Vector3(1,-2,0),"Head":Vector3(3,5,0),"LowerArm.L":Vector3(-10,0,0)}
}

static func _copy_idle_pose(idle:Animation, skeleton:Skeleton3D, clip:StringName,identity:String)->Animation:
	var a:=Animation.new()
	var length:float=DURATIONS[String(clip)]
	a.length=length
	a.loop_mode=Animation.LOOP_LINEAR if clip in [&"idle_character",&"owner_waiting"] else Animation.LOOP_NONE
	var times:Array[float]=[0.0,length*.38,length*.72,length]
	var amounts:Array[float]=[0.0,1.0,.52,0.0]
	# A readable hold, followed by a gradual release. This is an owner's
	# solitary surprise, not a rendered physical interaction.
	if clip==&"owner_react":
		times.assign([0.0,0.17,0.38,0.95,1.42,length])
		amounts.assign([0.10,0.92,1.0,0.84,0.48,0.0])
	elif clip==&"owner_waiting":
		# The idle owner keeps attention on their prop rather than completing
		# a repeated arm lift/drop every loop.
		amounts.assign([0.65,0.92,1.0,0.65])
	var gestures:Dictionary=IDLE_GESTURES.get(identity,IDLE_GESTURES["inzy"]) if clip==&"idle_character" else GESTURES[String(clip)]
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

static func install(player:AnimationPlayer,skeleton:Skeleton3D,identity:String="inzy")->bool:
	if not is_instance_valid(player) or not is_instance_valid(skeleton) or not player.has_animation_library(&"") or not player.has_animation(&"idle"):
		return false
	var lib:=player.get_animation_library(&"")
	var idle:=lib.get_animation(&"idle")
	# Actual individually authored Blender motion, with older in-place fallback only if absent.
	if preload("res://scripts/world/rail_chapter_catalog.gd").enabled():
		preload("res://scripts/world/story_actor_motion_v20.gd").try_install(player,skeleton,identity)
	for clip in CLIPS:
		if lib.has_animation(clip):
			continue
		var motion:=_copy_idle_pose(idle,skeleton,clip,identity)
		if motion.get_track_count()<3 or lib.add_animation(clip,motion)!=OK:
			return false
	# Sprint is the existing canonical authored running gait (physics controls speed).
	if not lib.has_animation(&"sprint") and lib.has_animation(&"run"):
		if lib.add_animation(&"sprint",lib.get_animation(&"run"))!=OK:
			return false
	if not lib.has_animation(&"reaction") and lib.has_animation(&"owner_react"):
		if lib.add_animation(&"reaction",lib.get_animation(&"owner_react"))!=OK:
			return false
	return true
