extends RefCounted

const IntroCourse = preload("res://scripts/world/intro_course.gd")
const RoofCourse = preload("res://scripts/world/roof_course.gd")
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const LOOKAHEAD := 72.0
const VISIBLE_HORIZON := 92.0
const WARM_MARGIN := 20.0
const FIRST_CENTER := IntroCourse.FIRST_PROCEDURAL_CENTER
# Worst case: two measured 15.64 m cars, player depth margins,
# and 34 m/s boosted travel. 58 m leaves over 1.2 s clear space.
const SPACING := 58.0
const MIN_SPACING := 50.0
const MAX_APPROACH_RATIO := 1.85
const MAX_ROUTE_SPEED := 34.0
const TRAIL_OFFSETS := [-14.0, -9.0, -4.0, 1.0, 6.0]
const POWERUPS := ["shield", "magnet", "boost"]

var _rng := RandomNumberGenerator.new()
var _next_center := FIRST_CENTER
var _previous_safe_lane := 1
var _previous_clear := 0.0
var _index := 0
var _pending: Dictionary = {}

func reset(seed_value: int) -> void:
	_rng.seed = seed_value
	_next_center = FIRST_CENTER
	_previous_safe_lane = 1
	_previous_clear = IntroCourse.END
	_index = 0
	_pending = _make_next()

func peek() -> Dictionary:
	return _pending.duplicate(true)

static func ready_lookahead(wave:Dictionary)->float:
	var ratio:=maxf(1.0,float(wave.get("approach_ratio",1.0)))
	var reach:=maxf(LOOKAHEAD,(VISIBLE_HORIZON+WARM_MARGIN+Profiles.half_depth(String(wave["kind"])))/ratio)
	if int(wave.get("companion_lane",-1))>=0:
		reach=maxf(reach,(VISIBLE_HORIZON+WARM_MARGIN+Profiles.TRAIN_HALF_DEPTH)/maxf(1.0,float(wave.get("companion_ratio",1.4))))
	if bool(wave.get("roof",false)):
		reach=maxf(reach,VISIBLE_HORIZON+WARM_MARGIN+RoofCourse.COURSE_HALF)
	# Coin trails have their own leading edge, no late spawn just ahead of eyes.
	return maxf(reach,VISIBLE_HORIZON+WARM_MARGIN+14.0)

func pop_ready(distance: float) -> Dictionary:
	if _pending.is_empty() or distance + ready_lookahead(_pending) < float(_pending["center"]):
		return {}
	var out := _pending
	_pending = _make_next()
	return out

func _make_next() -> Dictionary:
	var safe_options: Array[int] = []
	for lane in range(3):
		if absi(lane - _previous_safe_lane) == 1:
			safe_options.append(lane)
	var safe_lane := safe_options[_rng.randi_range(0, safe_options.size() - 1)]
	var hazard_options: Array[int] = []
	for lane in range(3):
		if lane != safe_lane:
			hazard_options.append(lane)
	var blocked := _previous_safe_lane
	# Consume the old random draw even though lane switching is now intentional.
	_rng.randi_range(0, hazard_options.size() - 1)
	var kind := "low" if _rng.randf() < 0.5 else "high"
	# Intentional second wave presents the first real car; later waves mix it in.
	if _index == 1 or (_index > 1 and _rng.randf() < 0.56):
		kind = "train"
	# The fourth wave always introduces the actual Metro car, not a palette swap.
	# Draw no extra RNG values: future seeded lane choices remain reproducible.
	if _index == 3 or (kind == "train" and _index > 3 and _index % 2 == 0):
		kind = "metro"
	# Route-relative train motion is an arcade travel law rather than a real
	# timetable or physical railway speed. The crossing remains at center
	# for all runner speeds; approaching trains occupy a *narrower* distance
	# window than static bounds used by the conservative lane witness.
	if _index % 6 == 4:
		kind = "consist"
	elif _index % 6 == 5:
		kind = "engine"
	var approach_ratio := 1.0
	if Profiles.is_train(kind):
		approach_ratio = minf(MAX_APPROACH_RATIO,(1.48 if kind == "metro" else 1.60)+float(_index)*0.018)
	var reward := ""
	if _index > 1 and _rng.randf() < 0.22:
		reward = POWERUPS[_rng.randi_range(0, POWERUPS.size() - 1)]
	var row := {
		"index": _index,
		"center": _next_center,
		"blocked_lane": blocked,
		"safe_lane": safe_lane,
		"kind": kind,
		"companion_lane": (3-safe_lane-blocked) if _index % 4 != 0 and not RoofCourse.enabled(_index) else -1,
		"companion_ratio": minf(MAX_APPROACH_RATIO,1.40+float(_index)*0.018),
		"approach_ratio": approach_ratio,
		"reward": reward,
		"roof": RoofCourse.enabled(_index),
		# A witness starts lateral transition only after the preceding
		# obstacle has entirely cleared; leave a control/reaction reserve.
		"switch_after_m": _previous_clear + MAX_ROUTE_SPEED * 0.65
	}
	_previous_safe_lane = safe_lane
	_previous_clear = _next_center + maxf(maxf(Profiles.half_depth(kind),Profiles.TRAIN_HALF_DEPTH if int(row["companion_lane"])>=0 else 0.0),RoofCourse.COURSE_HALF if bool(row["roof"]) else 0.0) + 0.49
	_next_center += spacing_after(_index)
	_index += 1
	return row

## Compact waves only when neither side is a roof ramp; conservative minimum
## envelopes preserve the existing proof at 34 m/s including boosts.
static func spacing_after(index: int) -> float:
	if RoofCourse.enabled(index) or RoofCourse.enabled(index+1) or index % 6 == 4 or (index+1) % 6 == 4:
		return 86.0
	return maxf(MIN_SPACING,SPACING-minf(8.0,float(index)*0.8))
