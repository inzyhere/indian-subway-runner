extends SceneTree
## Production scene, ordinary seeded generation, real fixed-step movement
## and UI. Use --fixed-fps 30 --write-movie ... -- --generation-dir=...
## A short QA-only journey for eight distinct station and train starts.
const Gen=preload("res://scripts/world/run_generation.gd")
const Station=preload("res://scripts/world/station_variants.gd")
const STEP:=1.0/60.0
var game:Node
var output_dir:=""
var witnesses:=0
var first_variant:=0
var variant_count:=8

func _initialize()->void:
	call_deferred("_run")

func _frames(count:int,physics:bool=false)->void:
	for i in range(count):
		if physics:
			game._physics_process(STEP)
			game._physics_process(STEP)
		await process_frame

func _witness(index:int,stage:String,d:Dictionary)->void:
	witnesses+=1
	var theme:String=Station.ROWS[int(d["station"])]["name"]
	var label:="%02d_%s"%[index,stage]
	print("GEN_WITNESS ",label," seed=",d["seed"]," station=",theme," formation=",d["formation"]," distance=",game._distance," running=",game._running)
	if DisplayServer.get_name()!="headless" and not output_dir.is_empty():
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(image!=null and not image.is_empty())
		assert(image.save_png(output_dir.path_join("generation_"+label+".png"))==OK)

func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--generation-dir="): output_dir=arg.trim_prefix("--generation-dir=")
		elif arg.begins_with("--generation-from="): first_variant=int(arg.trim_prefix("--generation-from="))
		elif arg.begins_with("--generation-count="): variant_count=int(arg.trim_prefix("--generation-count="))
	assert(first_variant>=0 and variant_count>0 and first_variant+variant_count<=8)
	if not output_dir.is_empty(): DirAccess.make_dir_recursive_absolute(output_dir)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_physics_process(false)
	await _frames(12)
	var stations:Dictionary={}
	var formations:Dictionary={}
	var total_ticks:=0
	# Known deterministic mapping derived from the versioned stream, rather
	# than random GUI automation. Each start uses a different station AND train.
	for index in range(first_variant,first_variant+variant_count):
		var seed_value:=-1
		for candidate in range(8192):
			var d:=Gen.describe(candidate)
			if int(d["station"])==index and int(d["formation"])==index:
				seed_value=candidate
				break
		assert(seed_value>=0)
		game._capture_witness_enabled=false
		game._reset_run(false,seed_value)
		game._show_story(1)
		var descriptor:Dictionary=game._generation.duplicate(true)
		assert(not descriptor["showcase"] and descriptor["station"]==index and descriptor["formation"]==index)
		stations[descriptor["station"]]=true
		formations[descriptor["formation"]]=true
		assert(game._obstacles.size()==6 and game._ui_flow.shell.current_screen()=="home")
		await _frames(45)
		await _witness(index,"home",descriptor)
		game._start_story_intro(seed_value,"short")
		# Enable only after the normal route has already been selected.
		game._capture_witness_enabled=true
		for frame in range(660): # bounded 22s includes the short intro and 25s launch ramp; stop at witness distance
			await _frames(1,true)
			assert(game._opening_active or game._running,"ordinary seed stopped during launch or route")
			if game._running and game._distance>130.0: break
		assert(game._running and game._distance>130.0)
		assert(game._route.connector_count==0 and game._gameplay_pool.exhausted==0 and game._gameplay_pool.rejected_waves==0)
		total_ticks+=roundi(game._distance)
		await _witness(index,"run",descriptor)
		await _frames(12,true)
		game._capture_witness_enabled=false
		game._go_home()
		await _frames(4)
	assert(stations.size()==variant_count and formations.size()==variant_count and witnesses==2*variant_count)
	if is_instance_valid(game._audio):game._prepare_capture_shutdown()
	game.set_process(false)
	game.set_physics_process(false)
	game._juice.reset()
	await _frames(12)
	# Fixed-FPS recording outruns the asynchronous audio mixer on Godot 4.7.2.
	OS.delay_msec(250)
	game.hide()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	game.queue_free()
	await _frames(5)
	OS.delay_msec(200)
	game=null
	print("GEN_CAPTURE_PASS ",variant_count," ordinary seeded starts, ",2*variant_count," actual scene witnesses, ",total_ticks," virtual units travelled, first=",first_variant)
	call_deferred("quit")
