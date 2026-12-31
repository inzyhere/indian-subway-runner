extends SceneTree
const Timeline=preload("res://scripts/player/story_timeline.gd")
const Opening=preload("res://scripts/player/chase_opening.gd")
const STEP:=1.0/60.0
var failures:=0
var checks:=0

func _initialize()->void:
	call_deferred("_run")

func require(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func ticks(game:Node,count:int)->void:
	for i in range(count):game._physics_process(STEP)

func _check_pure_timeline()->void:
	var timeline:=Timeline.new()
	var base:=Vector3(0,4.8,6.8)
	var home:=Opening.sample(0.0,base)
	var first:=timeline.full_sample(0.0,base)
	require(first["camera"].is_equal_approx(home["camera"]) and first["target"].is_equal_approx(home["target"]),"expanded story begins at exact live home")
	var before:=timeline.full_sample(Timeline.LAUNCH_START-STEP,base)
	var seam:=timeline.full_sample(Timeline.LAUNCH_START,base)
	require(before["camera"].distance_to(seam["camera"])<.01 and before["target"].distance_to(seam["target"])<.01,"continuous expanded-to-original camera seam")
	for actor in ["player","detective"]:
		require(before[actor]["position"].distance_to(seam[actor]["position"])<.001 and before[actor]["velocity"].length()<.001,"staging stops at real launch start "+actor)
	for tick in range(roundi(Opening.DURATION/STEP)+1):
		var t:=float(tick)*STEP
		var expanded:=timeline.full_sample(Timeline.LAUNCH_START+t,base)
		var short:=timeline.short_sample(t,base)
		for actor in ["player","detective"]:
			require(expanded[actor]["position"].is_equal_approx(short[actor]["position"]) and expanded[actor]["velocity"].is_equal_approx(short[actor]["velocity"]) and absf(float(expanded[actor]["pose_time"])-float(short[actor]["pose_time"]))<.0001,"same 2.4s final movement and gait clock")
	var shots: Array[float]=[3.0,8.0,13.0,18.0,22.0,26.0]
	for i in range(shots.size()):
		require(int(timeline.full_sample(shots[i],base)["phase"])==i,"all six authored story phases")
	var previous:=first
	for tick in range(1,roundi(Timeline.LAUNCH_START/STEP)):
		var sample:=timeline.full_sample(float(tick)*STEP,base)
		require(sample["camera"].distance_to(previous["camera"])<.35,"bounded moving cinematic camera")
		previous=sample

func _assert_handoff(game:Node,run_id:int,phone_id:int,wallet:int,runs:int,next_id:int)->void:
	require(game._running and not game._opening_active,"story reaches real gameplay, not home or loading")
	require(game._progress_run_id==run_id and int(game._progress_data["active_run"])==run_id and int(game._progress_data["next_run_id"])==next_id,"one run receipt throughout story and handoff")
	require(game._phone.get_instance_id()==phone_id and game._phone.holder==game._phone.Holder.RUNNER and game._phone.transfer_count==1,"one prewarmed narrative phone changes holder exactly once")
	require(game._distance==0.0 and game._score==0.0 and game._coin_count==0 and game._gift_count==0,"cinematic never grants gameplay progress")
	require(int(game._progress_data["coins_wallet"])==wallet and int(game._progress_data["runs"])==runs,"no currency or extra run receipt granted by story")
	require(absf(game._player.position.z)<.001 and absf(game._speed-Opening.ENTRY_SPEED)<.001,"same actual rebased player and entry velocity")
	require(not game._cinema_overlay.visible and game._ui_flow.hud.visible,"cinematic controls leave; gameplay HUD takes ownership")
	require(not game._skip_story_intro(),"second skip after handoff is inert")

func _run()->void:
	_check_pure_timeline()
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	var phone_id:int=game._phone.get_instance_id()
	var actor_id:int=game._player.get_instance_id()
	var shell_id:int=game._ui_flow.shell.get_instance_id()
	var wallet:int=game._progress_data["coins_wallet"]
	var runs:int=game._progress_data["runs"]
	var segment:Vector3=game._track_segments[0].position
	game._on_start_pressed()
	var run_id:int=game._progress_run_id
	var next_id:int=game._progress_data["next_run_id"]
	require(game._opening_full and is_equal_approx(game._opening_total,27.0),"fresh user gets full 27-second story")
	require(game._cinema_overlay.visible and game._phone.holder==game._phone.Holder.OWNER,"touch skip/pause present; owner begins holding prop")
	ticks(game,roundi(12.5/STEP))
	require(game._opening_phase==Timeline.Phase.INCIDENT and game._phone.transfer_count==0 and not bool(game._progress_data.get("story_seen",false)),"incident not marked or transferred before abstract beat")
	# Real pause/back/background lifecycle freezes the cinematic.
	game._set_paused(true)
	var frozen:float=game._opening_elapsed
	ticks(game,120)
	require(is_equal_approx(game._opening_elapsed,frozen) and not game._cinema_overlay.visible and not game._skip_story_intro(),"pause freezes story and prevents hidden skip")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	require(game._paused and is_equal_approx(game._opening_elapsed,frozen),"background/resume keeps intentional pause")
	game._set_paused(false)
	ticks(game,roundi((14.7-12.5)/STEP))
	require(game._phone.transfer_count==1 and game._phone.holder==game._phone.Holder.RUNNER,"abstract holder change at t14")
	require(game._track_segments[0].position.is_equal_approx(segment) and game._distance==0.0,"cinematic leaves world/admission state stationary")
	ticks(game,roundi((26.9833333333-14.7)/STEP))
	require(game._opening_active and game._opening_phase==Timeline.Phase.HANDOFF,"original 2.4s launch remains last scene")
	var prior:Vector3=game._track_segments[0].position-game._camera.position
	ticks(game,1)
	_assert_handoff(game,run_id,phone_id,wallet,runs,next_id)
	require(bool(game._progress_data.get("story_seen",false)) and bool(game._progress.data.get("story_seen",false)),"completion preference committed with active run receipt")
	require((game._track_segments[0].position-game._camera.position).distance_to(prior)<.12,"natural handoff preserves camera/world relation")
	var natural_phase:float=game._player_anim.current_animation_position
	var natural_relative:Vector3=game._pursuer.position-game._player.position
	var natural_camera:Vector3=game._camera.position
	ticks(game,18)
	require(game._ui_flow.hud.modulate.a>.99,"HUD fade completes using running fixed ticks")
	game._go_home()
	# Return through normal Home: no 27-second repeat.
	game._on_start_pressed()
	require(not game._opening_full and is_equal_approx(game._opening_total,2.4),"returning player gets existing short opening")
	ticks(game,35)
	require(game._phone.transfer_count==1,"short intro has one existing narrative change")
	game._skip_story_intro()
	require(game._running and game._phone.transfer_count==1,"short skip never transfers a second time")
	game._go_home()
	# Replay Story is separate from Play Again. Skip at every phase,
	# including immediately before and after the abstract holder event.
	var skip_times:Array[float]=[1.0,8.1,13.2,14.3,17.5,22.2,25.8]
	for i in range(skip_times.size()):
		wallet=int(game._progress_data["coins_wallet"])
		runs=int(game._progress_data["runs"])
		if i==0:
			game._ui_flow.shell.replay_story_requested.emit()
		else:
			game._replay_story()
		require(game._opening_full and game._opening_active,"explicit replay opens full 27-second story")
		run_id=game._progress_run_id
		next_id=game._progress_data["next_run_id"]
		ticks(game,roundi(skip_times[i]/STEP))
		if i==0:
			game._cinema_overlay._skip.pressed.emit() # real touch button signal route
		elif i==1:
			var key:=InputEventKey.new()
			key.keycode=KEY_S
			key.pressed=true
			game._unhandled_input(key)
		else:
			require(game._skip_story_intro(),"skip accepted in phase %d"%i)
		_assert_handoff(game,run_id,phone_id,wallet,runs,next_id)
		require(absf(game._player_anim.current_animation_position-natural_phase)<.005 and (game._pursuer.position-game._player.position).distance_to(natural_relative)<.001 and game._camera.position.distance_to(natural_camera)<.001,"skip and natural final pose, camera and owner separation agree")
		require(game._player.get_instance_id()==actor_id and game._ui_flow.shell.get_instance_id()==shell_id,"replay reuses actual scene and UI")
		game._go_home()

	# An abandoned first-run cinematic does not mark seen or bank a run.
	var candidate:Dictionary=game._progress_data.duplicate(true)
	candidate["story_seen"]=false
	candidate["headstarts"]=1
	require(game._progress.commit(candidate),"earned headstart fixture")
	game._progress_data=game._progress.data
	game._story_seen_for_session=false
	runs=int(game._progress_data["runs"])
	wallet=int(game._progress_data["coins_wallet"])
	game._on_start_pressed()
	ticks(game,roundi(13.0/STEP))
	game._go_home()
	require(not bool(game._progress_data.get("story_seen",false)) and int(game._progress_data["runs"])==runs and int(game._progress_data["coins_wallet"])==wallet,"abandon leaves unbanked receipt and first-run preference intact")
	require(game._phone.holder==game._phone.Holder.OWNER and game._phone.transfer_count==0,"abandon resets same phone")
	game._start_headstart()
	run_id=game._progress_run_id
	next_id=game._progress_data["next_run_id"]
	require(game._opening_full and int(game._progress_data["headstarts"])==0 and bool(game._progress_data["active_headstart"]),"earned headstart committed once before full intro")
	ticks(game,roundi(13.9/STEP))
	require(game._skip_story_intro(),"headstart full story can skip")
	_assert_handoff(game,run_id,phone_id,wallet,runs,next_id)
	require(game._headstart_timer>0.0 and int(game._progress_data["headstarts"])==0 and game._score_multiplier()==2,"same purchased headstart lives through skipped story")
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("STORY_CINEMATIC checks=",checks," failures=",failures," seconds=",Timeline.TOTAL_SECONDS)
	quit(0 if failures==0 else 1)
