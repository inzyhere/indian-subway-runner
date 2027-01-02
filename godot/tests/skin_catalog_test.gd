extends SceneTree
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Skins=preload("res://scripts/world/skin_manager.gd")
const Finish=preload("res://scripts/world/character_finish.gd")
var failures:=0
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
func require(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		printerr("SKIN_CATALOG_FAIL ",msg)
func _run()->void:
	var container:=Node3D.new()
	root.add_child(container)
	var original_lib:AnimationLibrary
	var original_rig:Skeleton3D
	var mesh_ids:Dictionary={}
	for id in Catalog.LEGACY_IDS:
		var model:=Catalog.model(id).instantiate() as Node3D
		container.add_child(model)
		Finish.apply_outfit(model,id)
		var skeleton:=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var anim:=Skins.animator(model)
		require(skeleton.get_bone_count()==56 and skeleton.find_bone("Sole.L")>=0 and skeleton.find_bone("Sole.R")>=0,"exact 56 bones and sole marks "+id)
		var lib:=anim.get_animation_library(&"")
		require(Skins.compatible_library(lib,lib),"all seven actual clips "+id)
		if original_lib==null:
			original_lib=lib
			original_rig=skeleton
		else:
			require(Skins.compatible_library(original_lib,lib),"same track contract "+id)
			for i in range(skeleton.get_bone_count()):
				require(skeleton.get_bone_name(i)==original_rig.get_bone_name(i) and skeleton.get_bone_rest(i).is_equal_approx(original_rig.get_bone_rest(i)),"exact bind rest "+id)
			for clip in Skins.CLIPS:
				var a:=original_lib.get_animation(clip)
				var b:=lib.get_animation(clip)
				for t in range(a.get_track_count()):
					for k in range(a.track_get_key_count(t)):
						if a.track_get_key_time(t,k)!=b.track_get_key_time(t,k) or a.track_get_key_value(t,k)!=b.track_get_key_value(t,k):
							failures+=1
							printerr("SKIN_CATALOG_FAIL motion key mismatch: ",id," ",clip)
							break
		var tris:=0
		var slots:Dictionary={}
		var cloth_mesh:Mesh
		for item in model.find_children("*","MeshInstance3D",true,false):
			var mi:=item as MeshInstance3D
			for surface in range(mi.mesh.get_surface_count()):
				var arrays:=mi.mesh.surface_get_arrays(surface)
				require(arrays[Mesh.ARRAY_TEX_UV]!=null and arrays[Mesh.ARRAY_TANGENT]!=null and arrays[Mesh.ARRAY_COLOR]!=null,"UV tangent AO "+id)
				var mat:=mi.get_surface_override_material(surface) as StandardMaterial3D
				require(mat!=null and mat.albedo_texture!=null and mat.normal_enabled and mat.ao_enabled and mat.ao_texture==mat.roughness_texture and mat.ao_texture==mat.metallic_texture,"packed PBR "+id)
				if mat!=null:
					slots[mat.resource_name]=true
					if "cloth" in mat.resource_name:
						cloth_mesh=mi.mesh
						require(mat.albedo_texture.get_width()==(2048 if id=="classic" else 1024),"cloth texture budget "+id)
				var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
				var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				require(weights.size()==verts.size()*4,"four weights "+id)
				for j in range(0,weights.size(),4):
					if absf(weights[j]+weights[j+1]+weights[j+2]+weights[j+3]-1.0)>.025:
						failures+=1
						printerr("SKIN_CATALOG_FAIL invalid normalized weight ",id)
						break
				var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				tris+=indices.size()/3 if not indices.is_empty() else verts.size()/3
		require(slots.size()==3 and tris>=12000 and tris<=14500,"actual mobile mesh budget "+id)
		require(cloth_mesh!=null and not mesh_ids.has(cloth_mesh),"authored separate garment mesh "+id)
		mesh_ids[cloth_mesh]=true
		# Named stumble has motion, not an empty alias.
		anim.play(&"stumble")
		anim.pause()
		anim.seek(0.0,true)
		var start:=skeleton.get_bone_pose(skeleton.find_bone("Body"))
		anim.seek(.10,true)
		require(not start.is_equal_approx(skeleton.get_bone_pose(skeleton.find_bone("Body"))),"authored stumble joint motion "+id)
		print("SKIN_MODEL ",id," triangles=",tris," bones=",skeleton.get_bone_count())
	var manager:=Skins.new()
	var pooled_parent:=Node3D.new()
	root.add_child(pooled_parent)
	require(manager.prewarm(pooled_parent,1.0),"prewarm all nine runner outfits")
	require(pooled_parent.get_child_count()==Catalog.ids("runner").size(),"one live cache per outfit")
	var classic:=manager.activate("classic")
	require(classic!=null and classic.visible,"first selection")
	var metro:=manager.activate("metro")
	require(metro!=null and metro.visible and not classic.visible,"switch exact actor")
	require(Skins.animator(classic).get_animation_library(&"")==Skins.animator(metro).get_animation_library(&""),"seven shared motion resources")
	manager.set_running(true)
	require(manager.activate("sunset")==null and pooled_parent.get_child_count()==Catalog.ids("runner").size(),"no runtime actor allocation or switch")
	manager.set_running(false)
	require(manager.activate("monsoon")!=null,"menu can switch again")
	print("SKIN_CATALOG_PASS" if failures==0 else "SKIN_CATALOG_FAILED ", " failures=", failures)
	pooled_parent.queue_free()
	container.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
