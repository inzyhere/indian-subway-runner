extends RefCounted
## Fictional route, visually inspired by the Sahyadri/Konkan landscape.
## Thirteen persistent 20-unit chunks; terrain, vehicles and animals are scenery only.
## No gameplay collisions or actual railway infrastructure measurements.
const Cutaway = preload("res://scripts/world/decorative_overpass_visibility.gd")
const TREE = preload("res://assets/models/territory/tree.glb")
const COW = preload("res://assets/models/territory/cow.glb")
const DEER = preload("res://assets/models/territory/deer.glb")
const PICKUP = preload("res://assets/models/territory/pickup.glb")
const TRUCK = preload("res://assets/models/territory/truck.glb")
const RICKSHAW = preload("res://assets/models/mint/indian-auto-rickshaw-mobile.glb")
const MANDIR = preload("res://assets/models/territory/mandir.glb")
const MASJID = preload("res://assets/models/territory/masjid.glb")
const VILLAGE_HOUSE = preload("res://assets/models/mint/indian-house-mobile.glb")
const KINDS := ["road_overpass","connector","jungle","connector","ghat_bridge","connector","jungle","farmland","connector","road_overpass","connector","station","station"]
const CHUNK_LENGTH := 20.0
const FAR_SHUFFLE_Z := -172.0
const SCENERY_RANGE := 140.0
const ROAD_CLEARANCE := 8.1
const HALF := 10.0
const SCENERY_EDGE := 4.55
const TRAFFIC_LIMIT := 4
var animals: Array[Dictionary] = []
var segments: Array[Node3D] = []
var traffic: Array[Dictionary] = []
var landmarks: Array[Dictionary] = []
var elapsed := 0.0
var active_animals := 0
var traffic_updates := 0
var seen: Dictionary = {}
var active_kind := "station"
var shuffle_count := 0
var recycle_shuffles := 0
var _deferrals: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _route_rng := RandomNumberGenerator.new()
var _box: BoxMesh
var _mat: StandardMaterial3D
var _terrain_materials: Dictionary = {}

static func kind(slot: int) -> String:
	return KINDS[posmod(slot,KINDS.size())]

static func is_station(slot: int) -> bool:
	return kind(slot) == "station"

func _prepare() -> void:
	if _box != null:
		return
	_box = BoxMesh.new()
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.9
	for key in ["leafy_grass","forrest_ground_01","rock_ground_02"]:
		var material:=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.roughness=0.98
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		material.albedo_texture=load("res://assets/textures/territory/"+key+"_albedo.jpg")
		material.normal_enabled=true
		material.normal_texture=load("res://assets/textures/territory/"+key+"_normal.jpg")
		material.normal_scale=0.52
		material.texture_repeat=true
		material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_terrain_materials[key]=material

func _row(p: Vector3, size: Vector3, color: Color, yaw: float = 0.0) -> Dictionary:
	return {"t":Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),p),"c":color}

func _beam(a: Vector3, b: Vector3, thickness: float, color: Color) -> Dictionary:
	var v := b-a
	var up := Vector3.UP if absf(v.normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	return {"t":Transform3D(Basis.looking_at(v.normalized(),up).scaled_local(Vector3(thickness,thickness,v.length())),(a+b)*0.5),"c":color}

func _batch(parent: Node3D, name: String, rows: Array[Dictionary], shadow: bool = false) -> void:
	if rows.is_empty():
		return
	var instance := MultiMeshInstance3D.new()
	instance.name = name
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = _box
	mesh.instance_count = rows.size()
	for n in range(rows.size()):
		mesh.set_instance_transform(n,rows[n]["t"])
		mesh.set_instance_color(n,rows[n]["c"])
	instance.multimesh = mesh
	instance.material_override = _mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = 120.0
	parent.add_child(instance)

# Heights meet grade at track edge and both ends of every chunk; steep
# ridges sit well outside the readable running corridor.
static func height_at(biome: String, x: float, z: float, side: float) -> float:
	var outward := maxf(0.0,x-SCENERY_EDGE)
	var taper := smoothstep(0.0,4.5,HALF-absf(z))
	var width := smoothstep(0.0,14.0,outward)
	var wave := 0.5+0.5*sin(z*0.20+side*1.7+x*0.19)
	match biome:
		"ghat_bridge":
			if outward < 7.0:
				return -2.8*taper*smoothstep(0.0,3.0,outward)
			return taper*(width*(4.0+12.0*wave)+maxf(0.0,outward-18.0)*0.25)
		"jungle":
			return taper*width*(2.0+5.5*wave) + taper*0.13*sin(x*0.8+z*0.32)
		"farmland":
			return taper*width*(0.20+0.22*wave)
		_:
			return taper*width*0.40*wave

func _land(parent: Node3D, biome: String, side: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 15
	const NZ := 10
	var base := Color(0.78,0.91,0.63) if biome=="farmland" else Color(0.80,0.92,0.67)
	if biome=="ghat_bridge":
		base=Color(0.75,0.85,0.68)
	if biome=="road_overpass":
		base=Color(0.90,0.83,0.70)
	for ix in range(NX):
		for iz in range(NZ):
			var coords := [Vector2(ix,iz),Vector2(ix+1,iz),Vector2(ix,iz+1),Vector2(ix+1,iz),Vector2(ix+1,iz+1),Vector2(ix,iz+1)]
			for c in coords:
				var x := SCENERY_EDGE+float(c.x)*2.4
				var z := -HALF+float(c.y)*2.0
				var h := height_at(biome,x,z,side)
				var col := base.lightened(0.10*sin(x*0.6+z*0.4+side))
				if biome=="ghat_bridge" and h>7.0:
					col=Color(0.68,0.66,0.54).lerp(base,0.36+0.12*sin(z))
				# Shared earth tone at the chunk ends blends adjoining districts.
				col=Color(0.82,0.76,0.62).lerp(col,smoothstep(0.0,4.5,HALF-absf(z)))
				var dx := (height_at(biome,x+0.10,z,side)-height_at(biome,x-0.10,z,side))/0.20
				var dz := (height_at(biome,x,z+0.10,side)-height_at(biome,x,z-0.10,side))/0.20
				surface.set_normal(Vector3(-side*dx,1.0,-dz).normalized())
				surface.set_color(col)
				surface.set_uv(Vector2(x,z)*0.30)
				surface.add_vertex(Vector3(side*x,h-0.06,z))
	surface.generate_tangents()
	var terrain := MeshInstance3D.new()
	terrain.name = "NaturalTerrainEast" if side>0 else "NaturalTerrainWest"
	terrain.mesh = surface.commit()
	var texture_key:="rock_ground_02" if biome=="ghat_bridge" else ("forrest_ground_01" if biome=="jungle" else "leafy_grass")
	terrain.material_override = _terrain_materials[texture_key]
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(terrain)

func _bounds(prop: Node3D) -> AABB:
	var box := AABB()
	var found := false
	for child in prop.find_children("*","MeshInstance3D",true,false):
		var mesh := child as MeshInstance3D
		var a := prop.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		if found:
			box=box.merge(a)
		else:
			box=a
			found=true
	return box

func _place(parent: Node3D, packed: PackedScene, name: String, pos: Vector3, height: float, yaw: float = 0.0) -> Node3D:
	var anchor := Node3D.new()
	anchor.name=name
	parent.add_child(anchor)
	var model := packed.instantiate() as Node3D
	anchor.add_child(model)
	var bounds := _bounds(model)
	var factor := height/maxf(bounds.size.y,0.01)
	model.scale = Vector3.ONE*factor
	model.rotation.y=yaw
	model.position = Vector3(0.0,-bounds.position.y*factor,0.0)-Basis(Vector3.UP,yaw)*Vector3(bounds.get_center().x*factor,0.0,bounds.get_center().z*factor)
	anchor.position=pos
	return anchor

func _find_animation(node: Node) -> AnimationPlayer:
	for child in node.find_children("*","AnimationPlayer",true,false):
		return child as AnimationPlayer
	return null

func build(segment: Node3D, slot: int) -> void:
	_prepare()
	var biome := kind(slot)
	segment.set_meta("territory",biome)
	segments.append(segment)
	if biome=="station":
		return
	var root := Node3D.new()
	root.name="IndianTerritory"
	root.set_meta("biome",biome)
	segment.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed=8101+slot*983
	for side in [-1.0,1.0]:
		_land(root,biome,side)
		if biome in ["jungle","ghat_bridge","farmland"]:
			var total := 10 if biome=="jungle" else (5 if biome=="ghat_bridge" else 3)
			for i in range(total):
				var x := rng.randf_range(8.7,12.0) if biome=="jungle" and i<5 else (rng.randf_range(12.0,25.0) if biome!="ghat_bridge" else rng.randf_range(15.0,30.0))
				var z := rng.randf_range(-8.3,8.3)
				var h := height_at(biome,x,z,side)
				var palm := _place(root,TREE,"Broadleaf_%s_%d"%[side,i],Vector3(side*x,h-0.10,z),rng.randf_range(4.3,8.4),rng.randf_range(0.0,TAU))
				for mesh in palm.find_children("*","MeshInstance3D",true,false):
					mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if biome=="jungle" and i<2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mesh.visibility_range_end=96.0
					mesh.visibility_range_end_margin=8.0
		if biome=="farmland":
			_build_fields(root,side)
			_add_animal(root,COW,"GrazingCattle",Vector3(side*9.5, height_at(biome,9.5,-5.0,side),-5.0),1.45,-side*PI/2.0,"Eating",slot)
		if biome=="jungle":
			_add_animal(root,DEER,"ForestDeer",Vector3(side*10.0,height_at(biome,10.0,6.5,side),6.5),1.55,-side*PI/2.0,"Idle",slot)
	if biome=="road_overpass":
		_build_road(root)
		_build_roadside_village(root,slot)
	if biome=="ghat_bridge":
		_build_valley_bridge(root)

func _build_fields(root: Node3D, side: float) -> void:
	var rows: Array[Dictionary]=[]
	for i in range(7):
		var x:=8.0+float(i)*1.7
		var z:=0.0
		var h:=height_at("farmland",x,z,side)
		rows.append(_row(Vector3(side*x,h+0.02,z),Vector3(0.95,0.09,16.0),Color(0.38,0.55,0.17) if i%2==0 else Color(0.48,0.43,0.21)))
		for k in range(5):
			rows.append(_row(Vector3(side*x,h+0.25,-7.6+float(k)*3.8),Vector3(0.82,0.48,0.85),Color(0.38,0.57,0.18)))
	_batch(root,"FieldRows_%s"%side,rows)

func _add_animal(parent: Node3D, model: PackedScene, name: String, pos: Vector3, height: float, yaw: float, animation: String, slot: int) -> void:
	var actor:=_place(parent,model,name,pos,height,yaw)
	var animator:=_find_animation(actor)
	if animator!=null and animator.has_animation(animation):
		animator.get_animation(animation).loop_mode=Animation.LOOP_LINEAR
		animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		animator.play(animation)
		animator.advance(0.0)
	animals.append({"actor":actor,"anim":animator,"base":pos,"home":pos,"phase":float(slot)*0.33,"slot":slot,"enabled":true})

func _build_road(root: Node3D) -> void:
	var concrete:=Color(0.69,0.64,0.55)
	var dark:=Color(0.17,0.18,0.18)
	var rows: Array[Dictionary]=[]
	var deck:=ROAD_CLEARANCE+0.4
	rows.append(_row(Vector3(0.0,deck,-2.0),Vector3(46.0,0.8,7.8),concrete))
	rows.append(_row(Vector3(0.0,deck+0.45,-2.0),Vector3(46.0,0.12,6.9),dark))
	for side in [-1.0,1.0]:
		rows.append(_row(Vector3(side*8.7,ROAD_CLEARANCE*0.5,-2.0),Vector3(1.3,ROAD_CLEARANCE,4.2),concrete))
		rows.append(_row(Vector3(side*18.6,ROAD_CLEARANCE*0.5,-2.0),Vector3(1.4,ROAD_CLEARANCE,4.5),concrete.darkened(0.07)))
		# Fictional road connection beyond the span, not an isolated platform.
		var a:=Vector3(side*23.0,deck,-2.0)
		var b:=Vector3(side*39.0,2.0,-2.0)
		var length:=a.distance_to(b)
		var slope:=atan2(b.y-a.y,b.x-a.x)
		var basis:=Basis(Vector3.BACK,slope).scaled_local(Vector3(length,0.8,7.8))
		rows.append({"t":Transform3D(basis,(a+b)*0.5),"c":concrete})
		rows.append(_row(Vector3(side*30.0,2.9,-2.0),Vector3(1.5,5.8,4.3),concrete.darkened(0.10)))
		rows.append(_row(Vector3(0.0,deck+0.75,-2.0+side*3.65),Vector3(46.0,0.60,0.28),concrete.darkened(0.16)))
		for i in range(19):
			rows.append(_row(Vector3(-22.0+float(i)*2.4,deck+1.24,-2.0+side*3.65),Vector3(0.13,0.42,0.13),concrete))
		rows.append(_row(Vector3(0.0,deck+1.48,-2.0+side*3.65),Vector3(46.0,0.10,0.12),concrete))
	for i in range(11):
		rows.append(_row(Vector3(-20+float(i)*4,deck+0.522,-2.0),Vector3(2.0,0.025,0.11),Color(0.93,0.83,0.54)))
	var split := Cutaway.split_overhead(rows,"t")
	_batch(root,"ConcreteRoadOverbridge",split[1],true)
	_batch(root,"ConcreteRoadOverbridgeDeck",split[0],true)
	Cutaway.mark(root.get_node("ConcreteRoadOverbridgeDeck") as GeometryInstance3D,AABB(Vector3(-5.5,ROAD_CLEARANCE,-6.0),Vector3(11.0,2.1,8.0)))
	for i in range(TRAFFIC_LIMIT):
		var sign_dir := 1.0 if i%2==0 else -1.0
		# An actually textured, license-verified Indian auto-rickshaw
		# replaces one generic pickup within the existing fixed traffic pool.
		var vehicle:=TRUCK if i==0 or i==3 else (RICKSHAW if i==1 else PICKUP)
		var height:=2.45 if i==0 or i==3 else (1.78 if i==1 else 1.55)
		var v:=_place(root,vehicle,"RoadVehicle%d"%i,Vector3(-18.0+float(i)*10.0,deck+0.51,-2.0+sign_dir*1.58),height,sign_dir*PI/2)
		if i==1:
			v.set_meta("vehicle_kind","indian_auto_rickshaw")
			for mesh in v.find_children("*","MeshInstance3D",true,false):
				_configure_rickshaw_mesh(mesh,50.0)
		traffic.append({"actor":v,"phase":float(i)*11.5,"index":i,"direction":sign_dir,"speed":3.9+float(i%2)*0.7,"y":deck+0.51,"z":-2.0+sign_dir*1.58})

static func _configure_rickshaw_mesh(mesh:MeshInstance3D,far:float)->void:
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end=far
	mesh.visibility_range_end_margin=6.0
	for i in range(mesh.mesh.get_surface_count()):
		var mat:=mesh.get_active_material(i) as BaseMaterial3D
		if mat!=null:
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

# Places of worship are respectfully depicted as ordinary off-track
# neighborhood architecture, never hazards, targets or traversable platforms.
func _build_roadside_village(root: Node3D, slot: int) -> void:
	var rows: Array[Dictionary]=[]
	for side in [-1.0,1.0]:
		rows.append(_row(Vector3(side*10.2,0.19,0.0),Vector3(3.2,0.14,19.9),Color(0.28,0.28,0.26)))
		for i in range(4):
			rows.append(_row(Vector3(side*10.2,0.266,-8.1+float(i)*5.4),Vector3(0.10,0.015,2.2),Color(0.75,0.70,0.53)))
	_batch(root,"VillageRoadside",rows)
	# Road surface top = .19 + .14/2. Model foot datum is baked to zero.
	var parked:=_place(root,RICKSHAW,"ParkedIndianAuto",Vector3(-11.02,.26,5.7),1.78)
	for mesh in parked.find_children("*","MeshInstance3D",true,false):
		_configure_rickshaw_mesh(mesh,42.0)
	var mandir:=slot==0
	var label:="Mandir" if mandir else "Masjid"
	var building:=_place(root,MANDIR if mandir else MASJID,label,Vector3(16.3,0.25,6.0),5.5 if mandir else 4.8)
	var pad:=MeshInstance3D.new()
	pad.name="RespectfulCourtyard"
	var slab:=BoxMesh.new()
	slab.size=Vector3(4.2,0.13,5.4) if mandir else Vector3(6.8,0.13,6.8)
	pad.mesh=slab
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(0.62,0.56,0.45)
	mat.roughness=0.95
	pad.material_override=mat
	pad.position.y=-0.065
	building.add_child(pad)
	var house:=_place(root,VILLAGE_HOUSE,"VillageHouse",Vector3(-16.8,0.15,5.5),4.2)
	landmarks.append({"actor":building,"house":house,"kind":"mandir" if mandir else "masjid","slot":slot})

func _build_valley_bridge(root: Node3D) -> void:
	var river:=MeshInstance3D.new()
	river.name="GhatRiver"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(26.0,20.0)
	river.mesh=plane
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(0.13,0.36,0.38)
	m.roughness=0.26
	m.metallic=0.15
	river.material_override=m
	river.position=Vector3(0,-2.5,0)
	root.add_child(river)
	var rows: Array[Dictionary]=[]
	var steel:=Color(0.22,0.28,0.28)
	var stone:=Color(0.48,0.40,0.32)
	for side in [-1.0,1.0]:
		rows.append(_row(Vector3(side*4.40,-0.30,0.0),Vector3(0.32,0.55,20.0),stone))
		rows.append(_row(Vector3(side*4.62,0.25,0.0),Vector3(0.23,0.49,20.0),steel))
		rows.append(_row(Vector3(side*4.62,2.3,0.0),Vector3(0.20,0.20,20.0),steel))
		for i in range(4):
			var z:=-9.0+float(i)*6.0
			rows.append(_row(Vector3(side*4.62,1.15,z),Vector3(0.20,2.4,0.20),steel))
			if i<3:
				rows.append(_beam(Vector3(side*4.62,0.45,z),Vector3(side*4.62,2.3,z+6.0),0.15,steel))
	_batch(root,"GhatRailBridge",rows,true)

# Connected fictional geography, not arbitrary object shuffling. A neutral
# connector blends grade and silhouettes between adjacent districts.
const TRANSITIONS:={
	"station":["station","road_overpass","farmland","connector"],
	"road_overpass":["station","farmland","connector"],
	"farmland":["station","road_overpass","jungle","connector"],
	"jungle":["farmland","ghat_bridge","connector"],
	"ghat_bridge":["jungle","connector"],
	"connector":["station","road_overpass","farmland","jungle","ghat_bridge"]
}

static func can_follow(a: String,b: String) -> bool:
	return (TRANSITIONS.get(a,[]) as Array).has(b)

static func transition_weight(a:String,b:String)->int:
	if not can_follow(a,b): return 0
	if b=="connector": return 2
	if a=="station" and b=="road_overpass": return 5
	if a=="farmland" and b=="jungle": return 5
	if a=="jungle" and b=="ghat_bridge": return 5
	return 3

func ordered_segments() -> Array[Node3D]:
	var order: Array[Node3D]=segments.duplicate()
	order.sort_custom(func(a,b): return a.position.z>b.position.z)
	return order

func valid_order(order: Array[Node3D]) -> bool:
	for i in range(order.size()):
		var a:=String(order[i].get_meta("territory"))
		var b:=String(order[(i+1)%order.size()].get_meta("territory"))
		if not can_follow(a,b):
			return false
	return true

func route_signature() -> String:
	var names: PackedStringArray=[]
	for s in ordered_segments():
		names.append(String(s.get_meta("territory")))
	return ",".join(names)

func reseed(seed_value: int) -> void:
	_rng.seed=seed_value^0x49A71C
	_route_rng.seed=seed_value^0x7B19D3

func cap_visibility(segment: Node3D) -> void:
	# Far reordering never changes geometry seen by the runner.
	for child in segment.find_children("*","GeometryInstance3D",true,false):
		var mesh:=child as GeometryInstance3D
		if mesh.visibility_range_end<=0.0 or mesh.visibility_range_end>SCENERY_RANGE:
			mesh.visibility_range_end=SCENERY_RANGE
			mesh.visibility_range_end_margin=6.0

# Select a compatible successor from the prewarmed inventory by bounded
# weighted backtracking. Commit transforms only after the complete cyclic
# connector sequence passes validation. No visible terrain is re-ordered.
func _shuffle_indices(initial: bool,preferred_exit:String="") -> bool:
	var order:=ordered_segments()
	var first:=order.size()
	var slots:Array[float]=[]
	var lookup:Dictionary={}
	for i in range(order.size()):
		var z:=order[i].position.z
		slots.append(z)
		lookup[order[i].get_instance_id()]=i
		if (initial and z<-18.0) or (not initial and z<FAR_SHUFFLE_Z):
			first=mini(first,i)
	if order.size()-first<2:
		return false
	var trial:Array[Node3D]=order.duplicate()
	var available:Array[Node3D]=[]
	for i in range(first,order.size()): available.append(order[i])
	var budget:Array[int]=[320 if initial else 64]
	if not _fill_compatible(trial,order,available,lookup,first,first,initial,preferred_exit,budget):
		return false
	assert(valid_order(trial))
	for i in range(first,order.size()):
		var id:=trial[i].get_instance_id()
		if not initial and i>int(lookup[id]):
			_deferrals[id]=int(_deferrals.get(id,0))+1
		trial[i].position.z=slots[i]
	shuffle_count+=1
	return true

func _fill_compatible(trial:Array[Node3D],order:Array[Node3D],available:Array[Node3D],lookup:Dictionary,index:int,first:int,initial:bool,preferred:String,budget:Array[int])->bool:
	budget[0]-=1
	if budget[0]<0: return false
	if index==trial.size():
		if not can_follow(String(trial[-1].get_meta("territory")),String(trial[0].get_meta("territory"))):
			return false
		for i in range(first,trial.size()):
			if String(trial[i].get_meta("territory"))!=String(order[i].get_meta("territory")):
				return true
		return false
	var from:=String(trial[index-1].get_meta("territory"))
	var candidates:Array[Dictionary]=[]
	for node in available:
		var kind:=String(node.get_meta("territory"))
		var weight:=transition_weight(from,kind)
		if weight==0: continue
		if index==first and initial and not preferred.is_empty() and kind!=preferred: continue
		var id:=node.get_instance_id()
		if not initial and index>int(lookup[id]) and int(_deferrals.get(id,0))>=2: continue
		var score:=_route_rng.randf()*weight
		candidates.append({"node":node,"score":score})
	candidates.sort_custom(func(a,b):return float(a["score"])>float(b["score"]))
	for row in candidates:
		var node:=row["node"] as Node3D
		var slot:=available.find(node)
		available.remove_at(slot)
		trial[index]=node
		if _fill_compatible(trial,order,available,lookup,index+1,first,initial,preferred,budget):
			return true
		available.insert(slot,node)
		if budget[0]<0: return false
	return false

func reroll_far(recycled: Array[Node3D]) -> void:
	if recycled.is_empty():
		return
	for segment in recycled:
		_deferrals.erase(segment.get_instance_id())
		_reroll_population(segment)
	if _shuffle_indices(false):
		recycle_shuffles+=1

func _reroll_population(segment: Node3D) -> void:
	# Wildlife is sampled only in its assigned locale, never in a
	# station or on the three running lanes. Each locale keeps one
	# or two visible animals; inactive ones stay pooled.
	var biome:=String(segment.get_meta("territory"))
	var local_animals: Array[Dictionary]=[]
	for item in animals:
		var actor:=item["actor"] as Node3D
		if actor.get_parent().get_parent()!=segment:
			continue
		local_animals.append(item)
		var home: Vector3=item["home"]
		var x:=signf(home.x)*_rng.randf_range(8.6,11.2)
		var z:=_rng.randf_range(-8.0,8.0)
		var pos:=Vector3(x,height_at(biome,absf(x),z,signf(x)),z)
		item["base"]=pos
		item["enabled"]=true
		actor.position=pos
		actor.rotation.y=_rng.randf_range(-PI,PI)
		var animator:=item["anim"] as AnimationPlayer
		if animator!=null:
			animator.seek(_rng.randf_range(0.0,0.9),true)
	if local_animals.size()>1 and _rng.randf()<0.45:
		local_animals[_rng.randi_range(0,local_animals.size()-1)]["enabled"]=false
	for item in landmarks:
		var building:=item["actor"] as Node3D
		if building.get_parent().get_parent()!=segment:
			continue
		var side:=1.0 if _rng.randf()<0.5 else -1.0
		var x:=side*_rng.randf_range(15.8,17.1)
		var z:=_rng.randf_range(4.8,6.0) if _rng.randf()<0.5 else _rng.randf_range(-6.0,-4.8)
		building.position=Vector3(x,height_at("road_overpass",absf(x),z,side)+0.14,z)
		building.rotation.y=-side*PI/2.0
		var house:=item["house"] as Node3D
		house.position=Vector3(-side*17.2,height_at("road_overpass",17.2,-z,-side)+0.02,-z)
		house.rotation.y=side*PI/2.0
	for item in traffic:
		var actor:=item["actor"] as Node3D
		if actor.get_parent().get_parent()!=segment:
			continue
		# Vary lanes as a coherent pair; keep roughly spaced vehicles
		# and identical same-lane speeds to avoid visual collisions.
		var lane_phase:=float(item["index"]%2)*3.5
		var journey:=float(floori(float(item["index"])/2.0))*28.0
		item["phase"]=lane_phase+journey+_rng.randf_range(-2.0,2.0)
		item["speed"]=4.3+float(int(item["index"])%2)*0.35

func reset(seed_value: int = 0,preferred_exit:String="") -> void:
	elapsed=0.0
	traffic_updates=0
	shuffle_count=0
	recycle_shuffles=0
	_deferrals.clear()
	seen.clear()
	reseed(seed_value)
	if not _shuffle_indices(true,preferred_exit):
		_shuffle_indices(true)
	for segment in segments:
		_reroll_population(segment)
	update(0.0)

func update(dt: float) -> void:
	elapsed+=maxf(0.0,dt)
	var closest := INF
	for segment in segments:
		var distance := absf(segment.global_position.z)
		if distance < closest:
			closest = distance
			active_kind = String(segment.get_meta("territory"))
		if distance < HALF:
			seen[String(segment.get_meta("territory"))]=true
	active_animals=0
	for a in animals:
		var actor:=a["actor"] as Node3D
		actor.visible=bool(a["enabled"]) and actor.global_position.z>=-55.0 and actor.global_position.z<=20.0
		if actor.visible:
			active_animals+=1
			var anim:=a["anim"] as AnimationPlayer
			if anim!=null:
				anim.advance(dt)
			seen["animal"]=true
	for item in landmarks:
		var building:=item["actor"] as Node3D
		if building.global_position.z>=-65.0 and building.global_position.z<=20.0:
			seen[String(item["kind"])]=true
	for v in traffic:
		var actor:=v["actor"] as Node3D
		var travel:=fposmod(float(v["phase"])+elapsed*float(v["speed"]),56.0)-28.0
		actor.position=Vector3(float(v["direction"])*travel,float(v["y"]),float(v["z"]))
		actor.visible=actor.global_position.z>=-100.0 and actor.global_position.z<=20.0 and absf(actor.position.x)<23.0
		if actor.visible and dt>0.0:
			traffic_updates+=1
			seen["traffic"]=true
