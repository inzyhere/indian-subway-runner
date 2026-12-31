extends RefCounted
const MAX_COMMANDS := 2
const AXIS_RATIO := 1.35
var active := -1
var latched := false
var ignored: Dictionary = {}
var displacement := Vector2.ZERO
var threshold := 40.0
var queue: Array[String] = []

func configure(short_edge: float, dpi: float) -> void:
	threshold = clampf(0.30 * dpi / 2.54, 0.04 * short_edge, 0.085 * short_edge) if dpi >= 100 and dpi <= 1000 else 0.055 * short_edge

func press(index: int) -> void:
	if active == -1 and ignored.is_empty():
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
	if queue.size() >= MAX_COMMANDS:
		return
	queue.append(("right" if displacement.x > 0.0 else "left") if ax > ay else ("slide" if displacement.y > 0.0 else "jump"))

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

func drain() -> Array[String]:
	var actions: Array[String] = []
	var horizontal := false
	var vertical := false
	while not queue.is_empty():
		var action: String = queue[0]
		var lateral := action in ["left", "right"]
		if (lateral and horizontal) or (not lateral and vertical):
			break
		queue.pop_front()
		actions.append(action)
		horizontal = horizontal or lateral
		vertical = vertical or not lateral
	return actions

func cancel_all() -> void:
	active = -1
	ignored.clear()
	queue.clear()
	latched = false
	displacement = Vector2.ZERO
