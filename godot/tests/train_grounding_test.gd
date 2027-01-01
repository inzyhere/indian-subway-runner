extends SceneTree
const Ground = preload("res://scripts/world/train_grounding.gd")
const Datum = preload("res://scripts/world/rail_datum.gd")
const Pool = preload("res://scripts/world/gameplay_pool.gd")
const Coach = preload("res://scripts/world/arcade_coach.gd")
const Consist = preload("res://scripts/world/rail_consist.gd")
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const Aligned = preload("res://scripts/world/aligned_track.gd")
const RailFinish = preload("res://scripts/world/rail_finish.gd")
const Projected = preload("res://scripts/world/projected_contact.gd")
var axle_checks := 0
var max_error := 0.0
func _initialize() -> void:
	call_deferred("_run")
func _check(report: Dictionary,label: String) -> void:
	var b:AABB=report["bounds"]
	assert(absf(b.position.y-Datum.TOP)<Datum.CONTACT_TOLERANCE,label+" tread height: "+str(b.position.y))
	assert(report["rail_hits"]==[true,true],label+" both rail head bands")
	var axles:Array=report["axles"]
	assert(axles.size() in [8,12],label+" every axle / side")
	assert((report["contacts"] as PackedVector3Array).size()==axles.size(),label+" actual tread contacts")
	for axle in axles:
		var actual:Vector3=axle["actual"]
		assert(actual.is_finite(),label+" missing tread at "+str(axle["nominal"]))
		var error:=absf(actual.y-Datum.TOP)
		assert(error<=Datum.CONTACT_TOLERANCE,label+" floating/clipped wheel: "+str(axle))
		assert(bool(axle["grounded"]))
		axle_checks+=1
		max_error=maxf(max_error,error)
	assert(report["all_grounded"],label+" all wheel contacts")
func _no_generated_lods(node:Node3D)->void:
	for child in node.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=child.mesh
		if mesh is ArrayMesh:
			# ArrayMesh serialization exposes actual imported LOD data.
			for surface in mesh.get("_surfaces"):
				assert(not surface.has("lods") or surface["lods"].is_empty(),str(child.name)+" destructive generated LOD")
func _lift_one_wheel(art:Node3D,report:Dictionary)->void:
	var nominal:Vector3=report["axles"][0]["nominal"]
	var changed := 0
	for child in art.find_children("*","MeshInstance3D",true,false):
		var source:Mesh=child.mesh
		var replacement:=ArrayMesh.new()
		for surface in range(source.get_surface_count()):
			var arrays:=source.surface_get_arrays(surface)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			for j in range(points.size()):
				var p:Vector3=child.global_transform*points[j]
				if absf(p.x-nominal.x)<.12 and absf(p.z-nominal.z)<.35 and p.y < Datum.TOP+.20:
					p.y+=.045
					points[j]=child.global_transform.affine_inverse()*p
					changed+=1
			arrays[Mesh.ARRAY_VERTEX]=points
			replacement.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			replacement.surface_set_material(surface,source.surface_get_material(surface))
		child.mesh=replacement
	assert(changed>0)
	var damaged:=Ground.inspect_car(art)
	assert(absf((damaged["bounds"] as AABB).position.y-Datum.TOP)<Datum.CONTACT_TOLERANCE,"legacy car-wide AABB still passes")
	assert(not damaged["all_grounded"],"single lifted wheel fails independently of car-wide minimum")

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
	# Keep the contact plane just above both the actual ballast and sleeper
	# receivers, not at the floating rail-head plane.
	var sleepers:Node3D=(load("res://assets/models/modular20/WeatheredSleepers.glb") as PackedScene).instantiate()
	var sleeper_max:=0.0
	for child in sleepers.find_children("*","MeshInstance3D",true,false):
		sleeper_max=maxf(sleeper_max,(child.transform*child.get_aabb()).end.y)
	assert(Ground.SHADOW_Y>sleeper_max and Ground.SHADOW_Y-sleeper_max<.025)
	assert(Ground.SHADOW_Y<Datum.TOP-.08)
	sleepers.free()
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
			_no_generated_lods(art)
			var shadow:=Ground.attach(p,art,kind)
			_check(shadow.get_meta("grounding_reports")[0],kind+("_lod" if lod else "_full"))
			# Rotation and translated lane/route coordinates must not hide
			# the asymmetric front/rear axle locations on Metro/Vande Bharat.
			art.rotation_degrees.y=0
			_check(Ground.inspect_car(art),kind+" forward")
			art.rotation_degrees.y=180
			_check(Ground.inspect_car(art,Transform3D(Basis.IDENTITY,Vector3(2.6,0,21.5))),kind+" translated reverse")
			# Negative witness: floating a single car must fail, even if
			# both sides previously had a contact band.
			art.position.y+=.04
			assert(not Ground.inspect_car(art)["all_grounded"],kind+" deliberate lift must fail")
			art.position.y-=.04
			assert(shadow.multimesh.instance_count>=9 and shadow.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and shadow.layers==1)
			for mesh in art.find_children("*","MeshInstance3D",true,false):
				assert(mesh.layers & Projected.RECEIVER_LAYER)
			var deck_receiver:=AABB(Vector3(-1.3,0,-12),Vector3(2.6,.125,24))
			var contact_bounds:AABB=shadow.get_meta("grounding_reports")[0]["bounds"]
			var contact_center:=Vector3(contact_bounds.get_center().x,Ground.SHADOW_Y,contact_bounds.get_center().z)
			assert(Projected.receiver_intersects(contact_center,Vector3(contact_bounds.size.x*1.16,Projected.TRAIN_DEPTH,contact_bounds.size.z*1.02),deck_receiver))
			if kind=="train" and lod:
				_lift_one_wheel(art,Ground.inspect_car(art))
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
	# Actual game pools, not a new hand-assembled test vehicle.
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var pool:RefCounted=game._gameplay_pool
	pool.release_all()
	game._obstacles.clear()
	var kinds:=["train","metro","engine","consist","coach","ramp_coach","moving_coach"]
	for cycle in range(100):
		var lane:=cycle%3
		var kind:String=kinds[cycle%kinds.size()]
		game._spawn_obstacle(lane,kind,-12.0-float(cycle%4))
		assert(game._obstacles.size()==1)
		var entry:Dictionary=game._obstacles.pop_back()
		var n:Node3D=entry["node"]
		assert(n.position.y==0.0 and n.rotation==Vector3.ZERO and n.scale==Vector3.ONE and n.visible)
		var shadow:=n.get_node("TrainGroundContact") as MultiMeshInstance3D
		for report in shadow.get_meta("grounding_reports"):
			_check(report,"reuse "+str(cycle)+" "+kind)
		# Test actual visual transforms at final lane after reuse, not only
		# the immutable startup report retained for the contact shadow.
		if kind in ["coach","ramp_coach","moving_coach"]:
			_check(Ground.inspect_car(n.get_node("CoachArt/NormalizedImport"),n.transform),"live coach reuse")
		elif kind=="consist":
			var visual:Node3D=n.get_node("LongRailConsist")
			for car in visual.get_children():
				if car is Node3D:
					_check(Ground.inspect_car(car,n.transform*visual.transform),"live consist reuse")
		else:
			var visual:Node3D=n.get_child(0)
			_check(Ground.inspect_car(visual,n.transform),"live vehicle reuse")
		pool.release(n)
		# Corrupt a hidden root to ensure the real spawn path resets it.
		n.position.y=.25
		n.rotation.y=.41
		n.scale=Vector3.ONE*.92
		assert(not n.visible and pool.active_count==0)
	if Projected.supported():
		# Deliberately overcrowd the visual neighborhood: the six closest
		# pooled actors must still obey the Mobile decal budget.
		for i in range(6):
			game._spawn_obstacle(i%3,"coach",-6.0-float(i)*3.0)
		Ground.update_projected_shadows(game._obstacles,0.0)
		var enabled:=0
		for entry in game._obstacles:
			var n:Node3D=entry["node"]
			var d:=n.get_node("TrainGroundContact/ProjectedUnderbody") as Decal
			if d.visible: enabled+=1
			assert(d.cull_mask==Projected.RECEIVER_LAYER)
		assert(enabled==Projected.TRAIN_LIMIT)
		Ground.update_projected_shadows(game._obstacles,200.0)
		for entry in game._obstacles:
			var n:Node3D=entry["node"]
			assert(not (n.get_node("TrainGroundContact/ProjectedUnderbody") as Decal).visible)
		game._gameplay_pool.release_all()
		game._obstacles.clear()
	game.queue_free()
	await process_frame
	print("TRAIN_GROUNDING_TEST_PASS axle_checks=",axle_checks," max_error=",max_error," pool_reuse=100")
	quit()
