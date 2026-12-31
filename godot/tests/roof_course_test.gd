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
	# Side entry is not a teleport; an invalid low approach remains below deck.
	game._distance = center
	game._motor.reset()
	game._roof_floor = 0.0
	game._roof_center = -10000.0
	game._update_roof_support()
	require(game._roof_floor==0.0,"side entry does not snap through deck")
	# Actual jump from deck uses same motor; stepping off keeps world height.
	game._roof_center = center
	game._roof_floor = Roof.HEIGHT
	game._update_roof_support()
	require(game._motor.jump(),"jump supported on actual deck")
	game._motor.step()
	require(game._motor.y > 0.0,"deck jump adds real vertical height")
	game._motor.y = 0.0
	game._motor.vy = 0.0
	game._motor.x = 2.5
	game._update_roof_support()
	require(game._roof_floor==0.0 and absf(game._motor.y-Roof.HEIGHT)<0.01,"step off preserves height and falls")
	game._motor.step()
	require(game._motor.y<Roof.HEIGHT,"gravity after leaving support")
	game.queue_free()
	await process_frame
	print("roof_course_test failures=",failures," traversed=",saw_deck)
	quit(0 if failures==0 else 1)
