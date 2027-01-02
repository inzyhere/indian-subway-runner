extends SceneTree
const Route = preload("res://scripts/world/route_planner.gd")
const Rhythm = preload("res://scripts/world/route_rhythm.gd")
const Gestures = preload("res://scripts/input/gesture_router.gd")
func _initialize() -> void:
	var checks := 0
	for id in range(9,15):
		for lane in range(3):
			for speed in [18.0,22.5,28.0,32.0,36.0]:
				for seed_value in range(24):
					var wave := Route.plan_pattern(12,140.0,speed,lane,seed_value,id)
					if not Route.certify(wave):
						printerr("FAIL: ",wave)
						quit(1)
						return
					checks += 1
	var r := Route.new()
	var s := Route.new()
	r.fixed_course=true
	s.fixed_course=true
	r.reset(238)
	s.reset(238)
	var types := {}
	var families := {}
	var previous := -1
	for i in range(270):
		var a := r.pop_ready(100000,18)
		var b := s.pop_ready(100000,36)
		assert(a == b and Route.certify(a) and a.pattern_id >= 0)
		assert(a.family != previous)
		previous = a.family
		if i%9 == 0: families.clear()
		assert(not families.has(a.family))
		families[a.family]=true
		for q in a.pickups: types[q.kind]=true
	assert(types.size()==5)
	var g := Gestures.new()
	g.enqueue("right")
	g.enqueue("right")
	g.enqueue("jump")
	assert(g.drain()==["right","jump"])
	assert(g.drain(1.0/60.0,1).is_empty())
	assert(g.drain()==["right"])
	g.enqueue("left")
	g.enqueue("slide")
	assert(g.drain(1.0/60.0,1)==["left","slide"])
	g.press(0)
	g.press(1)
	g.release(0)
	g.press(2)
	assert(g.active==2)
	var speed := 18.0
	for tick in range(10800):
		speed=Rhythm.pace(speed,36.0,tick/60.0,1.0/60.0)
	assert(speed==36.0)
	print("ROUTE_RHYTHM_OK variants=",checks," fixed_waves=270 powers=",types.size())
	quit()
