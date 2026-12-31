extends RefCounted

const OMEGA := 22.0
const GRAVITY := 32.0
const LAUNCH := 9.6
const STEP := 1.0 / 60.0
const SLIDE_TICKS := 38
var x := 0.0
var vx := 0.0
var y := 0.0
var vy := 0.0
var lane := 1
var slide_ticks := 0
var air_ticks := 0
var fast_fall_slide := false
const LANES := [-2.5, 0.0, 2.5]

func reset() -> void:
	x = 0.0
	vx = 0.0
	y = 0.0
	vy = 0.0
	lane = 1
	slide_ticks = 0
	air_ticks = 0
	fast_fall_slide = false

func move(direction: int) -> void:
	var target := clampi(lane + signi(direction), 0, 2)
	if target == lane:
		return
	lane = target
	if vx * (float(LANES[lane]) - x) < 0:
		vx = 0.0

func jump() -> bool:
	if y > 0.0 or vy > 0.0 or slide_ticks > 0:
		return false
	vy = LAUNCH
	air_ticks = 0
	return true

func slide() -> bool:
	if y > 0.0 or vy > 0.0:
		if fast_fall_slide:
			return false
		vy = minf(vy, -8.0)
		fast_fall_slide = true
		return true
	if slide_ticks > 0:
		return false
	slide_ticks = SLIDE_TICKS
	return true

func step_lateral(h: float = STEP) -> void:
	if slide_ticks > 0:
		slide_ticks -= 1
	var target := float(LANES[lane])
	var e := x - target
	var b := vx + OMEGA * e
	var r := exp(-OMEGA * h)
	x = clampf(target + (e + b * h) * r, -2.5, 2.5)
	vx = (vx - OMEGA * b * h) * r
	if absf(x - target) < 0.01 and absf(vx) < 0.20:
		x = target
		vx = 0.0
func step(h: float = STEP) -> void:
	step_lateral(h)
	if y > 0.0 or vy > 0.0:
		air_ticks += 1
		y += vy * h - 0.5 * GRAVITY * h * h
		vy -= GRAVITY * h
		if y <= 0.0:
			y = 0.0
			vy = 0.0
			air_ticks = 0
			if fast_fall_slide:
				slide_ticks = SLIDE_TICKS
				fast_fall_slide = false
