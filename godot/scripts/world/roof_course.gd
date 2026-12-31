extends RefCounted
## Explicitly fantastical arcade lane: temporary glowing game ramps and a
## flat reward deck. All distances are engine coordinates, not railway advice.
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const LANES := [-2.5, 0.0, 2.5]
const HEIGHT := 3.36
const DECK_HALF := 9.0
const COURSE_HALF := 18.0
const SUPPORT_HALF_WIDTH := 0.88

static func enabled(index: int) -> bool:
	return index % 6 == 2

static func height_at(offset: float) -> float:
	var a := absf(offset)
	if a >= COURSE_HALF:
		return 0.0
	return HEIGHT * clampf((COURSE_HALF-a)/(COURSE_HALF-DECK_HALF),0.0,1.0)

static func is_deck(offset: float) -> bool:
	return absf(offset) <= DECK_HALF

static func build_deck(parent: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.045,0.28,0.36)
	mat.roughness = 0.68
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.17,0.88,0.96)
	trim.emission_enabled = true
	trim.emission = Color(0.08,0.45,0.58)
	trim.emission_energy_multiplier = 0.6
	_box(parent,"ArcadeDeck",Vector3(1.96,0.12,DECK_HALF*2.0),Vector3(0,HEIGHT-0.06,0),0,mat)
	for side in [-1.0,1.0]:
		_box(parent,"DeckLight%d" % int(side+1.0),Vector3(0.07,0.035,DECK_HALF*2.0),Vector3(side*0.94,HEIGHT+0.015,0),0,trim)
		var horizontal := COURSE_HALF-DECK_HALF
		var angle := atan2(HEIGHT,horizontal)
		var length := sqrt(horizontal*horizontal+HEIGHT*HEIGHT)
		_box(parent,"ArcadeRamp%d" % int(side+1.0),Vector3(1.96,0.12,length),Vector3(0,HEIGHT/2.0-0.055,side*(COURSE_HALF+DECK_HALF)/2.0),side*angle,mat)
		for edge in [-1.0,1.0]:
			_box(parent,"RampLight%d%d" % [int(side+1.0),int(edge+1.0)],Vector3(0.07,0.035,length),Vector3(edge*0.94,HEIGHT/2.0+0.015,side*(COURSE_HALF+DECK_HALF)/2.0),side*angle,trim)

static func _box(parent: Node3D, label: String, size: Vector3, pos: Vector3, tilt: float, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh
	item.material_override = mat
	item.position = pos
	item.rotation.x = tilt
	parent.add_child(item)
