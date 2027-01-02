extends SceneTree
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Skins=preload("res://scripts/world/skin_manager.gd")
const Story=preload("res://scripts/world/story_actor_motion.gd")
const REQUIRED:Array[StringName]=[&"idle",&"walk",&"sprint",&"jump",&"landing",&"slide",&"roll",&"stumble",&"look_back",&"phone_handoff",&"reaction",&"caught",&"victory",&"idle_character"]
var failures:=0
func _initialize()->void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")
func require(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		push_error("CHARACTER_POSE_FAIL "+msg)
func _bone_track(a:Animation,name:String,typ:Animation.TrackType)->int:
	for i in range(a.get_track_count()):
		var path:=a.track_get_path(i)
		if a.track_get_type(i)==typ and path.get_subname_count()>0 and String(path.get_subname(path.get_subname_count()-1))==name:
			return i
	return -1
func _run()->void:
	var world:=Node3D.new()
	root.add_child(world)
	var manager:=Skins.new()
	require(manager.prewarm(world,1.0,"runner"),"all runner visual rigs warm")
	var idle_delta_by_identity:Dictionary={}
	var all_ids:Array[String]=["classic","aarav","kabir","meera","anaya","kavya"]
	for id in all_ids:
		var actor:=manager.activate(id)
		require(actor!=null,"actual model selected "+id)
		if actor==null:continue
		var anim:=Skins.animator(actor)
		var rig:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		require(anim!=null and rig.get_bone_count()==56,"real rig animator "+id)
		for clip in REQUIRED:
			require(anim.has_animation(clip),"required authored or existing animation "+id+" "+String(clip))
		if not anim.has_animation(&"idle_character"):
			continue
		var idle:=anim.get_animation(&"idle_character")
		require(idle.loop_mode==Animation.LOOP_LINEAR,"idle seamless loop "+id)
		var t:=_bone_track(idle,"Body",Animation.TYPE_ROTATION_3D)
		require(t>=0 and idle.track_get_key_count(t)>=4,"real idle gesture track "+id)
		if t>=0:
			var first:Quaternion=idle.track_get_key_value(t,0)
			var peak:Quaternion=idle.track_get_key_value(t,1)
			var last:Quaternion=idle.track_get_key_value(t,idle.track_get_key_count(t)-1)
			require(first.angle_to(last)<.001 and first.angle_to(peak)>.015,"gesture motion returns to neutral "+id)
			idle_delta_by_identity[id]=(first.inverse()*peak).normalized()
		for clip in Story.CLIPS:
			var motion:=anim.get_animation(clip)
			var root_track:=_bone_track(motion,"Root",Animation.TYPE_POSITION_3D)
			if root_track>=0:
				var pos:Vector3=motion.track_get_key_value(root_track,0)
				for k in range(motion.track_get_key_count(root_track)):
					var key_pos:Vector3=motion.track_get_key_value(root_track,k)
					require(pos.is_equal_approx(key_pos),"cosmetic actor clip no root travel "+id+" "+String(clip))
		require(anim.get_animation(&"sprint")==anim.get_animation(&"run"),"primary sprint uses real established gait "+id)
		require(anim.get_animation(&"reaction")==anim.get_animation(&"owner_react"),"named reaction uses actual authored pose "+id)
		for sample in [[&"landing","LowerLeg.L"],[&"look_back","Head"],[&"caught","Chest"],[&"victory","UpperArm.R"]]:
			var clip:StringName=sample[0]
			anim.play(clip)
			anim.pause()
			anim.seek(0.0,true)
			var bone:=rig.find_bone(sample[1])
			var origin:=rig.get_bone_pose_rotation(bone)
			anim.seek(anim.get_animation(clip).length*.38,true)
			require(origin.angle_to(rig.get_bone_pose_rotation(bone))>.015,"visible joint motion "+id+" "+String(clip))
		require(manager.effective_id(id)==id,"no model substitution "+id)
	for i in range(all_ids.size()):
		for j in range(i+1,all_ids.size()):
			var a:Quaternion=idle_delta_by_identity.get(all_ids[i],Quaternion.IDENTITY)
			var b:Quaternion=idle_delta_by_identity.get(all_ids[j],Quaternion.IDENTITY)
			require(a.angle_to(b)>.005,"identity-specific idle motion "+all_ids[i]+" vs "+all_ids[j])
	world.queue_free()
	await process_frame
	print("CHARACTER_POSE_CONTRACT_PASS" if failures==0 else "CHARACTER_POSE_CONTRACT_FAILED"," failures=",failures)
	quit(0 if failures==0 else 1)
