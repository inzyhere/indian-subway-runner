extends SceneTree
const Trim=preload("res://scripts/world/trim_atlas.gd")
const Surface=preload("res://scripts/world/railway_surfaces.gd")
const Quality=preload("res://scripts/world/mobile_quality.gd")
const Juice=preload("res://scripts/player/runner_juice.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	assert(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level")==3)
	for base in ["leafy_grass","forrest_ground_01","rock_ground_02"]:
		for suffix in ["albedo","normal"]:
			var path:String="res://assets/textures/territory/"+str(base)+"_"+str(suffix)+".jpg"
			var cfg:=ConfigFile.new()
			assert(cfg.load(path+".import")==OK)
			assert(cfg.get_value("params","compress/mode")==2)
			assert(cfg.get_value("params","mipmaps/generate")==true)
			assert(cfg.get_value("params","compress/normal_map")== (1 if suffix=="normal" else 2))
			assert(cfg.has_section_key("remap","path.etc2"))
			assert((load(path) as Texture2D).get_width()==512)
	var q:=Quality.new()
	for i in range(1300):
		q.observe(.025)
	assert(is_equal_approx(q.scale,.67) and q.shadow_distance==35.0)
	for i in range(7500):
		q.observe(.016)
	assert(is_equal_approx(q.scale,.90) and q.shadow_distance==40.0)
	for key in ["ballast","concrete","platform","canopy","rail_head","rail_base"]:
		var m:=Surface.surface(key)
		assert(m.albedo_texture!=null and m.normal_texture!=null and m.ao_texture==m.roughness_texture and m.ao_texture==m.metallic_texture)
		assert(m.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)
		assert(m.ao_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_RED)
		assert(m.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN)
		assert(m.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE)
	for sheet in ["trim_arch","trim_stalls","prop_atlas"]:
		var material:=Trim.material(sheet)
		assert(material.albedo_texture.get_width()==2048 and material.normal_texture.get_width()==1024)
		var box:=Trim.box(Vector3(1,2,1),sheet,1,true)
		var arrays:=box.surface_get_arrays(0)
		assert(arrays[Mesh.ARRAY_TEX_UV].size()>0 and arrays[Mesh.ARRAY_COLOR].size()>0)
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		for point in uv:
			assert(point.x>=0 and point.x<=1 and point.y>=0 and point.y<=1)
	var j:=Juice.new()
	root.add_child(j)
	j.configure(true)
	assert(j._emitters.size()==6)
	for k in range(120):
		j.tick(1.0/60.0,25,20,true,false,0)
	assert(j.bank>deg_to_rad(17.0) and j.bank<=deg_to_rad(18.0)+.001)
	for k in range(120):
		j.tick(1.0/60.0,-25,20,true,false,0)
	assert(j.bank<deg_to_rad(-17.0) and j.bank>=deg_to_rad(-18.0)-.001)
	assert(is_equal_approx(j.target_fov(18.0),60.0) and is_equal_approx(j.target_fov(36.0),86.0))
	j.foot_plant(Vector3.ZERO,false,true)
	assert(j.dust_events==0)
	j.foot_plant(Vector3.ZERO,true,false)
	assert(j.dust_events==0)
	j.foot_plant(Vector3.ZERO,true,true)
	assert(j.dust_events==1)
	for k in range(120):
		j.tick(1.0/60.0,0,20,true,false,0)
	assert(absf(j.bank)<.001)
	j.free()
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var chunks:Node3D=game._art_chunks
	var count:=chunks.get_child_count()
	assert(chunks.capacity()==21 and count==21 and chunks._active.size()==game.TRACK_COUNT)
	for node in chunks._all:
		assert(node.has_node("ExitAnchor") and node.has_node("StaticGeometry") and node.has_node("Clutter_MultiMesh") and node.has_node("Gameplay/Colliders") and node.has_node("Gameplay/ObstacleSpawnPoints"))
		assert((node.get_node("ExitAnchor") as Marker3D).position.z==-20.0)
	var initial_id:int=chunks._all[0].get_instance_id()
	for segment in game._territory.segments:
		assert(segment.has_node("GridOrigin/ExitAnchor"))
		assert((segment.get_node("GridOrigin/ExitAnchor") as Marker3D).position.z==-20.0)
	for i in range(3000):
		game._speed=28.0
		game._update_world(1.0/60.0)
		assert(chunks.get_child_count()==count)
		for segment in game._territory.segments:
			var art:Node3D=chunks._assignments[segment.get_instance_id()]
			assert(art.get_meta("kind")==segment.get_meta("territory"))
			assert(art.global_position.distance_to((segment.get_node("GridOrigin") as Marker3D).global_position)<.005)
		for k in range(1,chunks._active.size()):
			var a:Node3D=chunks._active[(chunks._head+k-1)%chunks._active.size()]
			var b:Node3D=chunks._active[(chunks._head+k)%chunks._active.size()]
			assert(absf(((a.get_node("ExitAnchor") as Marker3D).global_position-b.global_position).length())<.005)
	assert(chunks.recycled>60 and chunks._all[0].get_instance_id()==initial_id)
	print("mobile_art_pipeline_test failures=0 chunk_capacity=",chunks.capacity()," recycled=",chunks.recycled)
	game.queue_free()
	await process_frame
	quit()
