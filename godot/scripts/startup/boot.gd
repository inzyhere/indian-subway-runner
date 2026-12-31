extends Node
## Thread-load heavyweight startup assets while the same overlay remains
## in the root viewport until the game completes its main-thread preparation.
const Overlay = preload("res://scripts/startup/loading_overlay.gd")
const MAIN := "res://main.tscn"
var force_threaded_for_test := false
var _started_at := 0
var _overlay: Overlay
var _retained: Array[Resource] = []
var _job_paths: Array[String] = []

func _ready() -> void:
	_started_at = Time.get_ticks_msec()
	call_deferred("_begin")

func _begin() -> void:
	if DisplayServer.get_name()=="headless" and not force_threaded_for_test:
		# Keep short deterministic CLI smoke tests on their real entry point.
		var packed := load(MAIN) as PackedScene
		if packed == null:
			push_error("Runner main scene unavailable")
			get_tree().quit(1)
			return
		get_tree().change_scene_to_packed(packed)
		return
	_overlay=Overlay.new()
	get_tree().root.add_child(_overlay)
	_overlay.set_meta("boot_started_at",_started_at)
	_overlay.set_meta("qa_memory_only",force_threaded_for_test)
	# Render artwork first, before scheduling imports. No fixed minimum delay.
	if DisplayServer.get_name()=="headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
	# Preload heavyweight GLBs and catalog resources off the main thread.
	# Parse the actual game scripts on the main thread after assets are ready;
	# threaded script-graph loading caused zero-ref ObjectDB shutdown warnings
	# in the tested Godot 4.8 runtime. Retain resources until handoff.
	_job_paths = ["res://assets/models/makehuman/runner.glb","res://assets/models/makehuman/detective.glb",
		"res://assets/models/modular20/SM_Track_Kit.glb",
		"res://assets/models/modular20/SM_Platform_Kit.glb",
		"res://assets/models/modular20/SM_Station_Kit.glb",
		"res://assets/models/SM_Props_RailwayKit.glb",
		"res://assets/models/SM_Obstacle_PlatformBarrier_Low.glb",
		"res://assets/models/SM_Obstacle_LuggageStack_High.glb"]
	for id in ["classic","metro","monsoon","sunset","aarav","meera","anaya","kabir","kavya","rohan"]:
		_job_paths.append("res://assets/skins/%s.tres"%id)
	var pending: Array[String]=[]
	for path in _job_paths:
		if ResourceLoader.load_threaded_request(path,"",false)!=OK:
			_overlay.fail("Unable to load railway assets. Restart the game.")
			push_error("Startup request failed: "+path)
			return
		pending.append(path)
	while not pending.is_empty():
		var partial := 0.0
		for i in range(pending.size()-1,-1,-1):
			var path:=pending[i]
			var progress:Array=[]
			var status:=ResourceLoader.load_threaded_get_status(path,progress)
			if status==ResourceLoader.THREAD_LOAD_LOADED:
				var resource:=ResourceLoader.load_threaded_get(path)
				_retained.append(resource)
				pending.remove_at(i)
			elif status in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
				_overlay.fail("Unable to load railway assets. Restart the game.")
				push_error("Startup resource failed: "+path)
				return
			elif not progress.is_empty():
				partial += clampf(float(progress[0]),0.0,1.0)
		var completed:=float(_job_paths.size()-pending.size())+partial
		_overlay.report(.42*completed/float(_job_paths.size()),"Loading railway assets…")
		if not pending.is_empty():
			await get_tree().process_frame
	var scene:=load(MAIN) as PackedScene
	if scene==null:
		_overlay.fail("Unable to load the main scene.")
		return
	# Keep references alive while changing scenes; the root overlay is taken
	# over by main.gd and destroyed after all essential work completes.
	_overlay.set_meta("retained_resources",_retained)
	_overlay.report(.42,"Building the railway…")
	print("RUNNER_STARTUP threaded_resources_ms=",Time.get_ticks_msec()-_started_at)
	if get_tree().change_scene_to_packed(scene)!=OK:
		_overlay.fail("Unable to open the game.")
