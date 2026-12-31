extends SceneTree

const Roof = preload("res://scripts/world/roof_course.gd")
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
		var ready_at := float(row["center"]) - Route.ready_lookahead(row)
		require(route.pop_ready(ready_at - 0.01).is_empty(), "no early wave")
		waves.append(route.pop_ready(ready_at))
	return waves

func _replay(waves: Array[Dictionary], speed: float, seed_value: int) -> void:
	var motor := Motor.new()
	var distance := 0.0
	var hazard_index := 0
	var wave_index := 0
	var tick := 0
	var end := float(waves.back()["center"]) + 20.0
	var roof_count := 0
	var roof_seen := {}
	while distance < end:
		if wave_index < waves.size() and distance >= float(waves[wave_index]["switch_after_m"]):
			var target := int(waves[wave_index]["safe_lane"])
			require(absi(target - motor.lane) <= 1, "witness only one lane shift")
			motor.move(target - motor.lane)
			wave_index += 1
		var previous_distance := distance
		var previous_x := motor.x
		motor.step()
		# Negative speed triggers a deterministic real variable-speed trace
		# spanning 15..34 m/s across repeated gradual accelerations.
		var actual_speed := speed if speed > 0.0 else 15.0 + 19.0*absf(sin(float(tick)*Motor.STEP*0.37))
		distance += actual_speed * Motor.STEP
		tick += 1
		for course in waves:
			if not bool(course["roof"]):
				continue
			var offset := distance-float(course["center"])
			if absf(offset) < Roof.COURSE_HALF:
				require(absf(motor.x-float(Motor.LANES[int(course["safe_lane"])])) < Roof.SUPPORT_HALF_WIDTH, "witness settles onto fictional route")
				if Roof.is_deck(offset):
					roof_seen[course["index"]] = true
					require(Roof.height_at(offset) > Profiles.TRAIN_TOP, "deck supports feet above actual measured model")
		while hazard_index < waves.size():
			var wave: Dictionary = waves[hazard_index]
			if previous_distance > float(wave["center"]) + maxf(Profiles.half_depth(String(wave["kind"])),Profiles.TRAIN_HALF_DEPTH if int(wave["companion_lane"])>=0 else 0.0) + 0.29:
				hazard_index += 1
			else:
				break
		if hazard_index >= waves.size():
			continue
		var hazard: Dictionary = waves[hazard_index]
		var center := float(hazard["center"])
		if distance < center - maxf(Profiles.half_depth(String(hazard["kind"])),Profiles.TRAIN_HALF_DEPTH if int(hazard["companion_lane"])>=0 else 0.0) - 0.29:
			continue
		var obstacle_x: float = Motor.LANES[int(hazard["blocked_lane"])]
		for shape in Profiles.volumes(String(hazard["kind"])):
			var x := obstacle_x + float(shape["x"])
			var ratio := float(hazard["approach_ratio"])
			var a := Vector3(previous_x - x, 0.0, (previous_distance - center)*ratio)
			var b := Vector3(motor.x - x, 0.0, (distance - center)*ratio)
			require(Contacts.solid(a,b,float(shape["width"]),float(shape["depth"]),float(shape["bottom"]),float(shape["top"]),1.85) == INF,
				"standing witness collided seed=%d wave=%d speed=%.1f" % [seed_value,hazard_index,speed])
		if int(hazard["companion_lane"])>=0:
			var companion_x: float = Motor.LANES[int(hazard["companion_lane"])]
			var a2 := Vector3(previous_x-companion_x,0,(previous_distance-center)*float(hazard["companion_ratio"]))
			var b2 := Vector3(motor.x-companion_x,0,(distance-center)*float(hazard["companion_ratio"]))
			require(Contacts.solid(a2,b2,Profiles.TRAIN_HALF_WIDTH,Profiles.TRAIN_HALF_DEPTH,0,Profiles.TRAIN_TOP,1.85)==INF,"companion car avoids safe witness")
	for course in waves:
		if bool(course["roof"]):
			roof_count += 1
	require(roof_seen.size() == roof_count,"every guaranteed roof route traversed")
	replays += 1

func _run() -> void:
	for seed_value in range(24):
		var waves := waves_for(seed_value)
		require(waves == waves_for(seed_value), "same seed yields identical descriptors")
		require(waves[1]["kind"] == "train", "first real train guaranteed")
		require(waves[3]["kind"] == "metro", "actual Delhi Metro introduced in fourth wave")
		require(waves[4]["kind"]=="consist" and waves[5]["kind"]=="engine","short engine and full consist guaranteed")
		for i in range(waves.size()):
			var row := waves[i]
			require(row["blocked_lane"] != row["safe_lane"], "reward lane never occupied")
			var ratio := float(row["approach_ratio"])
			require(ratio >= 1.0 and ratio <= Route.MAX_APPROACH_RATIO, "bounded deterministic arcade train movement")
			require((ratio>1.0)==Profiles.is_train(String(row["kind"])), "only actual train models approach")
			if i > 0:
				require(row["safe_lane"] != waves[i-1]["safe_lane"] and row["blocked_lane"] == waves[i-1]["safe_lane"], "previous route blocked; player must move or act")
				require(float(row["center"]) - float(waves[i-1]["center"]) >= Route.spacing_after(i-1)-0.001, "envelope spacing")
		for speed in [15.0, 28.0, 34.0, -1.0]:
			_replay(waves, speed, seed_value)
	print("route_witness_test failures=",failures," replays=",replays," waves=",replays*18)
	quit(0 if failures == 0 else 1)
