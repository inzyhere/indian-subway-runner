extends SceneTree
const Territory=preload("res://scripts/world/indian_territory.gd")
var failures:=0
func _initialize()->void:
	call_deferred("run")
func require(ok: bool, detail: String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",detail)
func run()->void:
	var game: Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var t=game._territory
	require(t.segments.size()==13,"thirteen bounded 20-unit pooled route chunks")
	var ids: Array[int]=[]
	for i in range(t.segments.size()):
		var s: Node3D=t.segments[i]
		ids.append(s.get_instance_id())
		require(String(s.get_meta("territory"))==Territory.kind(i),"deterministic biome")
		if Territory.is_station(i):
			require(s.has_node("Neighbourhood") and s.has_node("RailwayDetail"),"station scenery preserved")
		else:
			require(s.has_node("IndianTerritory") and not s.has_node("Neighbourhood"),"actual nonstation territory")
			var terrain := s.get_node("IndianTerritory/NaturalTerrainEast") as MeshInstance3D
			var ground_material := terrain.material_override as StandardMaterial3D
			require(ground_material.albedo_texture!=null and ground_material.normal_enabled and ground_material.normal_texture!=null,"downloaded photographic terrain maps applied")
			require(s.find_children("*","CollisionObject3D",true,false).is_empty(),"decorative territory no collision")
	for biome in ["jungle","farmland","ghat_bridge","road_overpass"]:
		for side in [-1.0,1.0]:
			require(absf(Territory.height_at(biome,10.0,-Territory.HALF,side))<0.01 and absf(Territory.height_at(biome,10.0,Territory.HALF,side))<0.01,"height boundary continuity")
	require(t.animals.size()==6 and t.traffic.size()==8,"six pooled genuine animal rigs and eight road vehicles")
	for item in t.animals:
		var actor: Node3D=item["actor"]
		var animator: AnimationPlayer=item["anim"]
		require(absf(actor.position.x)>7.5,"wildlife outside runner lanes")
		var local_biome := String(actor.get_parent().get_parent().get_meta("territory"))
		require(local_biome=="farmland" or local_biome=="jungle","animals never in stations or highway bridge")
		require(animator!=null and animator.has_animation("Idle") and animator.has_animation("Eating"),"real imported animal rig clips")
	require(t.landmarks.size()==2,"one imported mandir and one masjid in two roadside villages")
	for item in t.landmarks:
		var building: Node3D=item["actor"]
		require(absf(building.position.x)>13.0 and String(building.get_parent().get_parent().get_meta("territory"))=="road_overpass","worship buildings off tracks and only beside village roads")
		require(building.find_children("*","CollisionObject3D",true,false).is_empty() and not building.find_children("*","MeshInstance3D",true,false).is_empty(),"actual non-interactive imported architecture")
	var autos:=0
	for item in t.traffic:
		var actor: Node3D=item["actor"]
		require(actor.position.y>Territory.ROAD_CLEARANCE,"vehicles on bridge deck")
		require(String(actor.get_parent().get_parent().get_meta("territory"))=="road_overpass","traffic only on road bridge")
		if actor.get_meta("vehicle_kind","")=="indian_auto_rickshaw":
			autos+=1
			var mesh:=actor.find_child("IndianAutoRickshaw",true,false) as MeshInstance3D
			if mesh==null:
				var parts:=actor.find_children("*","MeshInstance3D",true,false)
				mesh=parts[0] as MeshInstance3D if not parts.is_empty() else null
			require(mesh!=null,"actual imported Indian vehicle mesh")
			if mesh!=null:
				require(mesh.mesh.get_faces().size()/3<=4000,"mobile triangle budget")
				var mat:=mesh.get_active_material(0) as BaseMaterial3D
				require(mat!=null and mat.albedo_texture!=null and mat.normal_texture!=null and mat.metallic_texture!=null,"actual three PBR texture bindings")
				require(mat.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,"new rickshaw uses anisotropic mipmapping")
				require(absf((mesh.global_transform*mesh.get_aabb()).position.y-actor.global_position.y)<.002,"rickshaw wheel contact with actual road deck")
	require(autos==2,"one licensed moving auto-rickshaw per road-overpass chunk")
	for s in t.segments:
		if s.get_meta("territory")=="road_overpass":
			var parked:=s.get_node("IndianTerritory/ParkedIndianAuto") as Node3D
			require(parked!=null and absf(parked.position.y-.26)<.001,"parked auto on roadside, not tracks")
		else:
			require(s.find_child("ParkedIndianAuto",true,false)==null,"autos never in inappropriate territory")
	# The same run seed reproduces arrangement; a different seed changes it.
	var signatures: Dictionary = {}
	for seed in range(1,17):
		game._reset_run(false,seed)
		require(t.active_kind=="station" and t.valid_order(t.ordered_segments()),"logical seeded station opening and seam order")
		signatures[t.route_signature()]=true
	require(signatures.size()>2,"different seeds choose different routes")
	game._reset_run(true,42)
	var signature: String=t.route_signature()
	game._reset_run(true,42)
	require(t.route_signature()==signature,"repeatable seed for QA")
	var initial: Vector3=t.traffic[0]["actor"].position
	for tick in range(1800):
		game._speed=32.0
		game._update_world(1.0/60.0)
		require(t.active_animals<=6,"bounded visible animal pool")
		require(t.valid_order(t.ordered_segments()),"endless connected territory graph")
		if DisplayServer.get_name()!="headless" and tick%150==0:
			await RenderingServer.frame_post_draw
	require(t.traffic_updates>0 and not t.traffic[0]["actor"].position.is_equal_approx(initial),"traffic actually moves across deck")
	require(t.recycle_shuffles>=2,"actual random reordering continues across repeated recycled chunks")
	require(t.seen.has("mandir") and t.seen.has("masjid"),"both places of worship encountered beside road villages")
	require(t.route_signature()!=signature,"not fixed cyclic order")
	for biome in Territory.KINDS:
		require(t.seen.has(biome),"run passes "+biome)
	for i in range(ids.size()):
		require(t.segments[i].get_instance_id()==ids[i],"same chunk reused")
	game._reset_run(false,42)
	require(is_zero_approx(t.elapsed),"restart resets territory time")
	game.queue_free()
	await process_frame
	print("indian_territory_test failures=",failures," seeded_variants=",signatures.size())
	quit(0 if failures==0 else 1)
