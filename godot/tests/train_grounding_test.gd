extends SceneTree
const Ground = preload("res://scripts/world/train_grounding.gd")
const Coach = preload("res://scripts/world/arcade_coach.gd")
const Consist = preload("res://scripts/world/rail_consist.gd")
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const Aligned = preload("res://scripts/world/aligned_track.gd")
const RailFinish = preload("res://scripts/world/rail_finish.gd")
func _initialize() -> void:
	call_deferred("_run")
func _check(report: Dictionary,label: String) -> void:
	var b:AABB=report["bounds"]
	assert(absf(b.position.y-Aligned.RAIL_TOP)<.003,label+" tread height: "+str(b.position.y))
	assert(report["rail_hits"]==[true,true],label+" both rail head bands")
	assert((report["contacts"] as PackedVector3Array).size()>=8,label+" actual low contact clusters")
	print("TRAIN_GROUNDING ",label," y=",b.position.y," top=",b.end.y," contacts=",report["contacts"].size())
func _run() -> void:
	var rail_kit := (load("res://assets/models/modular20/SM_Track_Kit.glb") as PackedScene).instantiate()
	var mesh_node:MeshInstance3D
	for child in rail_kit.find_children("Rail*","MeshInstance3D",true,false):
		if not String(child.name).begins_with("RailFoot"):
			mesh_node=child
			break
	assert(mesh_node!=null)
	assert(absf(mesh_node.get_aabb().size.x*.5-Ground.RAIL_HEAD_HALF_WIDTH)<.0002)
	assert(absf(mesh_node.get_aabb().end.y-Aligned.RAIL_TOP)<.0002)
	rail_kit.free()
	for vehicle in [["train",Profiles.TRAIN_MODEL],["metro",Profiles.METRO_MODEL],["engine",Profiles.ENGINE_MODEL],["diesel",Profiles.DIESEL_MODEL],["icf",Profiles.COACH_MODEL],["lhb",Profiles.LHB_MODEL]]:
		var kind:String=vehicle[0]
		for lod in [false,true]:
			var path:String=vehicle[1]
			if lod:
				path=Coach.model_path(path)
			var art:Node3D=(load(path) as PackedScene).instantiate()
			var p:=Node3D.new()
			root.add_child(p)
			art.position.y=Profiles.rail_vehicle_base(kind)
			if kind=="metro":
				Ground.align_metro(art)
				assert(absf(Coach.bounds(art).end.y-Profiles.METRO_TOP)<.003)
			art.rotation_degrees.y=180
			p.add_child(art)
			RailFinish.apply(art)
			var shadow:=Ground.attach(p,art,kind)
			_check(shadow.get_meta("grounding_reports")[0],kind+("_lod" if lod else "_full"))
			assert(shadow.multimesh.instance_count>=9 and shadow.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and shadow.layers==1)
			p.queue_free()
	for path in [Profiles.COACH_MODEL,Profiles.LHB_MODEL]:
		var p:=Node3D.new()
		root.add_child(p)
		for ramp in [false,true]:
			var node:=Coach.build(path,ramp)
			p.add_child(node)
			var art:=node.get_node("NormalizedImport") as Node3D
			RailFinish.apply(art)
			var shadow:=Ground.attach(node,art,"coach")
			_check(shadow.get_meta("grounding_reports")[0],path.get_file()+str(ramp))
		var consist:=Consist.build(path)
		consist.position.y=Aligned.RAIL_TOP
		consist.rotation_degrees.y=180
		p.add_child(consist)
		RailFinish.apply(consist)
		var multi:=Ground.attach(p,consist,"consist")
		var reports:Array=multi.get_meta("grounding_reports")
		assert(reports.size()==4)
		for i in range(4):
			_check(reports[i],path.get_file()+" consist "+str(i))
		assert(p.find_children("*","CollisionObject3D",true,false).is_empty())
		p.queue_free()
	await process_frame
	print("TRAIN_GROUNDING_TEST_PASS")
	quit()
