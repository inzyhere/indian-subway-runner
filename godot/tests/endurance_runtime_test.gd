extends SceneTree
## Runs 72,000 actual fixed gameplay ticks (20 simulated minutes), then 50
## actual user-facing Play Again journeys, with a fresh isolated on-disk
## save store. No device-FPS claim: headless does not render the scene.
const Store=preload("res://scripts/save/progress_store.gd")
const STEP:=1.0/60.0
const RUN_TICKS:=20*60*60
const RESTARTS:=50
var failures:=0
var peak_active:=0
var first_node_count:=0
var warm_static_bytes:=0
var peak_static_bytes:=0
var stable_dynamic_ids:PackedInt64Array=[]
var frame_times:PackedInt64Array=[]
var prefix_times:PackedInt64Array=[]
var _save_path:=""

func _initialize()->void:
	call_deferred("_run")

func _require(ok:bool,message:String)->bool:
	if not ok:
		failures+=1
		printerr("FAIL: ",message)
	return ok

func _pool_ids(game:Node)->PackedInt64Array:
	var result:PackedInt64Array=[]
	for child in game._dynamic.get_children():
		result.append(child.get_instance_id())
	return result

func _pool_valid(game:Node)->bool:
	return game._gameplay_pool.active_count==game._obstacles.size()+game._coins.size()+game._powerups.size() and game._gameplay_pool.rejected_waves==0 and game._gameplay_pool.exhausted==0

func _sample(game:Node,tick:int)->void:
	peak_active=maxi(peak_active,int(game._gameplay_pool.active_count))
	_require(_pool_valid(game),"pool exact accounting tick "+str(tick))
	_require(_pool_ids(game)==stable_dynamic_ids,"no runtime node replacement tick "+str(tick))
	_require(get_node_count()==first_node_count,"whole scene node count stable tick "+str(tick))
	_require(game._capture_waves.size()<20 and game._roof_courses.size()<20,"bounded queued witness and support records")
	var bytes:=int(Performance.get_monitor(Performance.MEMORY_STATIC))
	if tick>=3600:
		if warm_static_bytes==0:
			warm_static_bytes=bytes
		peak_static_bytes=maxi(peak_static_bytes,bytes)
	if tick%3600==0:
		print("ENDURANCE_SAMPLE simulated_s=",tick/60," distance=",game._distance," nodes=",get_node_count()," active_pool=",game._gameplay_pool.active_count," memory_static_bytes=",bytes)

func _percentile(samples:PackedInt64Array,p:float)->int:
	var sorted:=samples.duplicate()
	sorted.sort()
	return sorted[clampi(int(ceil(float(sorted.size())*p))-1,0,sorted.size()-1)] if not sorted.is_empty() else 0

func _reload(game:Node)->void:
	var restored:=Store.new(_save_path)
	var data:=restored.load_progress()
	_require(not restored.read_only and restored.recovery.is_empty() and data==game._progress.data,"both generation receipts readable after run")
	_require(restored.generation==game._progress.generation,"latest committed generation selected")

func _verify_finished(game:Node,id:int,before:Dictionary,coins:int,gifts:int)->void:
	var committed:Dictionary=game._progress.data.duplicate(true)
	_require(int(committed["runs"])==int(before["runs"])+1,"one receipt increments runs exactly once")
	_require(int(committed["coins_wallet"])==int(before["coins_wallet"])+coins,"run coins credited exactly once")
	_require(committed["pending_boxes"].size()==before["pending_boxes"].size()+gifts,"gift count credited once")
	_require(int(committed["active_run"])==0 and int(committed["last_finished_run"])==id,"same active run receipt finalized")
	var generation:int=game._progress.generation
	# Simulates retry after interrupted acknowledgement: same receipt ID
	# must never grant different metrics or alter either storage generation.
	_require(game._progress.finish_run(999999,999999.0,999,4,id),"duplicate finish acknowledged idempotently")
	_require(game._progress.data==committed and game._progress.generation==generation,"duplicate finish did not change balances or generation")
	_reload(game)

func _clean_save()->void:
	var absolute:=ProjectSettings.globalize_path(_save_path)
	for name in ["runner_progress_0.json","runner_progress_1.json","runner_progress_0.json.tmp","runner_progress_1.json.tmp"]:
		var path:=absolute.path_join(name)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(absolute)

func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false # never open actual user save
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	_save_path="user://endurance_fixture_%d_%d"%[Time.get_ticks_usec(),OS.get_process_id()]
	game._progress=Store.new(_save_path)
	game._progress.load_progress()
	game._progress_data=game._progress.data
	game._capture_witness_enabled=true
	var player_id:int=game._player.get_instance_id()
	var shell_id:int=game._ui_flow.shell.get_instance_id()
	stable_dynamic_ids=_pool_ids(game)
	first_node_count=get_node_count()
	var before:Dictionary=game._progress.data.duplicate(true)
	game._begin_chase(421337)
	var long_id:int=game._progress_run_id
	_require(long_id>0,"actual long run allocated receipt")
	var start:=Time.get_ticks_msec()
	var completed:=0
	for tick in range(RUN_TICKS):
		var timer:=Time.get_ticks_usec()
		game._physics_process(STEP)
		if tick%10==0:
			var micros:=Time.get_ticks_usec()-timer
			frame_times.append(micros)
			if tick<2100:
				prefix_times.append(micros)
		if not game._running or game._paused or game._caught_active:
			_require(false,"unexpected early terminal state at tick %d / distance %.3f"%[tick,float(game._distance)])
			for item in game._obstacles:
				if item["hit"]:
					print("ENDURANCE_COLLISION kind=",item["kind"]," id=",item["id"]," z=",item["node"].position.z)
			break
		completed+=1
		peak_active=maxi(peak_active,int(game._gameplay_pool.active_count))
		if tick%600==0:
			await process_frame
			_sample(game,tick)
	_require(completed==RUN_TICKS and game._running,"20 full simulated minutes survived actual motor, collision and route")
	_require(game._capture_roof_transfer and game._bridge_phase==4 and game._bridge_coins>0 and game._roof_coins>0,"first real roof transfer and bridge route retained")
	# Independent area under the v22 acceleration envelope. One second at
	# 0.02 followed by a 30 s cubic blend to 0.135, then cruise at 36.
	var after_blend := 18.02+30.0*(0.02+0.135)/2.0
	var blend_distance := 30.0*18.02+0.02*450.0+(0.135-0.02)*900.0*0.15
	var ceiling:float= 25.0*18.0+18.01+blend_distance+36.0*(1200.0-56.0)-pow(36.0-after_blend,2.0)/(2.0*0.135)
	_require(game._art_chunks.recycled>1000 and absf(game._distance-ceiling)<80.0,"paced 20 minute distance within 80 m of the envelope")
	_require(peak_static_bytes-warm_static_bytes<16*1024*1024,"headless static memory stayed within 16 MiB post-warm")
	print("ENDURANCE_FIXED_TICKS completed=",completed," simulated_s=",completed/60.0," wall_ms=",Time.get_ticks_msec()-start," distance=",game._distance," cpu_prefix_p95_us=",_percentile(prefix_times,.95)," cpu_sample_p95_us=",_percentile(frame_times,.95)," peak_active=",peak_active," capacity=",game._gameplay_pool.capacity()," warm_static=",warm_static_bytes," peak_static=",peak_static_bytes," nodes=",first_node_count)
	if completed!=RUN_TICKS:
		game._prepare_capture_shutdown()
		game.queue_free()
		await process_frame
		_clean_save()
		quit(1)
		return
	# QA terminates this completed run through the same first-hit receipt path;
	# no failures were injected into the 72,000 preceding gameplay ticks.
	var earned:int=game._coin_count
	var gifts:int=game._gift_count
	game._hit_obstacle()
	_verify_finished(game,long_id,before,earned,gifts)
	for i in range(1800):
		if not game._caught_active:
			break
		game._physics_process(STEP)
	_require(not game._caught_active and game._ui_flow.shell.current_screen()=="results","real recovery concludes in results")
	var replay_start:=Time.get_ticks_msec()
	var retries_passed:=0
	for replay in range(RESTARTS):
		before=game._progress.data.duplicate(true)
		# This is the actual results-screen signal, including attempted
		# repeat tap while its first opening is already active.
		game._ui_flow.shell.play_again_requested.emit()
		var run_id:int=game._progress_run_id
		game._ui_flow.shell.play_again_requested.emit()
		_require(run_id>long_id and game._progress_run_id==run_id,"repeat Play Again tap cannot allocate second run")
		_require(int(game._progress.data["next_run_id"])==int(before["next_run_id"])+1,"one run ID per replay attempt")
		for i in range(1800):
			if not game._opening_active:
				break
			game._physics_process(STEP)
		_require(game._running and not game._opening_active and game._progress_run_id==run_id,"same receipt survives actual opening handoff")
		_require(game._coin_count==0 and game._gift_count==0 and game._magnet_timer<=0.0,"run-local economy reset")
		if not game._running:
			break
		for i in range(20):
			game._physics_process(STEP)
		# Add deterministic test-only pickup fixtures on the standing route.
		# They use the production pool, normal movement and actual contacts.
		game._spawn_coin(game._motor.lane,-0.05)
		game._spawn_powerup(game._motor.lane,-0.05,"gift")
		game._physics_process(STEP)
		_require(game._coin_count>=1 and game._gift_count==1,"actual coin and mystery gift contacts in replay")
		earned=game._coin_count
		gifts=game._gift_count
		# The actual swept harmful-contact implementation detects this
		# fixture and starts the owner-recovery cinematic exactly once.
		game._spawn_obstacle(game._motor.lane,"moving_coach",-6.9)
		game._physics_process(STEP)
		_require(not game._running and game._caught_active,"actual harmful collision ends replay")
		_verify_finished(game,run_id,before,earned,gifts)
		for i in range(1800):
			if not game._caught_active:
				break
			game._physics_process(STEP)
		_require(not game._caught_active and game._ui_flow.shell.current_screen()=="results","recovery returns to results")
		_require(game._player.get_instance_id()==player_id and game._ui_flow.shell.get_instance_id()==shell_id,"normal replay reuses same player and UI instances")
		_require(_pool_valid(game) and _pool_ids(game)==stable_dynamic_ids,"replay does not grow or corrupt pool")
		retries_passed+=1
		await process_frame
		_require(get_node_count()==first_node_count,"whole scene nodes stable after replay")
		if replay%10==9:
			print("ENDURANCE_RESTARTS count=",retries_passed," durable_runs=",game._progress.data["runs"]," generation=",game._progress.generation)
		if failures>0:
			break
	_require(retries_passed==RESTARTS and int(game._progress.data["runs"])==RESTARTS+1,"one long run plus 50 actual restart receipts")
	print("ENDURANCE_REPLAY_RESULT restarts=",retries_passed," wall_ms=",Time.get_ticks_msec()-replay_start," durable_runs=",game._progress.data["runs"]," pool=",game._gameplay_pool.capacity()," rejected=",game._gameplay_pool.rejected_waves," failures=",failures)
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	_clean_save()
	quit(0 if failures==0 else 1)
