extends SceneTree
const Roof = preload("res://scripts/world/roof_course.gd")
const Motor = preload("res://scripts/player/runner_motor.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func _run() -> void:
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled = false
	game.progress_persistence_enabled = false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._begin_chase(42)
	var center := 100.0
	game._distance = center-Roof.COURSE_HALF-1.0
	game._spawn_wave({"center":center,"safe_lane":1,"blocked_lane":0,"kind":"low","reward":"","roof":true})
	var row: Dictionary = game._obstacles[-1]
	var roof_node := row["node"] as Node3D
	require(roof_node.find_child("ArcadeDeck",true,false)!=null,"actual deck geometry above train model")
	require(roof_node.find_children("ArcadeRamp*","MeshInstance3D",true,false).size()==2,"two visible arcade ramps")
	require(Roof.height_at(-Roof.COURSE_HALF)==0.0 and Roof.height_at(0)==Roof.HEIGHT and Roof.height_at(Roof.COURSE_HALF)==0.0,"continuous rise and descent")
	var saw_deck := false
	var previous_height := 0.0
	# Real support calls at boosted speed, using continuous world distance.
	for i in range(128):
		game._distance += 34.0*Motor.STEP
		game._update_player(Motor.STEP)
		var current: float = game._roof_floor
		require(absf(current-previous_height)<0.24,"no teleport on continuous support")
		if Roof.is_deck(game._distance-center):
			saw_deck = saw_deck or current > 3.0
			require(absf(game._player.position.y-game.PLAYER_Y-Roof.HEIGHT)<0.02,"actual feet elevated by deck")
			require(game._camera.position.y > game._camera_base.y+1.0,"camera follows actual elevation")
		previous_height = current
	require(saw_deck and game._roof_floor==0.0,"run traverses roof and returns to ground")
	# Side entry is not a teleport; use the actual fixed-tick solver instead
	# of manually assigning the legacy projected roof state.
	game._distance = center
	game._motor.reset()
	game._support_solver.reset()
	game._update_player(Motor.STEP)
	require(game._roof_floor==0.0 and game._support_solver.support_id==0,"side entry does not snap through deck")
	# Descending from above roof but before crossing it must not acquire support.
	var id:int=game._roof_courses.back()["support_id"]
	game._support_solver.reset(Roof.HEIGHT+1.0,id)
	game._support_solver.grounded=false
	game._support_solver.support_id=-1
	game._support_solver.vy=-0.5
	game._motor.y=1.0
	game._motor.vy=-0.5
	game._distance=center-12.0
	game._update_player(Motor.STEP)
	require(not game._support_solver.grounded and game._support_solver.support_id==-1,"descending above roof is still airborne")
	# Actual jump from supported roof uses absolute solver.
	game._support_solver.reset(Roof.HEIGHT,id)
	game._motor.y=0.0
	game._motor.vy=0.0
	game._roof_floor=Roof.HEIGHT
	require(game._motor.jump(),"jump supported on actual deck")
	game._update_player(Motor.STEP)
	require(game._support_solver.y>Roof.HEIGHT and not game._support_solver.grounded,"deck jump adds real vertical height")
	# Side step off an existing roof keeps absolute height and falls naturally.
	game._support_solver.reset(Roof.HEIGHT,id)
	game._motor.y=0.0
	game._motor.vy=0.0
	game._motor.x=2.5
	game._motor.lane=2
	game._update_roof_support(Motor.STEP,0.0,false,false)
	require(game._roof_floor==0.0 and absf(game._support_solver.y-Roof.HEIGHT)<0.02,"step off preserves height and falls")
	var before_fall:float=game._support_solver.y
	game._update_player(Motor.STEP)
	require(game._support_solver.y<before_fall,"gravity after leaving support")
	game.queue_free()
	await process_frame
	print("roof_course_test failures=",failures," traversed=",saw_deck)
	quit(0 if failures==0 else 1)
