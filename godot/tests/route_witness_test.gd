extends SceneTree

const Route = preload("res://scripts/world/route_planner.gd")
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const Motor = preload("res://scripts/player/runner_motor.gd")
const Contacts = preload("res://scripts/player/swept_contacts.gd")
var failures := 0
var replays := 0

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func waves_for(seed_value: int) -> Array[Dictionary]:
	var route := Route.new()
	route.reset(seed_value)
	var waves: Array[Dictionary] = []
	for k in range(18):
		var row: Dictionary = route.peek()
		var ready_at := float(row["center"]) - Route.LOOKAHEAD
		require(route.pop_ready(ready_at - 0.01).is_empty(), "no early wave")
		waves.append(route.pop_ready(ready_at))
	return waves

func _replay(waves: Array[Dictionary], speed: float, seed_value: int) -> void:
	var motor := Motor.new()
	var distance := 0.0
	var hazard_index := 0
	var wave_index := 0
	var end := float(waves.back()["center"]) + 12.0
	while distance < end:
		if wave_index < waves.size() and distance >= float(waves[wave_index]["switch_after_m"]):
			var target := int(waves[wave_index]["safe_lane"])
			require(absi(target - motor.lane) <= 1, "witness only one lane shift")
			motor.move(target - motor.lane)
			wave_index += 1
		var previous_distance := distance
		var previous_x := motor.x
		motor.step()
		distance += speed * Motor.STEP
		while hazard_index < waves.size():
			var wave: Dictionary = waves[hazard_index]
			if previous_distance > float(wave["center"]) + Profiles.half_depth(String(wave["kind"])) + 0.29:
				hazard_index += 1
			else:
				break
		if hazard_index >= waves.size():
			continue
		var hazard: Dictionary = waves[hazard_index]
		var center := float(hazard["center"])
		if distance < center - Profiles.half_depth(String(hazard["kind"])) - 0.29:
			continue
		var obstacle_x: float = Motor.LANES[int(hazard["blocked_lane"])]
		for shape in Profiles.volumes(String(hazard["kind"])):
			var x := obstacle_x + float(shape["x"])
			var a := Vector3(previous_x - x, 0.0, previous_distance - center)
			var b := Vector3(motor.x - x, 0.0, distance - center)
			require(Contacts.solid(a,b,float(shape["width"]),float(shape["depth"]),float(shape["bottom"]),float(shape["top"]),1.85) == INF,
				"standing witness collided seed=%d wave=%d speed=%.1f" % [seed_value,hazard_index,speed])
	replays += 1

func _run() -> void:
	for seed_value in range(24):
		var waves := waves_for(seed_value)
		require(waves == waves_for(seed_value), "same seed yields identical descriptors")
		require(waves[1]["kind"] == "train", "first real train guaranteed")
		require(waves[3]["kind"] == "metro", "actual Delhi Metro introduced in fourth wave")
		for i in range(waves.size()):
			var row := waves[i]
			require(row["blocked_lane"] != row["safe_lane"], "reward lane never occupied")
			if i > 0:
				require(float(row["center"]) - float(waves[i-1]["center"]) >= Route.SPACING, "envelope spacing")
		for speed in [15.0, 28.0, 34.0]:
			_replay(waves, speed, seed_value)
	print("route_witness_test failures=",failures," replays=",replays," waves=",replays*18)
	quit(0 if failures == 0 else 1)
