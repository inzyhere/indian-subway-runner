extends SceneTree
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Manager=preload("res://scripts/world/skin_manager.gd")
const Motion=preload("res://scripts/world/story_actor_motion.gd")
const BlenderMotion=preload("res://scripts/world/story_actor_motion_v20.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	check(Catalog.ids().size()==32,"actual existing roster intact")
	for id in Catalog.ids():
		var actor=Catalog.model(id).instantiate() as Node3D
		root.add_child(actor)
		var rig:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var player:=Manager.animator(actor)
		check(rig.get_bone_count()==56,"56 bones "+id)
		check(Motion.install(player,rig,id),"story clips installed "+id)
		for clip in BlenderMotion.CLIPS:
			check(player.has_animation(clip),id+" "+clip)
			var anim:=player.get_animation(clip)
			check(anim.get_meta("blender_authored_identity","")==id,"actual Blender signature "+id+" "+clip)
			check(absf(anim.length-float(BlenderMotion.CLIPS[clip]))<.001,"timing "+id+" "+clip)
		for clip in Manager.CLIPS:check(player.has_animation(clip),"preserved original motion "+id)
		actor.free()
	print("V20_CINEMATIC_MOTION_OK checks=",checks)
	quit(0)
