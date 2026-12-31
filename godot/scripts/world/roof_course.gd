extends RefCounted
## Explicitly fantastical arcade lane: temporary glowing game ramps and a
## flat reward deck. All distances are engine coordinates, not railway advice.
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const LANES := [-2.5, 0.0, 2.5]
const HEIGHT := 3.36
const DECK_HALF := 23.0
const COURSE_HALF := 32.0
const BRIDGE_HEIGHT := HEIGHT + 0.90
const BRIDGE_HALF := 5.5
const BRIDGE_SPAN_HALF := 6.4
const BRIDGE_THICKNESS := 0.34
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

static func _marker(parent:Node3D,label:String,at:Vector3)->void:
	var marker:=Marker3D.new()
	marker.name=label
	marker.position=at
	parent.add_child(marker)

static func build_deck(parent: Node3D) -> void:
	_marker(parent,"RoofSupportTop",Vector3(0,HEIGHT,0))
	_marker(parent,"RampEntrySupport",Vector3(0,0,COURSE_HALF))
	_marker(parent,"RampExitSupport",Vector3(0,0,-COURSE_HALF))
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

# Compact cross-track concrete overbridge, visually tied to roadside scenery.
# This is a fictional game-only platform, not a real railway structure.
static func build_bridge(parent: Node3D, x: float) -> void:
	var bridge := Node3D.new()
	bridge.name = "ArcadeBridge"
	bridge.position.x = x
	parent.add_child(bridge)
	_marker(bridge,"BridgeSupportTop",Vector3(0,BRIDGE_HEIGHT,0))
	var deck := StandardMaterial3D.new()
	deck.albedo_color=Color(0.48,0.46,0.41)
	deck.roughness=0.88
	var concrete := preload("res://scripts/world/railway_surfaces.gd").surface("concrete")
	var curb := StandardMaterial3D.new()
	curb.albedo_color=Color(0.64,0.60,0.53)
	curb.roughness=0.85
	var accent := StandardMaterial3D.new()
	accent.albedo_color=Color(0.88,0.63,0.20)
	accent.roughness=0.7
	_box(bridge,"CrossTrackConcreteDeck",Vector3(BRIDGE_SPAN_HALF*2,BRIDGE_THICKNESS,BRIDGE_HALF*2),Vector3(0,BRIDGE_HEIGHT-BRIDGE_THICKNESS*0.5,0),0,concrete)
	_box(bridge,"BridgeWalkway",Vector3(BRIDGE_SPAN_HALF*2,0.05,BRIDGE_HALF*2-0.16),Vector3(0,BRIDGE_HEIGHT-0.025,0),0,deck)
	for side in [-1.0,1.0]:
		# Piers are beyond the virtual running lanes; no traffic on arcade route.
		_box(bridge,"ConcretePier",Vector3(0.75,BRIDGE_HEIGHT-BRIDGE_THICKNESS,2.2),Vector3(side*5.95,(BRIDGE_HEIGHT-BRIDGE_THICKNESS)*0.5,0),0,concrete)
		_box(bridge,"BridgeParapet",Vector3(0.22,0.44,BRIDGE_HALF*2),Vector3(side*6.22,BRIDGE_HEIGHT+0.22,0),0,curb)
		for i in range(3):
			_box(bridge,"BridgeApproachMark",Vector3(0.5,0.018,0.12),Vector3(LANES[i],BRIDGE_HEIGHT+0.009,side*(BRIDGE_HALF-0.25)),0,accent)
		# Front/back edge fascia stays below the playable deck.
		_box(bridge,"ConcreteFascia",Vector3(BRIDGE_SPAN_HALF*2,0.28,0.16),Vector3(0,BRIDGE_HEIGHT-0.20,side*(BRIDGE_HALF-0.08)),0,curb)
