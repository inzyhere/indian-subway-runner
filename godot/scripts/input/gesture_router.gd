extends RefCounted
const MAX_COMMANDS := 4
const BUFFER_SECONDS := 0.15
const TICK := 1.0 / 60.0
const AXIS_RATIO := 1.35
var active := -1
var latched := false
var ignored: Dictionary = {}
var displacement := Vector2.ZERO
var threshold := 40.0
var queue: Array[String] = []
var _remaining: Array[float] = []

func configure(short_edge: float, _dpi: float) -> void:
	threshold = clampf(0.045 * short_edge, 24.0, 82.0)

func press(index: int) -> void:
	if active == -1 and not ignored.has(index):
		active = index
		latched = false
		displacement = Vector2.ZERO
	else:
		ignored[index] = true

func drag(index: int, physical_delta: Vector2) -> void:
	if index != active or latched:
		return
	displacement += physical_delta
	var ax := absf(displacement.x)
	var ay := absf(displacement.y)
	if maxf(ax, ay) < threshold or maxf(ax, ay) < AXIS_RATIO * minf(ax, ay):
		return
	latched = true
	enqueue(("right" if displacement.x > 0.0 else "left") if ax > ay else ("slide" if displacement.y > 0.0 else "jump"))

func release(index: int) -> void:
	if index == active:
		active = -1
		latched = false
		displacement = Vector2.ZERO
	else:
		ignored.erase(index)

func enqueue(action: String) -> void:
	if action in ["left", "right", "jump", "slide"] and queue.size() < MAX_COMMANDS:
		queue.append(action)
		_remaining.append(BUFFER_SECONDS)

func drain(h: float = TICK, blocked_direction:int = 0) -> Array[String]:
	var actions: Array[String] = []
	var horizontal := false
	var vertical := false
	# Service the two axes independently. A second lateral swipe can wait
	# for centre crossing without starving a jump or a fast fall.
	var i := 0
	while i < queue.size():
		if _remaining[i] < -0.000001:
			queue.remove_at(i)
			_remaining.remove_at(i)
			continue
		var action:String = queue[i]
		var lateral := action in ["left", "right"]
		var blocked := lateral and blocked_direction == (1 if action == "right" else -1)
		var waiting := (lateral and (horizontal or blocked)) or (not lateral and vertical)
		horizontal = horizontal or lateral
		vertical = vertical or not lateral
		if waiting:
			_remaining[i] -= h
			i += 1
		else:
			actions.append(action)
			queue.remove_at(i)
			_remaining.remove_at(i)
	return actions

func cancel_all() -> void:
	active = -1
	ignored.clear()
	queue.clear()
	_remaining.clear()
	latched = false
	displacement = Vector2.ZERO
