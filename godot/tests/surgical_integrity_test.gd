extends SceneTree
func _initialize()->void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")
func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for actor in [game._player_body,game._pursuer]:
		var slots:Dictionary={}
		var tri:=0
		var first_lod_tri:=0
		for n in actor.find_children("*","MeshInstance3D",true,false):
			var node:=n as MeshInstance3D
			if node.get_parent().name=="PhoneMesh":continue
			for i in range(node.mesh.get_surface_count()):
				var arrays:=node.mesh.surface_get_arrays(i)
				assert(arrays[Mesh.ARRAY_TEX_UV]!=null and arrays[Mesh.ARRAY_TANGENT]!=null and arrays[Mesh.ARRAY_COLOR]!=null)
				var mat:=node.get_surface_override_material(i) as StandardMaterial3D
				assert(mat!=null and mat.albedo_texture!=null and mat.albedo_texture.get_width() in [1024,2048] and mat.normal_enabled and mat.ao_enabled)
				assert(mat.ao_texture==mat.roughness_texture and mat.ao_texture==mat.metallic_texture)
				slots[mat.resource_name]=true
				var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
				var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				assert(weights.size()==4*verts.size())
				for j in range(0,weights.size(),4):
					assert(absf(weights[j]+weights[j+1]+weights[j+2]+weights[j+3]-1.0)<.025)
				var idx=arrays[Mesh.ARRAY_INDEX]
				var triangles:=floori(float(idx.size())/3.0) if idx!=null else floori(float(verts.size())/3.0)
				tri+=triangles
				# Inspect the actual imported ArrayMesh index LOD, not a config flag.
				var surface:Dictionary=node.mesh.get("_surfaces")[i]
				var lods:Array=surface.get("lods",[])
				var stride:=float((surface["index_data"] as PackedByteArray).size())/maxf(1,float(surface["index_count"]))
				first_lod_tri+=floori(float((lods[1] as PackedByteArray).size())/stride/3.0) if lods.size()>=2 and stride>0.0 else triangles
		assert(slots.size()==3)
		assert(tri>=12000 and tri<=16000,"v7 approved near-view character detail budget")
		assert(first_lod_tri>=3000 and first_lod_tri<=9000,"actual imported first mesh LOD remains inside mobile gameplay budget; device selection still requires profiling")
		print("ACTOR_SURFACES vertices_derived_triangles=",tri," actual_first_lod_triangles=",first_lod_tri," materials=",slots.keys())
	game._reset_run(true,42)
	await process_frame
	await process_frame
	var hud:Control=game._ui_flow.hud
	var left:Control=hud.get_node("SafeArea/TopRow/LeftStack")
	var right:Control=hud.get_node("SafeArea/TopRow/RightStack")
	assert(hud.is_visible_in_tree() and not game._top_hud.is_visible_in_tree())
	assert(not left.get_global_rect().intersects(right.get_global_rect()))
	assert(hud.find_child("CompactTC",true,false)==null,"obsolete TC meter removed")
	assert(game._stance_modifier._iks.size()==2)
	game._spawn_coin(1,-4)
	var coin:Node3D=game._coins.back()["node"]
	var root_rotation:=coin.rotation
	game._update_world(1.0/60.0)
	assert(coin.rotation==root_rotation)
	print("SURGICAL_INTEGRITY_PASS 2 actors, 3 shared slots each, four normalized skin weights, HUD no overlap, IK nodes, cosmetic coin wobble")
	game.queue_free()
	await process_frame
	quit()
