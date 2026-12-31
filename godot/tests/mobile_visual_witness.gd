extends SceneTree
## Render selected real-game simulation frames on Mobile/Vulkan software CI.
## This is a visual witness, not an FPS benchmark or simulated device.
const STEP=1.0/60.0
const Timeline=preload("res://scripts/player/story_timeline.gd")
var output_dir:=""
var captures:=0
func _initialize()->void:
	call_deferred("_run")
func _save(root_view:Window,label:String)->void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:=root_view.get_texture().get_image()
	assert(img!=null and not img.is_empty())
	assert(img.save_png(output_dir.path_join(label+".png"))==OK)
	captures+=1
func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mobile-witness-dir="):
			output_dir=arg.trim_prefix("--mobile-witness-dir=")
	assert(not output_dir.is_empty())
	DirAccess.make_dir_recursive_absolute(output_dir)
	assert(RenderingServer.get_current_rendering_method()=="mobile")
	assert(RenderingServer.get_current_rendering_driver_name()=="vulkan")
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._capture_witness_enabled=true
	await _save(root,"mobile-home")
	# Six actual full-cinematic shots, then the same route handoff.
	game._start_story_intro(421337,"full")
	var phone_id:int=game._phone.get_instance_id()
	var story_shots:Dictionary={
		54:"mobile-story-establishing",174:"mobile-story-characters",
		234:"mobile-story-incident",299:"mobile-story-owner-reaction",
		384:"mobile-story-chase",480:"mobile-story-preparation",612:"mobile-story-launch"}
	for tick in range(1,roundi(Timeline.TOTAL_SECONDS/STEP)+1):
		game._physics_process(STEP)
		if story_shots.has(tick): await _save(root,String(story_shots[tick]))
	assert(game._running and game._phone.get_instance_id()==phone_id and game._phone.holder==game._phone.Holder.RUNNER and game._phone.transfer_count==1)
	assert(game._progress_data.get("story_seen",false))
	print("FULL_CINEMATIC_WITNESS seconds=",Timeline.TOTAL_SECONDS," transfers=",game._phone.transfer_count," receipt=",game._progress_run_id)
	# Use existing fixed-step controller and route, not a synthetic scene.
	var phase:=0
	var transfer_frame:=false
	for tick in range(2160):
		game._physics_process(STEP)
		if is_instance_valid(game._player_anim) and game._player_anim.is_playing():
			game._player_anim.advance(STEP)
		if is_instance_valid(game._pursuer_anim) and game._pursuer_anim.is_playing():
			game._pursuer_anim.advance(STEP)
		if tick in [180,540,1080,1800,2159]:
			await _save(root,"mobile-%04d"%tick)
		if game._capture_roof_transfer and not transfer_frame:
			transfer_frame=true
			await _save(root,"mobile-adjacent-roof")
		if game._bridge_phase!=phase:
			phase=game._bridge_phase
			if phase in [1,2,3,4]:
				await _save(root,"mobile-bridge-phase-%d"%phase)
	assert(game._running and game._bridge_phase==4 and game._bridge_ticks>0 and game._capture_roof_transfer and transfer_frame)
	assert(game._bridge_coins>0 and game._roof_coins>0)
	assert(game._gameplay_pool.exhausted==0 and game._gameplay_pool.rejected_waves==0)
	assert(game._art_chunks.capacity()==21 and game._art_chunks.recycled>0)
	assert(game._juice.dust_events>0)
	# Separate scripted actual UI state witnesses after the natural route assertions.
	# Power-up collection itself is covered by actual main-scene physics tests.
	game._apply_powerup("magnet")
	game._update_hud()
	assert(game._magnet_timer>0.0 and game._ui_flow.hud._magnet_panel.is_visible_in_tree())
	await _save(root,"mobile-magnet-ui-witness")
	game._apply_powerup("gift")
	game._hit_obstacle() # scripted first-impact event, actual state and receipt
	for i in range(24): game._physics_process(STEP)
	assert(game._caught_active and not game._running)
	await _save(root,"mobile-caught")
	for i in range(30): game._physics_process(STEP)
	assert(game._phone_recovered)
	await _save(root,"mobile-phone-recovered")
	assert(game._ui_flow.shell.current_screen()=="results" and game._progress_data["pending_boxes"].size()>0)
	game._ui_flow._open_reward()
	assert(not game._progress_data["last_reveal"].is_empty())
	await _save(root,"mobile-gift-ui-witness")
	print("MOBILE_VISUAL_WITNESS distance=",game._distance," bridge_phase=",game._bridge_phase," coins=",game._bridge_coins," pool=",game._gameplay_pool.capacity()," dust=",game._juice.dust_events," art_recycles=",game._art_chunks.recycled," captures=",captures," rejected=",game._gameplay_pool.rejected_waves)
	game._prepare_capture_shutdown()
	game._juice.reset()
	if DisplayServer.get_name()!="headless":
		# Drain visible and compute/shadow/probe work before freeing the scene.
		game.hide()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		RenderingServer.force_sync()
	game.queue_free()
	await process_frame
	print("MOBILE_TEARDOWN_COMPLETED")
	quit()
