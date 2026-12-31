extends SceneTree
## Actual imported close and animation views for artist evaluation; no synthetic artwork.
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Finish=preload("res://scripts/world/character_finish.gd")
const Skins=preload("res://scripts/world/skin_manager.gd")
var target_dir: String = ""
func _initialize()->void:
	call_deferred("_run")
func _capture(name:String)->void:
	for i in range(5):await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(target_dir.path_join(name+".png"))!=OK:
		printerr("CHARACTER_V7_WITNESS_SAVE_FAILED ",name)
func _run()->void:
	if DisplayServer.get_name()=="headless":quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--witness="):target_dir=arg.trim_prefix("--witness=")
	if target_dir.is_empty():quit(1);return
	root.content_scale_size=Vector2i(600,600);root.size=Vector2i(600,600)
	var world:=Node3D.new();root.add_child(world)
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#354653")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#e7ecf0");env.environment.ambient_light_energy=.44
	world.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-32,-35,0);sun.light_energy=1.3;world.add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-17,150,0);fill.light_energy=.55;world.add_child(fill)
	var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;world.add_child(camera);camera.current=true
	for id in ["classic","meera","aarav","anaya","kabir","kavya","rohan"]:
		var actor:=Catalog.model(id).instantiate() as Node3D;world.add_child(actor);Finish.apply_outfit(actor,id)
		var anim:=Skins.animator(actor);var rig:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		anim.play(&"idle");anim.pause();anim.seek(.10,true)
		var head:Vector3=(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head")).origin)+Vector3(0,.095,0)
		camera.size=.55;camera.position=head+Vector3(.95,.04,3.0);camera.look_at(head)
		await _capture(id+"-face")
		if id in ["classic","meera"]:
			for sample in range(8):
				anim.play(&"run");anim.pause();anim.seek(float(sample)*anim.current_animation_length/8.0,true)
				camera.size=2.1;camera.position=Vector3(4.5,1.15,1.8);camera.look_at(Vector3(0,.96,0))
				await _capture(id+"-run-%02d"%sample)
		actor.free()
	world.queue_free();await process_frame;await RenderingServer.frame_post_draw
	print("CHARACTER_V7_WITNESS_OK renderer=",RenderingServer.get_current_rendering_method());quit()
