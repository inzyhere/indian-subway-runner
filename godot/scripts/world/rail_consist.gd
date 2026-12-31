extends RefCounted
const Profiles=preload("res://scripts/world/hazard_profiles.gd")
const Coach=preload("res://scripts/world/arcade_coach.gd")
# One locomotive and three matching coaches; coordinates are virtual arcade units.
static func build(coach_path: String = Profiles.COACH_MODEL) -> Node3D:
	var result := Node3D.new()
	result.name="LongRailConsist"
	var cursor := -Profiles.CONSIST_HALF_DEPTH
	for i in range(4):
		var length := 9.6 if i==0 else 11.8
		var path := Profiles.DIESEL_MODEL if i==0 else coach_path
		var scene := load(Coach.model_path(path)) as PackedScene
		if scene==null:
			result.free()
			return null
		var car := scene.instantiate() as Node3D
		car.name="Locomotive" if i==0 else "Coach%d" % i
		car.position.z=cursor+length*0.5
		result.add_child(car)
		cursor+=length+0.08
	return result
