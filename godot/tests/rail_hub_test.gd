extends SceneTree
var checks:=0
var fails:=0
func test(ok:bool,desc:String)->void:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL: ",desc)
func _initialize()->void:
	call_deferred("_run")
func settle()->void:
	for i in range(4): await process_frame
func _run()->void:
	root.content_scale_size=Vector2i(720,1280)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	var game:Node=load("res://main.tscn").instantiate()
	game.progress_persistence_enabled=false
	game.presentation_audio_enabled=false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await settle()
	var hub:Control=game._challenge_hub
	var shell:Control=game._ui_flow.shell
	shell.find_child("Open_events",true,false).pressed.emit()
	test(hub.visible and not shell.visible,"actual events button")
	for height in [1280,1600]:
		root.size=Vector2i(720,height)
		for id in hub.TABS.keys()+hub.PAGES.keys():
			if id=="purchase": hub._selected="jet"
			hub._render(id)
			await settle()
			test(hub._body.get_child_count()>0,"nonempty "+id)
			test(hub._body.get_global_rect().end.x<=721,"fit "+id)
			for btn in hub.find_children("*","Button",true,false):
				if not btn.is_visible_in_tree(): continue
				var rect:Rect2=btn.get_global_rect()
				test(rect.end.x<=721 and rect.position.x>=0 and rect.size.y>=71,"tap target "+id+" "+str(btn.name)+str(rect))
	hub._render("account")
	test(hub.find_child("FacebookConnect",true,false).disabled and not hub._network.signed_in(),"offline sign-in blocked")
	hub._render("pass")
	hub.find_child("CheckIn",true,false).pressed.emit()
	test(int(game._progress_data.coins_wallet)==150,"check in updates wallet")
	hub.back()
	test(not hub.visible and shell.visible,"back to home")
	game._open_home_settings()
	shell.find_child("FacebookLogin",true,false).pressed.emit()
	test(hub.visible and hub.page=="account","account from settings")
	game._handle_game_back()
	test(shell.visible and game._home_settings,"back restores settings")
	game._close_menu()
	hub.open("events")
	hub.find_child("StartDaily",true,false).pressed.emit()
	test(game._opening_active and game._rules.mode=="daily","start actual challenge")
	game._skip_story_intro()
	test(game._running and not hub.visible,"playable")
	game._physics_process(1.0/60.0)
	var seed_value:int=game._run_seed
	game._set_paused(true)
	game._physics_process(1.0/60.0)
	test(game._rules.ticks==1,"pause holds timer")
	game._open_home_settings()
	var camera_pose:Transform3D=game._camera.transform
	shell.find_child("PhotoMode",true,false).pressed.emit()
	test(game._track_camera.visible and game._track_camera.framing,"paused photo mode")
	game._track_camera._rotate(12.0)
	test(not game._camera.transform.is_equal_approx(camera_pose),"orbit actual camera")
	game._handle_game_back()
	test(game._camera.transform.is_equal_approx(camera_pose) and game._paused,"restore camera without unpausing")
	game._close_menu()
	game._set_paused(false)
	game._rules.ticks=3599
	game._physics_process(1.0/60.0)
	test(not game._running and shell._title.text=="CHALLENGE CLEAR","finish without false crash")
	test(game._progress_data.passport.wins==1 and game._progress_data.passport.board_scores.size()==1,"race recorded")
	shell.play_again_requested.emit()
	test(game._run_seed==seed_value and game._rules.mode=="daily","replay uses same seed")
	game._go_home()
	test(game._rules.mode=="classic","home clears event")
	hub.open("tour")
	hub._start("classic",6)
	test(game._generation.station==6,"station tour launches correct formation")
	game._go_home()
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("RAIL_HUB checks=",checks," failures=",fails)
	quit(int(fails>0))
