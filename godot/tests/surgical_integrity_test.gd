extends SceneTree
func _initialize()->void:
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
		for n in actor.find_children("*","MeshInstance3D",true,false):
			var node:=n as MeshInstance3D
			for i in range(node.mesh.get_surface_count()):
				var arrays:=node.mesh.surface_get_arrays(i)
				assert(arrays[Mesh.ARRAY_TEX_UV]!=null and arrays[Mesh.ARRAY_TANGENT]!=null and arrays[Mesh.ARRAY_COLOR]!=null)
				var mat:=node.get_surface_override_material(i) as StandardMaterial3D
				assert(mat!=null and mat.albedo_texture!=null and mat.albedo_texture.get_width()==2048 and mat.normal_enabled and mat.ao_enabled)
				assert(mat.ao_texture==mat.roughness_texture and mat.ao_texture==mat.metallic_texture)
				slots[mat.resource_name]=true
				var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
				var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				assert(weights.size()==4*verts.size())
				for j in range(0,weights.size(),4):
					assert(absf(weights[j]+weights[j+1]+weights[j+2]+weights[j+3]-1.0)<.025)
				var idx=arrays[Mesh.ARRAY_INDEX]
				tri+=floori(float(idx.size())/3.0) if idx!=null else floori(float(verts.size())/3.0)
		assert(slots.size()==3)
		if actor==game._player_body:
			assert(tri>=7000 and tri<8000,"actual mobile hero budget, not a primitive stand-in")
		else:
			assert(tri>10000 and tri<=25000,"preserve detailed original TC")
		print("ACTOR_SURFACES vertices_derived_triangles=",tri," materials=",slots.keys())
	game._reset_run(true,42)
	await process_frame
	await process_frame
	var hud:Control=game._ui_flow.hud
	var left:Control=hud.get_node("SafeArea/TopRow/LeftStack")
	var right:Control=hud.get_node("SafeArea/TopRow/RightStack")
	var tc:Control=hud._gap_label
	var bar:Control=hud._gap_bar
	assert(hud.is_visible_in_tree() and not game._top_hud.is_visible_in_tree())
	assert(not left.get_global_rect().intersects(right.get_global_rect()))
	assert(not tc.get_global_rect().intersects(bar.get_global_rect()))
	assert(bar.size.x<=220.0 and tc.get_theme_font_size("font_size")>=19)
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
