extends SceneTree
const Surfaces = preload("res://scripts/world/railway_surfaces.gd")
const Detail = preload("res://scripts/world/station_detail.gd")
const Aligned = preload("res://scripts/world/aligned_track.gd")
const SignalArt = preload("res://scripts/world/railway_signal_art.gd")
const Shadow = preload("res://scripts/world/contact_shadow.gd")
const Projected = preload("res://scripts/world/projected_contact.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func _run() -> void:
	var segment := Node3D.new()
	root.add_child(segment)
	var track := (load("res://assets/models/modular20/SM_Track_Kit.glb") as PackedScene).instantiate() as Node3D
	segment.add_child(track)
	require(Aligned.rebuild(track),"track real mesh rebuild")
	var ballast := track.find_child("BallastBed",true,false) as MeshInstance3D
	var mat := ballast.material_override as StandardMaterial3D
	require(mat.albedo_texture.get_width()==1024 and mat.normal_enabled and mat.normal_texture.get_width()==512 and mat.ao_texture==mat.roughness_texture and mat.ao_texture==mat.metallic_texture,"photographic high-detail ballast with normal and packed ORM")
	require(Surfaces.surface("ballast")==mat,"material resources shared between segments")
	SignalArt.replace(track,1)
	var signals := track.get_node("DecorativeIndianSignals")
	require(signals.get_child_count()==2,"two original detailed platform signals per segment")
	for prop in signals.get_children():
		require(absf((prop as Node3D).position.x)>4.2 and int(prop.get_meta("detail_part_count"))>=20 and prop.get_child_count()==1 and (prop.get_child(0) as MeshInstance3D).mesh.get_surface_count()<=6,"decorative signal outside playable corridor with housing, lamps and ladder")
	var platform := (load("res://assets/models/modular20/SM_Platform_Kit.glb") as PackedScene).instantiate() as Node3D
	segment.add_child(platform)
	Surfaces.decorate_platform(platform)
	require((platform.find_child("Platform+1",true,false) as MeshInstance3D).material_override==Surfaces.surface("platform"), "platform material upgraded")
	Detail.build(segment,1)
	var detail := segment.get_node("RailwayDetail")
	var bridge := detail.get_node("IndianFootbridge") as MultiMeshInstance3D
	require(bridge.multimesh.instance_count+(detail.get_node("IndianFootbridgeDeck") as MultiMeshInstance3D).multimesh.instance_count>70 and Detail.BRIDGE_CLEARANCE>=8.1, "bridge has detailed walkway, exterior stairs and clearance")
	require((detail.get_node("RailFasteners") as MultiMeshInstance3D).multimesh.instance_count==3*Aligned.SLEEPER_COUNT*4,"measured fastener placement matches every modular sleeper")
	require(detail.get_child_count()==8,"six shared scenery batches plus two independently hidden canopy gutters")
	for name in ["CanopyGutter1","CanopyGutter2"]:
		var gutter:=detail.get_node_or_null(name) as MultiMeshInstance3D
		require(gutter!=null and gutter.multimesh.instance_count==1,"single-instance bounded canopy gutter "+name)
	var shadow := Shadow.create("TestContact")
	segment.add_child(shadow)
	Shadow.update(shadow,Vector3(1.5,3.0,-2.0),0.128,2.8)
	require(absf(shadow.position.y-0.142)<0.001,"airborne shadow stays on support surface")
	var decal:=shadow.get_node_or_null("ProjectedSupport") as Decal
	if Projected.supported():
		require(decal!=null and shadow.mesh==null,"Mobile uses actual decal rather than floating plane")
		require(decal.size.x>Projected.PLAYER_SIZE.x and decal.modulate.a<.3,"airborne projection spreads and fades")
		require(decal.cull_mask==Projected.RECEIVER_LAYER and bool(ballast.layers & decal.cull_mask),"only actual receiver geometry gets shadow")
		require(Projected.receiver_intersects(decal.global_position,decal.size,ballast.global_transform*ballast.get_aabb()),"projected AABB overlaps real ballast receiver")
	else:
		require(shadow.scale.x>1.0 and shadow.mesh!=null,"Compatibility fallback spreads on jump")
		var material := shadow.material_override as ShaderMaterial
		require(float(material.get_shader_parameter("strength"))<0.3,"airborne fallback shadow fades")
	if DisplayServer.get_name()!="headless":
		var camera := Camera3D.new()
		camera.position=Vector3(0,3.85,6.6)
		segment.add_child(camera)
		camera.look_at(Vector3(0,0.6,-5.5))
		var light := DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-42,-51,0)
		light.light_energy=0.98
		light.shadow_enabled=true
		segment.add_child(light)
		var env:=WorldEnvironment.new()
		env.environment=Environment.new()
		env.environment.background_mode=Environment.BG_COLOR
		env.environment.background_color=Color(0.6,0.76,0.78)
		env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color=Color(0.43,0.65,0.88)
		env.environment.ambient_light_energy=0.39
		segment.add_child(env)
		await process_frame
		await RenderingServer.frame_post_draw
		if OS.has_environment("RAILWAY_VISUAL_TEST_IMAGE"):
			root.get_texture().get_image().save_png(OS.get_environment("RAILWAY_VISUAL_TEST_IMAGE"))
	segment.queue_free()
	await process_frame
	print("visual_detail_test failures=",failures)
	quit(0 if failures==0 else 1)
