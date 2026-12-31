extends RefCounted
## Fictional game-only climbable roof wrapper preserving real imported art.
const Profiles=preload("res://scripts/world/hazard_profiles.gd")
const HEIGHT:=Profiles.COACH_TOP
const HALF:=Profiles.COACH_HALF_DEPTH
const WIDTH:=Profiles.COACH_HALF_WIDTH*2.0
const RAMP_ANGLE:=PI/6.0
const RAMP_RUN:=HEIGHT/tan(RAMP_ANGLE)
const SUPPORT_HALF_WIDTH:=0.75
const COUPLER_GAP:=0.5
const RAIL_TOP:=Profiles.TRAIN_RAIL_TOP

static func _visit(node:Node3D,parent_transform:Transform3D,result:Dictionary)->void:
	var xf:=parent_transform*node.transform
	if node is MeshInstance3D:
		var bounds:=xf*(node as MeshInstance3D).get_aabb()
		result["bounds"]=bounds if int(result["n"])==0 else (result["bounds"] as AABB).merge(bounds)
		result["n"]=int(result["n"])+1
	for child in node.get_children():
		if child is Node3D:
			_visit(child,xf,result)

static func bounds(node:Node3D)->AABB:
	var result:Dictionary={"n":0,"bounds":AABB()}
	_visit(node,Transform3D.IDENTITY,result)
	return result["bounds"]

static func model_path(path:String)->String:
	var lod:=path.get_base_dir().path_join("lod_mobile").path_join(path.get_file())
	return lod if ResourceLoader.exists(lod) else path

static func build(coach_path:String, ramp:bool)->Node3D:
	# This is invoked only by startup pool construction. The imported material
	# slots and geometry stay intact; scale is derived from actual bounds.
	var scene:=load(model_path(coach_path)) as PackedScene
	if scene==null:
		return null
	var coach:=scene.instantiate() as Node3D
	var source:=bounds(coach)
	if source.size.x<=0 or source.size.y<=0 or source.size.z<=0:
		coach.free()
		return null
	var visual:=Node3D.new()
	visual.name="CoachArt"
	var normalization:=Node3D.new()
	normalization.name="NormalizedImport"
	normalization.scale=Vector3(WIDTH/source.size.x,(HEIGHT-RAIL_TOP)/source.size.y,2.0*HALF/source.size.z)
	normalization.position=Vector3(-source.get_center().x*normalization.scale.x,RAIL_TOP-source.position.y*normalization.scale.y,-source.get_center().z*normalization.scale.z)
	normalization.add_child(coach)
	visual.add_child(normalization)
	_marker(visual,"RoofSupportTop",Vector3(0,HEIGHT,0))
	_marker(visual,"RoofEntry",Vector3(0,HEIGHT,HALF))
	_marker(visual,"RoofExit",Vector3(0,HEIGHT,-HALF))
	var metal:=StandardMaterial3D.new()
	metal.albedo_color=Color(.35,.43,.45)
	metal.roughness=.74
	metal.metallic=.14
	var accent:=StandardMaterial3D.new()
	accent.albedo_color=Color(.09,.66,.78)
	accent.roughness=.6
	accent.emission_enabled=true
	accent.emission=Color(.04,.34,.44)
	accent.emission_energy_multiplier=.22
	# Explicit narrow fictional walkway across the connected coach seam. Hidden
	# for non-linked wagons. Support samples extend exactly this 0.5m length.
	var connector:=_box(visual,"CoachJoint",Vector3(SUPPORT_HALF_WIDTH*2,.12,COUPLER_GAP),Vector3(0,HEIGHT-.06,-HALF-COUPLER_GAP*.5),0,metal)
	connector.hide()
	if ramp:
		var n:=Vector3(0,cos(RAMP_ANGLE),sin(RAMP_ANGLE))
		var top:=Vector3(0,HEIGHT*.5,HALF+RAMP_RUN*.5)
		var length:=HEIGHT/sin(RAMP_ANGLE)
		_box(visual,"ArcadeClimbRamp",Vector3(SUPPORT_HALF_WIDTH*2,.12,length),top-n*.06,RAMP_ANGLE,metal)
		for side in [-1.0,1.0]:
			_box(visual,"ArcadeRampStripe",Vector3(.07,.018,length),top+n*.01+Vector3(side*(SUPPORT_HALF_WIDTH-.035),0,0),RAMP_ANGLE,accent)
		_marker(visual,"RampEntrySupport",Vector3(0,0,HALF+RAMP_RUN))
	return visual

static func height_at(offset:float,ramp:bool)->float:
	return HEIGHT*clampf((offset+HALF+RAMP_RUN)/RAMP_RUN,0.0,1.0) if ramp else HEIGHT

static func _marker(parent:Node3D,label:String,position:Vector3)->void:
	var marker:=Marker3D.new()
	marker.name=label
	marker.position=position
	parent.add_child(marker)

static func _box(parent:Node3D,label:String,size:Vector3,position:Vector3,tilt:float,material:Material)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var item:=MeshInstance3D.new()
	item.name=label
	item.mesh=mesh
	item.material_override=material
	item.position=position
	item.rotation.x=tilt
	parent.add_child(item)
	return item
