extends RefCounted

# Analytic critically damped spring: ~91% adjacent lane displacement in
# 0.11s. Collision always uses actual x, not the commanded lane.
const OMEGA := 38.0
const GRAVITY := 34.0
const LAUNCH := 10.8
const SLAM_MULTIPLIER := 3.0
const SLAM_MIN_VY := -4.0
const STEP := 1.0 / 60.0
const INPUT_BUFFER := 0.15
const INPUT_EPS := 0.000001
const SLIDE_TICKS := 39 # 0.65s nominal tumble.
const LANES := [-2.6, 0.0, 2.6]
# The imported roll's measured low-height envelope spans ticks 5..32
# at the original 60Hz sampling rate. Retime only that pose range so the
# reduced collision height is valid for the full nominal roll state.
const ROLL_POSE_START := 5.0 / 60.0
const ROLL_POSE_END := 32.0 / 60.0

var x := 0.0
var vx := 0.0
var y := 0.0
var vy := 0.0
var lane := 1
var slide_ticks := 0
var air_ticks := 0
var fast_fall_slide := false
var _pending_vertical := ""
var _pending_remaining := -1.0

func reset() -> void:
	x = 0.0
	vx = 0.0
	y = 0.0
	vy = 0.0
	lane = 1
	slide_ticks = 0
	air_ticks = 0
	fast_fall_slide = false
	cancel_pending_input()

func cancel_pending_input() -> void:
	_pending_vertical = ""
	_pending_remaining = -1.0

func move(direction: int) -> void:
	var target := clampi(lane + signi(direction), 0, 2)
	if target == lane:
		return
	lane = target
	if vx * (float(LANES[lane]) - x) < 0:
		vx = 0.0

func jump() -> bool:
	if y > 0.0 or vy > 0.0 or slide_ticks > 0 or fast_fall_slide:
		return false
	vy = LAUNCH
	air_ticks = 0
	return true

func _slam() -> bool:
	if fast_fall_slide:
		return false
	vy = minf(vy, SLAM_MIN_VY)
	fast_fall_slide = true
	return true

func slide() -> bool:
	if y > 0.0 or vy > 0.0:
		return _slam()
	if slide_ticks > 0:
		return false
	slide_ticks = SLIDE_TICKS
	return true

func request_jump() -> void:
	_pending_vertical = "jump"
	_pending_remaining = INPUT_BUFFER

func request_slide() -> void:
	_pending_vertical = "slide"
	_pending_remaining = INPUT_BUFFER

## Called once before movement with the authoritative absolute solver's
## last support state. A command that cannot execute stays live for 0.15s.
## Latest vertical intent wins; no unsolicited auto-jump after long falls.
func consume_pending(grounded: bool, h: float = STEP, coyote:bool=false) -> String:
	if _pending_vertical.is_empty():
		return ""
	if _pending_remaining + INPUT_EPS < 0.0:
		cancel_pending_input()
		return ""
	var accepted := ""
	if _pending_vertical == "jump" and grounded and jump():
		accepted = "jump"
	elif _pending_vertical == "jump" and coyote and not grounded and vy<=0.0 and slide_ticks==0 and not fast_fall_slide:
		vy=LAUNCH
		air_ticks=0
		accepted="jump"
	elif _pending_vertical == "slide":
		if grounded and slide_ticks == 0:
			slide_ticks = SLIDE_TICKS
			accepted = "slide"
		elif not grounded and _slam():
			accepted = "slam"
	if not accepted.is_empty():
		cancel_pending_input()
	else:
		_pending_remaining -= h
	return accepted

static func is_low_slide(remaining: int) -> bool:
	return remaining > 0

static func roll_pose_time(remaining: int) -> float:
	var u := clampf(float(SLIDE_TICKS - remaining) / float(SLIDE_TICKS), 0.0, 1.0)
	return lerpf(ROLL_POSE_START, ROLL_POSE_END, u)

func predicted_x(h: float = STEP) -> float:
	var target := float(LANES[lane])
	var e := x - target
	var b := vx + OMEGA * e
	return clampf(target + (e + b * h) * exp(-OMEGA * h), float(LANES[0]), float(LANES[2]))

func step_lateral(h: float = STEP, hold_roll: bool = false) -> void:
	if slide_ticks > 0 and not (hold_roll and slide_ticks == 1):
		slide_ticks -= 1
	var target := float(LANES[lane])
	var e := x - target
	var b := vx + OMEGA * e
	var r := exp(-OMEGA * h)
	x = clampf(target + (e + b * h) * r, float(LANES[0]), float(LANES[2]))
	vx = (vx - OMEGA * b * h) * r
	if absf(x - target) < 0.01 and absf(vx) < 0.20:
		x = target
		vx = 0.0

## Ground-only reference step used by lightweight motor/witness tests.
## Actual gameplay uses step_lateral + SupportSolver for all roof physics.
func step(h: float = STEP) -> void:
	step_lateral(h)
	if y > 0.0 or vy > 0.0:
		air_ticks += 1
		var gravity := GRAVITY * (SLAM_MULTIPLIER if fast_fall_slide else 1.0)
		y += vy * h - 0.5 * gravity * h * h
		vy -= gravity * h
		if y <= 0.0:
			y = 0.0
			vy = 0.0
			air_ticks = 0
			if fast_fall_slide:
				slide_ticks = SLIDE_TICKS
				fast_fall_slide = false
