extends SceneTree
const Opening = preload("res://scripts/player/chase_opening.gd")
var failures := 0
func require(ok: bool, detail: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",detail)
func _initialize() -> void:
	var game_camera := Vector3(0,6.2,8.5)
	var prev: Dictionary = Opening.sample(0,game_camera)
	require(prev["player"]["velocity"].length()<0.001 and prev["detective"]["velocity"].length()<0.001,"both actors begin stationary")
	var max_accel := 0.0
	var max_speed := 0.0
	for tick in range(1,145):
		var sample := Opening.sample(tick/60.0,game_camera)
		for role in ["player","detective"]:
			var old: Dictionary = prev[role]
			var new: Dictionary = sample[role]
			var velocity: Vector3 = new["velocity"]
			var last_velocity: Vector3 = old["velocity"]
			var position: Vector3 = new["position"]
			var last_position: Vector3 = old["position"]
			max_accel = maxf(max_accel,(velocity-last_velocity).length()*60.0)
			max_speed = maxf(max_speed,velocity.length())
			require((position-last_position-(velocity+last_velocity)/120.0).length()<0.002,"position is integral of continuous velocity")
			if velocity.length()<0.08:
				require(new["animation"]=="idle","idle has no walking cycle")
			else:
				require(new["animation"] in ["walk","run"],"moving actor cycles real gait")
		if tick<38:
			require(sample["detective"]["position"].distance_to(Opening.DETECTIVE_START)<0.002,"detective reaction is delayed")
		prev=sample
	require(max_accel<5.2 and max_speed<4.0,"launch stays within bounded physical acceleration and speed")
	var runner: Vector3 = prev["player"]["position"]
	var cop: Vector3 = prev["detective"]["position"]
	require(absf(runner.x)<0.001 and runner.z<-2.0,"runner reaches center via continuous path")
	require(cop.z>runner.z+0.8,"detective actually trails, not teleported ahead")
	var rebased_camera := Opening.rebase_vector(prev["camera"],runner)
	require(rebased_camera.distance_to(game_camera)<0.001,"camera reaches interactive transform with no cut")
	var end_target: Vector3=Opening.rebase_vector(prev["target"],runner)
	var pitch:=rad_to_deg(atan2((end_target-rebased_camera).y,-(end_target-rebased_camera).z))
	require(absf(pitch+22.0)<.01,"opening hands off at exact high chase pitch")
	var rebased_cop := Opening.rebase_vector(cop,runner)
	require((cop-runner).distance_to(rebased_cop)<0.001,"recenter preserves relative chase distance")
	require(absf(float(prev["player"]["speed"])-Opening.ENTRY_SPEED)<0.001,"entry inherits real run velocity")
	print("chase_opening_test failures=",failures," max_accel=",max_accel," max_speed=",max_speed," gap=",rebased_cop.z)
	quit(0 if failures==0 else 1)
