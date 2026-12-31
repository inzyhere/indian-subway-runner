extends SceneTree
const Motor = preload("res://scripts/player/runner_motor.gd")
const Contacts = preload("res://scripts/player/swept_contacts.gd")
const Gesture = preload("res://scripts/input/gesture_router.gd")
var failures := 0

func require(ok: bool, explanation: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", explanation)

func _initialize() -> void:
	var motor := Motor.new()
	motor.move(1)
	require(motor.x == 0.0 and motor.lane == 2, "target changes before actual x; never use target for collision")
	for i in range(14):
		motor.step()
	require(motor.x > 2.37 and motor.x <= 2.5, "lane change settles within 0.24 seconds")
	motor.move(-1)
	motor.step()
	require(motor.x < 2.5 and motor.x > 0, "reversal continuous")
	motor.reset()
	require(motor.jump(), "ground jump")
	for i in range(18):
		motor.step()
	require(absf(motor.y - 1.44) < 0.01, "jump apex")
	require(not motor.jump(), "no double jump")
	require(motor.slide(), "air down fast fall")
	motor.step()
	require(motor.slide_ticks == 0, "standing collider in air")
	for i in range(15):
		motor.step()
	require(motor.y == 0.0 and motor.slide_ticks > 0, "fast fall buffers slide on land")
	require(not motor.slide(), "cannot refresh slide repeatedly")
	var c := Contacts.solid(Vector3(0,0,-2), Vector3(0,0,2), .8, .1, 0, .85, 1.72)
	require(c < INF and c > 0 and c < 1, "sweep catches thin obstacle at high speed")
	require(Contacts.solid(Vector3(2.5,0,-2), Vector3(2.5,0,2), .8, .1, 0, .85, 1.72) == INF, "actual adjacent lane safe")
	require(Contacts.solid(Vector3(0,1.2,-2), Vector3(0,1.2,2), .8, .1, 0, .85, 1.72) == INF, "jump clears low barrier")
	require(Contacts.solid(Vector3(0,0,-2), Vector3(0,0,2), .8, .1, 1.05, 2.0, .78) == INF, "slide clears overhead")
	require(Contacts.solid(Vector3(0,0,-2), Vector3(0,0,2), .8, .1, 1.05, 2.0, 1.72) < INF, "standing hits overhead")
	var g := Gesture.new()
	g.configure(720, 320)
	g.press(0)
	g.drag(0,Vector2(15, 1))
	require(g.queue.is_empty(),"jitter ignored")
	g.drag(0,Vector2(30, 1))
	g.drag(0,Vector2(50, 1))
	g.press(1)
	g.drag(1,Vector2(0,-70))
	require(g.drain() == ["right"],"one command per primary pointer; second finger ignored")
	g.release(0)
	g.release(1)
	g.press(3)
	g.drag(3,Vector2(0,-50))
	require(g.drain() == ["jump"],"new primary pointer accepted")
	g.cancel_all()
	require(g.active == -1 and g.queue.is_empty(),"pause clears gesture state")
	print("motor_contacts_test failures=", failures)
	quit(0 if failures == 0 else 1)
