extends SceneTree
const Life=preload("res://scripts/world/rail_life_stage.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
var checks:=0
func chk(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var all:Dictionary={}
	for id in Chapters.available_ids().filter(func(id):return int(id)<=32):
		var cards:=Life.available_cards(id)
		chk(not cards.is_empty(),"every unlocked route can have authored vignette "+id)
		for card in cards:all[card.event_id]=card
	chk(all.size()==20,"all 20 visual scene cards reachable; S21 controller only")
	var clips:=0
	var attachments:=0
	for id in all:
		var cards:Array[Dictionary]=[all[id]]
		var life:=Life.new();root.add_child(life);life.configure(cards)
		chk(life.event_id()==id and life._playing,"actual stage assembled "+id)
		chk(life._actors.size()==all[id].roles.size(),"actual authored actors "+id)
		chk(not life._props.is_empty(),"actual authored props "+id)
		for item in life._actors:
			chk((item.animation as AnimationPlayer).has_animation(item.clip),"actual imported timed Blender clip "+id)
			clips+=1
		for spec in life._attachments:
			attachments+=1
			var rig:=spec.rig as Skeleton3D;var bone=rig.global_transform*rig.get_bone_global_pose(int(spec.bone))
			chk(((spec.prop as Node3D).global_position+Vector3(spec.offset)).distance_to(bone.origin)<.005,"held prop follows actual bone anchor "+id)
		life._process(life._duration*.5)
		for spec in life._attachments:
			var rig:=spec.rig as Skeleton3D;var bone=rig.global_transform*rig.get_bone_global_pose(int(spec.bone))
			chk(((spec.prop as Node3D).global_position+Vector3(spec.offset)).distance_to(bone.origin)<.005,"held prop continuity across actual clip "+id)
		life._process(life._duration+.1)
		chk(not life._playing,"bounded scene returns end state "+id)
		life.replay();chk(life._playing,"replay resets actual stage "+id)
		life.free()
	chk(clips==44,"all 44 distinct role clips exercised")
	chk(attachments==10,"all ten planned visual bone-follow props present")
	print("V20_LIFE_STAGE_OK cards=",all.size()," clips=",clips," checks=",checks)
	quit()
