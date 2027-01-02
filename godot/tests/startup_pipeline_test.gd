extends SceneTree
const Boot=preload("res://scripts/startup/boot.gd")
const Catalog=preload("res://scripts/world/skin_catalog.gd")
var checks:=0
var failures:=0
var capture_dir:=""
var captured_loading:=false
func _initialize()->void:
	call_deferred("_run")
func check(ok:bool, detail:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",detail)
func _snapshot(name:String)->void:
	if DisplayServer.get_name()=="headless" or capture_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	assert(image!=null and not image.is_empty())
	assert(image.save_png(capture_dir.path_join(name+".png"))==OK)
func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--startup-dir="): capture_dir=arg.trim_prefix("--startup-dir=")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	check(not ProjectSettings.get_setting("application/boot_splash/show_image",true),"Godot boot art disabled")
	check(ProjectSettings.get_setting("application/boot_splash/minimum_display_time",400)==0,"no artificial delay")
	check(ProjectSettings.get_setting("application/run/main_scene")=="res://startup.tscn","production startup entry")
	var paths:=Boot.resource_paths()
	var unique:Dictionary={}
	for path in paths:
		unique[path]=true
		check(ResourceLoader.exists(path),"startup resource exists: "+path)
	check(unique.size()==paths.size(),"no repeated startup requests")
	for path in Catalog.resource_paths():
		check(paths.has(path),"all roster metadata is preloaded exactly once")
	check(not paths.has("res://assets/models/makehuman/runner.glb"),"legacy runner no longer requested independently")
	check(not paths.has("res://assets/models/rocketbox/rohan-red-jacket.glb"),"owner loaded through catalog once")

	var boot:Node=load("res://startup.tscn").instantiate()
	boot.force_threaded_for_test=true
	root.add_child(boot)
	current_scene=boot
	var seen_id:=0
	var last_progress:=0.0
	var observed_frames:=0
	var observed_world:=false
	var ms:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-ms<45000:
		await process_frame
		var overlays:=get_nodes_in_group("RunnerStartupOverlay")
		if overlays.size()>1:
			check(false,"duplicate overlay")
			break
		if overlays.size()==1:
			var layer:=overlays[0]
			if seen_id==0:
				seen_id=layer.get_instance_id()
			if layer.get_instance_id()!=seen_id or layer.bar.value<last_progress:
				check(false,"one monotonic overlay spanning handoff")
				break
			last_progress=layer.bar.value
			observed_frames+=1
			observed_world=observed_world or last_progress>.42
			if not captured_loading and not capture_dir.is_empty():
				captured_loading=true
				await _snapshot("startup_loading")
		if is_instance_valid(current_scene) and current_scene.name=="Main" and current_scene._startup_ready:
			check(current_scene._gameplay_pool.capacity()>0,"real game pools prepared")
			check(not current_scene.progress_persistence_enabled,"QA does not touch user save")
			check(not current_scene._warming_visuals,"startup input unlocked")
			check(seen_id!=0 and observed_frames>=2 and observed_world,"threaded loader persisted through real world construction")
			await process_frame
			check(get_nodes_in_group("RunnerStartupOverlay").is_empty(),"single overlay removed at ready")
			if not capture_dir.is_empty():
				await _snapshot("startup_interactive_home")
				for frame in range(60): await process_frame
			current_scene._prepare_capture_shutdown()
			await create_timer(.2).timeout
			current_scene.queue_free()
			await process_frame
			await process_frame
			print("startup_pipeline_test checks=",checks," failures=",failures," elapsed_ms=",Time.get_ticks_msec()-ms)
			quit(0 if failures==0 else 1)
			return
	check(false,"startup never reached interactive main")
	quit(1)
