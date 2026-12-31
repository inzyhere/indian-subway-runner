extends RefCounted
## Explicitly fantastical arcade lane: temporary glowing game ramps and a
## flat reward deck. All distances are engine coordinates, not railway advice.
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const LANES := [-2.5, 0.0, 2.5]
const HEIGHT := 3.36
const DECK_HALF := 23.0
const COURSE_HALF := 32.0
const BRIDGE_HEIGHT := HEIGHT + 0.90
const BRIDGE_HALF := 13.0
const SUPPORT_HALF_WIDTH := 0.66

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
	mat.albedo_color = Color(0.62,0.67,0.69)
	mat.metallic = 0.12
	mat.roughness = 0.68
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.12,0.65,0.8)
	trim.emission_enabled = true
	trim.emission = Color(0.08,0.45,0.58)
	trim.emission_energy_multiplier = 0.22
	_box(parent,"ArcadeDeck",Vector3(1.42,0.12,DECK_HALF*2.0),Vector3(0,HEIGHT-0.06,0),0,mat)
	var seam := StandardMaterial3D.new()
	seam.albedo_color = Color(0.36,0.41,0.44)
	seam.roughness = 0.8
	for i in range(23):
		_box(parent,"RoofSeam%d" % i,Vector3(1.36,0.018,0.065),Vector3(0,HEIGHT+0.008,-22.0+2.0*i),0,seam)
	for side in [-1.0,1.0]:
		_box(parent,"DeckLight%d" % int(side+1.0),Vector3(0.07,0.035,DECK_HALF*2.0),Vector3(side*0.68,HEIGHT+0.015,0),0,trim)
		var horizontal := COURSE_HALF-DECK_HALF
		var angle := atan2(HEIGHT,horizontal)
		var length := sqrt(horizontal*horizontal+HEIGHT*HEIGHT)
		_box(parent,"ArcadeRamp%d" % int(side+1.0),Vector3(1.70,0.12,length),Vector3(0,HEIGHT/2.0-0.055,side*(COURSE_HALF+DECK_HALF)/2.0),side*angle,mat)
		for edge in [-1.0,1.0]:
			_box(parent,"RampLight%d%d" % [int(side+1.0),int(edge+1.0)],Vector3(0.07,0.035,length),Vector3(edge*0.82,HEIGHT/2.0+0.015,side*(COURSE_HALF+DECK_HALF)/2.0),side*angle,trim)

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

# A separate fictional elevated game platform, not a real infrastructure model.
static func build_bridge(parent: Node3D, x: float) -> void:
	var bridge := Node3D.new()
	bridge.name = "ArcadeBridge"
	bridge.position.x = x
	parent.add_child(bridge)
	var deck := StandardMaterial3D.new()
	deck.albedo_color=Color(0.44,0.38,0.26)
	deck.roughness=0.62
	var steel := StandardMaterial3D.new()
	steel.albedo_color=Color(0.17,0.36,0.47)
	steel.metallic=0.30
	steel.roughness=0.5
	var edge := StandardMaterial3D.new()
	edge.albedo_color=Color(0.96,0.63,0.15)
	_box(bridge,"BridgeWalkway",Vector3(1.6,0.2,BRIDGE_HALF*2),Vector3(0,BRIDGE_HEIGHT-0.10,0),0,deck)
	for side in [-1.0,1.0]:
		_box(bridge,"BridgeEdge",Vector3(0.08,0.10,BRIDGE_HALF*2),Vector3(side*0.76,BRIDGE_HEIGHT,0),0,edge)
		_box(bridge,"BridgeRail",Vector3(0.09,0.09,BRIDGE_HALF*2),Vector3(side*0.82,BRIDGE_HEIGHT+0.64,0),0,steel)
		for i in range(9):
			_box(bridge,"BridgePost",Vector3(0.1,0.7,0.12),Vector3(side*0.82,BRIDGE_HEIGHT+0.32,-12.0+i*3.0),0,steel)
		for i in range(8):
			_box(bridge,"BridgeTruss",Vector3(0.12,0.12,3.2),Vector3(side*0.80,BRIDGE_HEIGHT-0.60,-10.5+i*3.0),0.35 if i%2==0 else -0.35,steel)
